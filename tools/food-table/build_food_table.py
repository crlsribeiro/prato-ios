#!/usr/bin/env python3
"""Builds food-table.json, the foods shared by the app and the server.

Usage: python3 tools/food-table/build_food_table.py < surveyDownload.json

The input is the FNDDS 2021-2023 file from USDA FoodData Central (public domain), kept out of the repository:
https://fdc.nal.usda.gov/fdc-datasets/FoodData_Central_survey_food_json_2024-10-31.zip

No nutrient is typed by hand: `selection.csv` only picks the USDA food codes and names them. The 30 TACO foods
come from the catalog the app already has, with the names of its String Catalog or of `TACO_NAMES`.
"""

import csv
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SELECTION = Path(__file__).resolve().parent / "selection.csv"
RESOURCES = ROOT / "Packages/Core/Sources/Core/Resources"
STRINGS = ROOT / "App/Resources/Localizable.xcstrings"
OUTPUT = RESOURCES / "food-table.json"

TABLE_VERSION = "1"
FNDDS_SHA256 = "2e7eb9fda92adf1d4d784dba5eaa3a7fd4418cd86ccff383c7c9294d79e9b808"
FNDDS_SOURCE = (
    "USDA, Agricultural Research Service. FoodData Central: FNDDS 2021-2023, "
    "release 2024-10-31. fdc.nal.usda.gov. Public domain (CC0 1.0)."
)
# Clearer than the names of the app catalog: the photo service only sees the name, and these foods have
# a similar one from the USDA, or a name that hides what was measured.
TACO_NAMES = {
    "rice": ("White rice", "Arroz branco"),
    "beans-carioca": ("Brown beans (carioca)", "Feijão carioca"),
    "beef-grilled": ("Lean grilled beef", "Bife magro grelhado"),
    "green-salad": ("Lettuce salad", "Salada de alface"),
    "pasta": ("Brazilian spaghetti Bolognese", "Macarrão à bolonhesa"),
    "potato": ("Boiled potato", "Batata cozida"),
    "egg": ("Boiled egg", "Ovo cozido"),
    "vegetables": ("Steamed mixed vegetables", "Legumes no vapor"),
    "fish": ("Baked white fish", "Peixe branco assado"),
    "cassava": ("Boiled cassava", "Mandioca cozida"),
    "chicken-thigh": ("Cooked chicken drumstick", "Coxa de frango cozida"),
    "pork-sausage": ("Grilled pork sausage", "Linguiça de porco grelhada"),
    "mayo-salad": ("Vegetable salad with mayonnaise", "Salada de legumes com maionese"),
}
# USDA nutrient numbers.
NUTRIENTS = {"kcal": "208", "protein": "203", "carbs": "205", "fat": "204"}
ALCOHOL = "221"
# Portion the USDA assumes when the person does not say how much they had.
DEFAULT_PORTION = "90000"


def fndds_foods(data):
    if hashlib.sha256(data).hexdigest() != FNDDS_SHA256:
        sys.exit("The input is not the FNDDS file of the 2024-10-31 release")
    foods = {food["foodCode"]: food for food in json.loads(data)["SurveyFoods"]}
    with SELECTION.open(encoding="utf-8", newline="") as file:
        return [fndds_entry(row, foods[row["code"]]) for row in csv.DictReader(file)]


def fndds_entry(row, food):
    amounts = {item["nutrient"]["number"]: item["amount"] for item in food["foodNutrients"]}
    portions = [item["gramWeight"] for item in food["foodPortions"] if item["modifier"] == DEFAULT_PORTION]
    entry = {
        "id": row["id"],
        "kind": row["kind"],
        "name": {"en": row["en"], "pt-BR": row["pt-BR"]},
        "source": "usda",
        "sourceCode": row["code"],
        "sourceDescription": " ".join(food["description"].split()),
        "per100g": {name: amounts[number] for name, number in NUTRIENTS.items()},
        "portionGrams": portions[0],
    }
    if amounts[ALCOHOL] > 0:
        entry["alcoholPer100g"] = amounts[ALCOHOL]
    return entry


def taco_entry(food, strings):
    localized = strings[food["nameKey"]]["localizations"]
    names = {language: localized[language]["stringUnit"]["value"] for language in ("en", "pt-BR")}
    if food["id"] in TACO_NAMES:
        names = dict(zip(("en", "pt-BR"), TACO_NAMES[food["id"]]))
    return {
        "id": food["id"],
        "kind": "food",
        "name": names,
        "source": "taco",
        "sourceCode": str(food["tacoNumber"]),
        "sourceDescription": food["tacoDescription"],
        "per100g": food["per100g"],
        "portionGrams": food["typicalPortionGrams"],
    }


def main():
    catalog = json.loads((RESOURCES / "food-catalog.json").read_text(encoding="utf-8"))
    strings = json.loads(STRINGS.read_text(encoding="utf-8"))["strings"]
    foods = fndds_foods(sys.stdin.buffer.read()) + [taco_entry(food, strings) for food in catalog["foods"]]
    header = {"version": TABLE_VERSION, "sources": {"usda": FNDDS_SOURCE, "taco": catalog["source"]}}
    # One food per line keeps the file small and the diffs readable.
    lines = ",\n".join("    " + json.dumps(food, ensure_ascii=False) for food in foods)
    head = json.dumps(header, ensure_ascii=False, indent=2).removesuffix("\n}")
    OUTPUT.write_text(f'{head},\n  "foods": [\n{lines}\n  ]\n}}\n', encoding="utf-8")
    print(f"{len(foods)} foods written to {OUTPUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
