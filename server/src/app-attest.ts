import { createHash, createPublicKey, verify, X509Certificate } from "node:crypto";
import { decode, decodeFirst } from "cborg";

// Follows, step by step, Apple's "Validating apps that connect to your server":
// https://developer.apple.com/documentation/devicecheck/validating-apps-that-connect-to-your-server

export interface AttestedApp {
  /** Team ID, a period and the bundle ID. */
  appID: string;
  environment: "development" | "production";
}

/** https://www.apple.com/certificateauthority/Apple_App_Attestation_Root_CA.pem */
export const appleRoot = new X509Certificate(`-----BEGIN CERTIFICATE-----
MIICITCCAaegAwIBAgIQC/O+DvHN0uD7jG5yH2IXmDAKBggqhkjOPQQDAzBSMSYw
JAYDVQQDDB1BcHBsZSBBcHAgQXR0ZXN0YXRpb24gUm9vdCBDQTETMBEGA1UECgwK
QXBwbGUgSW5jLjETMBEGA1UECAwKQ2FsaWZvcm5pYTAeFw0yMDAzMTgxODMyNTNa
Fw00NTAzMTUwMDAwMDBaMFIxJjAkBgNVBAMMHUFwcGxlIEFwcCBBdHRlc3RhdGlv
biBSb290IENBMRMwEQYDVQQKDApBcHBsZSBJbmMuMRMwEQYDVQQIDApDYWxpZm9y
bmlhMHYwEAYHKoZIzj0CAQYFK4EEACIDYgAERTHhmLW07ATaFQIEVwTtT4dyctdh
NbJhFs/Ii2FdCgAHGbpphY3+d8qjuDngIN3WVhQUBHAoMeQ/cLiP1sOUtgjqK9au
Yen1mMEvRq9Sk3Jm5X8U62H+xTD3FE9TgS41o0IwQDAPBgNVHRMBAf8EBTADAQH/
MB0GA1UdDgQWBBSskRBTM72+aEH/pwyp5frq5eWKoTAOBgNVHQ8BAf8EBAMCAQYw
CgYIKoZIzj0EAwMDaAAwZQIwQgFGnByvsiVbpTKwSga0kP0e8EeDS4+sQmTvb7vn
53O5+FRXgeLhpJ06ysC5PrOyAjEAp5U4xDgEgllF7En3VcE3iexZZtKeYnpqtijV
oyFraWVIyd/dganmrduC1bmTBGwD
-----END CERTIFICATE-----`);

/** Apple's pages disagree about the name of the test environment, so both are accepted for a development app. */
const environmentIDs = {
  development: ["appattestdevelop", "appattestsandbox"],
  production: ["appattest".padEnd(16, "\0")],
};
/** Apple's validation categories: 2 TestFlight, 3 development signing, 4 App Store. */
const allowedCategories = { development: [3], production: [2, 4] };

export const sha256 = (...parts: Uint8Array[]) => createHash("sha256").update(Buffer.concat(parts)).digest();

function check(condition: unknown, reason: string): asserts condition {
  if (!condition) throw new Error(`App Attest: ${reason}`);
}

interface AttestationInput {
  attestation: string;
  /** SHA-256 of the challenge. */
  clientDataHash: Uint8Array;
  keyID: string;
  apps: AttestedApp[];
  root: X509Certificate;
  now: number;
}

/** Returns the public key of the device, in base64. Throws when any step fails. */
export function verifyAttestation(input: AttestationInput): string {
  const { fmt, attStmt, authData: rawAuthData } = decode(Buffer.from(input.attestation, "base64"));
  check(fmt === "apple-appattest" && rawAuthData instanceof Uint8Array, "format");
  const authData = Buffer.from(rawAuthData);
  const leaf = verifyChain(attStmt?.x5c, input.root, input.now);

  const nonce = sha256(authData, input.clientDataHash);
  check(certificateNonce(leaf)?.equals(nonce), "nonce");

  const spki = leaf.publicKey.export({ type: "spki", format: "der" });
  // The last 65 bytes of a P-256 key are its uncompressed point.
  const keyID = sha256(spki.subarray(-65));
  check(leaf.publicKey.asymmetricKeyDetails?.namedCurve === "prime256v1", "key");
  check(keyID.toString("base64") === input.keyID, "key");

  const app = findApp(authData, input.apps);
  check(authData.readUInt32BE(33) === 0, "counter");
  check(environmentIDs[app.environment].includes(authData.toString("latin1", 37, 53)), "environment");
  check(authData.readUInt16BE(53) === 32 && authData.subarray(55, 87).equals(keyID), "credential");
  const [, extensions] = decodeFirst(authData.subarray(87), { useMaps: true });
  checkCategory(extensions, app);
  return spki.toString("base64");
}

