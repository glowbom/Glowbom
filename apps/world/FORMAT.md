# World setup

Use [starter.json](starter.json) for the original runner, [example.json](example.json) for Sun Bay, [cat-runner.json](cat-runner.json) for Cat Runner, [kavala.json](kavala.json) for the waterfront or [drama.json](drama.json) for the climb to Korylovos in Drama, Greece. Keep `app` set to `world` and `version` set to 1. Only change fields inside `config`. Keep unrelated settings as supplied.

Return one UTF-8 file called `world.json` at the root of a ZIP. Use Store or Deflate. Limit the document to 256 KiB and the ZIP to 512 KiB. **Import ZIP** opens a preview. **Save as copy** starts a separate game. **Cancel** returns to the previous one.

Use only setup choices. Leave out scripts, media files, player positions, times from past runs, point balances, purchases and other progress. Put custom links only in `config.game.audio.sources`.

## Place and colors

- `title` names the game. `district` names the area. Give `landmarks` exactly three names in order for the fort, bridge and hilltop in San Francisco or the start, middle and finish of your own route.
- Use 1 to 32 characters for each name in the setup. Use plain text on one line without leading spaces.
- Set `time` to `day`, `sunset` or `rain`. Rain sets the scene at night.
- Use six-digit colors like `#027c70` for `sky`, `water`, `jacket` and `theme.accent`. Light accents use a darker fallback for white button text. Give `buildings` four colors.

## Make a city from a walk

Choose **Customize**, expand **Customize with an agent** and choose **Copy instructions**. Give the instructions and your video to an agent that can inspect it. Ask it to recreate the walk in `config.map` and return the setup ZIP. World reads the map data. The video stays out of the setup.

Follow the walk in order. Look for turns, slopes and changes in the ground, then place distinctive buildings, plants and other objects on the correct side. Estimate distances and simplify turns where needed. If the footage doubles back, model the outward walk once. The player can run it in either direction. Leave people, bikes and cars out of the scenery.

Adding `config.map` replaces San Francisco with one route. Omit it to use the original city. Changing only names and colors keeps the existing terrain. Here is a short harbor walk. Merge these fields into `config`, keeping the rest of the setup.

```json
{
  "district": "Harbor",
  "landmarks": ["Pier", "Square", "Beach"],
  "map": {
    "path": [[0, 1, 0], [0, 1, -60], [22, 2, -100]],
    "width": 5,
    "dawn": true,
    "zones": [
      {"from": 0, "surface": "tiles", "left": "water", "right": "road"},
      {"from": 60, "surface": "stone", "left": "beach", "right": "plaza"}
    ],
    "props": [
      {"type": "boat", "at": 18, "offset": -12},
      {"type": "palm", "at": 8, "offset": 3, "end": 88, "count": 6},
      {"type": "shop", "at": 75, "offset": 11, "color": "#f6daae"}
    ]
  }
}
```

The map has four required fields and one optional setting.

| Field | How to use it |
| --- | --- |
| `path` | Give 2 to 96 points in walking order. Each point is `[x, y, z]` in meters. Use −2000 to 2000 for x and z and −60 to 200 for elevation y. Start near the origin. Moving toward negative z puts positive x on your right. |
| `width` | Set the full path width from 3 to 12 meters. |
| `zones` | List 1 to 24 stretches. Each needs `from`, `surface`, `left` and `right`. Set `from` to a percentage of the full path from 0 to 99. Start at 0, then increase. Each stretch lasts until the next one or the finish. |
| `props` | List up to 160 entries. Use `[]` for an empty scene. Keep the total at or below 500 objects after repeats. |
| `dawn` | Optional. Set to `true` for a daytime run that starts in blue light and brightens to sunshine. Defaults to `false`. |

Keep the path 30 to 3,200 meters long. Separate each pair of consecutive points by at least 5 horizontal meters. Rise or fall at most 3 meters per 10 horizontal meters. Limit each turn to 105 degrees. Keep the path open, without touching or crossing earlier sections. Leave room between nearby sections for the path width and scenery.

