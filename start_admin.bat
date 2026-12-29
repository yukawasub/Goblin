@echo off
setlocal
chcp 65001 >nul
set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"
set "PYTHON_EXE=%ROOT%\tools\python\python.exe"

if not exist "%PYTHON_EXE%" set "PYTHON_EXE=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe"
if not exist "%PYTHON_EXE%" for /f "delims=" %%P in ('where python.exe 2^>nul') do if not defined PYTHON_FOUND set "PYTHON_FOUND=%%P"
if not exist "%PYTHON_EXE%" if defined PYTHON_FOUND set "PYTHON_EXE=%PYTHON_FOUND%"

if not exist "%PYTHON_EXE%" (
  echo [ERROR] Python 3 が見つかりません。
  echo Pythonをインストールするか、tools\python に配置してください。
  pause
  exit /b 1
)

if "%~1"=="" (
  start "Goblin Game Config" "%PYTHON_EXE%" "%ROOT%\admin\server.py"
  exit /b 0
)

"%PYTHON_EXE%" "%ROOT%\admin\server.py" %*
exit /b %errorlevel%
