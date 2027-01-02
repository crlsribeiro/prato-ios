import { reset, runDurableObjectAlarm, runInDurableObject } from "cloudflare:test";
import { env, exports } from "cloudflare:workers";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { sha256 } from "../src/app-attest.ts";
import { makeGemini } from "../src/config.ts";
import type { PlateAnswer } from "../src/contract.ts";
import { type Dependencies, handle } from "../src/handler.ts";
import { ledger } from "../src/ledger.ts";
import { ProviderFailure } from "../src/provider.ts";
import appRequest from "./app-request.json";
import { FakeDevice, NOW, testRoot } from "./fake-device.ts";
import { FakeProvider } from "./fakes.ts";

const DAY = 86_400_000;
const PHOTO = JSON.stringify({ locale: "en-US", image: "/9j/4AAQ" });

let provider: FakeProvider;
let now: number;
let settings: typeof env;
let makeProvider: Dependencies["makeProvider"];

beforeEach(() => {
  provider = new FakeProvider();
  now = NOW;
  makeProvider = () => provider;
  settings = { ...env, LEDGER: env.LEDGER };
});
afterEach(async () => {
  vi.restoreAllMocks();
  await reset();
});

const dependencies = (): Dependencies => ({
  makeProvider: (settings) => makeProvider(settings),
  root: testRoot,
  now: () => now,
  timeoutMs: 100,
});
const post = (path: string, body?: BodyInit, headers?: HeadersInit) =>
  handle(new Request(`https://server.test${path}`, { method: "POST", body, headers }), settings, dependencies());
const outcome = async (response: Response) => [response.status, await response.json()];
const refused = (status: number, error: string) => [status, { error }];

async function newChallenge(): Promise<string> {
  const response = await post("/v1/challenge");
  return ((await response.json()) as { challenge: string }).challenge;
}

async function register(device: FakeDevice, challenge?: string): Promise<Response> {
  const value = challenge ?? (await newChallenge());
  const body = { keyID: device.keyID, challenge: value, attestation: device.attest(value) };
  return post("/v1/device", JSON.stringify(body));
}

async function registered(): Promise<FakeDevice> {
  const device = new FakeDevice();
  expect((await register(device)).status).toBe(200);
  return device;
}

async function signed(device: FakeDevice, body = PHOTO, counter?: number): Promise<Record<string, string>> {
  const challenge = await newChallenge();
  return {
    "X-Attest-Key": device.keyID,
    "X-Attest-Challenge": challenge,
    "X-Attest-Assertion": device.assert(challenge, body, { counter }),
  };
}
const send = async (device: FakeDevice, body = PHOTO) => post("/v1/plate", body, await signed(device, body));

const spent = () =>
  runInDurableObject(ledger(env), (_, state) =>
    state.storage.sql.exec<{ micros: number }>("SELECT micros FROM budget").toArray().map((row) => row.micros),
  );

