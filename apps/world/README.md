# Glowbom World

World connects three filmed walks through San Francisco. Cross the Golden Gate Bridge, climb to California Street or follow the waterfront to the Bay Bridge. The game shortens distances and approximates terrain.

[Golden Gate World on YC Astra Games ↗](https://astra-games.ycombinator.com/g/golden-gate-world-2kd)

Watch the [Moves](https://x.com/jacobilin/status/2138348190156161134) and [Swap](https://x.com/jacobilin/status/2138335025145819439) demos on X.

**Launch soundtrack** · [Love This Better Than LA (Metal)](https://distrokid.com/hyperfollow/frenesimeldico/love-this-better-than-la-metal) by Frenesi Melódico.

## Create a city from a walk

Choose **Copy instructions** below the game. Paste the instructions into an agent that can view video and create files. Attach your walk and ask it to turn the route into a World ZIP. Choose **Import ZIP** to try it. **Save as copy** keeps a separate run and **Cancel** restores your previous world.

For a ready example choose **Customize** → **Try Kavala**. Start at the harbor before sunrise, follow the seafront to the beach and run back. Open **Route and scenery** in a saved copy to edit the path, light and scenery. See the [tutorial](WALKTHROUGH.md) and [map format](FORMAT.md).

Choose **Customize** → **Try Drama** or [try Drama, Greece](https://glowbom.com/apps/world/#drama). **Save as copy** keeps a separate run. Start at KTEL, circle the springs at Agia Varvara and climb past the courthouse and hospital to the flag and cross on Korylovos. The next run retraces the switchbacks and continues through town to KTEL.

When **View** appears, tap it or press **V** to pause the clock. Drag or use **Q** and **E** to look around. Move or choose **Back to run** to continue. There are seven numbered views of Drama on the climb. Look for the snowy ridges on the way down.

The Drama ZIP contains the portable route and scenery. This player adds the spring pool, animated birds, café greeting, detailed hill and viewpoints when the path, width and surface zones match `drama.json`. Older players and edited routes use the standard scenery.

A new map is an approximation of one walk in both directions. The agent estimates the path and places objects. World builds the 3D scene from those settings. The video stays out of the game and ZIP.

## Customize World with Glowbom MCP

Your coding agent can read the World guide and get a starting map through
Glowbom’s read-only Model Context Protocol (MCP) server. The server requires no Glowbom account or credits.

Add `https://api.glowbom.com/mcp` as an HTTP server in your agent’s MCP settings.
If you use a command-line agent, run the matching command in your project folder instead.

Codex

```sh
codex mcp add glowbom --url https://api.glowbom.com/mcp
```

Claude Code

```sh
claude mcp add --transport http glowbom https://api.glowbom.com/mcp
```

Start a new chat and try this prompt.

> Use Glowbom to get the World guide and the Drama, Greece map. Set the starting time and the only weather entry to sunset. Give the runner a blue jacket. Keep the map and viewpoints unchanged. Return a ZIP with only `world.json` at the root.

Your agent can read the guide with `get_app_instructions({"app":"world"})` and get the map with
`get_app_template({"app":"world","name":"drama"})`. The app ID stays `world` for every map.

Your agent creates the ZIP. Open [World](https://glowbom.com/apps/world/) and choose
**Import ZIP**. Choose **Save as copy** to keep a separate run or **Cancel** to return
to your previous game. If your agent cannot use MCP, share the
[World guide](https://glowbom.com/apps/world/instructions.txt) and
[Drama map](https://glowbom.com/apps/world/play/drama.zip) directly.

## Choose a route in San Francisco

Choose a direction in the results or open **Medals** and choose **Start selected route**. Changing routes ends an unfinished timed run after you confirm. You keep your medals, best times, points and equipment.

| Route | Run either way | Opens in the starter |
| --- | --- | --- |
| Bridge | Fort Point to Battery Spencer | Start here |
| City | Fort Point to California and Larkin | 2 crossings |
| City to Bay | California and Larkin to the Bay Bridge waterfront | 2 crossings |
| Waterfront | Bay Bridge waterfront to Hopper’s Hands | 3 crossings including City to Bay either way |
| Full run | California and Larkin to Battery Spencer | 4 crossings including City both ways |
| Bridge to Bridge | Bay Bridge waterfront to Battery Spencer | 4 crossings including Waterfront either way |

From California Street, follow the guide left at Fort Mason for the Golden Gate or right for Aquatic Park. The eastern path runs past Fisherman’s Wharf, loops around Pier 39 and follows the Embarcadero past the Ferry Building. Finish on the shore looking across the Bay Bridge.

Short runs have three markers. Waterfront and Full run have five. Bridge to Bridge has seven, with a single clock and splits at Fort Mason and Fort Point. Each finish adds one crossing toward titles. Full run and Bridge to Bridge count as two game miles. Every other route counts as one. First visits in each direction beyond the initial bridge are free of obstacles. The scenery has no traffic or pedestrians.

When Bridge to Bridge opens, **Medals** also offers **Free Run from Fort Mason**. Explore without a clock or obstacles. Open **Directions** to choose a destination from your current position. **Resume timed run** restores your paused race. Only the race is saved between sessions.

## Play

- Move to start the clock. Collect every gold marker and reach the finish. On the bridge return, round the fence at Hopper’s Hands and return to the starting line.
- Hold W, the up arrow or the touch pad forward to follow the trail. Turn or step sideways to explore. Face along the trail and move forward to rejoin it. With reduced motion, steer around bends yourself.
- Move with WASD or arrow keys. Hold Shift to run and press Space to jump. Drag the view or press Q and E to turn.
- On a touchscreen, drag the pad to move. Push it to the edge to run. Swipe on the view to look around. Tap Jump to jump.
- Walk or rest to recover stamina. Allow room to stop in rain. Jump or step around cyclists, tour groups, photo stops and gulls to avoid time penalties. Encounters start on crossing four.
- Choose **?** for help. Opening a menu pauses the clock. Press R or choose **Return to start** to recover your position. You keep the time and markers from this run.

## Choose a runner

Choose **Customize** and **Try Cat Runner** for a four-legged runner with a higher jump. Choose **Save as copy** to start its own game. **Cancel** returns to your previous run. The original World still starts with the human traveler.

To make your own version, open **Customize** and scroll to **Running game**.

- **Runner** changes the human, cat, dragon or robot, their proportions, colors and accessories. **Follow upgrades** keeps the original backpack progression.
- **Animation** changes how the runner steps, leans, swings, jumps and lands. The animals trot and gallop. The dragon stretches its wings when it jumps.
- **Jump and movement** changes how high the runner jumps, how long it stays in the air, how quickly it turns and how much time it needs to speed up or stop.

Choose **Preview** to try the controls. The route, collision shape and marker locations stay the same for all four heroes. The [setup guide](FORMAT.md#runner-animation-and-movement) explains the settings and ranges.

## Animate your runner

Choose **Customize** and **Try gestures**. Tap **Jump** or press Space several times. The runner picks a different move each time. Choose **Save as copy** to keep it or **Cancel** to go back. The example keeps your route and uses a human if your current runner is a cat or dragon.

For your own moves, open **Customize with an agent** in the game. Choose **Copy instructions** and give them to an agent that can inspect video. Attach your recording and tell it when to play each move.

> Recreate each gesture in this video. Choose a random gesture for each jump without repeating the last one. Keep my city, music, stride and jump height.

Choose **Import ZIP** to preview the result. Under **Custom motions**, change when to play the clips and how to choose one. You can also edit the [keyframes](FORMAT.md#custom-motions) or start with the [gesture example](gestures.json). The setup contains joint angles and timing. The footage stays out of the ZIP.

## Sound

Tap the game or press a movement key to start the music. Open the speaker beside **?** to adjust **Music** and **Sound effects** independently. Mute keeps your previous volume. Adjusting effects plays a sample. The clock pauses while you choose. The browser remembers these settings across World copies.

Kavala and Drama play **Greece** on every run in either direction. The player keeps your volume and mute settings. The San Francisco starter rotates through Original, Nylon and Instrumental versions of [Love This Better Than LA](https://distrokid.com/hyperfollow/frenesimeldico/love-this-better-than-la) by Frenesi Melódico. Choose Shuffle or a favorite version under **Soundtrack** in that world. Day, sunset and rain each have their own background sounds.

To share a mix, open **Customize** and expand **Sound defaults**. Change the playlist, levels and sounds for each event. **Built-in audio** starts on **Stream from Glowbom**. World loads recordings from `audio.glowbom.com` as you play, including in local previews. You can keep running if the connection drops. Choose **Off** to stop using the Glowbom library.

Optional custom track links travel with the setup. The browser asks before loading those tracks. Choose **Use setup defaults** in Sound to remove your personal overrides. See the [audio settings](FORMAT.md#music-and-sound-effects).

In the Godot editor, press M to mute music or N to mute effects. Use the left and right bracket keys to lower or raise the music. Hold Shift with those keys to adjust effects.

## Earn medals

Finish for points and a bronze, silver or gold medal. Faster times earn more points. Buy one upgrade after each finish or keep your points for later. New gear changes your runner’s appearance and pace, stamina or grip. The starter cycles through day, sunset and rainy night.

Open **Medals** to see target times and your best finish on each crossing. Replay a route with your current gear to improve the medal. A replay earns points and keeps your place in the journey. Starting a replay during a run asks you to give up that unfinished attempt.

Earn titles on crossings 3, 6, 13, 26 and 50. Download the Marathon Runner card on crossing 26 or later from the medal wall. Keep running for as long as you like.

## Make a copy

Choose **Customize** to edit the rules and appearance or try Sun Bay. Expand **Customize with an agent** for **Copy instructions** and **Export ZIP**. Choose **Import ZIP**, try the preview and select **Save as copy** to start a separate journey. **Cancel** restores your previous game.

This browser saves each copy’s position, clock, gear, points, medals and best times. Clearing site data removes them. ZIP files and copied instructions include only the [settings](FORMAT.md). Older setups inherit the starter rules. Earlier untimed walks stay separate from the race.

## Edit the game

Download and extract the source ZIP. Import project.godot in Godot 4.7.2 and press F5. The native scene uses starter.json and stores its own progress in user://world-running-v1.json. At the finish press B to buy gear, Enter to continue or R to retry. Use the number keys, minus and equals to choose an unlocked direction as shown. Press F during an unfinished run to enter or leave Free Run when available. The web player adds touch controls, the medal wall, share cards, the setup editor and saved copies. See the [project book](project-book/README.md) for the map, character, camera and controls.

Install the matching Godot web export templates. To test and build the browser version, run these commands from this folder with Python 3 and Godot on your path. Set the GODOT environment variable to the editor executable if needed.

```sh
godot --headless --import
godot --headless --script res://tests/check.gd
python3 -B build.py
python3 -m http.server --bind 127.0.0.1 --directory dist 8080
```

Open http://127.0.0.1:8080/ in a WebGL 2 browser. The build includes the runtime credits in licenses.txt. Add new source files to the build list before exporting.