interface AssertionInput {
  assertion: string;
  clientData: Uint8Array;
  publicKey: string;
  apps: AttestedApp[];
}

/** Returns the counter, which must be greater than the last one seen. Throws when any step fails. */
export function verifyAssertion(input: AssertionInput): number {
  const { signature, authenticatorData } = decode(Buffer.from(input.assertion, "base64"));
  check(signature instanceof Uint8Array && authenticatorData instanceof Uint8Array, "format");
  const authData = Buffer.from(authenticatorData);

  const nonce = sha256(authData, sha256(input.clientData));
  const key = createPublicKey({ key: Buffer.from(input.publicKey, "base64"), format: "der", type: "spki" });
  check(verify("sha256", nonce, key, signature), "signature");

  const app = findApp(authData, input.apps);
  checkCategory(authData.subarray(37), app);
  return authData.readUInt32BE(33);
}

function verifyChain(x5c: unknown, root: X509Certificate, now: number): X509Certificate {
  check(Array.isArray(x5c) && x5c.length === 2, "certificate");
  const [leaf, intermediate] = x5c.map((bytes) => new X509Certificate(bytes)) as [X509Certificate, X509Certificate];
  const isValid = (certificate: X509Certificate, issuer: X509Certificate) =>
    certificate.checkIssued(issuer) &&
    certificate.verify(issuer.publicKey) &&
    Date.parse(certificate.validFrom) <= now &&
    now <= Date.parse(certificate.validTo);
  check(intermediate.ca && !leaf.ca, "certificate");
  check(isValid(leaf, intermediate) && isValid(intermediate, root) && isValid(root, root), "certificate");
  return leaf;
}

function findApp(authData: Buffer, apps: AttestedApp[]): AttestedApp {
  const app = apps.find(({ appID }) => sha256(Buffer.from(appID)).equals(authData.subarray(0, 32)));
  check(app, "app");
  return app;
}

/** Older iOS versions do not send the category. When it is there, it must match the environment. */
function checkCategory(extensions: Uint8Array, app: AttestedApp) {
  if (extensions.length === 0) return;
  const category = decode(extensions).apple_validation_category_01;
  if (category === undefined) return;
  check(category instanceof Uint8Array && category.length === 4, "category");
  check(allowedCategories[app.environment].includes(Buffer.from(category).readUInt32LE()), "category");
}

/** Splits the content of a DER value into its parts. */
function derParts(bytes: Buffer): { tag: number; whole: Buffer; content: Buffer }[] {
  const parts = [];
  let offset = 0;
  while (offset < bytes.length) {
    const tag = bytes.readUInt8(offset);
    let length = bytes.readUInt8(offset + 1);
    let start = offset + 2;
    if (length >= 0x80) {
      const size = length & 0x7f;
      length = bytes.readUIntBE(start, size);
      start += size;
    }
    const end = start + length;
    check(end <= bytes.length, "certificate");
    parts.push({ tag, whole: bytes.subarray(offset, end), content: bytes.subarray(start, end) });
    offset = end;
  }
  return parts;
}

/** Value of the extension 1.2.840.113635.100.8.2: a sequence with one tagged octet string. */
function certificateNonce(certificate: X509Certificate): Buffer | undefined {
  const nonceID = Buffer.from("06092a864886f763640802", "hex");
  const inside = (bytes: Buffer | undefined) => (bytes ? derParts(bytes) : []);
  const body = inside(inside(Buffer.from(certificate.raw))[0]?.content)[0]?.content;
  const list = inside(body).find((part) => part.tag === 0xa3)?.content;
  const extension = inside(inside(list)[0]?.content)
    .map((part) => derParts(part.content))
    .find((parts) => parts[0]?.whole.equals(nonceID));
  const sequence = inside(extension?.at(-1)?.content)[0]?.content;
  const tagged = inside(sequence).find((part) => part.tag === 0xa1)?.content;
  return inside(tagged)[0]?.content;
}