describe("photo", () => {
  it("returns the foods of an attested device", async () => {
    const response = await send(await registered());
    expect(response.status).toBe(200);
    expect(response.headers.get("cache-control")).toBe("no-store");
    const answer = (await response.json()) as PlateAnswer;
    expect(answer.status).toBe("ok");
    expect(answer.items[0]?.foodID).toBe("cheeseburger");
  });

  it("answers bad_image without spending", async () => {
    const device = await registered();
    const png = JSON.stringify({ locale: "en-US", image: "iVBORw0K" });
    expect(await outcome(await send(device, png))).toEqual(refused(400, "bad_image"));
    expect(provider.calls).toBe(0);
    expect(await spent()).toEqual([]);
  });

  it("refuses a body above the limit, even without its declared size", async () => {
    const device = await registered();
    const chunk = new Uint8Array(400_000);
    let sent = 0;
    const endless = new ReadableStream({
      pull(controller) {
        sent += 1;
        controller.enqueue(chunk);
      },
    });
    const response = await post("/v1/plate", endless, await signed(device));
    expect(await outcome(response)).toEqual(refused(400, "bad_image"));
    expect(sent).toBeLessThan(10);
  });

  it("answers provider_failed, and gives the reserve back only when nothing was charged", async () => {
    const device = await registered();
    provider.respond = () => Promise.reject(new ProviderFailure(0));
    expect(await outcome(await send(device))).toEqual(refused(502, "provider_failed"));
    expect(await spent()).toEqual([0]);
    provider.respond = () => Promise.reject(new Error("network"));
    expect(await outcome(await send(device))).toEqual(refused(502, "provider_failed"));
    expect(await spent()).toEqual([10_000]);
  });

  it("answers timeout and keeps the reserve", async () => {
    const device = await registered();
    provider.respond = () => new Promise(() => {});
    expect(await outcome(await send(device))).toEqual(refused(504, "timeout"));
    expect(await spent()).toEqual([10_000]);
  });

  it("answers provider_failed when the server is not configured", async () => {
    const device = await registered();
    makeProvider = makeGemini;
    settings.PROVIDER_KEY = "";
    expect(await outcome(await send(device))).toEqual(refused(502, "provider_failed"));
    makeProvider = () => provider;
    settings = { ...env, DAILY_BUDGET_USD: "abc" };
    expect(await outcome(await send(device))).toEqual(refused(502, "provider_failed"));
    expect(provider.calls).toBe(0);
  });
});

describe("request of the app", () => {
  it("is accepted byte by byte as the app builds it", async () => {
    await runInDurableObject(ledger(env), (_, state) => {
      state.storage.sql.exec("INSERT INTO devices VALUES (?, ?, 0, ?)", appRequest.keyID, appRequest.publicKey, now);
      state.storage.sql.exec("INSERT INTO challenges VALUES (?, ?)", appRequest.challenge, now + 1000);
    });
    const response = await post("/v1/plate", appRequest.body, {
      "Content-Type": "application/json",
      "X-Attest-Key": appRequest.keyID,
      "X-Attest-Challenge": appRequest.challenge,
      "X-Attest-Assertion": appRequest.assertion,
    });
    expect(response.status).toBe(200);
    const hash = (text: string) => sha256(Buffer.from(text)).toString("base64");
    expect(hash(appRequest.challenge)).toBe(appRequest.registrationHash);
    expect(hash(appRequest.challenge + appRequest.body)).toBe(appRequest.photoHash);
  });
});

describe("App Attest", () => {
  it("refuses a photo without headers or from an unknown device", async () => {
    expect(await outcome(await post("/v1/plate", PHOTO))).toEqual(refused(401, "not_attested"));
    expect(await outcome(await send(new FakeDevice()))).toEqual(refused(401, "not_attested"));
    expect(provider.calls).toBe(0);
  });

  it("refuses the same request twice, a changed body and an old counter", async () => {
    const device = await registered();
    const headers = await signed(device, PHOTO, 5);
    expect((await post("/v1/plate", PHOTO, headers)).status).toBe(200);
    expect((await post("/v1/plate", PHOTO, headers)).status).toBe(401);
    expect((await post("/v1/plate", PHOTO, await signed(device, PHOTO, 5))).status).toBe(401);
    expect((await post("/v1/plate", `${PHOTO} `, await signed(device, PHOTO, 6))).status).toBe(401);
    expect(provider.calls).toBe(1);
  });

  it("accepts only one of two identical requests at the same time", async () => {
    const headers = await signed(await registered());
    const responses = await Promise.all([post("/v1/plate", PHOTO, headers), post("/v1/plate", PHOTO, headers)]);
    expect(responses.map((r) => r.status).sort()).toEqual([200, 401]);
    expect(provider.calls).toBe(1);
  });

  it("uses each challenge once and only for five minutes", async () => {
    const challenge = await newChallenge();
    expect((await register(new FakeDevice(), challenge)).status).toBe(200);
    expect((await register(new FakeDevice(), challenge)).status).toBe(401);
    expect((await register(new FakeDevice(), "invented")).status).toBe(401);
    const late = await newChallenge();
    now += 5 * 60_000 + 1;
    expect((await register(new FakeDevice(), late)).status).toBe(401);
  });

  it("does not register the same key twice", async () => {
    const device = await registered();
    expect((await register(device)).status).toBe(401);
  });

  it("refuses a malformed registration", async () => {
    for (const body of ["", "null", "{}", JSON.stringify({ keyID: 1, challenge: 2, attestation: 3 })]) {
      expect((await post("/v1/device", body)).status).toBe(401);
    }
  });

  it("refuses everyone without a team, and an app outside the list", async () => {
    settings.APPLE_TEAM_ID = "";
    expect((await register(new FakeDevice())).status).toBe(401);
    settings = { ...env, ATTESTED_APPS: "[]" };
    expect((await register(new FakeDevice())).status).toBe(401);
  });
});

