@echo off
setlocal EnableExtensions
set "ROOT=%~dp0"
set "NO_PAUSE=0"
if /I "%~1"=="--no-pause" set "NO_PAUSE=1"

echo ============================================================
echo MVP VISUAL FULL PROGRESSION TEST - NO DEBUG COMMANDS
echo ============================================================
echo A Godot window will operate the real title, event, battle,
echo Result, Room, map, stage, and ending screens automatically.
echo The cursor and focused button show each automatic input.
echo No keyboard or mouse input is required.
echo.

call "%ROOT%start_game.bat" --rendering-method gl_compatibility -- --visual-full-progression-test
set "RESULT=%ERRORLEVEL%"

if "%RESULT%"=="0" (
  echo [PASS] MVP VISUAL FULL PROGRESSION TEST
) else (
  echo [FAIL] MVP VISUAL FULL PROGRESSION TEST code=%RESULT%
)
echo Screenshot: .runtime\appdata\Godot\app_userdata\Goblin Dominion Prototype\mvp_visual_full_progression_pass.png
echo Summary:    .runtime\appdata\Godot\app_userdata\Goblin Dominion Prototype\mvp_visual_full_progression_summary.png
if "%NO_PAUSE%"=="0" pause
exit /b %RESULT%
