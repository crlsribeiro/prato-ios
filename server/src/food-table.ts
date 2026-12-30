// The only place that knows where the food table lives.
// This sample is replaced by the app's file: change the path below to
// "../../Packages/Core/Sources/Core/Resources/food-table.json" and delete the sample.
import table from "./food-table.json";
import type { Kind } from "./contract.ts";

export interface Food {
  id: string;
  kind: Kind;
  englishName: string;
  portugueseName: string;
}

export const tableVersion: string = table.version;

export const foods: Food[] = table.foods.map((food) => ({
  id: food.id,
  kind: food.kind as Kind,
  englishName: food.name.en,
  portugueseName: food.name["pt-BR"],
}));

export const foodsByID = new Map(foods.map((food) => [food.id, food]));
