@echo off
setlocal
chcp 65001 >nul
set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"
set "PYTHON_EXE=%ROOT%\tools\python\python.exe"
if not exist "%PYTHON_EXE%" set "PYTHON_EXE=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe"
if not exist "%PYTHON_EXE%" for /f "delims=" %%P in ('where python.exe 2^>nul') do if not defined PYTHON_FOUND set "PYTHON_FOUND=%%P"
if not exist "%PYTHON_EXE%" if defined PYTHON_FOUND set "PYTHON_EXE=%PYTHON_FOUND%"
if not exist "%PYTHON_EXE%" exit /b 1

echo [1/3] Config・APIテスト
"%PYTHON_EXE%" "%ROOT%\tests\test_admin_api.py"
if errorlevel 1 exit /b %errorlevel%

echo [2/3] Godotゲームロジックテスト
call "%ROOT%\start_game.bat" --headless -- --self-test
if errorlevel 1 exit /b %errorlevel%

echo [3/3] Godot UI入力テスト
call "%ROOT%\start_game.bat" --headless -- --ui-test
if errorlevel 1 exit /b %errorlevel%

echo MVP_TEST_SUITE_PASS
exit /b 0
