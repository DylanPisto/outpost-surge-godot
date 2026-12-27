@echo off
setlocal
echo ============================================
echo   OUTPOST SURGE - COLLECT READY MESHY MODELS
echo ============================================

set "OUT_DIR=%~dp0Ready_Export"
if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"
if not exist "%OUT_DIR%\Heroes" mkdir "%OUT_DIR%\Heroes"

set "REPO_ROOT=%~dp0..\.."
xcopy /Y /I "%REPO_ROOT%\assets\models\heroes\*.glb" "%OUT_DIR%\Heroes\" >nul 2>&1

echo Copied hero GLB models into:
echo   %OUT_DIR%\Heroes\
echo.
echo Open these .glb files directly in Blender, Meshy, or Godot 4.3!
pause