describe("limits", () => {
  it("accepts 20 photos per device per day", async () => {
    const device = await registered();
    for (let i = 0; i < 20; i++) expect((await send(device)).status).toBe(200);
    expect(await outcome(await send(device))).toEqual(refused(429, "device_limit"));
    expect((await send(await registered())).status).toBe(200);
    now += DAY;
    expect((await send(device)).status).toBe(200);
  });

  it("never passes the device limit with simultaneous photos", async () => {
    settings.DAILY_PHOTOS_PER_DEVICE = "3";
    const device = await registered();
    const requests = [];
    for (let i = 0; i < 8; i++) requests.push(await signed(device));
    await Promise.all(requests.map((headers) => post("/v1/plate", PHOTO, headers)));
    expect(provider.calls).toBeLessThanOrEqual(3);
    expect(provider.calls).toBeGreaterThan(0);
  });

  it("never passes the daily budget with simultaneous devices", async () => {
    settings.DAILY_BUDGET_USD = "0.03";
    const requests: Record<string, string>[] = [];
    for (let i = 0; i < 8; i++) requests.push(await signed(await registered()));
    // Nobody finishes before everybody has asked, so the whole reserve is in use.
    provider.respond = async () => {
      await new Promise((resolve) => setTimeout(resolve, 50));
      return { answer: { status: "not_food", items: [] }, costMicros: 2_000 };
    };
    const responses = await Promise.all(requests.map((headers) => post("/v1/plate", PHOTO, headers)));
    expect(responses.filter((r) => r.status === 200)).toHaveLength(3);
    expect(responses.filter((r) => r.status === 503)).toHaveLength(5);
    expect(provider.calls).toBe(3);
    expect(await spent()).toEqual([6_000]);
  });

  it("answers daily_budget and opens again the next day", async () => {
    settings.DAILY_BUDGET_USD = "0.01";
    const device = await registered();
    expect((await send(device)).status).toBe(200);
    expect(await outcome(await send(device))).toEqual(refused(503, "daily_budget"));
    now += DAY;
    expect((await send(device)).status).toBe(200);
  });

  it("stops everything with a zero budget", async () => {
    settings.DAILY_BUDGET_USD = "0";
    expect((await send(await registered())).status).toBe(503);
  });
});

