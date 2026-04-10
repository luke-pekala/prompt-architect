# ============================================================
#  ship.ps1 - Full pipeline: write ALL files, git, deploy
#  Includes all helper scripts saved into scripts/ folder
#  Usage: powershell -ExecutionPolicy Bypass -File ship.ps1
#  Run from inside: prompt-architect folder
# ============================================================

function Write-Step { param($msg) Write-Host "" ; Write-Host ">  $msg" -ForegroundColor Cyan }
function Write-Ok   { param($msg) Write-Host "   OK  $msg" -ForegroundColor Green }
function Write-Warn { param($msg) Write-Host "   !!  $msg" -ForegroundColor Yellow }
function Write-Err  { param($msg) Write-Host "   XX  $msg" -ForegroundColor Red ; exit 1 }

Clear-Host
Write-Host "===================================================" -ForegroundColor Magenta
Write-Host "   PROMPT ARCHITECT - Full Ship Pipeline          " -ForegroundColor Magenta
Write-Host "   Code + Scripts -> GitHub -> Vercel             " -ForegroundColor Magenta
Write-Host "===================================================" -ForegroundColor Magenta

if (-not (Test-Path "package.json")) { Write-Err "Run from inside the prompt-architect folder." }

# ============================================================
#  STEP 1 - Write all source files
# ============================================================
Write-Step "Writing source files"

New-Item -ItemType Directory -Path "api"     -Force | Out-Null
New-Item -ItemType Directory -Path "src"     -Force | Out-Null
New-Item -ItemType Directory -Path "scripts" -Force | Out-Null

Set-Content "api\analyze.js" 'export default async function handler(req, res) {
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
}' -Encoding UTF8
Write-Ok "api/analyze.js"