For `surface`, choose `stone`, `asphalt`, `sand`, `wood`, `trail` or `tiles`. For `left` and `right`, choose `water`, `beach`, `grass`, `road`, `plaza` or `hills`. Sides always follow the original walking direction.

Each object needs three fields.

- `type` can be `house`, `apartment`, `shop`, `tower`, `castle`, `church`, `arch`, `tree`, `palm`, `pine`, `olive`, `hedge`, `lamp`, `bench`, `rail`, `wall`, `boat`, `sailboat`, `rock`, `hill`, `flag`, `sign`, `pier`, `umbrella` or `block`.
- `at` is the percentage along the route from 0 to 100.
- `offset` is the distance in meters from the path center, negative on the left and positive on the right. Use at least half the path width and at most 250 meters. Allow extra space for large buildings.

To repeat an object, give both `count` (2 to 32 total) and `end` (a percentage higher than `at`, up to 100). The game spaces the objects evenly. Optional fields include `scale` (0.3 to 4, default 1), `color` (six-digit hex), `angle` (−360 to 360 degrees), `lift` (−40 to 100 meters) and `label` (a plain name for a sign or shop). A flag without a color shows the Greek flag. Supply a color for a plain flag.

Objects face the path by default. Boats start at water level, one meter below the lowest path point. Other objects start at the local path height. Buildings on hills rise to meet the terrain. On tight bends the game can reduce path width to keep the edges clear. For the full requested width leave at least 1.5 times that width between bends.

Use `game.medals` and `game.miles` for both directions. Keep `game.routes` unchanged. The San Francisco routes and their unlock rules are inactive while a custom map is present.

## Running rules

Omit `config.game` to use the starter rules. You can also supply only the rules you want to change. For example, `"game":{"characters":[],"miles":1.11}` keeps the starter pace and runner, removes obstacles and changes the distance. Include complete arrays and both times if you set medals. Older races without `game.routes` inherit the starter routes. Setups with city routes keep their settings and inherit any missing bay routes and landmarks. Keep each route you supply complete. The [schema](schema.json) lists the allowed fields and ranges.

| Setting in game | How it works |
| --- | --- |
| `walkSpeed`, `tiredSpeed`, `runSpeed` | Use meters per second. Walk from 1 to 10, run from 2 to 16 and set tired speed between them. The player moves at up to 20 meters per second after bonuses and weather. |
| `stamina`, `recovery` | Start with 1 to 3,600 seconds of running. Recover 0 to 20 seconds each second spent walking or resting. |
| `miles` | Count 0.1 to 100 miles for each bridge crossing or custom run. |
| `weather` | List one to three entries with `time`, `speed` and `grip`. Use each time only once. Start at the chosen time in `config.time` if present, or the first entry. Cycle in order. Speed multiplies the pace by 0.25 to 1.5. Grip runs from 0 to 1, with 1 giving full control. |
| `medals` | Set the bridge or custom run targets `gold` and `silver` in seconds from 1 to 7,200. Gold must be faster. Slower finishes earn bronze. |
| `points` | Give 1 to 10,000 points for a `finish`. Set `perSecond` from 0 to 100 for the bonus per second under the current silver time. Use whole numbers. |
| `difficulty` | Subtract `seconds` from both targets per crossing, from 0 to 60. Set `minimum` from 0.1 to 1 to keep a fraction of the original times. Once characters appear, add another every `extraEvery` crossings (1 to 100). Set `maxCharacters` from 0 to 32. Use whole counts. |

## Runner, animation and movement

These three sections under `config.game` are optional. Missing values inherit the human starter settings. A partial edit keeps everything else in the setup. The game builds the models and poses from these choices. Custom meshes, scripts and animation files stay outside the ZIP.

