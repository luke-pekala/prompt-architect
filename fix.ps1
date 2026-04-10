# ============================================================
#  fix.ps1 - Fixes "React is not defined" error
#  Run from inside prompt-architect folder
# ============================================================

$appJsx = 'import { useState } from "react";
import React from "react";

const DIMENSIONS = [
  { key: "clarity",       label: "Clarity",      icon: "[C]" },
  { key: "context",       label: "Context",       icon: "[X]" },
  { key: "specificity",   label: "Specificity",   icon: "[S]" },
  { key: "output_format", label: "Output Format", icon: "[O]" },
  { key: "safety",        label: "Safety",        icon: "[F]" },
];

async function analyzePrompt(prompt) {
  const res = await fetch("/api/analyze", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ prompt }),
  });
  if (!res.ok) {
    const err = await res.json();
    throw new Error(err.error || "Request failed");
  }
  return res.json();
}

function getColor(score) {
  return score >= 75 ? "#00ffa3" : score >= 50 ? "#f5c842" : "#ff5f5f";
}

function ScoreRing({ score, size }) {
  size = size || 80;
  const r = size / 2 - 8;
  const circ = 2 * Math.PI * r;
  const filled = (score / 100) * circ;
  const color = getColor(score);
  return (
    <div style={{ position: "relative", width: size, height: size, flexShrink: 0 }}>
      <svg width={size} height={size} style={{ transform: "rotate(-90deg)" }}>
        <circle cx={size/2} cy={size/2} r={r} fill="none" stroke="rgba(255,255,255,0.07)" strokeWidth="5" />
        <circle cx={size/2} cy={size/2} r={r} fill="none" stroke={color} strokeWidth="5"
          strokeDasharray={filled + " " + circ} strokeLinecap="round"
          style={{ transition: "stroke-dasharray 1.2s ease", filter: "drop-shadow(0 0 6px " + color + ")" }}
        />
      </svg>
      <div style={{ position: "absolute", inset: 0, display: "flex", alignItems: "center", justifyContent: "center" }}>
        <span style={{ fontSize: 18, fontWeight: 700, color: color, fontFamily: "monospace" }}>{score}</span>
      </div>
    </div>
  );
}

function DimensionCard({ dim, score, explanation }) {
  const color = getColor(score);
  return (
    <div style={{ background: "rgba(255,255,255,0.03)", border: "1px solid rgba(255,255,255,0.07)", borderRadius: 12, padding: "14px 16px" }}>
      <div style={{ display: "flex", alignItems: "center", gap: 10, marginBottom: 10 }}>
        <span style={{ fontSize: 13, color: color, fontFamily: "monospace" }}>{dim.icon}</span>
        <span style={{ color: "rgba(255,255,255,0.9)", fontWeight: 600, fontSize: 13, fontFamily: "monospace" }}>{dim.label}</span>
        <span style={{ marginLeft: "auto", color: color, fontFamily: "monospace", fontWeight: 700, fontSize: 15 }}>{score}</span>
      </div>
      <div style={{ height: 3, background: "rgba(255,255,255,0.06)", borderRadius: 4, marginBottom: 8, overflow: "hidden" }}>
        <div style={{ height: "100%", width: score + "%", background: color, borderRadius: 4, transition: "width 1s ease" }} />
      </div>
      {explanation && <p style={{ margin: 0, fontSize: 11.5, color: "rgba(255,255,255,0.45)", lineHeight: 1.5 }}>{explanation}</p>}
    </div>
  );
}

