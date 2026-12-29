@echo off
setlocal
cd /d "%~dp0"
set "GIT=C:\Program Files\Git\cmd\git.exe"
if not exist "%GIT%" set "GIT=git"
echo === git setup %DATE% %TIME% === > git_setup_log.txt
"%GIT%" init >> git_setup_log.txt 2>&1
"%GIT%" config user.name "Saburo" >> git_setup_log.txt 2>&1
"%GIT%" config user.email "saburo@local" >> git_setup_log.txt 2>&1
"%GIT%" config core.quotepath false >> git_setup_log.txt 2>&1
"%GIT%" add -A >> git_setup_log.txt 2>&1
"%GIT%" commit -m "v4 sales base: external data_user config support + export preset" >> git_setup_log.txt 2>&1
"%GIT%" status --short >> git_setup_log.txt 2>&1
"%GIT%" log --oneline >> git_setup_log.txt 2>&1
echo === done === >> git_setup_log.txt
type git_setup_log.txt
pause
