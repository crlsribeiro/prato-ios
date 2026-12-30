import type { PhotoRequest } from "./contract.ts";

// Money is counted in millionths of a dollar, always as whole numbers.

export interface ProviderAnswer {
  /** Not trusted: goes through `cleanAnswer`. */
  answer: unknown;
  costMicros: number;
}

export interface PlateProvider {
  /** The most one photo can cost. This much is reserved before each call. */
  readonly maxCostMicros: number;
  analyze(photo: PhotoRequest, signal: AbortSignal): Promise<ProviderAnswer>;
}

export class ProviderFailure extends Error {
  /** `costMicros` is null when the provider may have charged an unknown amount. */
  constructor(readonly costMicros: number | null) {
    super("provider failed");
  }
}
