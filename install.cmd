@echo off
rem Modified by catoastro contributors, 2026.
if "%~1"=="" exit /b 2
bash "%~dp0install_win.sh" "%~2" "%~1"
exit /b %errorlevel%
