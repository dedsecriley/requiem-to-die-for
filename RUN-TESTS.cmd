@echo off
setlocal
cd /d "%~dp0"
echo === Validating project data ===
node tools/validate_project.mjs
if errorlevel 1 (
    echo Validation failed.
    pause
    exit /b 1
)
if defined GODOT_CONSOLE goto check
if exist "C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" set "GODOT_CONSOLE=C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
if not defined GODOT_CONSOLE for %%G in (godot_console.exe godot.exe) do set "GODOT_CONSOLE=%%~$PATH:G"
:check
if not defined GODOT_CONSOLE (
    echo Cannot find Godot 4.8 console executable.
    pause
    exit /b 1
)
set "FAIL=0"
for %%T in (
    tests/run_tests.gd
    tests/run_physics_tests.gd
    tests/run_campaign_tests.gd
    cinematics/opening/tests/test_opening_cinematic.gd
    tests/run_village.gd
    tests/run_combat_and_vehicles_tests.gd
    tests/run_morality_tests.gd
    tests/run_hud_atlas.gd
    tests/run_island_atlas.gd
    tests/run_menu_flow.gd
    tests/run_daily.gd
    tests/run_living_world.gd
    tests/run_community_bonds.gd
    tests/run_flores.gd
    tests/run_wilhelm_rig.gd
) do (
    echo === %%T ===
    "%GODOT_CONSOLE%" --headless --path . -s %%T
    if errorlevel 1 set "FAIL=1"
)
if "%FAIL%"=="1" (
    echo One or more test suites failed.
    pause
    exit /b 1
)
echo All 15 test suites passed.
pause
exit /b 0
