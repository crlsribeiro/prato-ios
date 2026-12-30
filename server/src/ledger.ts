import { DurableObject } from "cloudflare:workers";
import type { Env } from "./config.ts";

const hour = 3_600_000;
const deviceLifetime = 90 * 24 * hour;
const challengeLifetime = 5 * 60_000;

/** Days change at midnight UTC. */
const dayOf = (now: number) => new Date(now).toISOString().slice(0, 10);

export interface AdmissionRequest {
  keyID: string;
  challenge: string;
  counter: number;
  photoLimit: number;
  budgetMicros: number;
  reserveMicros: number;
  now: number;
}
export type Admission = "admitted" | "not_attested" | "device_limit" | "daily_budget";

/**
 * Everything the server remembers. There is a single instance and its methods never wait for
 * anything, so two requests can never see the same free slot or the same free budget.
 */
export class Ledger extends DurableObject<Env> {
  private readonly sql = this.ctx.storage.sql;

  constructor(state: DurableObjectState, env: Env) {
    super(state, env);
    this.sql.exec(`
      CREATE TABLE IF NOT EXISTS challenges (value TEXT PRIMARY KEY, expires_at INTEGER NOT NULL);
      CREATE TABLE IF NOT EXISTS devices (
        key_id TEXT PRIMARY KEY, public_key TEXT NOT NULL, counter INTEGER NOT NULL, last_used_at INTEGER NOT NULL);
      CREATE TABLE IF NOT EXISTS usage (
        key_id TEXT, day TEXT, photos INTEGER NOT NULL, PRIMARY KEY (key_id, day));
      CREATE TABLE IF NOT EXISTS budget (day TEXT PRIMARY KEY, micros INTEGER NOT NULL);
    `);
  }

  async newChallenge(now: number): Promise<string> {
    const value = Buffer.from(crypto.getRandomValues(new Uint8Array(32))).toString("base64");
    this.sql.exec("INSERT INTO challenges VALUES (?, ?)", value, now + challengeLifetime);
    if ((await this.ctx.storage.getAlarm()) === null) await this.ctx.storage.setAlarm(now + hour);
    return value;
  }

  /** True only the first time, and only before it expires. */
  useChallenge(value: string, now: number): boolean {
    return this.sql.exec("DELETE FROM challenges WHERE value = ? AND expires_at >= ?", value, now).rowsWritten > 0;
  }

  /** False when the key is already registered. */
  register(keyID: string, publicKey: string, now: number): boolean {
    return this.sql.exec("INSERT OR IGNORE INTO devices VALUES (?, ?, 0, ?)", keyID, publicKey, now).rowsWritten > 0;
  }

  publicKey(keyID: string): string | null {
    const rows = this.sql.exec<{ public_key: string }>("SELECT public_key FROM devices WHERE key_id = ?", keyID);
    return rows.toArray()[0]?.public_key ?? null;
  }

  /** Checks every limit and reserves the cost, all or nothing. The signature was already verified. */
  admit(request: AdmissionRequest): Admission {
    return this.ctx.storage.transactionSync(() => {
      const { keyID, now, reserveMicros } = request;
      if (!this.useChallenge(request.challenge, now)) return "not_attested";
      const updated = this.sql
        .exec(
          "UPDATE devices SET counter = ?, last_used_at = ? WHERE key_id = ? AND counter < ? RETURNING key_id",
          request.counter, now, keyID, request.counter,
        )
        .toArray();
      if (updated.length === 0) return "not_attested";

      const day = dayOf(now);
      const photos = this.sql
        .exec<{ photos: number }>("SELECT photos FROM usage WHERE key_id = ? AND day = ?", keyID, day)
        .toArray()[0]?.photos;
      if ((photos ?? 0) >= request.photoLimit) return "device_limit";
      const spent = this.sql
        .exec<{ micros: number }>("SELECT micros FROM budget WHERE day = ?", day)
        .toArray()[0]?.micros;
      if ((spent ?? 0) + reserveMicros > request.budgetMicros) return "daily_budget";

      this.sql.exec(
        "INSERT INTO usage VALUES (?, ?, 1) ON CONFLICT DO UPDATE SET photos = photos + 1", keyID, day,
      );
      this.sql.exec(
        "INSERT INTO budget VALUES (?, ?) ON CONFLICT DO UPDATE SET micros = micros + excluded.micros",
        day, reserveMicros,
      );
      return "admitted";
    });
  }

  /** Replaces a reserve, made at `reservedAt`, with what the photo really cost. */
  settle(reservedAt: number, reserveMicros: number, costMicros: number): void {
    this.sql.exec("UPDATE budget SET micros = micros + ? WHERE day = ?", costMicros - reserveMicros, dayOf(reservedAt));
  }

  /** Every hour, deletes what is no longer needed. */
  override async alarm(): Promise<void> {
    const now = Date.now();
    const today = dayOf(now);
    this.sql.exec("DELETE FROM challenges WHERE expires_at < ?", now);
    this.sql.exec("DELETE FROM usage WHERE day < ?", today);
    this.sql.exec("DELETE FROM budget WHERE day < ?", today);
    this.sql.exec("DELETE FROM devices WHERE last_used_at < ?", now - deviceLifetime);
    const { left } = this.sql
      .exec<{ left: number }>(
        `SELECT EXISTS (SELECT 1 FROM challenges) + EXISTS (SELECT 1 FROM usage)
              + EXISTS (SELECT 1 FROM budget) + EXISTS (SELECT 1 FROM devices) AS left`,
      )
      .one();
    if (left > 0) await this.ctx.storage.setAlarm(now + hour);
  }
}

export const ledger = (env: Env) => env.LEDGER.getByName("main");