export default function App() {
  const [prompt, setPrompt]   = useState("");
  const [result, setResult]   = useState(null);
  const [loading, setLoading] = useState(false);
  const [error, setError]     = useState(null);
  const [copied, setCopied]   = useState(false);

  const analyze = async () => {
    if (!prompt.trim() || loading) return;
    setLoading(true); setError(null); setResult(null);
    try { setResult(await analyzePrompt(prompt)); }
    catch (e) { setError(e.message || "Analysis failed."); }
    finally { setLoading(false); }
  };

  const copyRewrite = () => {
    if (!result || !result.rewritten) return;
    navigator.clipboard.writeText(result.rewritten);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  const verdictColor = result ? getColor(result.overall) : "#fff";

  return (
    <div style={{ minHeight: "100vh", background: "#0a0a0f", fontFamily: "sans-serif", color: "#fff", padding: "0 0 80px" }}>
      <style>{`
        * { box-sizing: border-box; }
        textarea { resize: none; outline: none; }
        textarea::placeholder { color: rgba(255,255,255,0.2); }
        @keyframes fadeUp { from { opacity:0; transform:translateY(16px); } to { opacity:1; transform:translateY(0); } }
        @keyframes pulse { 0%,100% { opacity:1; } 50% { opacity:0.4; } }
        .abtn:hover:not(:disabled) { background: rgba(0,255,163,0.18) !important; }
        .cbtn:hover { background: rgba(255,255,255,0.1) !important; }
      `}</style>

      <div style={{ maxWidth: 780, margin: "0 auto", padding: "0 20px" }}>

        <div style={{ padding: "52px 0 36px", animation: "fadeUp 0.6s ease both" }}>
          <div style={{ display: "flex", alignItems: "center", gap: 10, marginBottom: 12 }}>
            <div style={{ width: 8, height: 8, borderRadius: "50%", background: "#00ffa3", boxShadow: "0 0 12px #00ffa3", animation: "pulse 2s ease infinite" }} />
            <span style={{ fontFamily: "monospace", fontSize: 11, color: "rgba(255,255,255,0.35)", letterSpacing: "0.15em" }}>ML TOOL - PROMPT ENGINEERING</span>
          </div>
          <h1 style={{ margin: 0, fontSize: "clamp(32px,6vw,52px)", fontWeight: 800, lineHeight: 1.05, background: "linear-gradient(135deg,#fff 30%,rgba(0,255,163,0.7))", WebkitBackgroundClip: "text", WebkitTextFillColor: "transparent" }}>
            Prompt<br/>Architect
          </h1>
          <p style={{ margin: "12px 0 0", color: "rgba(255,255,255,0.35)", fontSize: 14, maxWidth: 420, lineHeight: 1.6 }}>
            Analyze, score, and engineer production-grade prompts with expert ML feedback.
          </p>
        </div>

        <div style={{ background: "rgba(255,255,255,0.03)", border: "1px solid rgba(255,255,255,0.09)", borderRadius: 16, padding: 20, marginBottom: 16 }}>
          <div style={{ display: "flex", justifyContent: "space-between", marginBottom: 12 }}>
            <span style={{ fontFamily: "monospace", fontSize: 11, color: "rgba(255,255,255,0.3)", letterSpacing: "0.1em" }}>YOUR PROMPT</span>
            <span style={{ fontFamily: "monospace", fontSize: 11, color: "rgba(255,255,255,0.2)" }}>{prompt.length}/4000</span>
          </div>
          <textarea value={prompt} onChange={e => setPrompt(e.target.value)}
            placeholder={"Paste or type your prompt here...\n\nExample: Write a summary of this article."}
            rows={6} maxLength={4000}
            style={{ width: "100%", background: "transparent", border: "none", color: "rgba(255,255,255,0.85)", fontSize: 14, lineHeight: 1.7, fontFamily: "monospace" }}
            onKeyDown={e => { if (e.key === "Enter" && e.ctrlKey) analyze(); }}
          />
          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginTop: 12, borderTop: "1px solid rgba(255,255,255,0.06)", paddingTop: 12 }}>
            <span style={{ fontSize: 11, color: "rgba(255,255,255,0.2)", fontFamily: "monospace" }}>Ctrl + Enter to analyze</span>
            <button className="abtn" onClick={analyze} disabled={!prompt.trim() || loading}
              style={{ background: loading ? "rgba(0,255,163,0.06)" : "rgba(0,255,163,0.1)", border: "1px solid rgba(0,255,163,0.3)", color: loading ? "rgba(0,255,163,0.5)" : "#00ffa3", borderRadius: 8, padding: "8px 20px", fontFamily: "monospace", fontSize: 12, cursor: loading || !prompt.trim() ? "not-allowed" : "pointer", letterSpacing: "0.08em", transition: "all 0.2s" }}>
              {loading ? "ANALYZING..." : "ANALYZE ->"}
            </button>
          </div>
        </div>

        {error && (
          <div style={{ color: "#ff5f5f", fontFamily: "monospace", fontSize: 12, padding: "10px 16px", background: "rgba(255,95,95,0.08)", borderRadius: 8, marginBottom: 16 }}>
            Error: {error}
          </div>
        )}

        {result && (
          <div>
            <div style={{ display: "flex", alignItems: "center", gap: 24, background: "rgba(255,255,255,0.03)", border: "1px solid rgba(255,255,255,0.1)", borderRadius: 16, padding: "24px 28px", marginBottom: 16, animation: "fadeUp 0.5s ease both" }}>
              <ScoreRing score={result.overall} size={90} />
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 11, fontFamily: "monospace", color: "rgba(255,255,255,0.3)", letterSpacing: "0.12em", marginBottom: 4 }}>OVERALL SCORE</div>
                <div style={{ fontSize: 28, fontWeight: 800, color: verdictColor, marginBottom: 6 }}>{result.verdict}</div>
                {result.issues && result.issues.length > 0 && (
                  <div style={{ display: "flex", flexWrap: "wrap", gap: 6 }}>
                    {result.issues.map((issue, i) => (
                      <span key={i} style={{ fontSize: 11, fontFamily: "monospace", background: "rgba(255,95,95,0.1)", color: "#ff8f8f", borderRadius: 4, padding: "2px 8px", border: "1px solid rgba(255,95,95,0.2)" }}>
                        ! {issue}
                      </span>
                    ))}
                  </div>
                )}
              </div>
            </div>

            <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fill,minmax(220px,1fr))", gap: 10, marginBottom: 16 }}>
              {DIMENSIONS.map((dim, i) => (
                <DimensionCard key={dim.key} dim={dim} score={result.scores[dim.key]} explanation={result.explanations[dim.key]} />
              ))}
            </div>

            <div style={{ background: "rgba(0,255,163,0.03)", border: "1px solid rgba(0,255,163,0.15)", borderRadius: 16, padding: 20, animation: "fadeUp 0.5s ease 0.3s both" }}>
              <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 14 }}>
                <span style={{ fontFamily: "monospace", fontSize: 11, color: "#00ffa3", letterSpacing: "0.1em" }}>* EXPERT REWRITE</span>
                <div style={{ display: "flex", gap: 8 }}>
                  <button className="cbtn" onClick={copyRewrite}
                    style={{ background: "rgba(255,255,255,0.05)", border: "1px solid rgba(255,255,255,0.1)", color: "rgba(255,255,255,0.6)", borderRadius: 6, padding: "5px 12px", fontFamily: "monospace", fontSize: 11, cursor: "pointer", transition: "all 0.2s" }}>
                    {copied ? "COPIED" : "COPY"}
                  </button>
                  <button onClick={() => { setPrompt(result.rewritten); setResult(null); }}
                    style={{ background: "rgba(0,255,163,0.12)", border: "1px solid rgba(0,255,163,0.3)", color: "#00ffa3", borderRadius: 6, padding: "5px 12px", fontFamily: "monospace", fontSize: 11, cursor: "pointer" }}>
                    USE THIS
                  </button>
                </div>
              </div>
              <p style={{ margin: "0 0 14px", fontFamily: "monospace", fontSize: 13, color: "rgba(255,255,255,0.8)", lineHeight: 1.7, whiteSpace: "pre-wrap", background: "rgba(0,0,0,0.2)", borderRadius: 8, padding: "14px 16px", border: "1px solid rgba(255,255,255,0.05)" }}>
                {result.rewritten}
              </p>
              <p style={{ margin: 0, fontSize: 12, color: "rgba(255,255,255,0.35)", lineHeight: 1.6, borderTop: "1px solid rgba(255,255,255,0.06)", paddingTop: 12 }}>
                <span style={{ color: "rgba(0,255,163,0.6)" }}>Rationale:</span> {result.rewrite_rationale}
              </p>
            </div>
          </div>
        )}

        <div style={{ marginTop: 48, textAlign: "center", fontFamily: "monospace", fontSize: 11, color: "rgba(255,255,255,0.15)", letterSpacing: "0.1em" }}>
          PROMPT ARCHITECT - ML PORTFOLIO PROJECT
        </div>
      </div>
    </div>
  );
}'

Set-Content "src\App.jsx" $appJsx -Encoding UTF8
Write-Host "   OK  src/App.jsx fixed" -ForegroundColor Green

Write-Host ""
Write-Host "Now deploying fix to production..." -ForegroundColor Cyan
vercel --prod

Write-Host ""
Write-Host "   OK  Done! Your live URL is ready." -ForegroundColor Green
Write-Host "       Check: https://prompt-architect-pi.vercel.app" -ForegroundColor White
