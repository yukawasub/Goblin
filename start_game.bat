@echo off
setlocal
chcp 65001 >nul
set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"
set "GODOT_EXE=%ROOT%\tools\godot\Godot_v4.7.1-stable_win64.exe"
set "GODOT_CONSOLE=%ROOT%\tools\godot\Godot_v4.7.1-stable_win64_console.exe"
set "APPDATA=%ROOT%\.runtime\appdata"
set "LOCALAPPDATA=%ROOT%\.runtime\localappdata"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%LOCALAPPDATA%" mkdir "%LOCALAPPDATA%"

if not exist "%GODOT_EXE%" if defined GODOT_PATH set "GODOT_EXE=%GODOT_PATH%"
if not exist "%GODOT_EXE%" for /f "delims=" %%G in ('where godot.exe 2^>nul') do if not defined GODOT_FOUND set "GODOT_FOUND=%%G"
if not exist "%GODOT_EXE%" if defined GODOT_FOUND set "GODOT_EXE=%GODOT_FOUND%"

if not exist "%GODOT_EXE%" (
  echo [ERROR] Godot 4.x が見つかりません。
  echo tools\godot にGodotを配置するか、GODOT_PATHを設定してください。
  pause
  exit /b 1
)

if "%~1"=="" (
  start "Goblin Dominion Prototype" "%GODOT_EXE%" --rendering-method gl_compatibility --path "%ROOT%"
  exit /b 0
)

if exist "%GODOT_CONSOLE%" set "GODOT_EXE=%GODOT_CONSOLE%"
if defined GOBLIN_BAT_DEBUG echo [DEBUG] "%GODOT_EXE%" --path "%ROOT%" %*
"%GODOT_EXE%" --path "%ROOT%" %*
exit /b %errorlevel%
