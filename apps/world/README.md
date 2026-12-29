# Glowbom World

Walk from Hopper’s Hands at Fort Point across the Golden Gate Bridge. Follow the east sidewalk, pass under the road and climb to Battery Spencer for a view back toward San Francisco. Find three gold markers along the way. This short 3D walk is based on a video. The distances and landmarks are approximate. You have the trail and bridge to yourself.

## Play

- Hold W, the up arrow or the touch pad forward to follow the trail. Turn or step sideways to explore on your own. Face along the trail and move forward to rejoin it. With reduced motion, steer around bends yourself.
- Move with WASD or arrow keys. Hold Shift to run and press Space to jump.
- Drag the view or press Q and E to turn. Press R to return to the fort.
- On a touchscreen, drag the pad to move. Push it to the edge to run. Swipe on the view to look around. Tap Jump to jump.
- Choose **?** to see the controls or get back to the start. Collected sights stay with you.

## Make a copy

In the web player, choose **Customize** and try Sun Bay at sunset or Rainy Night with wet paths and lamplight. Change the names, time of day, building colors, sky, water, jacket and button color. Review the walk before saving a copy. Cancel returns to the previous walk. Switch between copies in Customize.

The web player saves your position, progress and copies in this browser. Clearing site data removes them. Use **Export ZIP** to keep a [setup](FORMAT.md). ZIPs and copied instructions exclude progress. Older setups saved as a single JSON file also work.

## Edit the game

Download and extract the source ZIP. Import project.godot in Godot 4.7.2 and press F5. The native scene starts fresh from starter.json. The browser adds touch controls, the setup editor and saved copies. See the [project book](project-book/README.md) for the map, character, camera and controls.

Install the matching Godot web export templates. To test and build the browser version, run these commands from this folder with Python 3 and Godot on your path. Set the GODOT environment variable to the editor executable if needed.

```sh
godot --headless --import
godot --headless --script res://tests/check.gd
python3 -B build.py
python3 -m http.server --bind 127.0.0.1 --directory dist 8080
```

Open http://127.0.0.1:8080/ in a WebGL 2 browser. The build includes the runtime credits in licenses.txt. Add new source files to the build list before exporting.
