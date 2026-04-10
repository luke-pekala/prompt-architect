# run.ps1 - First-time setup and local dev server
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
vercel dev
