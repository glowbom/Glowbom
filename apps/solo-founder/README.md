# Solo Founder

![Solo Founder overlooking San Francisco Bay at sunset](preview.jpg)

A bakery needs a pickup app. You have $2,000, a sketchbook and one robot assistant. Draw the app, test it with simulated customers and grow a billion-dollar company from your San Francisco studio.

## Draw your first release

1. Choose **New Game**, name your founder and company, then select **Start company**.
2. Click the notebook or press **1**. Draw a wide rectangle near the top for a pastry card and a large circle lower down for **Order**. Use one stroke per shape. **G** toggles a tracing guide. **Z** undoes a stroke and **Shift+Z** redoes it.
3. Choose **Test with 100 users** and try ordering a pastry on the phone. The game scores readability, tap accuracy, thumb reach and clutter locally. Use **Tap map** to see where train passengers hit or missed. Drawing and testing are free.
4. Once 50 simulated customers can finish an order, check the projected cash balance and choose **Launch v1**. Each release takes one week.

![A hand-drawn layout and its playable bakery app](docs/sketch.jpg)

**You draw every release.** Use **Copy live layout** to revise your last sketch. A horizontal line becomes a pickup time slider. A check mark becomes a heart for favorites. **Try live app** reopens the published version. Test orders stay inside the game.

## Grow the company

The first three releases unlock markets of 20, 500 and 200,000 shops. After launching, use the phone (**2**) to pitch shops and the server rack (**3**) to add capacity. Freelance on the laptop (**4**) whenever cash runs low. Review the numbers and press **Enter** to spend a week.

Each shop pays $10 a week and adds $5,000 to your valuation. At 25 shops you cover the $250 weekly bills. Reach 200,000 shops to win. Run out of cash and the company closes.

## Delegate weekly jobs

Click the monitor or press **A**. Select a desk or press **1–3**. Pip starts idle. Hire Ember for $1,200 or Vega for $12,000. Assign one agent per job and change assignments for free.

![Assigning a weekly job in the 3D agent office](docs/agents.jpg)

| Job | What happens when you spend a week |
| --- | --- |
| Contract | Earn $150 plus $2 per existing shop. |
| Sales | Sign up to 25% more shops, rounded up, within market and server limits. |
| Hosting | Buy capacity when at least 80% full, if the market allows it and $250 will remain. |
| Idle | Pause the agent's work. |

Agents run locally under the game's rules. In the studio, drag to orbit and scroll to zoom. Press **C** to switch cameras and **Esc** to go back.

## Run and build

Open [project.godot](project.godot) in Godot 4.7.2 and press **F5**, or run these commands from this folder.

```sh
godot --headless --path . --import
godot --path .
```

For exports, install Python 3 and the matching Godot export templates. Set `GODOT` to the editor executable if it is outside your path and the standard macOS location.

```sh
python3 build.py
python3 -m http.server 5187 --bind 127.0.0.1 --directory dist
```

Open [the local game](http://127.0.0.1:5187/) in a WebGL 2 browser. For offline play, run `python3 build.py --portable` and open `dist/Solo Founder.html` directly. On macOS, `python3 build.py --macos` creates `build/Solo Founder.app` with an ad hoc signature for local play.

## Saves

**Continue** lists your companies. Each save includes the current draft, last published drawing and agent jobs. Older version 1 saves keep their progress and start with empty sketches and Pip idle.

- Desktop saves use `user://companies.json` in Godot's user data folder.
- Browsers use `localStorage` under `solo-founder.companies.v1`. Reuse the same browser, address and port. Clearing site data removes saves. Offline file storage depends on the browser and file location.

## Tests

```sh
godot --headless --path . --script res://tests/test_design.gd
godot --headless --path . --script res://tests/test_company.gd
```

For the browser test, leave the server running and use another terminal with Node.js, Playwright and Chromium installed. Set `PLAYWRIGHT_MODULE` to an existing installation if needed and `SCREENSHOTS` to a directory to capture images.

```sh
BASE_URL=http://127.0.0.1:5187 node tests/game.cjs
```

## Source guide

- [main.gd](main.gd) connects [menus](ui.gd), [company rules](company.gd) and [saves](saves.gd).
- [sketchbook.gd](sketchbook.gd) connects [drawing](sketch_pad.gd), [recognition and customer tests](design.gd) and the [playable preview](prototype.gd).
- [studio.gd](studio.gd) manages the cameras and [agent office](agent_office.gd). [Art notes](ART.md) cover the original assets.
