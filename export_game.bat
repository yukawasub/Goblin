@echo off
setlocal
set "ROOT=%~dp0"
echo export started %DATE% %TIME% > "%ROOT%export_log.txt"
set "EDITOR=%ROOT%tools\godot472\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%EDITOR%" (
  echo [ERROR] Export editor not found: >> "%ROOT%export_log.txt"
  echo %EDITOR% >> "%ROOT%export_log.txt"
  type "%ROOT%export_log.txt"
  pause
  exit /b 1
)
if not exist "%ROOT%build" mkdir "%ROOT%build"
"%EDITOR%" --headless --path "%ROOT%." --export-release "Windows Desktop" "%ROOT%build\GoblinDominion.exe" >> "%ROOT%export_log.txt" 2>&1
echo exitcode=%ERRORLEVEL% >> "%ROOT%export_log.txt"
type "%ROOT%export_log.txt"
pause

