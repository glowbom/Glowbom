# Solo Founder

![Solo Founder overlooking San Francisco Bay at sunset](preview.jpg)

Start with $2,000 and a prototype for a bakery. From a single desk in San Francisco, build a pickup service worth $1 billion. All money in the game is fictional.

## Play

Choose **New Game** or press **N**. Name the founder and company, then select **Start company**. Click an object in the 3D studio or use a number key to preview an action for free. Press **Enter** to spend the week. Customer stories pause the clock while you choose a response.

| Key | Studio object | Action |
| --- | --- | --- |
| 1 | Monitor or keyboard | Improve the app to attract more shops per pitch. |
| 2 | Phone | Pitch the bakery, then sign more shops. |
| 3 | Server rack | Add capacity before your servers fill up. |
| 4 | Laptop | Freelance to earn cash. |

Each shop pays $10 a week and adds $5,000 to your valuation. At 25 shops, subscriptions cover your $250 weekly bills. Reach 200,000 shops to win. If cash hits zero, the company closes.

Drag to look around and scroll to zoom. Press **C** to change cameras and **Esc** to go back or open the menu. Select the stats at the top to read the company log.

## Run on desktop

Open [project.godot](project.godot) in Godot 4.7.2 and press **F5**. You can also run these commands from this folder with `godot` on your path.

```sh
godot --headless --path . --import
godot --path .
```

For a standalone Mac app, install the matching macOS export templates and run `python3 build.py --macos`. Open `build/Solo Founder.app`. This build uses an ad hoc signature for local play.

## Build and play in a browser

Install Python 3 and the Godot 4.7.2 web export templates. Set `GODOT` to the editor executable if it is outside your path and the standard macOS location.

```sh
python3 build.py
python3 -m http.server 5187 --bind 127.0.0.1 --directory dist
```

Open [the local game](http://127.0.0.1:5187/) in a WebGL 2 browser. For an offline copy, run `python3 build.py --portable` and open `dist/Solo Founder.html` directly in a modern browser.

## Saves

Choose **Continue** to resume a company. Each has its own local save.

- On desktop, Godot writes `user://companies.json` in the game's user data folder.
- Browsers use `localStorage` under `solo-founder.companies.v1`. Return with the same browser, address and port. Clearing site data removes saves. Storage for the offline file depends on your browser and file location.

## Tests

Check weekly decisions, winning campaigns, bankruptcy and save recovery with Godot.

```sh
godot --headless --path . --script res://tests/test_company.gd
```

For the optional browser test, leave the preview server running. Run this command in a second terminal with Node.js, Playwright and Chromium installed.

```sh
BASE_URL=http://127.0.0.1:5187 node tests/game.cjs
```

The test uses a fresh browser profile to check that progress survives a reload. Set `PLAYWRIGHT_MODULE` to an existing Playwright installation if needed, and `SCREENSHOTS` to a directory to capture images.

## Inside the game

- [main.gd](main.gd) connects the scene and [menus](ui.gd) to the simulation. [company.gd](company.gd) handles the weekly rules and stories. [saves.gd](saves.gd) stores each campaign.
- [studio.gd](studio.gd) handles cameras, lighting and object selection. [apartment.gd](apartment.gd), [desk.gd](desk.gd) and [founder.gd](founder.gd) build the room, workstation and animated founder in GDScript.
- [Art notes](ART.md) describe the visuals. [build.py](build.py) exports the game using [the browser shell](web/shell.html).
