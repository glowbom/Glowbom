# World project book

World joins three recorded walks. The traveler starts beside Fort Point, turns at Hopper’s Hands, passes the pier and climbs to the east sidewalk. Across the bridge, the trail goes under the road and up to Battery Spencer. A second route follows the shore from the fort to the Marina and climbs the hills to California Street. The third follows the eastern waterfront from Aquatic Park to the Bay Bridge. A short path fills the unfilmed stretch between the fork at Fort Mason and the beach. The game shortens distances and estimates the terrain from the footage. The scenery has no cars, people or bicycles. Only the encounter system can add other characters. The game contains no video.

## Map and movement

- `trail.gd` lists the bends and heights in walking order. The same points guide the arrow, camera and player. The two towers have paths around their legs.
- `world.gd` controls the traveler, camera, weather and markers. `walker.gd` builds and animates the traveler. Steering releases the camera. Reduced motion keeps the player in control of turns and pauses the rain, waves and marker animation.
- `waterfront.gd` continues Marine Drive toward the marsh, beach, yacht basin and Marina Green. `streets.gd` connects the palm-lined park to the hills, steps and California Street intersection. Bridge-only runs omit these two scenes. On a longer route the ground stays in place. Detailed house fronts appear within 150 meters and give way to simpler shapes beyond 200 meters.
- `wharf.gd` builds the connector, beach, ships, shops, sea lion docks and Pier 39 loop. `embarcadero.gd` continues from the wharf past the piers and Ferry Building to Rincon Park. The two scenes share a join and keep the ground continuous. The game draws groups of detailed objects only within viewing distance. Bridge-only races skip these scenes.
- `town.gd` builds Fort Point, Marine Drive and the south approach. It uses `marin.gd` for the north end, `terrain.gd` for slopes and paths, and `scenery.gd` for common shapes and surfaces. Stairways have smooth ramps beneath the steps so the player can climb without jumping.
- `bridge.gd` builds the span, towers and sidewalk. `flora.gd` places plants and rocks in groups. `backdrop.gd` and `tide.gdshader` draw the bay, islands, distant hills and skyline.

## Crossings

- `career.gd` reads `config.game` and tracks the clock, stamina, weather, medals, points and titles. The number of completed crossings comes from the best results list. A replay updates one result in place.
- `world.gd` advances time on movement and pauses for dialogs. Each result keeps its route and direction. Older bridge results keep their alternating directions. City and Bridge have three markers. The full route shares the handprints as a single marker and a timed split. On the shared seawall the game tracks the active leg separately so the guide cannot jump ahead to the stairs. Position, active leg and split time stay in the local save.
- City to Bay connects California Street to the eastern shore. Waterfront takes the other arm of the fork to Hopper’s Hands. Bridge to Bridge continues to Battery Spencer. The long waterfront runs record a Fort Mason split. Bridge to Bridge also records the Fort Point split. The order of the times follows your direction.
- Free Run suspends the active crossing and uses the same trail sections for directions. The timed position and career remain in the browser or native save. Choosing a new destination keeps the explorer in place. Returning to the race restores the suspended state.
- `encounters.gd` places characters along the trail and reports contact without blocking movement. Each encounter adds its delay once. The player can jump or step aside. `walker.gd` combines the purchased outfit changes in order.
- In the browser, `web/world.js` connects Godot to keyboard and touch input. `web/race.js` shows race status, results, medals and the downloadable milestone card. The browser sends purchase, next crossing and replay requests to the same game logic the editor uses.

## Sound

`audio.gd` connects sounds to foot contact, jumps, penalties, checkpoints, purchases and new awards. It also plays the local files in the Godot editor. Opening a saved result skips the award sounds.

`web/mixer.js` streams the supplied soundtrack and uses Web Audio to play effects and fade between weather sounds. The edited effects were generated with Sound. `web/sound.js` saves the two volume and mute settings under `glowbom.world.sound.v1`. The editor uses `user://world-sound.cfg`. Neither is part of race progress or a setup ZIP.

The playable build and source ZIP include the files in the audio list in `build.py`. The browser loads them separately from the game engine. Keep the audio names in the catalog build list in sync when changing them.

## Browser and saved copies

The editor and web player share one scene. The web folder adds the controls, setup editor and ZIP reader. The old town, untimed trail and running game use separate browser storage keys for progress. Existing copies keep their names, colors and settings. The old coordinates stay in storage. Saving the height lets players return to the underpass without landing on the deck above it.

Keep the marker order stable. Each marker uses one bit in the saved visit count. The setup ZIP has no progress or scripts. Keep the starter, example, schema, format guide and settings validator in sync.

Run the checks in the [README](../README.md) after changing the route. The test runs the route in both directions through the actual colliders. It also checks the rules for replays, remixes and milestones. Also try steering, jumping and resuming in a browser. Preview a ZIP, cancel, then save a separate copy and reload.
