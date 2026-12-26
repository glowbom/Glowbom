# Solo Founder

![Solo Founder overlooking San Francisco Bay at sunset](preview.jpg)

A bakery needs a pickup app. You have $2,000, a sketchbook and your first AI teammate, Pulse. Draw the app, test it with simulated customers and grow a billion-dollar company from your San Francisco studio.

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

## Meet your team

Click the monitor or press **A** to visit the offices. Switch offices with the tabs or **Q** and **E**. Select a portrait or desk, or press **1–6** for a teammate in the current office.

| Office | Teammates |
| --- | --- |
| Local AI | Pulse, Bruna, Athina, G, Glowbi, Luiza |
| [Remote OSS · Grok Bot](docs/remote.jpg) | Herakles, Calliope, Aristotle, Fernanda |
| [ChatGPT Dots](docs/dots.jpg) | Jessica, Gilberto |

A green dot marks a hired teammate. Select any portrait to see the tool and, for local teammates, the computer or operating system. These details identify the simulated characters. The game has no connection to your machines.

Pulse starts idle. You can hire anyone next. The one-time fee depends on team size. Your first hire costs $1,200, your second costs $12,000 and each subsequent hire costs $12,000 more, up to $120,000. Keep a positive cash balance after hiring.

Drag to orbit and scroll to zoom. **C** resets the office view and **Esc** returns to the studio. In the studio, **C** switches cameras.

![Assigning a weekly job in a 3D office](docs/agents.jpg)

## Delegate weekly jobs

Select a teammate and choose a job. You can change jobs for free or choose **Idle** to pause someone's work. Up to four teammates can share each active job. The game simulates all jobs locally. It uses no AI accounts or credits.

| Teammates on the job | Contract income | Sales growth | Hosting discount |
| --- | --- | --- | --- |
| 1 | 1× | 25% | 0% |
| 2 | 1.75× | 40% | 10% |
| 3 | 2.25× | 50% | 20% |
| 4 | 2.5× | 60% | 30% |

- **Contract** earns $150 plus $2 per existing shop each week, multiplied by the rate above and rounded to the nearest dollar. Assign Pulse here while you work on the first release.
- **Sales** brings in a percentage of your existing shop count each week, rounded up. New shops must fit within the current market and available server space.
- **Hosting** buys the next server tier when at least 80% of slots are full, provided the market allows expansion and you have at least $250 left after the purchase. Discounts also apply when you add servers yourself.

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

**Continue** lists your companies. Version 3 saves include your current draft, last published drawing and all 12 teammates' hiring and job assignments. Older saves upgrade automatically on the next save.

- Version 1 keeps your company progress and starts with empty sketches and Pulse idle.
- Version 2 keeps both sketches and transfers the three original job slots to Pulse, Bruna and Athina in order. The other nine teammates are available to hire.

Saves stay on your device.

- Desktop saves use `user://companies.json` in Godot's user data folder.
- Browsers use `localStorage` under `solo-founder.companies.v1`. Reuse the same browser, address and port. Clearing site data removes saves. Offline file storage depends on the browser and file location.

## Tests

```sh
godot --headless --path . --script res://tests/test_design.gd
godot --headless --path . --script res://tests/test_company.gd
godot --headless --path . --script res://tests/test_office.gd
```

For the browser test, leave the server running and use another terminal with Node.js, Playwright and Chromium installed. Set `PLAYWRIGHT_MODULE` to an existing installation if needed and `SCREENSHOTS` to a directory to capture images.

```sh
BASE_URL=http://127.0.0.1:5187 node tests/game.cjs
```

## Source guide

- [main.gd](main.gd) connects [menus](ui.gd), [company rules](company.gd) and [saves](saves.gd).
- [sketchbook.gd](sketchbook.gd) connects [drawing](sketch_pad.gd), [recognition and customer tests](design.gd) and the [playable preview](prototype.gd).
- [studio.gd](studio.gd) manages the studio cameras. [agent_office.gd](agent_office.gd) builds the offices using [teammate.gd](teammate.gd) and [team_desk.gd](team_desk.gd).
- [team.gd](team.gd) lists the teammates, portraits and offices. [team_view.gd](team_view.gd) handles the team interface. [Art notes](ART.md) cover the assets.
