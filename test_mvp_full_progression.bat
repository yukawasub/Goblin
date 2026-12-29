@echo off
setlocal EnableExtensions
set "ROOT=%~dp0"

if /I "%~1"=="--headless" goto headless
call "%ROOT%visual_test_mvp_full_progression.bat"
exit /b %ERRORLEVEL%

:headless

echo ============================================================
echo MVP FULL PROGRESSION HEADLESS TEST - NO DEBUG COMMANDS
echo ============================================================
echo This test uses normal battles, exploration, dispatch, Room
echo actions, turn endings, HARA MAX events, and stage progression.
echo.

call "%ROOT%start_game.bat" --headless -- --full-progression-test
set "RESULT=%ERRORLEVEL%"

if "%RESULT%"=="0" (
  echo [PASS] MVP FULL PROGRESSION WITHOUT DEBUG COMMANDS
) else (
  echo [FAIL] MVP FULL PROGRESSION WITHOUT DEBUG COMMANDS code=%RESULT%
)
exit /b %RESULT%
