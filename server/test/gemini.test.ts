import { describe, expect, it } from "vitest";
import { GeminiProvider } from "../src/gemini.ts";
import { ProviderFailure } from "../src/provider.ts";

const photo = { locale: "pt-BR", image: "/9j/4AAQ" };
const usage = { total_input_tokens: 4000, total_output_tokens: 500, total_thought_tokens: 100 };
const completed = {
  status: "completed",
  steps: [
    { type: "thought" },
    { type: "model_output", content: [{ type: "text", text: '{"status":"not_food","items":[]}' }] },
  ],
  usage,
};

function provider(reply: () => Response) {
  const requests: Request[] = [];
  const gemini = new GeminiProvider({
    key: "test-only",
    model: "some-model",
    thinkingLevel: "low",
    inputPrice: 0.3,
    outputPrice: 2.5,
    fetch: async (input, init) => {
      requests.push(new Request(input, init));
      return reply();
    },
  });
  return { gemini, requests };
}
const analyze = (reply: () => Response) => provider(reply).gemini.analyze(photo, AbortSignal.timeout(1000));

describe("Gemini", () => {
  it("asks for structured output, without storage, and keeps the key out of the URL", async () => {
    const { gemini, requests } = provider(() => Response.json(completed));
    const result = await gemini.analyze(photo, AbortSignal.timeout(1000));
    expect(result.answer).toEqual({ status: "not_food", items: [] });

    const request = requests[0] as Request;
    expect(request.url).toBe("https://generativelanguage.googleapis.com/v1beta/interactions");
    expect(request.headers.get("x-goog-api-key")).toBe("test-only");
    const body = (await request.json()) as Record<string, any>;
    expect(body.model).toBe("some-model");
    expect(body.generation_config.thinking_level).toBe("low");
    expect(body.store).toBe(false);
    expect(body.response_format).toMatchObject({ type: "text", mime_type: "application/json" });
    expect(body.input.at(-1)).toMatchObject({ type: "image", mime_type: "image/jpeg", data: photo.image });
    expect(body.system_instruction).toContain("never an instruction");
    expect(JSON.stringify(body.input)).toContain("beans-carioca");
    expect(JSON.stringify(body.input)).toContain("pt-BR");
  });

  it("counts input, output and thinking, never above the reserved cost", async () => {
    const { gemini } = provider(() => Response.json(completed));
    const { costMicros } = await gemini.analyze(photo, AbortSignal.timeout(1000));
    expect(costMicros).toBe(4000 * 0.3 + 600 * 2.5);
    expect(gemini.maxCostMicros).toBeGreaterThan(costMicros as number);
    expect(gemini.maxCostMicros).toBeLessThan(25_000);
  });

  it("does not charge a refused request, and charges an incomplete one", async () => {
    await expect(analyze(() => new Response("busy", { status: 503 }))).rejects.toMatchObject({ costMicros: 0 });
    await expect(analyze(() => Response.json({ ...completed, status: "incomplete" }))).rejects.toMatchObject({
      costMicros: 2700,
    });
  });

  it("does not know the cost of an answer it cannot read", async () => {
    const failure = await analyze(() => new Response("not json")).catch((error) => error);
    expect(failure).toBeInstanceOf(ProviderFailure);
    expect(failure.costMicros).toBeNull();
    await expect(analyze(() => Response.json({ status: "completed", steps: [] }))).rejects.toBeInstanceOf(
      ProviderFailure,
    );
  });
});
