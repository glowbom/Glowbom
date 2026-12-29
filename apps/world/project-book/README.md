# World project book

A first project should make a small place feel worth exploring. A short trail through three sights gives a new player a direction. The player can walk anywhere on the streets in any order.

- world.tscn runs world.gd. The controller handles movement, the camera, lighting and gold markers. A bit per landmark records visits. Keep the target order stable to preserve progress.
- backdrop.gd creates the bridge, hills, bay and skyline. town.gd builds the street grid, scenery and collisions. landmarks() returns three walkable positions. Check the walking route when you move a building.
- walker.gd builds the traveler and animates the joints as the player moves.
- web/shell.html, web/world.js and web/world.css run the web interface. The same scene runs in the editor using keyboard and mouse.
- web/settings.js handles import, preview and local copies. web/pack.js reads and writes one bounded data file. Never run a script from an imported setup.
- starter.json and example.json describe San Francisco and Sun Bay. Keep schema.json, FORMAT.md and the settings validator aligned.
- tests/check.gd checks movement, markers, saved state and recovery. After editing, try a walk and a jump in both towns. Import a ZIP, cancel it, save a separate copy, and reload.
