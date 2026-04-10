# fix.ps1 - Quick redeploy to production and push to GitHub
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
Write-Host "   Done! Changes are live." -ForegroundColor Green
