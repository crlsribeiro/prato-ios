import type { X509Certificate } from "node:crypto";
import { sha256, verifyAssertion, verifyAttestation } from "./app-attest.ts";
import { attestedApps, type Env, limits } from "./config.ts";
import { cleanAnswer, type ErrorCode, errorStatus, parseJSON, parsePhotoRequest } from "./contract.ts";
import { ledger } from "./ledger.ts";
import { type PlateProvider, type ProviderAnswer, ProviderFailure } from "./provider.ts";

/** What the tests replace. Nothing here can be changed by configuration. */
export interface Dependencies {
  makeProvider: (env: Env) => PlateProvider;
  root: X509Certificate;
  now: () => number;
  timeoutMs: number;
}

/** A photo of 1024 px is about 300 KB in base64. */
const maxPhotoBody = 1_500_000;
const maxDeviceBody = 32_000;

class Refusal extends Error {
  constructor(readonly code: ErrorCode) {
    super(code);
  }
}

const reply = (body: object, status = 200) =>
  Response.json(body, { status, headers: { "Cache-Control": "no-store" } });

export async function handle(request: Request, env: Env, dependencies: Dependencies): Promise<Response> {
  const routes: Record<string, () => Promise<object>> = {
    "/v1/challenge": async () => ({ challenge: await ledger(env).newChallenge(dependencies.now()) }),
    "/v1/device": () => registerDevice(request, env, dependencies),
    "/v1/plate": () => analyzePlate(request, env, dependencies),
  };
  const route = routes[new URL(request.url).pathname];
  if (!route || request.method !== "POST") return reply({ error: "not_found" }, 404);
  try {
    return reply(await route());
  } catch (error) {
    // The reason is not logged: it could carry something from the request.
    const code = error instanceof Refusal ? error.code : "provider_failed";
    return reply({ error: code }, errorStatus[code]);
  }
}

async function registerDevice(request: Request, env: Env, { root, now }: Dependencies): Promise<object> {
  const body = await readBody(request, maxDeviceBody);
  const { keyID, challenge, attestation } = (body && parseJSON(body)) ?? {};
  if (typeof keyID !== "string" || typeof challenge !== "string" || typeof attestation !== "string") {
    throw new Refusal("not_attested");
  }
  if (!(await ledger(env).useChallenge(challenge, now()))) throw new Refusal("not_attested");
  const clientDataHash = sha256(Buffer.from(challenge));
  const publicKey = attested(() =>
    verifyAttestation({ attestation, clientDataHash, keyID, apps: attestedApps(env), root, now: now() }),
  );
  if (!(await ledger(env).register(keyID, publicKey, now()))) throw new Refusal("not_attested");
  return { status: "ok" };
}

async function analyzePlate(request: Request, env: Env, dependencies: Dependencies): Promise<object> {
  const keyID = request.headers.get("X-Attest-Key");
  const challenge = request.headers.get("X-Attest-Challenge");
  const assertion = request.headers.get("X-Attest-Assertion");
  if (!keyID || !challenge || !assertion) throw new Refusal("not_attested");
  const publicKey = await ledger(env).publicKey(keyID);
  if (!publicKey) throw new Refusal("not_attested");

  const body = await readBody(request, maxPhotoBody);
  if (!body) throw new Refusal("bad_image");
  // The device signs the challenge followed by the exact bytes of the body.
  const clientData = Buffer.concat([Buffer.from(challenge), body]);
  const counter = attested(() => verifyAssertion({ assertion, clientData, publicKey, apps: attestedApps(env) }));
  const photo = parsePhotoRequest(body);
  if (!photo) throw new Refusal("bad_image");

  const provider = dependencies.makeProvider(env);
  const reservedAt = dependencies.now();
  const reserveMicros = provider.maxCostMicros;
  const admission = await ledger(env).admit({
    ...limits(env), keyID, challenge, counter, reserveMicros, now: reservedAt,
  });
  if (admission !== "admitted") throw new Refusal(admission);

  const settle = (costMicros: number) => ledger(env).settle(reservedAt, reserveMicros, costMicros);
  try {
    const signal = AbortSignal.timeout(dependencies.timeoutMs);
    const { answer, costMicros } = await untilAborted(signal, provider.analyze(photo, signal));
    await settle(costMicros);
    return cleanAnswer(answer, photo.locale);
  } catch (error) {
    // Without a known cost the whole reserve stays spent, which is the safe side.
    if (error instanceof ProviderFailure && error.costMicros !== null) await settle(error.costMicros);
    throw error;
  }
}

function attested<T>(verification: () => T): T {
  try {
    return verification();
  } catch {
    throw new Refusal("not_attested");
  }
}

function untilAborted(signal: AbortSignal, work: Promise<ProviderAnswer>): Promise<ProviderAnswer> {
  return new Promise((resolve, reject) => {
    signal.addEventListener("abort", () => reject(new Refusal("timeout")), { once: true });
    work.then(resolve, (error) => reject(signal.aborted ? new Refusal("timeout") : error));
  });
}

/** Reads the body in memory and gives up, returning null, as soon as it passes the limit. */
async function readBody(request: Request, limit: number): Promise<Uint8Array | null> {
  const chunks: Uint8Array[] = [];
  let size = 0;
  for await (const chunk of request.body ?? []) {
    size += chunk.byteLength;
    if (size > limit) return null;
    chunks.push(chunk);
  }
  return Buffer.concat(chunks);
}
