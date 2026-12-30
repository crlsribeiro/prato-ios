import { foodsByID, tableVersion } from "./food-table.ts";

// Contract, version 1: docs/features/so-a-foto/01-decisao.md

export type Kind = "food" | "drink";
export type Certainty = "high" | "medium" | "low";

export interface Grams {
  low: number;
  mid: number;
  high: number;
}

export interface Nutrients {
  kcal: number;
  protein: number;
  carbs: number;
  fat: number;
}

export interface Alternative {
  foodID: string | null;
  name: string;
  grams: Grams;
  per100g: Nutrients | null;
}

export interface Item extends Alternative {
  kind: Kind;
  certainty: Certainty;
  alternatives: Alternative[];
}

export interface PlateAnswer {
  status: "ok" | "not_food" | "unclear";
  tableVersion: string;
  items: Item[];
}

export interface PhotoRequest {
  locale: string;
  /** JPEG in base64. */
  image: string;
}

export const errorStatus = {
  bad_image: 400,
  not_attested: 401,
  device_limit: 429,
  provider_failed: 502,
  daily_budget: 503,
  timeout: 504,
} as const;
export type ErrorCode = keyof typeof errorStatus;

export const maxItems = 12;
export const maxAlternatives = 2;
const maxGrams = 5000;
const maxKcal = 900;
const maxNameLength = 60;

type Fields = Record<string, unknown>;

const asFields = (value: unknown): Fields => (typeof value === "object" && value !== null ? (value as Fields) : {});
const asList = (value: unknown): unknown[] => (Array.isArray(value) ? value : []);
const isNumber = (value: unknown): value is number => typeof value === "number" && Number.isFinite(value);

export function parseJSON(bytes: Uint8Array): Fields | null {
  try {
    return asFields(JSON.parse(new TextDecoder().decode(bytes)));
  } catch {
    return null;
  }
}

export function parsePhotoRequest(body: Uint8Array): PhotoRequest | null {
  const { locale, image } = parseJSON(body) ?? {};
  if (typeof locale !== "string" || !/^[A-Za-z]{2,3}([-_][A-Za-z0-9]{2,8}){0,3}$/.test(locale)) return null;
  // "/9j/" is how every JPEG starts in base64.
  if (typeof image !== "string" || image.length % 4 !== 0 || !/^\/9j\/[A-Za-z0-9+/]+={0,2}$/.test(image)) return null;
  return { locale, image };
}

/** Turns whatever the provider said into a valid answer. Invalid items are dropped. */
export function cleanAnswer(raw: unknown, locale: string): PlateAnswer {
  const { status, items } = asFields(raw);
  if (status === "not_food") return { status, tableVersion, items: [] };
  const valid = status === "ok" ? cleanList(items, maxItems, (item) => cleanItem(item, locale)) : [];
  return { status: valid.length > 0 ? "ok" : "unclear", tableVersion, items: valid };
}

function cleanList<T>(raw: unknown, limit: number, clean: (item: unknown) => T | null): T[] {
  return asList(raw)
    .map(clean)
    .filter((item) => item !== null)
    .slice(0, limit);
}

function cleanItem(raw: unknown, locale: string): Item | null {
  const { certainty, kind: statedKind, foodID } = asFields(raw);
  const kind = foodsByID.get(String(foodID))?.kind ?? statedKind;
  if (certainty !== "high" && certainty !== "medium" && certainty !== "low") return null;
  if (kind !== "food" && kind !== "drink") return null;

  const food = cleanFood(raw, kind, locale);
  if (!food) return null;
  const alternatives = cleanList(asFields(raw).alternatives, maxAlternatives, (item) => cleanFood(item, kind, locale));
  return { ...food, kind, certainty, alternatives };
}

function cleanFood(raw: unknown, kind: Kind, locale: string): Alternative | null {
  const fields = asFields(raw);
  const grams = cleanGrams(fields.grams);
  if (!grams) return null;

  const known = foodsByID.get(String(fields.foodID));
  if (known) {
    const name = locale.toLowerCase().startsWith("pt") ? known.portugueseName : known.englishName;
    return { foodID: known.id, name, grams, per100g: null };
  }
  const name = cleanName(fields.name);
  const per100g = cleanNutrients(fields.per100g, kind);
  return name && per100g ? { foodID: null, name, grams, per100g } : null;
}

function cleanName(raw: unknown): string {
  if (typeof raw !== "string") return "";
  return raw.replace(/[\p{C}\s]+/gu, " ").trim().slice(0, maxNameLength).trim();
}

function cleanGrams(raw: unknown): Grams | null {
  const { low, mid, high } = asFields(raw);
  if (!isNumber(low) || !isNumber(mid) || !isNumber(high)) return null;
  return low > 0 && low <= mid && mid <= high && high <= maxGrams ? { low, mid, high } : null;
}

function cleanNutrients(raw: unknown, kind: Kind): Nutrients | null {
  const { kcal, protein, carbs, fat } = asFields(raw);
  if (!isNumber(kcal) || !isNumber(protein) || !isNumber(carbs) || !isNumber(fat)) return null;
  if (Math.min(kcal, protein, carbs, fat) < 0 || kcal > maxKcal || protein + carbs + fat > 100) return null;

  const fromMacros = 4 * protein + 4 * carbs + 9 * fat;
  // Never looser than the app, which refuses the whole answer when one item is impossible.
  const tolerance = Math.max(20, kcal * 0.25);
  // Alcohol has energy but is not a macro. Spirits have up to about 300 kcal per 100 g.
  const fromAlcohol = kind === "drink" ? 300 : 0;
  const isCoherent = fromMacros <= kcal + tolerance && kcal <= fromMacros + tolerance + fromAlcohol;
  return isCoherent ? { kcal, protein, carbs, fat } : null;
}
