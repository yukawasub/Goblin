@echo off
setlocal
chcp 65001 >nul
set "ROOT=%~dp0"
set "PYTHON_EXE=%ROOT%tools\python\python.exe"
if not exist "%PYTHON_EXE%" set "PYTHON_EXE=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe"
if not exist "%PYTHON_EXE%" set "PYTHON_EXE=python"

call "%ROOT%test_mvp.bat"
if errorlevel 1 exit /b 1
"%PYTHON_EXE%" "%ROOT%tests\test_admin_integrity.py"
if errorlevel 1 exit /b 1
call "%ROOT%start_game.bat" --headless --script res://scripts/model_strategy_test.gd
if errorlevel 1 exit /b 1
call "%ROOT%start_game.bat" --headless --script res://scripts/ui_upgrade_test.gd
if errorlevel 1 exit /b 1
call "%ROOT%start_game.bat" --headless --script res://scripts/discovery_event_test.gd
if errorlevel 1 exit /b 1
call "%ROOT%start_game.bat" --headless --script res://scripts/battle_presentation_test.gd
if errorlevel 1 exit /b 1
call "%ROOT%start_game.bat" --headless --script res://scripts/identity_audio_test.gd
if errorlevel 1 exit /b 1
call "%ROOT%test_mvp_full_progression.bat" --headless
if errorlevel 1 exit /b 1
echo MAJOR_UPDATE_TEST_SUITE_PASS
exit /b 0
