# Prompt Architect

ML portfolio project - analyze, score, and engineer production-grade LLM prompts.

Built with React 18 + Vite. API secured via Vercel Serverless Functions.

## Stack
- Frontend: React 18 + Vite
- Backend: Vercel Serverless Functions
- AI: Anthropic Claude API (server-side, key never exposed to browser)

## Local Development
\\\
cp .env.example .env
# Add your Anthropic API key to .env
vercel dev
# Open http://localhost:3000
\\\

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

