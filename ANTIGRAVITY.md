# Run the island in Google Antigravity on Windows

The full ZIP includes the implementation and assets. Keep your previous checkout separate. You only need Godot 4.8 Standard and the extracted project to play.

1. Extract the whole ZIP. Open the Requiem folder containing project.godot, Run-Island.cmd and this guide as a local project folder in Antigravity.
2. Download Godot 4.8 Standard from https://godotengine.org/download/windows/ and extract the engine. Leave its folder intact. You can keep it anywhere.
3. In the Antigravity terminal, use PowerShell and run the commands below from the Requiem folder. If the launcher cannot find Godot, paste the full engine executable path when prompted. You may also double-click Run-Island.cmd in Explorer.
4. Let import finish. The launcher opens the island in a separate Godot window. Close the game before making changes and rerun the launcher to pick them up.

    .\Run-Island.cmd

To open the Godot editor, run the same launcher with the editor argument. Press F5 and choose Explore Isla Libre. To run the kitchen and room checks, use the test argument.

    .\Run-Island.cmd editor
    .\Run-Island.cmd test

## Direct PowerShell alternative

Replace the quoted example with the full path to the extracted engine binary. Run one command at a time. The console executable is convenient for viewing import and test logs.

    $env:GODOT_EXE = "C:\Tools\Godot\Godot_v4.8-stable_win64_console.exe"
    & $env:GODOT_EXE --version
    & $env:GODOT_EXE --headless --path . --import
    & $env:GODOT_EXE --path . -- --island

## Continuing development

Open scripts/world/home_interior.gd for the kitchen and plumbing, scripts/world/village.gd for doors and farm placement, and tests/run_village.gd for the automated tour. The source ZIP has no Git history. Existing Git users can instead extract the smaller Git ZIP and follow README.txt. It requires an existing clone containing 043452f.

## Quick test

Follow the road past the cyclist. Walk up to the front of a house and press E. Inside, E uses the closest fixture. Stand near the stove and press O for its hinged door. E starts or stops the burner. A warning appears after 30 real seconds. In-game flames appear after 45 seconds and spread to three nearby kitchen fixtures at eight-second intervals. F activates the in-game extinguisher within reach. Leaving unloads the simulation. The AC and main water control are to the right of the kitchen sink. Use both taps, shower and flush to see shared pressure and storage change. Turn off the main to deplete the tank. Also see OVERNIGHT_LOG.md.

This is a simplified simulation per loaded building. Kitchen fire follows four predefined positions. It does not simulate structural destruction. Water uses shared flow, capacity and drainage rather than a pipe-by-pipe fluid solver. The appliance fronts are visual hinges with static appliance collision. Windows batch execution needs a Windows playtest. Godot tests were run on Linux.
