@echo off
setlocal
cd /d "%~dp0"
if defined GODOT_EXE goto check
if exist "%~dp0godot.exe" set "GODOT_EXE=%~dp0godot.exe"
if not defined GODOT_EXE if exist "C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" set "GODOT_EXE=C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not defined GODOT_EXE for %%G in (godot.exe) do set "GODOT_EXE=%%~$PATH:G"
if not defined GODOT_EXE set /p "GODOT_EXE=Paste the full path to Godot 4.8.exe and press Enter: "
:check
set "GODOT_EXE=%GODOT_EXE:"=%"
if not exist "%GODOT_EXE%" (
    echo Cannot find Godot 4.8 executable: %GODOT_EXE%
    pause
    exit /b 1
)
start "" "%GODOT_EXE%" --editor --path .
exit /b 0