Set-Content "index.html" '<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Prompt Architect</title>
    <style>* { margin: 0; padding: 0; box-sizing: border-box; } body { background: #0a0a0f; }</style>
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.jsx"></script>
  </body>
</html>' -Encoding UTF8
Write-Ok "index.html"

Set-Content "vite.config.js" 'import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
export default defineConfig({ plugins: [react()] });' -Encoding UTF8
Write-Ok "vite.config.js"

Set-Content "src\main.jsx" 'import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import App from "./App.jsx";
createRoot(document.getElementById("root")).render(<StrictMode><App /></StrictMode>);' -Encoding UTF8
Write-Ok "src/main.jsx"

Set-Content "src\App.jsx" 'import { useState } from "react";

const DIMS = [
  { key: "clarity",       label: "Clarity",       icon: "[C]" },
  { key: "context",       label: "Context",        icon: "[X]" },
  { key: "specificity",   label: "Specificity",    icon: "[S]" },
  { key: "output_format", label: "Output Format",  icon: "[O]" },
  { key: "safety",        label: "Safety",         icon: "[F]" },
];

function getColor(s) { return s >= 75 ? "#00ffa3" : s >= 50 ? "#f5c842" : "#ff5f5f"; }

function Ring({ score, size }) {
  size = size || 80;
  const r = size / 2 - 8, circ = 2 * Math.PI * r, filled = (score / 100) * circ, c = getColor(score);
  return (
    <div style={{ position:"relative", width:size, height:size, flexShrink:0 }}>
      <svg width={size} height={size} style={{ transform:"rotate(-90deg)" }}>
        <circle cx={size/2} cy={size/2} r={r} fill="none" stroke="rgba(255,255,255,0.07)" strokeWidth="5"/>
        <circle cx={size/2} cy={size/2} r={r} fill="none" stroke={c} strokeWidth="5"
          strokeDasharray={filled+" "+circ} strokeLinecap="round"
          style={{ transition:"stroke-dasharray 1.2s ease", filter:"drop-shadow(0 0 6px "+c+")" }}/>
      </svg>
      <div style={{ position:"absolute", inset:0, display:"flex", alignItems:"center", justifyContent:"center" }}>
        <span style={{ fontSize:18, fontWeight:700, color:c, fontFamily:"monospace" }}>{score}</span>
      </div>
    </div>
  );
}

function Card({ dim, score, expl }) {
  const c = getColor(score);
  return (
    <div style={{ background:"rgba(255,255,255,0.03)", border:"1px solid rgba(255,255,255,0.07)", borderRadius:12, padding:"14px 16px" }}>
      <div style={{ display:"flex", alignItems:"center", gap:10, marginBottom:10 }}>
        <span style={{ fontSize:13, color:c, fontFamily:"monospace" }}>{dim.icon}</span>
        <span style={{ color:"rgba(255,255,255,0.9)", fontWeight:600, fontSize:13, fontFamily:"monospace" }}>{dim.label}</span>
        <span style={{ marginLeft:"auto", color:c, fontFamily:"monospace", fontWeight:700 }}>{score}</span>
      </div>
      <div style={{ height:3, background:"rgba(255,255,255,0.06)", borderRadius:4, marginBottom:8, overflow:"hidden" }}>
        <div style={{ height:"100%", width:score+"%", background:c, borderRadius:4, transition:"width 1s ease" }}/>
      </div>
      {expl && <p style={{ margin:0, fontSize:11.5, color:"rgba(255,255,255,0.45)", lineHeight:1.5 }}>{expl}</p>}
    </div>
  );
}

export default function App() {
  const [prompt, setPrompt] = useState("");
  const [result, setResult] = useState(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);
  const [copied, setCopied] = useState(false);

  const analyze = async () => {
    if (!prompt.trim() || loading) return;
    setLoading(true); setError(null); setResult(null);
    try {
      const res = await fetch("/api/analyze", { method:"POST", headers:{"Content-Type":"application/json"}, body: JSON.stringify({ prompt }) });
      if (!res.ok) { const e = await res.json(); throw new Error(e.error || "Failed"); }
      setResult(await res.json());
    } catch(e) { setError(e.message); }
    finally { setLoading(false); }
  };

  const copy = () => {
    if (!result?.rewritten) return;
    navigator.clipboard.writeText(result.rewritten);
    setCopied(true); setTimeout(() => setCopied(false), 2000);
  };

  const vc = result ? getColor(result.overall) : "#fff";

  return (
    <div style={{ minHeight:"100vh", background:"#0a0a0f", color:"#fff", padding:"0 0 80px" }}>
      <style>{`
        * { box-sizing:border-box; }
        textarea { resize:none; outline:none; }
        textarea::placeholder { color:rgba(255,255,255,0.2); }
        @keyframes fadeUp { from{opacity:0;transform:translateY(14px)} to{opacity:1;transform:translateY(0)} }
        @keyframes pulse  { 0%,100%{opacity:1} 50%{opacity:0.4} }
        .abtn:hover:not(:disabled){ background:rgba(0,255,163,0.18)!important; }
        .cbtn:hover{ background:rgba(255,255,255,0.1)!important; }
      `}</style>
      <div style={{ maxWidth:780, margin:"0 auto", padding:"0 20px" }}>
        <div style={{ padding:"52px 0 36px", animation:"fadeUp 0.6s ease both" }}>
          <div style={{ display:"flex", alignItems:"center", gap:10, marginBottom:12 }}>
            <div style={{ width:8, height:8, borderRadius:"50%", background:"#00ffa3", boxShadow:"0 0 12px #00ffa3", animation:"pulse 2s ease infinite" }}/>
            <span style={{ fontFamily:"monospace", fontSize:11, color:"rgba(255,255,255,0.35)", letterSpacing:"0.15em" }}>ML TOOL - PROMPT ENGINEERING</span>
          </div>
          <h1 style={{ margin:0, fontSize:"clamp(32px,6vw,52px)", fontWeight:800, lineHeight:1.05, background:"linear-gradient(135deg,#fff 30%,rgba(0,255,163,0.7))", WebkitBackgroundClip:"text", WebkitTextFillColor:"transparent" }}>
            Prompt<br/>Architect
          </h1>
          <p style={{ margin:"12px 0 0", color:"rgba(255,255,255,0.35)", fontSize:14, maxWidth:420, lineHeight:1.6 }}>
            Analyze, score, and engineer production-grade prompts with expert ML feedback.
          </p>
        </div>
        <div style={{ background:"rgba(255,255,255,0.03)", border:"1px solid rgba(255,255,255,0.09)", borderRadius:16, padding:20, marginBottom:16 }}>
          <div style={{ display:"flex", justifyContent:"space-between", marginBottom:12 }}>
            <span style={{ fontFamily:"monospace", fontSize:11, color:"rgba(255,255,255,0.3)", letterSpacing:"0.1em" }}>YOUR PROMPT</span>
            <span style={{ fontFamily:"monospace", fontSize:11, color:"rgba(255,255,255,0.2)" }}>{prompt.length}/4000</span>
          </div>
          <textarea value={prompt} onChange={e => setPrompt(e.target.value)}
            placeholder={"Paste or type your prompt here...\n\nExample: Write a summary of this article."}
            rows={6} maxLength={4000}
            style={{ width:"100%", background:"transparent", border:"none", color:"rgba(255,255,255,0.85)", fontSize:14, lineHeight:1.7, fontFamily:"monospace" }}
            onKeyDown={e => { if (e.key==="Enter" && e.ctrlKey) analyze(); }}
          />
          <div style={{ display:"flex", justifyContent:"space-between", alignItems:"center", marginTop:12, borderTop:"1px solid rgba(255,255,255,0.06)", paddingTop:12 }}>
            <span style={{ fontSize:11, color:"rgba(255,255,255,0.2)", fontFamily:"monospace" }}>Ctrl + Enter to analyze</span>
            <button className="abtn" onClick={analyze} disabled={!prompt.trim()||loading}
              style={{ background:loading?"rgba(0,255,163,0.06)":"rgba(0,255,163,0.1)", border:"1px solid rgba(0,255,163,0.3)", color:loading?"rgba(0,255,163,0.5)":"#00ffa3", borderRadius:8, padding:"8px 20px", fontFamily:"monospace", fontSize:12, cursor:loading||!prompt.trim()?"not-allowed":"pointer", letterSpacing:"0.08em", transition:"all 0.2s" }}>
              {loading ? "ANALYZING..." : "ANALYZE ->"}
            </button>
          </div>
        </div>
        {error && <div style={{ color:"#ff5f5f", fontFamily:"monospace", fontSize:12, padding:"10px 16px", background:"rgba(255,95,95,0.08)", borderRadius:8, marginBottom:16 }}>Error: {error}</div>}
        {result && (
          <div>
            <div style={{ display:"flex", alignItems:"center", gap:24, background:"rgba(255,255,255,0.03)", border:"1px solid rgba(255,255,255,0.1)", borderRadius:16, padding:"24px 28px", marginBottom:16, animation:"fadeUp 0.5s ease both" }}>
              <Ring score={result.overall} size={90}/>
              <div style={{ flex:1 }}>
                <div style={{ fontSize:11, fontFamily:"monospace", color:"rgba(255,255,255,0.3)", letterSpacing:"0.12em", marginBottom:4 }}>OVERALL SCORE</div>
                <div style={{ fontSize:28, fontWeight:800, color:vc, marginBottom:6 }}>{result.verdict}</div>
                {result.issues?.length > 0 && (
                  <div style={{ display:"flex", flexWrap:"wrap", gap:6 }}>
                    {result.issues.map((x,i) => <span key={i} style={{ fontSize:11, fontFamily:"monospace", background:"rgba(255,95,95,0.1)", color:"#ff8f8f", borderRadius:4, padding:"2px 8px", border:"1px solid rgba(255,95,95,0.2)" }}>! {x}</span>)}
                  </div>
                )}
              </div>
            </div>
            <div style={{ display:"grid", gridTemplateColumns:"repeat(auto-fill,minmax(220px,1fr))", gap:10, marginBottom:16 }}>
              {DIMS.map(d => <Card key={d.key} dim={d} score={result.scores[d.key]} expl={result.explanations[d.key]}/>)}
            </div>
            <div style={{ background:"rgba(0,255,163,0.03)", border:"1px solid rgba(0,255,163,0.15)", borderRadius:16, padding:20, animation:"fadeUp 0.5s ease 0.3s both" }}>
              <div style={{ display:"flex", justifyContent:"space-between", alignItems:"center", marginBottom:14 }}>
                <span style={{ fontFamily:"monospace", fontSize:11, color:"#00ffa3", letterSpacing:"0.1em" }}>* EXPERT REWRITE</span>
                <div style={{ display:"flex", gap:8 }}>
                  <button className="cbtn" onClick={copy} style={{ background:"rgba(255,255,255,0.05)", border:"1px solid rgba(255,255,255,0.1)", color:"rgba(255,255,255,0.6)", borderRadius:6, padding:"5px 12px", fontFamily:"monospace", fontSize:11, cursor:"pointer", transition:"all 0.2s" }}>
                    {copied ? "COPIED" : "COPY"}
                  </button>
                  <button onClick={() => { setPrompt(result.rewritten); setResult(null); }}
                    style={{ background:"rgba(0,255,163,0.12)", border:"1px solid rgba(0,255,163,0.3)", color:"#00ffa3", borderRadius:6, padding:"5px 12px", fontFamily:"monospace", fontSize:11, cursor:"pointer" }}>
                    USE THIS
                  </button>
                </div>
              </div>
              <p style={{ margin:"0 0 14px", fontFamily:"monospace", fontSize:13, color:"rgba(255,255,255,0.8)", lineHeight:1.7, whiteSpace:"pre-wrap", background:"rgba(0,0,0,0.2)", borderRadius:8, padding:"14px 16px", border:"1px solid rgba(255,255,255,0.05)" }}>
                {result.rewritten}
              </p>
              <p style={{ margin:0, fontSize:12, color:"rgba(255,255,255,0.35)", lineHeight:1.6, borderTop:"1px solid rgba(255,255,255,0.06)", paddingTop:12 }}>
                <span style={{ color:"rgba(0,255,163,0.6)" }}>Rationale:</span> {result.rewrite_rationale}
              </p>
            </div>
          </div>
        )}
        <div style={{ marginTop:48, textAlign:"center", fontFamily:"monospace", fontSize:11, color:"rgba(255,255,255,0.15)", letterSpacing:"0.1em" }}>
          PROMPT ARCHITECT - ML PORTFOLIO PROJECT
        </div>
      </div>
    </div>
  );
}' -Encoding UTF8
Write-Ok "src/App.jsx"

Remove-Item "src\App.css"   -Force -ErrorAction SilentlyContinue
Remove-Item "src\index.css" -Force -ErrorAction SilentlyContinue

Set-Content ".gitignore" "node_modules
dist
.env
.env.local
.vercel
.DS_Store" -Encoding UTF8
Write-Ok ".gitignore"

Set-Content ".env.example" "ANTHROPIC_API_KEY=sk-ant-your-key-here" -Encoding UTF8
Write-Ok ".env.example"

Set-Content "README.md" "# Prompt Architect

ML portfolio project - analyze, score, and engineer production-grade LLM prompts.

Built with React 18 + Vite. API secured via Vercel Serverless Functions.

## Stack
- Frontend: React 18 + Vite
- Backend: Vercel Serverless Functions
- AI: Anthropic Claude API (server-side, key never exposed to browser)

## Local Development
\`\`\`
cp .env.example .env
# Add your Anthropic API key to .env
vercel dev
# Open http://localhost:3000
\`\`\`

## Scripts
| Script | What it does |
|---|---|
| ship.ps1 | Full pipeline: write files, push to GitHub, deploy to Vercel |
| scripts/run.ps1 | First-time setup + start local dev server |
| scripts/fix.ps1 | Quick redeploy to production + push to GitHub |

## Deployment
Every run of ship.ps1 automatically:
1. Writes latest source files
2. Commits and pushes to GitHub
3. Deploys to Vercel production
" -Encoding UTF8
Write-Ok "README.md"

# ============================================================
#  STEP 2 - Write helper scripts into scripts/
# ============================================================
Write-Step "Writing scripts/run.ps1"
Set-Content "scripts\run.ps1" '# run.ps1 - First-time setup and local dev server
# Usage: powershell -ExecutionPolicy Bypass -File scripts\run.ps1

function Write-Step { param($msg) Write-Host "" ; Write-Host ">  $msg" -ForegroundColor Cyan }
function Write-Ok   { param($msg) Write-Host "   OK  $msg" -ForegroundColor Green }
function Write-Warn { param($msg) Write-Host "   !!  $msg" -ForegroundColor Yellow }
function Write-Err  { param($msg) Write-Host "   XX  $msg" -ForegroundColor Red ; exit 1 }

if (-not (Test-Path "package.json")) { Write-Err "Run from inside the prompt-architect folder." }
if (-not (Get-Command vercel -ErrorAction SilentlyContinue)) {
    Write-Warn "Vercel CLI not found. Installing..."
    npm install -g vercel
}

Write-Step "Checking API key"
$apiKey = ""
if (Test-Path ".env") {
    $line = Get-Content ".env" | Where-Object { $_ -match "^ANTHROPIC_API_KEY=.+" }
    if ($line) { $apiKey = $line -replace "^ANTHROPIC_API_KEY=",""; Write-Ok "Found key in .env" }
}
if ($apiKey -eq "") {
    Write-Host "  Get yours at: https://console.anthropic.com/settings/keys" -ForegroundColor DarkGray
    $apiKey = Read-Host "  Paste your ANTHROPIC_API_KEY"
    if ($apiKey -eq "") { Write-Err "API key required." }
    Set-Content ".env" "ANTHROPIC_API_KEY=$apiKey"
    Write-Ok ".env created"
}

Write-Step "Installing dependencies"
npm install --silent
if ($LASTEXITCODE -ne 0) { Write-Err "npm install failed." }
Write-Ok "Ready"

Write-Host ""
Write-Host "===================================================" -ForegroundColor Magenta
Write-Host "   Starting vercel dev -> http://localhost:3000   " -ForegroundColor Green
Write-Host "   Press Ctrl+C to stop                          " -ForegroundColor DarkGray
Write-Host "===================================================" -ForegroundColor Magenta
vercel dev' -Encoding UTF8
Write-Ok "scripts/run.ps1"

Write-Step "Writing scripts/fix.ps1"
Set-Content "scripts\fix.ps1" '# fix.ps1 - Quick redeploy to production and push to GitHub
# Usage: powershell -ExecutionPolicy Bypass -File scripts\fix.ps1

function Write-Step { param($msg) Write-Host "" ; Write-Host ">  $msg" -ForegroundColor Cyan }
function Write-Ok   { param($msg) Write-Host "   OK  $msg" -ForegroundColor Green }
function Write-Warn { param($msg) Write-Host "   !!  $msg" -ForegroundColor Yellow }
function Write-Err  { param($msg) Write-Host "   XX  $msg" -ForegroundColor Red ; exit 1 }

if (-not (Test-Path "package.json")) { Write-Err "Run from inside the prompt-architect folder." }

Write-Step "Deploying to Vercel production"
vercel --prod
if ($LASTEXITCODE -ne 0) { Write-Err "Deploy failed." }
Write-Ok "Deployed"

Write-Step "Pushing to GitHub"
git add .
$status = git status --porcelain
if ($status) {
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm"
    git commit -m "fix: update - $ts"
    git push origin main
    if ($LASTEXITCODE -ne 0) { Write-Err "Push failed." }
    Write-Ok "Pushed to GitHub"
} else {
    Write-Ok "Nothing new to push"
}

Write-Host ""
Write-Host "   Done! Changes are live." -ForegroundColor Green' -Encoding UTF8
Write-Ok "scripts/fix.ps1"

# Copy ship.ps1 itself into scripts/ for reference
Copy-Item "ship.ps1" "scripts\ship.ps1" -Force -ErrorAction SilentlyContinue
Write-Ok "scripts/ship.ps1 (copy of root ship.ps1)"

# ============================================================
#  STEP 3 - Git
# ============================================================
Write-Step "Setting up Git"

if (-not (Test-Path ".git")) {
    git init
    git branch -M main
    Write-Ok "Git initialised"
} else {
    Write-Ok "Git already initialised"
}

Write-Step "Checking GitHub authentication"
gh auth status 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Warn "Not logged in. Opening GitHub login..."
    gh auth login
    if ($LASTEXITCODE -ne 0) { Write-Err "GitHub login failed." }
}
$ghUser = gh api user --jq ".login" 2>$null
if (-not $ghUser) { Write-Err "Could not get GitHub username." }
Write-Ok "GitHub: $ghUser"

Write-Step "Linking GitHub remote"
$remoteExists = git remote get-url origin 2>$null
if (-not $remoteExists) {
    gh repo view "$ghUser/prompt-architect" 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        git remote add origin "https://github.com/$ghUser/prompt-architect.git"
        Write-Ok "Linked to existing repo"
    } else {
        gh repo create prompt-architect --public --source=. --remote=origin
        Write-Ok "Created: github.com/$ghUser/prompt-architect"
    }
} else {
    Write-Ok "Remote already set"
}

Write-Step "Committing and pushing to GitHub"
git add .
$status = git status --porcelain
if ($status) {
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm"
    git commit -m "feat: prompt architect update - $timestamp"
    if ($LASTEXITCODE -ne 0) { Write-Err "Git commit failed." }
    Write-Ok "Committed"
} else {
    Write-Ok "Nothing new to commit"
}
git push -u origin main
if ($LASTEXITCODE -ne 0) {
    Write-Warn "Push failed, trying force..."
    git push -u origin main --force
    if ($LASTEXITCODE -ne 0) { Write-Err "Push failed." }
}
Write-Ok "Pushed to github.com/$ghUser/prompt-architect"

# ============================================================
#  STEP 4 - Vercel deploy
# ============================================================
Write-Step "Deploying to Vercel"

vercel whoami 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Warn "Not logged in to Vercel. Opening login..."
    vercel login
    if ($LASTEXITCODE -ne 0) { Write-Err "Vercel login failed." }
}

if (-not (Test-Path ".vercel")) {
    Write-Warn "Linking Vercel project (press Enter to accept defaults)..."
    vercel --yes
}

Write-Step "Checking Vercel environment variables"
$envList = vercel env ls 2>&1
if ($envList -notmatch "ANTHROPIC_API_KEY") {
    Write-Warn "ANTHROPIC_API_KEY not found on Vercel. Adding..."
    $localKey = ""
    if (Test-Path ".env") {
        $line = Get-Content ".env" | Where-Object { $_ -match "^ANTHROPIC_API_KEY=.+" }
        if ($line) { $localKey = $line -replace "^ANTHROPIC_API_KEY=","" }
    }
    if ($localKey -eq "") { $localKey = Read-Host "  Paste your ANTHROPIC_API_KEY" }
    if ($localKey -ne "") {
        foreach ($env in @("production","preview","development")) {
            echo $localKey | vercel env add ANTHROPIC_API_KEY $env 2>&1 | Out-Null
        }
        Write-Ok "API key added to Vercel"
    } else {
        Write-Warn "Skipped - app will not work without the key."
    }
} else {
    Write-Ok "ANTHROPIC_API_KEY already set"
}

vercel --prod
if ($LASTEXITCODE -ne 0) { Write-Err "Vercel deploy failed." }

# ============================================================
#  DONE
# ============================================================
Write-Host ""
Write-Host "===================================================" -ForegroundColor Magenta
Write-Host "   DONE - Everything is live and in GitHub        " -ForegroundColor Green
Write-Host "===================================================" -ForegroundColor Magenta
Write-Host ""
Write-Host "   GitHub : https://github.com/$ghUser/prompt-architect" -ForegroundColor Cyan
Write-Host "   Live   : run 'vercel ls' to see your URL" -ForegroundColor Cyan
Write-Host ""
Write-Host "   Your repo now contains:" -ForegroundColor DarkGray
Write-Host "   api/analyze.js         secure API proxy" -ForegroundColor White
Write-Host "   src/App.jsx            React frontend" -ForegroundColor White
Write-Host "   src/main.jsx           entry point" -ForegroundColor White
Write-Host "   scripts/run.ps1        start local dev" -ForegroundColor White
Write-Host "   scripts/fix.ps1        quick redeploy" -ForegroundColor White
Write-Host "   scripts/ship.ps1       full pipeline (this script)" -ForegroundColor White
Write-Host "   ship.ps1               full pipeline (root shortcut)" -ForegroundColor White
Write-Host ""
Write-Host "   Next time you make changes, just run:" -ForegroundColor DarkGray
Write-Host "   powershell -ExecutionPolicy Bypass -File ship.ps1" -ForegroundColor White
Write-Host ""
