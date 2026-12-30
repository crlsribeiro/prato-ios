import { describe, expect, it } from "vitest";
import { type AttestedApp, appleRoot, sha256, verifyAssertion, verifyAttestation } from "../src/app-attest.ts";
import { appleSample } from "./apple-sample.ts";
import {
  type AttestationOptions,
  BUNDLE_ID,
  FakeDevice,
  NOW,
  otherAuthorityKey,
  TEAM_ID,
  testRoot,
} from "./fake-device.ts";

const hash = (challenge: string) => sha256(Buffer.from(challenge));
const developmentApp: AttestedApp = { appID: `${TEAM_ID}.${BUNDLE_ID}`, environment: "development" };
const productionApp: AttestedApp = { appID: `${TEAM_ID}.${BUNDLE_ID}`, environment: "production" };

function attest(options: AttestationOptions = {}, apps = [developmentApp], challenge = "challenge") {
  const device = new FakeDevice();
  return verifyAttestation({
    attestation: device.attest("challenge", options),
    clientDataHash: hash(challenge),
    keyID: device.keyID,
    apps,
    root: testRoot,
    now: NOW,
  });
}

describe("Apple's own example", () => {
  const sample = (overrides = {}) => ({
    attestation: appleSample.attestation,
    keyID: appleSample.keyID,
    // Apple's example hands over the challenge itself, without hashing it first.
    clientDataHash: Buffer.from(appleSample.challenge),
    apps: [{ appID: `${appleSample.teamID}.${appleSample.bundleID}`, environment: "production" as const }],
    root: appleRoot,
    now: appleSample.validAt,
    ...overrides,
  });

  // The example was made by a system app (category 1), which this server never accepts.
  // Reaching that last check proves that every step before it passed with Apple's real chain.
  it("passes every step up to the app category", () => {
    expect(() => verifyAttestation(sample())).toThrow("category");
  });

  it("is refused with another root, challenge or date", () => {
    expect(() => verifyAttestation(sample({ root: testRoot }))).toThrow("certificate");
    expect(() => verifyAttestation(sample({ clientDataHash: hash(appleSample.challenge) }))).toThrow("nonce");
    expect(() => verifyAttestation(sample({ now: NOW }))).toThrow("certificate");
  });
});

describe("attestation", () => {
  it("accepts a device of the app and returns its public key", () => {
    expect(attest()).toMatch(/^[A-Za-z0-9+/]+=*$/);
    expect(attest({ category: 3 })).toBeTruthy();
    expect(attest({ aaguid: "appattestsandbox" })).toBeTruthy();
    expect(attest({ aaguid: "appattest", category: 2 }, [productionApp])).toBeTruthy();
    expect(attest({ aaguid: "appattest", category: 4 }, [productionApp])).toBeTruthy();
  });

  it.each<[string, AttestationOptions]>([
    ["certificate", { signedBy: otherAuthorityKey }],
    ["certificate", { expiresAt: NOW - 1000 }],
    ["app", { appID: `${TEAM_ID}.com.someone.else` }],
    ["counter", { counter: 1 }],
    ["environment", { aaguid: "appattest" }],
    ["environment", { aaguid: "something" }],
    ["credential", { credentialID: new Uint8Array(32) }],
    ["category", { category: 4 }],
  ])("refuses a wrong %s: %o", (reason, options) => {
    expect(() => attest(options)).toThrow(reason);
  });

  it("refuses a development key for a production app", () => {
    expect(() => attest({}, [productionApp])).toThrow("environment");
    expect(() => attest({ aaguid: "appattestsandbox" }, [productionApp])).toThrow("environment");
  });

  it("refuses another challenge, another key and garbage", () => {
    expect(() => attest({}, [developmentApp], "other")).toThrow("nonce");
    const device = new FakeDevice();
    const input = { clientDataHash: hash("challenge"), apps: [developmentApp], root: testRoot, now: NOW };
    const attestation = device.attest("challenge");
    expect(() => verifyAttestation({ ...input, attestation, keyID: new FakeDevice().keyID })).toThrow("key");
    expect(() => verifyAttestation({ ...input, attestation: "AAAA", keyID: device.keyID })).toThrow();
  });
});

describe("assertion", () => {
  const device = new FakeDevice();
  const publicKey = verifyAttestation({
    attestation: device.attest("challenge"),
    clientDataHash: hash("challenge"),
    keyID: device.keyID,
    apps: [developmentApp],
    root: testRoot,
    now: NOW,
  });
  const verify = (assertion: string, body = "body", challenge = "c") =>
    verifyAssertion({ assertion, clientData: Buffer.from(challenge + body), publicKey, apps: [developmentApp] });

  it("returns the counter", () => {
    expect(verify(device.assert("c", "body", { counter: 7 }))).toBe(7);
    expect(verify(device.assert("c", "body", { counter: 8, category: 3 }))).toBe(8);
  });

  it("refuses a changed body, challenge, app, key or category", () => {
    expect(() => verify(device.assert("c", "body"), "other")).toThrow("signature");
    expect(() => verify(device.assert("c", "body"), "body", "d")).toThrow("signature");
    expect(() => verify(new FakeDevice().assert("c", "body"))).toThrow("signature");
    expect(() => verify(device.assert("c", "body", { appID: "X.y" }))).toThrow("app");
    expect(() => verify(device.assert("c", "body", { category: 5 }))).toThrow("category");
    expect(() => verify("AAAA")).toThrow();
  });
});
