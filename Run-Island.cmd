@echo off
setlocal
cd /d "%~dp0"
if not exist "project.godot" goto missing
if defined GODOT_EXE goto check
if exist "%~dp0godot.exe" set "GODOT_EXE=%~dp0godot.exe"
if not defined GODOT_EXE if exist "C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" set "GODOT_EXE=C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not defined GODOT_EXE for %%G in (godot.exe) do set "GODOT_EXE=%%~$PATH:G"
if not defined GODOT_EXE for %%G in ("%~dp0Godot_v4.8*win64.exe") do if exist "%%~fG" set "GODOT_EXE=%%~fG"
if not defined GODOT_EXE set /p "GODOT_EXE=Paste the full path to Godot 4.8.exe and press Enter: "
:check
set "GODOT_EXE=%GODOT_EXE:"=%"
if not exist "%GODOT_EXE%" goto missing
if not exist ".godot" (
    echo Importing the project for first launch...
    start "" /wait "%GODOT_EXE%" --headless --path . --import
    if errorlevel 1 goto failed
)
if /i "%~1"=="test" goto test
if /i "%~1"=="editor" goto editor
start "" "%GODOT_EXE%" --path . -- --island
exit /b 0
:editor
start "" "%GODOT_EXE%" --editor --path .
exit /b 0
:test
start "" /wait "%GODOT_EXE%" --headless --path . --fixed-fps 60 --script res://tests/run_village.gd
exit /b %errorlevel%
:missing
echo Cannot find project.godot or Godot 4.8. Check your engine path.
pause
exit /b 1
:failed
echo Import failed. Open project.godot in Godot 4.8 to inspect errors.
pause
exit /b 1
