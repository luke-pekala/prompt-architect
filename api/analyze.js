export default async function handler(req, res) {
  if (req.method !== "POST") return res.status(405).json({ error: "Method not allowed" });
  const { prompt } = req.body;
  if (!prompt || typeof prompt !== "string" || prompt.trim().length === 0)
    return res.status(400).json({ error: "Missing or invalid prompt" });
  if (prompt.length > 4000)
    return res.status(400).json({ error: "Prompt too long (max 4000 chars)" });
  const SYSTEM = "You are an expert prompt engineer. Analyze the given prompt and return ONLY valid JSON: {\"scores\":{\"clarity\":0,\"context\":0,\"specificity\":0,\"output_format\":0,\"safety\":0},\"explanations\":{\"clarity\":\"sentence\",\"context\":\"sentence\",\"specificity\":\"sentence\",\"output_format\":\"sentence\",\"safety\":\"sentence\"},\"overall\":0,\"verdict\":\"2-3 words\",\"issues\":[\"up to 3\"],\"strengths\":[\"up to 2\"],\"rewritten\":\"improved prompt\",\"rewrite_rationale\":\"2 sentences\"}. Scores are integers 0-100. Most prompts score 40-70.";
  try {
    const r = await fetch("https://api.anthropic.com/v1/messages", {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-api-key": process.env.ANTHROPIC_API_KEY, "anthropic-version": "2023-06-01" },
      body: JSON.stringify({ model: "claude-sonnet-4-20250514", max_tokens: 1000, system: SYSTEM, messages: [{ role: "user", content: "Analyze this prompt:\n\n" + prompt }] }),
    });
    if (!r.ok) return res.status(502).json({ error: "Upstream API error" });
    const data = await r.json();
    const raw = data.content?.find(b => b.type === "text")?.text || "";
    return res.status(200).json(JSON.parse(raw.replace(/```json|```/g, "").trim()));
  } catch (e) { console.error(e); return res.status(500).json({ error: "Internal server error" }); }
}
