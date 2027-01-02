import type { AttestedApp } from "./app-attest.ts";
import { GeminiProvider } from "./gemini.ts";
import type { Ledger } from "./ledger.ts";

export interface Env {
  LEDGER: DurableObjectNamespace<Ledger>;
  MODEL: string;
  THINKING_LEVEL: string;
  INPUT_USD_PER_MILLION_TOKENS: string;
  OUTPUT_USD_PER_MILLION_TOKENS: string;
  DAILY_PHOTOS_PER_DEVICE: string;
  DAILY_BUDGET_USD: string;
  ATTESTED_APPS: string;
  /** Secrets, kept only in Cloudflare. */
  PROVIDER_KEY?: string;
  APPLE_TEAM_ID?: string;
}

/** A setting that is missing or wrong stops the request: it never becomes "no limit". */
function numberFrom(text: string, isAllowed: (value: number) => boolean): number {
  const value = Number(text);
  if (!Number.isFinite(value) || !isAllowed(value)) throw new Error("invalid setting");
  return value;
}
const isPrice = (value: number) => value > 0;
const isLimit = (value: number) => value >= 0;

export function limits(env: Env) {
  return {
    photoLimit: numberFrom(env.DAILY_PHOTOS_PER_DEVICE, isLimit),
    budgetMicros: Math.floor(numberFrom(env.DAILY_BUDGET_USD, isLimit) * 1_000_000),
  };
}

export function attestedApps(env: Env): AttestedApp[] {
  const teamID = env.APPLE_TEAM_ID;
  if (!teamID) return [];
  const apps = JSON.parse(env.ATTESTED_APPS) as { bundleID: string; environment: AttestedApp["environment"] }[];
  return apps.map(({ bundleID, environment }) => ({ appID: `${teamID}.${bundleID}`, environment }));
}

export function makeGemini(env: Env): GeminiProvider {
  if (!env.PROVIDER_KEY || !env.MODEL || !env.THINKING_LEVEL) throw new Error("invalid setting");
  return new GeminiProvider({
    key: env.PROVIDER_KEY,
    model: env.MODEL,
    thinkingLevel: env.THINKING_LEVEL,
    inputPrice: numberFrom(env.INPUT_USD_PER_MILLION_TOKENS, isPrice),
    outputPrice: numberFrom(env.OUTPUT_USD_PER_MILLION_TOKENS, isPrice),
  });
}