| Section | Setting | Allowed values |
| --- | --- | --- |
| `hero` | `model` | `human`, `cat`, `dragon` or `robot`. This selects the player. `game.characters` controls obstacles. |
| `hero` | `accessory` | `auto` follows backpack upgrades. Choose `backpack`, `scarf` or `none` to keep the same accessory through upgrades. |
| `hero` | `height`, `width`, `headSize` | Height 0.8 to 1.2, width 0.75 to 1.25, head size 0.8 to 1.3. A value of 1 uses the model's original proportions. Appearance leaves collision and marker distances unchanged. |
| `hero` | Colors and beard | Use six-digit hex colors. Humans use `skinColor`, `hairColor` and a true or false `beard`. Animals and robots use `coatColor` and `accentColor`. Human scarves use `accentColor`. |
| `animation` | `walkCadence`, `runCadence`, `stride` | Cadence multiplies step frequency by 0.6 to 1.6. Stride multiplies leg reach by 0.5 to 1.4. Use `game.walkSpeed` and `game.runSpeed` for travel speed. |
| `animation` | `armSwing`, `lean`, `bounce`, `idle`, `tailSwing` | 0 to 1.6, with 1 for the usual motion. Arm swing controls front leg reach on animals. Only animals have tail swing. |
| `animation` | `jumpTuck`, `landing` | Tuck the legs by 0 to 1.5 times the usual amount. Set landing bend from 0 for the original landing to 1 for the deepest bend. |
| `movement` | `jumpHeight`, `gravity` | Jump 0.5 to 1.8 times the original height of about one meter. Gravity ranges from 12 to 30 m/s². Lower gravity gives more time in the air at the same height. |
| `movement` | `acceleration`, `braking`, `turnSpeed` | Allow 0 to 0.55 seconds to reach full speed or stop. Zero keeps the original instant response. Rain can add slide. Turn speed multiplies steering response by 0.5 to 2. |

To give the player a springy cat jump, update these fields inside `config`. Keep all other settings. See [Cat Runner](cat-runner.json) for a complete example.

```json
{"game":{"hero":{"model":"cat"},"animation":{"jumpTuck":1.2,"landing":0.8},"movement":{"jumpHeight":1.4,"gravity":18}}}
```

## Custom motions

The optional `config.game.motions` list adds keyframed movements to the human and robot. Omit it or use `[]` to keep the usual movement. The cat and dragon keep their own gait and preserve these settings if you switch back. The browser skips custom clips when Reduce Motion is on.

To animate from video, have a coding agent sample each gesture at the start, turns, peak, holds and return. Estimate the angles from the character's perspective. Keep the same pose at two different times to hold it. Leave out joints you cannot see. Preserve the current map and rules. Preview and refine the result, especially depth, hand contact and steps. World reads poses and timing. It does not import video or run motion capture.

For example, set `config.game.motions` to this list for a nod after picking up a marker.

```json
[
  {
    "trigger": "marker",
    "mode": "fixed",
    "clips": [
      {
        "name": "Nod",
        "duration": 0.6,
        "frames": [
          {"at": 0, "pose": {"head": [0, 0, 0]}},
          {"at": 0.45, "pose": {"head": [-24, 0, 0]}},
          {"at": 1, "pose": {"head": [0, 0, 0]}}
        ]
      }
    ]
  }
]
```

### When to play

Use at most one group per trigger. Each group needs a `trigger`, `mode` and 1 to 16 `clips`. See [gestures.json](gestures.json) for five different jumps.

- `idle`, `walk` and `run` repeat while the runner stays in that state. The optional `interval` is the number of seconds to wait before each clip (0 to 120). Zero or omitted means continuous movement. Match the first and last poses to make a seamless loop.
- `jump` chooses once at takeoff. The clip scales to the expected flight time and stops on landing. Set the peak pose near 0.5. Use `land` for a separate movement on impact. The animation never changes the runner's speed, collision shape or jump physics.
- `marker` plays on a new pickup. A jump takes priority. A pickup at the finish can complete before the awards. At the end of the route, `finish`, `medal` and, for a new title, `title` play in that order. The clock has stopped. Open **Results** to skip ahead.
- `fixed` uses the first clip. `sequence` goes through the list in order and wraps around. `random` avoids the previous clip when possible unless you set `avoidRepeat` to false. With two clips and no repeats, the moves alternate after the first draw.

### How to pose the runner

