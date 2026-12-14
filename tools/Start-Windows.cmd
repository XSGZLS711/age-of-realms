@echo off
setlocal
cd /d "%~dp0"
if not exist "Realms.pck" goto incomplete
if not exist "Runtime\Godot_v4.5.1-stable_win64.exe" goto incomplete
start "" "%~dp0Runtime\Godot_v4.5.1-stable_win64.exe" --main-pack "%~dp0Realms.pck"
exit /b 0
:incomplete
echo Extract the entire archive before starting the game.
pause
exit /b 1
