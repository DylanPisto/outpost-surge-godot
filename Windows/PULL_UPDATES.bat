@echo off
title Outpost Surge (Godot 4) - Pull Updates
cd /d "%~dp0.."
where git >nul 2>nul || (echo Install Git for Windows: https://git-scm.com/download/win & pause & exit /b 1)
echo Pulling latest Godot 4 project & Meshy updates...
git pull --rebase origin main
echo Done!
pause
