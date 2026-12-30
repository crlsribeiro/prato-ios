import { appleRoot } from "./app-attest.ts";
import { type Env, makeGemini } from "./config.ts";
import { handle } from "./handler.ts";

export { Ledger } from "./ledger.ts";

export default {
  fetch: (request: Request, env: Env) =>
    handle(request, env, { makeProvider: makeGemini, root: appleRoot, now: Date.now, timeoutMs: 15_000 }),
};
