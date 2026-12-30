# World setup

Use [starter.json](starter.json) for the original runner, [example.json](example.json) for Sun Bay or [cat-runner.json](cat-runner.json) for Cat Runner. Keep `app` set to `world` and `version` set to 1. Only change fields inside `config`. Keep unrelated settings as supplied.

Return one UTF-8 file called `world.json` at the root of a ZIP. Use Store or Deflate. Limit the document to 256 KiB and the ZIP to 512 KiB. **Import ZIP** opens a preview. **Save as copy** starts a separate game. **Cancel** returns to the previous one.

Use only setup choices. Leave out scripts, media files, player positions, times from past runs, point balances, purchases and other progress. Put custom links only in `config.game.audio.sources`. The map and character models live in the separate Godot source.

## Place and colors

- `title` names the game. `district` names the area. Give `landmarks` exactly three names in order for the fort, bridge and hilltop.
- Use 1 to 32 characters for each name in the setup. Use plain text on one line without leading spaces.
- Set `time` to `day`, `sunset` or `rain`. Rain sets the scene at night.
- Use six-digit colors like `#027c70` for `sky`, `water`, `jacket` and `theme.accent`. Light accents use a darker fallback for white button text. Give `buildings` four colors.

## Running rules

Older setups without `config.game` use all the starter rules. Older races without `game.routes` inherit the starter routes. Setups with city routes keep their settings and inherit any missing bay routes and landmarks. Keep each route you supply complete. The [schema](schema.json) lists the allowed fields and ranges.

| Setting in game | How it works |
| --- | --- |
| `walkSpeed`, `tiredSpeed`, `runSpeed` | Use meters per second. Walk from 1 to 10, run from 2 to 16 and set tired speed between them. The player moves at up to 20 meters per second after bonuses and weather. |
| `stamina`, `recovery` | Start with 1 to 3,600 seconds of running. Recover 0 to 20 seconds each second spent walking or resting. |
| `miles` | Count 0.1 to 100 miles for each bridge crossing. |
| `weather` | List one to three entries with `time`, `speed` and `grip`. Use each time only once. Start at the chosen time in `config.time` if present, or the first entry. Cycle in order. Speed multiplies the pace by 0.25 to 1.5. Grip runs from 0 to 1, with 1 giving full control. |
| `medals` | Set the bridge targets `gold` and `silver` in seconds from 1 to 7,200. Gold must be faster. Slower finishes earn bronze. |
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

To give the player a springy cat jump, use this MCP change. For the complete Cat Runner example, request template name or base `cat-runner` for World.

```json
{"game":{"hero":{"model":"cat"},"animation":{"jumpTuck":1.2,"landing":0.8},"movement":{"jumpHeight":1.4,"gravity":18}}}
```

## Music and sound effects

Edit `config.game.audio` in **Customize** under **Sound defaults** or through Glowbom MCP. Older setups inherit the starter mix. Each missing sound setting takes its starter value. A player's choices under **Sound** override the setup until they choose **Use setup defaults**. Those choices and permission to contact outside sites stay out of exports.

- The starter uses `https://audio.glowbom.com/apps/world/` for `library`. The game loads the selected song, weather and effects from Glowbom as you play. The build and source ZIP contain no recordings. Set `library` to `off` to disable all built-in audio. Older setups that explicitly selected `local` load as `off` to keep network access disabled. Custom tracks have a separate permission below.
- Set `musicVolume` and `effectsVolume` to whole percentages from 0 to 100. The starter uses 35 and 30. Zero mutes that channel.
- Set `mode` to `rotate` to choose the next version on each crossing or `shuffle` to pick a different version when possible. Supply the complete `playlist` of one to three distinct tracks. The starter order is `original`, `nylon`, `instrumental`. For one fixed version, use its name as the mode.
- Under `ambience`, choose a `clip` and `volume` for each of `day`, `sunset` and `rain`. Any of the three can be the clip.
- Under `effects`, choose a `clip`, `volume` and `pitch` per event. Volume is a whole percentage of the effects level. Zero turns that event off. Pitch ranges from 0.5 to 2, with 1 at recorded pitch.
- Events are `left`, `right`, `jump`, `land`, `bike`, `tourists`, `photo`, `gull`, `gear`, `marker`, `split`, `bronze`, `silver`, `gold`, `title`, `celebration` and `unlock`.
- Effect clips are `left`, `right`, `jump`, `land`, `bike`, `tourists`, `photo`, `gull`, `gear`, `marker`, `medal` and `title`. The game adjusts step timing as the runner moves.

For example, these MCP changes alternate two tracks, silence the gull and soften the medal for gold.

```json
{"game":{"audio":{"mode":"rotate","playlist":["nylon","instrumental"],"effects":{"gull":{"volume":0},"gold":{"volume":25,"pitch":1.1}}}}}
```

### Optional linked music

Use only audio you have permission to share. Add a direct public HTTPS link under `sources.original`, `sources.nylon` or `sources.instrumental` to offer a replacement for that track. For example, set `sources.nylon` to `https://music.example.org/trail.mp3`. The player can choose **Allow linked music** in Sound. Before approval or if a link fails, the browser follows the built-in audio setting. The Godot editor skips custom links.

Use a public domain name and a path, at most 1,024 characters total. Leave out sign-in details, query strings, fragments, redirects and ports other than 443. Avoid private or expiring links. The setup ZIP and copied instructions include these URLs. The host must return a playable audio file of at most 20 MiB with an audio content type and allow the game's origin to read the file with CORS. For R2, use a public bucket with a custom domain and allow GET for the game origin.

Remove the source key to return to the built-in track. In an MCP change, set that one source to `null` to remove it. The exported setup omits the key.

## City and bay routes

Run either way. Each finish counts as one crossing toward the next title. Keep the Golden Gate settings in `config.landmarks`, `config.game.medals` and `config.game.miles`. Use `config.game.routes` for these five runs.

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

Use an empty list to leave out any of these features. When sending changes through Glowbom MCP, replace a list with the complete updated list.

- `upgrades` allows up to 16 items in purchase order. Give each a `name`, a whole `price` from 0 to 100,000 points and the amounts to add to `speed` (0 to 3), `stamina` (0 to 600) and `grip` (0 to 1). Grip stops at 1.
- Each upgrade needs a `look` object. Use `{}` for no outfit change. Set any of `shorts`, `backpack`, `shirt` or `shoes` to true or false. Use six-digit colors for `shirtColor`, `shortsColor`, `shoeColor`, `capColor`, `bandColor` and `sockColor`. Omitted choices stay as they were.
- `characters` allows up to 16 entries. Choose `bike`, `tourists`, `photo` or `gull` as the `type`. You can reuse a type. Give each entry a `name`, a six-digit `color`, a `first` crossing from 1 to 10,000, a `count` from 1 to 12 and a delay in `seconds` from 0 to 120. Use whole crossings and counts. The character limit applies in list order.
- `titles` allows up to 24 milestones. Give each a `name`, whole `crossings` from 1 to 10,000 and a `celebrate` flag. Use increasing crossing counts. Set `celebrate` to true to offer a celebration card or false to award the title alone.
