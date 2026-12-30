# World project book

World joins three recorded walks. The traveler starts beside Fort Point, turns at Hopper’s Hands, passes the pier and climbs to the east sidewalk. Across the bridge, the trail goes under the road and up to Battery Spencer. A second route follows the shore from the fort to the Marina and climbs the hills to California Street. The third follows the eastern waterfront from Aquatic Park to the Bay Bridge. A short path fills the unfilmed stretch between the fork at Fort Mason and the beach. The game shortens distances and estimates the terrain from the footage. The scenery has no cars, people or bicycles. Only the encounter system can add other characters. The game contains no video.

## Custom cities

An optional `config.map` replaces the San Francisco scene, with the same runner, weather, clock and medal system. `trail.gd` builds a single path from its points. `city_map.gd` makes the floor, edges, paving, shore, water and lighting. `map_props.gd` draws scenery and places buildings on hills. All object positions use the outward path even on the return. A custom route has three markers and no San Francisco unlocks. Omitting the map keeps the original game.

Use the [walk tutorial](../WALKTHROUGH.md) and [example](../kavala.json). Test both directions in `tests/check_map.gd` and confirm that canceling a preview restores San Francisco.

## Map and movement

- `trail.gd` lists the bends and heights in walking order. The same points guide the arrow, camera and player. The two towers have paths around their legs.
- `world.gd` controls the traveler, camera, weather and markers. Steering releases the camera. Reduced motion keeps the player in control of turns and pauses the rain, waves and marker animation.
- `walker.gd` builds human and robot runners. `animal.gd` adds four-legged cats and dragons. Each foot follows a stance and swing cycle. The camera looks slightly lower for animals. All models share the same collision shape. Visitors keep the original human rig.
- `game.hero` describes the runner, `game.animation` changes poses and step timing, and `game.movement` changes takeoff, gravity, speed and steering response. Step sounds follow the animation. The movement settings take effect before rain grip. Older setups inherit the original motion from `starter.json`.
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

## Movements from video

The agent reads the footage and writes timed poses into `config.game.motions`. Only the setup travels. `world.gd` sends actions to `motions.gd`, which selects a clip on entry and blends its named joints into the gait in `walker.gd`. The hands use separate joints only on configured bipeds. The collision body stays independent. Selection history lives in memory. The example lives in `gestures.json` and a new pose needs no engine changes. Run `tests/check_motions.gd` to check transitions, finger movement, takeoff, landing and a complete race.

## Sound

`audio.gd` connects sounds to foot contact, jumps, penalties, checkpoints, purchases and new awards. The Godot editor loads the selected song, weather and effects over HTTPS into memory. Headless tests make no network requests. Opening a saved result skips the award sounds.

`web/mixer.js` streams one song at a time. The edited effects were generated with Sound. `config.game.audio` stores the shared playlist and sound settings. Rotation follows the crossing number, so a reload or a return from Free Run keeps the same selection. Optional HTTPS replacements require the listener's permission. The browser reads each approved file without credentials or redirects and returns to the built-in audio setting on failure.

`web/sound.js` saves personal volume, mute and track choices under `glowbom.world.sound.v1`. The editor uses `user://world-sound.cfg`. Neither is part of race progress or a setup ZIP. Permission to load linked music stays in memory only.

All 18 recordings live under `https://audio.glowbom.com/apps/world/`. Keep them out of source and builds. The player on `https://glowbom.com` uses Web Audio for effects and weather transitions. Local previews and other sites use browser audio elements directly, so they can play the same public recordings without reading the audio data. Losing a sound never stops the race. Set `library` to `off` to skip the built-in library.

## Browser and saved copies

The editor and web player share one scene. The web folder adds the controls, setup editor and ZIP reader. The old town, untimed trail and running game use separate browser storage keys for progress. Existing copies keep their names, colors and settings. The old coordinates stay in storage. Saving the height lets players return to the underpass without landing on the deck above it.

Keep the marker order stable. Each marker uses one bit in the saved visit count. The setup ZIP has no progress or scripts. Keep the starter, example, schema, format guide and settings validator in sync.

Run the checks in the [README](../README.md) after changing the route. The test runs the route in both directions through the actual colliders. It also checks the rules for replays, remixes and milestones. Also try steering, jumping and resuming in a browser. Preview a ZIP, cancel, then save a separate copy and reload.
