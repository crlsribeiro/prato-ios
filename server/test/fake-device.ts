import { createHash, generateKeyPairSync, type KeyObject, sign, X509Certificate } from "node:crypto";
import { encode } from "cborg";

// Builds App Attest data the way a real iPhone would, under a certificate authority made for the tests.

export const TEAM_ID = "ABCDE12345";
export const BUNDLE_ID = "app.carlosribeiro.prato.dev";
// Far ahead, so that an alarm set by a test never fires by itself.
export const NOW = Date.UTC(2040, 0, 15, 12);
const DAY = 86_400_000;

const sha256 = (...parts: Uint8Array[]) => createHash("sha256").update(Buffer.concat(parts)).digest();

function der(tag: number, ...content: Uint8Array[]): Buffer {
  const body = Buffer.concat(content);
  if (body.length < 128) return Buffer.concat([Buffer.from([tag, body.length]), body]);
  if (body.length < 256) return Buffer.concat([Buffer.from([tag, 0x81, body.length]), body]);
  return Buffer.concat([Buffer.from([tag, 0x82, body.length >> 8, body.length & 0xff]), body]);
}
const sequence = (...content: Uint8Array[]) => der(0x30, ...content);
const oid = (hex: string) => der(0x06, Buffer.from(hex, "hex"));
const name = (text: string) => sequence(der(0x31, sequence(oid("550403"), der(0x0c, Buffer.from(text)))));
const time = (ms: number) =>
  der(0x18, Buffer.from(new Date(ms).toISOString().replace(/[-:T]/g, "").replace(/\.\d+Z/, "Z")));
const extension = (id: string, value: Uint8Array) => sequence(oid(id), der(0x04, value));
const ecdsaWithSHA256 = sequence(oid("2a8648ce3d040302"));

interface CertificateOptions {
  subject: string;
  issuer: string;
  publicKey: KeyObject;
  issuerKey: KeyObject;
  isAuthority: boolean;
  nonce?: Uint8Array;
  expiresAt?: number;
}

function certificate(options: CertificateOptions): Buffer {
  const extensions = [
    extension("551d13", options.isAuthority ? sequence(der(0x01, Buffer.from([0xff]))) : sequence()),
  ];
  if (options.nonce) {
    extensions.push(extension("2a864886f763640802", sequence(der(0xa1, der(0x04, options.nonce)))));
  }
  const body = sequence(
    der(0xa0, der(0x02, Buffer.from([2]))),
    der(0x02, Buffer.from([1])),
    ecdsaWithSHA256,
    name(options.issuer),
    sequence(time(NOW - DAY), time(options.expiresAt ?? NOW + 3 * DAY)),
    name(options.subject),
    options.publicKey.export({ type: "spki", format: "der" }),
    der(0xa3, sequence(...extensions)),
  );
  const signature = sign("sha256", body, options.issuerKey);
  return sequence(body, ecdsaWithSHA256, der(0x03, Buffer.from([0]), signature));
}

const rootKeys = generateKeyPairSync("ec", { namedCurve: "P-384" });
const intermediateKeys = generateKeyPairSync("ec", { namedCurve: "P-384" });
const intermediate = certificate({
  subject: "Test CA 1",
  issuer: "Test Root",
  publicKey: intermediateKeys.publicKey,
  issuerKey: rootKeys.privateKey,
  isAuthority: true,
});
export const testRoot = new X509Certificate(
  certificate({
    subject: "Test Root",
    issuer: "Test Root",
    publicKey: rootKeys.publicKey,
    issuerKey: rootKeys.privateKey,
    isAuthority: true,
  }),
);

export interface AttestationOptions {
  appID?: string;
  aaguid?: string;
  counter?: number;
  category?: number;
  expiresAt?: number;
  credentialID?: Uint8Array;
  signedBy?: KeyObject;
}

function extensionsFor(category: number | undefined): Uint8Array {
  if (category === undefined) return new Uint8Array();
  return encode({
    apple_bundle_version_01: "1.0",
    apple_validation_category_01: Uint8Array.from([category, 0, 0, 0]),
  });
}

function authenticatorHeader(appID: string, counter: number): Buffer {
  const count = Buffer.alloc(4);
  count.writeUInt32BE(counter);
  return Buffer.concat([sha256(Buffer.from(appID)), Buffer.from([0x40]), count]);
}

export class FakeDevice {
  private readonly keys = generateKeyPairSync("ec", { namedCurve: "P-256" });
  private readonly point = this.keys.publicKey.export({ type: "spki", format: "der" }).subarray(-65);
  private counter = 0;
  readonly keyID = sha256(this.point).toString("base64");

  attest(challenge: string, options: AttestationOptions = {}): string {
    const credentialID = options.credentialID ?? Buffer.from(this.keyID, "base64");
    const coseKey = new Map<number, number | Uint8Array>([
      [1, 2],
      [3, -7],
      [-1, 1],
      [-2, this.point.subarray(1, 33)],
      [-3, this.point.subarray(33)],
    ]);
    const authData = Buffer.concat([
      authenticatorHeader(options.appID ?? `${TEAM_ID}.${BUNDLE_ID}`, options.counter ?? 0),
      Buffer.from((options.aaguid ?? "appattestdevelop").padEnd(16, "\0")),
      Buffer.from([0, credentialID.length]),
      credentialID,
      encode(coseKey),
      extensionsFor(options.category),
    ]);
    const leaf = certificate({
      subject: "Test Leaf",
      issuer: "Test CA 1",
      publicKey: this.keys.publicKey,
      issuerKey: options.signedBy ?? intermediateKeys.privateKey,
      isAuthority: false,
      nonce: sha256(authData, sha256(Buffer.from(challenge))),
      expiresAt: options.expiresAt,
    });
    const object = {
      fmt: "apple-appattest",
      attStmt: { x5c: [leaf, intermediate].map((c) => new Uint8Array(c)), receipt: new Uint8Array([1]) },
      authData: new Uint8Array(authData),
    };
    return Buffer.from(encode(object)).toString("base64");
  }

  assert(
    challenge: string,
    body: string,
    options: { appID?: string; counter?: number; category?: number } = {},
  ): string {
    this.counter = options.counter ?? this.counter + 1;
    const authenticatorData = Buffer.concat([
      authenticatorHeader(options.appID ?? `${TEAM_ID}.${BUNDLE_ID}`, this.counter),
      extensionsFor(options.category),
    ]);
    const nonce = sha256(authenticatorData, sha256(Buffer.from(challenge + body)));
    const signature = sign("sha256", nonce, this.keys.privateKey);
    const object = {
      signature: new Uint8Array(signature),
      authenticatorData: new Uint8Array(authenticatorData),
    };
    return Buffer.from(encode(object)).toString("base64");
  }
}

export const otherAuthorityKey = generateKeyPairSync("ec", { namedCurve: "P-384" }).privateKey;
