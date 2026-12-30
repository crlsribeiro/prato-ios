import { cloudflareTest } from "@cloudflare/vitest-plugin";
import { defineConfig } from "vitest/config";

export default defineConfig({
  plugins: [
    cloudflareTest({
      wrangler: { configPath: "./wrangler.jsonc" },
      // Made-up values, so a local .dev.vars never reaches the tests.
      miniflare: { bindings: { PROVIDER_KEY: "test-only", APPLE_TEAM_ID: "ABCDE12345" } },
    }),
  ],
});