Each clip needs a plain `name` of 1 to 32 characters, a `duration` of 0.1 to 10 seconds and 2 to 48 `frames`. Each frame needs a number `at` and a nonempty `pose`. Start at 0, end at 1 and use strictly increasing fractions in between. Use exactly the same joints in every frame of a clip. Keep the entire setup inside the usual 256 KiB limit.

Rotations are local to each joint's parent in degrees. Each rotation is `[x,y,z]` between -180 and 180 on each axis. The game uses Godot's YXZ order, blends the shortest angle on each axis and eases into and out of a gesture. Add intermediate poses for large turns. The runner faces negative Z with X to the right and Y up. Left and right belong to the runner. An unposed joint keeps its normal motion, so you can wave while the legs keep running.

| Channels | How to use them |
| --- | --- |
| `hips`, `chest`, `head` | A negative X angle leans forward. Rotate the chest to move the arms and head together. |
| `leftShoulder`, `leftElbow`, `leftWrist` and right equivalents | Arms point down at rest. Positive X swings an arm forward or bends an elbow. Use `rightShoulder: [0,0,90]` to reach right or `leftShoulder: [0,0,-90]` to reach left. |
| `leftThigh`, `leftKnee`, `leftFoot` and right equivalents | Positive thigh X lifts a knee. Negative knee X bends the leg. |
| `leftFingers`, `rightFingers` | Five values from 0 (open) to 1 (curled) in thumb, index, middle, ring and little finger order. The robot uses the middle three values. |
| `leftSpread`, `rightSpread` | One number from 0 to 1. For a V sign try `"rightFingers":[0.8,0,0,1,1],"rightSpread":1`. |

## Music and sound effects

Edit `config.game.audio` in the setup file or choose **Customize** and open **Sound defaults**. Older setups inherit the starter mix. Each missing sound setting takes its starter value. A player's choices under **Sound** override the setup until they choose **Use setup defaults**. Those choices and permission to contact outside sites stay out of exports.

- The starter uses `https://audio.glowbom.com/apps/world/` for `library`. The game loads the selected song, weather and effects from Glowbom as you play. The build and source ZIP contain no recordings. Set `library` to `off` to disable all built-in audio. Older setups that explicitly selected `local` load as `off` to keep network access disabled. Custom tracks have a separate permission below.
- Set `musicVolume` and `effectsVolume` to whole percentages from 0 to 100. The starter uses 35 and 30. Zero mutes that channel.
- Set `mode` to `rotate` to choose the next version on each crossing or `shuffle` to pick a different version when possible. Supply the complete `playlist` of one to three distinct tracks. The starter order is `original`, `nylon`, `instrumental`. For one fixed version, use its name as the mode.
- Under `ambience`, choose a `clip` and `volume` for each of `day`, `sunset` and `rain`. Any of the three can be the clip.
- Under `effects`, choose a `clip`, `volume` and `pitch` per event. Volume is a whole percentage of the effects level. Zero turns that event off. Pitch ranges from 0.5 to 2, with 1 at recorded pitch.
- Events are `left`, `right`, `jump`, `land`, `bike`, `tourists`, `photo`, `gull`, `gear`, `marker`, `split`, `bronze`, `silver`, `gold`, `title`, `celebration` and `unlock`.
- Effect clips are `left`, `right`, `jump`, `land`, `bike`, `tourists`, `photo`, `gull`, `gear`, `marker`, `medal` and `title`. The game adjusts step timing as the runner moves.

Update these fields inside `config` to alternate two tracks, silence the gull and soften the medal for gold. Keep all other settings.

```json
{"game":{"audio":{"mode":"rotate","playlist":["nylon","instrumental"],"effects":{"gull":{"volume":0},"gold":{"volume":25,"pitch":1.1}}}}}
```

### Optional linked music

Kavala and Drama use the built-in Greece recording. With the Glowbom library enabled, setting all three source slots to the exact library URL `https://audio.glowbom.com/apps/world/greece.mp3` keeps Greece playing on every crossing, including for players with a saved soundtrack preference. This also works for earlier ZIPs using those settings. Volume and mute still apply.

