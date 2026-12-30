import type { PlateProvider, ProviderAnswer } from "../src/provider.ts";

export const burger = {
  foodID: "cheeseburger",
  name: "Cheeseburger",
  kind: "food",
  grams: { low: 170, mid: 220, high: 290 },
  certainty: "high",
  per100g: null,
  alternatives: [
    {
      foodID: null,
      name: "Veggie burger",
      grams: { low: 150, mid: 200, high: 260 },
      per100g: { kcal: 180, protein: 11, carbs: 18, fat: 7 },
    },
  ],
};

export const sauce = {
  foodID: null,
  name: "House sauce",
  kind: "food",
  grams: { low: 15, mid: 30, high: 50 },
  certainty: "low",
  per100g: { kcal: 420, protein: 1, carbs: 9, fat: 42 },
  alternatives: [],
};

/** A provider that never leaves the machine. */
export class FakeProvider implements PlateProvider {
  calls = 0;
  maxCostMicros = 10_000;
  respond: () => Promise<ProviderAnswer> = async () => ({
    answer: { status: "ok", items: [burger] },
    costMicros: 2_000,
  });

  analyze(): Promise<ProviderAnswer> {
    this.calls += 1;
    return this.respond();
  }
}
