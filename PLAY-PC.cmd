@echo off
setlocal
cd /d "%~dp0"
if exist "build\pc\RequiemToDieFor.exe" (
    start "" "build\pc\RequiemToDieFor.exe" %*
    exit /b 0
)
if defined GODOT_EXE goto launch_godot
if exist "%~dp0godot.exe" set "GODOT_EXE=%~dp0godot.exe"
if not defined GODOT_EXE if exist "C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" set "GODOT_EXE=C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not defined GODOT_EXE for %%G in (godot.exe) do set "GODOT_EXE=%%~$PATH:G"
if not defined GODOT_EXE (
    echo Neither build\pc\RequiemToDieFor.exe nor Godot 4.8 was found.
    pause
    exit /b 1
)
:launch_godot
start "" "%GODOT_EXE%" --path . %*
exit /b 0
