@echo off
title Outpost Surge (Godot 4) - Push Updates / Meshy Models
setlocal enabledelayedexpansion
cd /d "%~dp0.."
where git >nul 2>nul || (echo Install Git for Windows: https://git-scm.com/download/win & pause & exit /b 1)
git add -A
git status --short
git diff --cached --quiet && (echo No new changes to push. & pause & exit /b 0)
set /p COMMIT_MSG="Enter commit note (or Enter for default): "
if "!COMMIT_MSG!"=="" set "COMMIT_MSG=Windows update / Meshy assets"
git commit -m "!COMMIT_MSG!" && (git push origin main || (git pull --rebase origin main && git push origin main))
echo Pushed to GitHub! GitHub Actions will build a fresh OutpostSurge.exe automatically.
pause
