@echo off
setlocal EnableExtensions
set "ROOT=%~dp0"
set "NO_PAUSE=0"
if /I "%~1"=="--no-pause" set "NO_PAUSE=1"

echo ============================================================
echo MVP VISUAL AUTO TEST 2/2 : ALL HARA MAX ENDING ROUTE
echo ============================================================
echo Godot will automatically show the tutorial and all-HARA-MAX ending.
echo No keyboard or mouse input is required.
echo.

call "%ROOT%start_game.bat" --rendering-method gl_compatibility -- --visual-test-all-hara-max
set "RESULT=%ERRORLEVEL%"

if "%RESULT%"=="0" (
  echo [PASS] ALL HARA MAX ENDING VISUAL AUTO TEST
) else (
  echo [FAIL] ALL HARA MAX ENDING VISUAL AUTO TEST code=%RESULT%
)
echo Screenshot: .runtime\appdata\Godot\app_userdata\Goblin Dominion Prototype\mvp_visual_all_hara_max_ending_pass.png
if "%NO_PAUSE%"=="0" pause
exit /b %RESULT%
