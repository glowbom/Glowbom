# World setup

Use [starter.json](starter.json) for the Golden Gate and city routes or [example.json](example.json) for Sun Bay. Keep `app` set to `world` and `version` set to 1. Only change fields inside `config`. Keep unrelated settings as supplied.

Return one UTF-8 file called `world.json` at the root of a ZIP. Use Store or Deflate. Limit the document to 256 KiB and the ZIP to 512 KiB. **Import ZIP** opens a preview. **Save as copy** starts a separate game. **Cancel** returns to the previous one.

Use only setup choices. Leave out scripts, media, links, player positions, times from past runs, point balances, purchases and other progress. The map and character models live in the separate Godot source.

## Place and colors

- `title` names the game. `district` names the area. Give `landmarks` exactly three names in order for the fort, bridge and hilltop.
- Use 1 to 32 characters for each name in the setup. Use plain text on one line without leading spaces.
- Set `time` to `day`, `sunset` or `rain`. Rain sets the scene at night.
- Use six-digit colors like `#027c70` for `sky`, `water`, `jacket` and `theme.accent`. Light accents use a darker fallback for white button text. Give `buildings` four colors.

## Running rules

Older setups without `config.game` use all the starter rules. If you include `game`, keep all its fields. Older running setups without `game.routes` inherit just the starter routes. The [schema](schema.json) lists the allowed fields and ranges.

| Setting in game | How it works |
| --- | --- |
| `walkSpeed`, `tiredSpeed`, `runSpeed` | Use meters per second. Walk from 1 to 10, run from 2 to 16 and set tired speed between them. The player moves at up to 20 meters per second after bonuses and weather. |
| `stamina`, `recovery` | Start with 1 to 3,600 seconds of running. Recover 0 to 20 seconds each second spent walking or resting. |
| `miles` | Count 0.1 to 100 miles for each bridge crossing. |
| `weather` | List one to three entries with `time`, `speed` and `grip`. Use each time only once. Start at the chosen time in `config.time` if present, or the first entry. Cycle in order. Speed multiplies the pace by 0.25 to 1.5. Grip runs from 0 to 1, with 1 giving full control. |
| `medals` | Set the bridge targets `gold` and `silver` in seconds from 1 to 7,200. Gold must be faster. Slower finishes earn bronze. |
| `points` | Give 1 to 10,000 points for a `finish`. Set `perSecond` from 0 to 100 for the bonus per second under the current silver time. Use whole numbers. |
| `difficulty` | Subtract `seconds` from both targets per crossing, from 0 to 60. Set `minimum` from 0.1 to 1 to keep a fraction of the original times. Once characters appear, add another every `extraEvery` crossings (1 to 100). Set `maxCharacters` from 0 to 32. Use whole counts. |

## City and full runs

Run either direction on each route. The full run joins the bridge and the city at Fort Point. One clock covers the whole run. The split shows the time at Fort Point. Each completed run counts as one crossing toward the next title.

Keep the bridge settings in `config.landmarks`, `config.game.medals` and `config.game.miles`. Use `config.game.routes` for these settings.

- `city` and `full` each take a `name`, `unlock`, `gold`, `silver` and `miles`.
- `unlock` is the minimum number of completed crossings. Use a whole number from 0 to 10,000. The starter opens City after two crossings and Full run after four. The full run also requires finishing the city route in both directions.
- Set `gold` and `silver` from 1 to 7,200 seconds for each route. Gold must be faster. Set `miles` from 0.1 to 100 for that entire route. The full run uses its own distance.
- `landmarks` contains three city names in order from Fort Point toward the city. The starter uses Marina Green, Bay steps and California & Larkin.
- Set `quietFirst` to true to leave the first city and full runs free of obstacles in each direction. Set it to false to use the usual character schedule from the start.

Leave out split times, completed crossings and unlocked routes. These belong to each player.

## Upgrades, characters and titles

Use an empty list to leave out any of these features. When sending changes through Glowbom MCP, replace a list with the complete updated list.

- `upgrades` allows up to 16 items in purchase order. Give each a `name`, a whole `price` from 0 to 100,000 points and the amounts to add to `speed` (0 to 3), `stamina` (0 to 600) and `grip` (0 to 1). Grip stops at 1.
- Each upgrade needs a `look` object. Use `{}` for no outfit change. Set any of `shorts`, `backpack`, `shirt` or `shoes` to true or false. Use six-digit colors for `shirtColor`, `shortsColor`, `shoeColor`, `capColor`, `bandColor` and `sockColor`. Omitted choices stay as they were.
- `characters` allows up to 16 entries. Choose `bike`, `tourists`, `photo` or `gull` as the `type`. You can reuse a type. Give each entry a `name`, a six-digit `color`, a `first` crossing from 1 to 10,000, a `count` from 1 to 12 and a delay in `seconds` from 0 to 120. Use whole crossings and counts. The character limit applies in list order.
- `titles` allows up to 24 milestones. Give each a `name`, whole `crossings` from 1 to 10,000 and a `celebrate` flag. Use increasing crossing counts. Set `celebrate` to true to offer a celebration card or false to award the title alone.