Use only audio you have permission to share. Add a direct public HTTPS link under `sources.original`, `sources.nylon` or `sources.instrumental` to offer a replacement for that track. For example, set `sources.nylon` to `https://music.example.org/trail.mp3`. The player can choose **Allow linked music** in Sound. Before approval or if a link fails, the browser follows the built-in audio setting. The Godot editor skips custom links.

Use a public domain name and a path, at most 1,024 characters total. Leave out sign-in details, query strings, fragments, redirects and ports other than 443. Avoid private or expiring links. The setup ZIP and copied instructions include these URLs. The host must return a playable audio file of at most 20 MiB with an audio content type and allow the game's origin to read the file with CORS. For R2, use a public bucket with a custom domain and allow GET for the game origin.

Remove the source key to return to the built-in track. The exported setup omits the key.

## City and bay routes

These routes apply in San Francisco when `config.map` is absent. Run either way. Each finish counts as one crossing toward the next title. Keep the Golden Gate settings in `config.landmarks`, `config.game.medals` and `config.game.miles`. Use `config.game.routes` for these five runs.

| Key | Starter name | From | To | Crossings to unlock | Also finish |
| --- | --- | --- | --- | --- | --- |
| `city` | City | Hopper’s Hands | California & Larkin | 2 | None |
| `full` | Full run | California & Larkin | Battery Spencer | 4 | City in both directions |
| `bay` | City to Bay | California & Larkin | Bay Bridge | 2 | None |
| `waterfront` | Waterfront | Bay Bridge | Hopper’s Hands | 3 | City to Bay in either direction |
| `both` | Bridge to Bridge | Bay Bridge | Battery Spencer | 4 | Waterfront in either direction |

City to Bay has three markers, Waterfront has five and Bridge to Bridge has seven. One clock covers each run. A split shows your time along the way. Full run has a split at Fort Point, Waterfront at Fort Mason, and Bridge to Bridge at both. Free Run opens with Bridge to Bridge and pauses the timed run.

- Give each route a `name`. Set `unlock` to a whole number of completed crossings from 0 to 10,000. The extra finishes in the last column still apply when you change this number.
- Set `gold` and `silver` from 1 to 7,200 seconds. Gold must be faster. Set `miles` from 0.1 to 100 for the entire route.
- `landmarks` has three city names, in order from Fort Point toward the city. The starter uses Marina Green, Bay steps and California & Larkin.
- `bayLandmarks` has four names, in order toward the Bay Bridge. The starter uses Aquatic Park, Pier 39, Ferry Building and Bay Bridge. These labels are shared across the bay routes.
- Set `quietFirst` to true to leave the first run in each direction free of obstacles on the five routes above. Set it to false to use the usual character schedule from the start.

Leave out split times, completed crossings and unlocked routes. These belong to each player.

## Upgrades, characters and titles

Use an empty list to leave out any of these features. When editing a list, include the complete updated list.

- `upgrades` allows up to 16 items in purchase order. Give each a `name`, a whole `price` from 0 to 100,000 points and the amounts to add to `speed` (0 to 3), `stamina` (0 to 600) and `grip` (0 to 1). Grip stops at 1.
- Each upgrade needs a `look` object. Use `{}` for no outfit change. Set any of `shorts`, `backpack`, `shirt` or `shoes` to true or false. Use six-digit colors for `shirtColor`, `shortsColor`, `shoeColor`, `capColor`, `bandColor` and `sockColor`. Omitted choices stay as they were.
- `characters` allows up to 16 entries. Choose `bike`, `tourists`, `photo` or `gull` as the `type`. You can reuse a type. Give each entry a `name`, a six-digit `color`, a `first` crossing from 1 to 10,000, a `count` from 1 to 12 and a delay in `seconds` from 0 to 120. Use whole crossings and counts. The character limit applies in list order.
- `titles` allows up to 24 milestones. Give each a `name`, whole `crossings` from 1 to 10,000 and a `celebrate` flag. Use increasing crossing counts. Set `celebrate` to true to offer a celebration card or false to award the title alone.
