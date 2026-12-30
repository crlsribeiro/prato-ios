import type { Env as ServerEnv } from "../src/config.ts";

declare global {
  namespace Cloudflare {
    interface Env extends ServerEnv {}
    interface GlobalProps {
      mainModule: typeof import("../src/index.ts");
    }
  }
}
