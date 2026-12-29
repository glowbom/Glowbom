# World project book

World turns a recorded walk into a short 3D trail. The traveler starts beside Fort Point, turns at Hopper’s Hands, passes the pier and climbs to the east sidewalk. Across the bridge, the trail goes under the road and up to Battery Spencer. The game shortens distances and estimates the terrain from the views along the walk. It includes no footage, traffic or other walkers.

## Map and movement

- `trail.gd` lists the bends and heights in walking order. The same points guide the arrow, camera and player. The two towers have paths around their legs.
- `world.gd` controls the traveler, camera, weather and three markers. `walker.gd` builds and animates the traveler. Steering releases the camera. Reduced motion keeps the player in control of turns and pauses the rain, waves and marker animation.
- `town.gd` builds Fort Point, Marine Drive and the south approach. It uses `marin.gd` for the north end, `terrain.gd` for slopes and paths, and `scenery.gd` for common shapes and surfaces. Stairways have smooth ramps beneath the steps so the player can climb without jumping.
- `bridge.gd` builds the span, towers and sidewalk. `flora.gd` places plants and rocks in groups. `backdrop.gd` and `tide.gdshader` draw the bay, islands, distant hills and skyline.

## Browser and saved copies

The editor and web player share one scene. The web folder adds the controls, setup editor and ZIP reader. The old waterfront and this trail use different browser storage keys for player progress. Existing copies keep their names, colors and settings. The old coordinates stay in storage. Saving the height lets players return to the underpass without landing on the deck above it.

Keep the marker order stable. Each marker uses one bit in the saved visit count. The setup ZIP has no progress or scripts. Keep the starter, example, schema, format guide and settings validator in sync.

Run the checks in the [README](../README.md) after changing the route. The test walks the whole path through the actual colliders. Also try steering, jumping and resuming in a browser. Preview a ZIP, cancel, then save a separate copy and reload.
