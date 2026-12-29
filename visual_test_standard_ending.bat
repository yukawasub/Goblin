@echo off
setlocal EnableExtensions
set "ROOT=%~dp0"
set "NO_PAUSE=0"
if /I "%~1"=="--no-pause" set "NO_PAUSE=1"

echo ============================================================
echo MVP VISUAL AUTO TEST 1/2 : STANDARD ENDING ROUTE
echo ============================================================
echo Godot will automatically show the tutorial and standard ending.
echo No keyboard or mouse input is required.
echo.

call "%ROOT%start_game.bat" --rendering-method gl_compatibility -- --visual-test-standard
set "RESULT=%ERRORLEVEL%"

if "%RESULT%"=="0" (
  echo [PASS] STANDARD ENDING VISUAL AUTO TEST
) else (
  echo [FAIL] STANDARD ENDING VISUAL AUTO TEST code=%RESULT%
)
echo Screenshot: .runtime\appdata\Godot\app_userdata\Goblin Dominion Prototype\mvp_visual_standard_ending_pass.png
if "%NO_PAUSE%"=="0" pause
exit /b %RESULT%