describe("privacy", () => {
  const tables = ["challenges", "devices", "usage", "budget"];
  const counts = () =>
    runInDurableObject(ledger(env), (_, state) =>
      tables.map((table) => state.storage.sql.exec(`SELECT * FROM ${table}`).toArray().length),
    );

  it("writes nothing to the logs, not even on failure", async () => {
    const spies = (["log", "info", "warn", "error", "debug"] as const).map((level) => vi.spyOn(console, level));
    const device = await registered();
    await send(device);
    provider.respond = () => Promise.reject(new Error("network"));
    await send(device);
    for (const spy of spies) expect(spy).not.toHaveBeenCalled();
  });

  it("stores only the key, the counter and the use of the day", async () => {
    await send(await registered());
    const stored = await runInDurableObject(ledger(env), (_, state) =>
      tables.flatMap((table) => state.storage.sql.exec(`SELECT * FROM ${table}`).columnNames),
    );
    expect(stored).toEqual([
      "value", "expires_at",
      "key_id", "public_key", "counter", "last_used_at",
      "key_id", "day", "photos",
      "day", "micros",
    ]);
  });

  it("deletes the use after the day and an idle device after 90 days", async () => {
    vi.spyOn(Date, "now").mockImplementation(() => now);
    await send(await registered());
    await newChallenge();
    expect(await counts()).toEqual([1, 1, 1, 1]);
    now += DAY;
    expect(await runDurableObjectAlarm(ledger(env))).toBe(true);
    expect(await counts()).toEqual([0, 1, 0, 0]);
    now += 90 * DAY;
    expect(await runDurableObjectAlarm(ledger(env))).toBe(true);
    expect(await counts()).toEqual([0, 0, 0, 0]);
    expect(await runDurableObjectAlarm(ledger(env))).toBe(false);
  });
});

describe("published configuration", () => {
  it("has the logs off, the agreed limits and no way around App Attest", async () => {
    const { default: text } = await import("../wrangler.jsonc?raw");
    const config = JSON.parse(text.replace(/^\s*\/\/.*$/gm, ""));
    expect(config.observability).toEqual({
      enabled: false,
      logs: { enabled: false, invocation_logs: false, persist: false },
      traces: { enabled: false, persist: false },
      issues: { enabled: false },
    });
    expect(config.logpush).toBe(false);
    expect(config.env).toBeUndefined();
    expect(config.vars).toMatchObject({ DAILY_PHOTOS_PER_DEVICE: "20", DAILY_BUDGET_USD: "1" });
    // A new setting must be reviewed here: none of these can skip App Attest.
    expect(Object.keys(config.vars).sort()).toEqual([
      "ATTESTED_APPS",
      "DAILY_BUDGET_USD",
      "DAILY_PHOTOS_PER_DEVICE",
      "INPUT_USD_PER_MILLION_TOKENS",
      "MODEL",
      "OUTPUT_USD_PER_MILLION_TOKENS",
      "THINKING_LEVEL",
    ]);
    // The price follows the model: a wrong one breaks the daily budget.
    expect(config.vars).toMatchObject({
      MODEL: "gemini-3.8-flash",
      THINKING_LEVEL: "low",
      INPUT_USD_PER_MILLION_TOKENS: "1.50",
      OUTPUT_USD_PER_MILLION_TOKENS: "7.50",
    });
  });

  it("refuses at the real entry point, whatever settings someone adds", async () => {
    const extras = { DEV: "true", DEVELOPMENT: "1", SKIP_ATTEST: "true", ENVIRONMENT: "development" };
    const { default: worker } = await import("../src/index.ts");
    const request = () => new Request("https://server.test/v1/plate", { method: "POST", body: PHOTO });
    expect((await worker.fetch(request(), { ...env, ...extras })).status).toBe(401);
    expect((await exports.default.fetch(request())).status).toBe(401);
  });

  it("does not trust the test certificate authority at the real entry point", async () => {
    const device = new FakeDevice();
    const challenge = await newChallenge();
    const body = JSON.stringify({ keyID: device.keyID, challenge, attestation: device.attest(challenge) });
    const request = new Request("https://server.test/v1/device", { method: "POST", body });
    expect((await exports.default.fetch(request)).status).toBe(401);
  });

  it("answers only the three routes", async () => {
    expect((await post("/")).status).toBe(404);
    expect((await handle(new Request("https://server.test/v1/plate"), env, dependencies())).status).toBe(404);
  });
});
