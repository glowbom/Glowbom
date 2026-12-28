# Solo Founder game packs

Use a ZIP to bring a new founder, workplace or story into the game. You can
describe the changes to ChatGPT in everyday language. To try a finished
example first, import **Studio Makeover.zip** and look at the founder’s
hair and chair.

## Change how the company plays

Try **Athens Founders.zip**. Choose **Preview gameplay** to inspect a
temporary company. The arrows switch between this screen, the list of
custom activities and other sample screens. On desktop **Phone** shows
the narrow layout. **Done** returns to the pack confirmation.

Apply the pack and start a new company with $4,200. Use **Activities**
in the menu or press **J** at the desk to interview a founder. The hour
costs $35 and adds two project points. Launch a product to host meetups.
Press **G** to see the new accelerator. Reach 100 paying customers by
review day for a six-week offer of $50,000 for 5%. Meet the three mentors
and check the Demo Day requirements before booking your presentation.
The example uses the built-in view of Drama, Greece.

Try asking an agent for a small change while keeping your existing world.

> Read START_HERE.md and GAMEPLAY.txt. Give me a two-hour investor
> breakfast every Monday from day one. Make it cost $90, unlock after
> five paying customers and award three project points. Send a ZIP with
> just the manifest and gameplay changes. Tell me how to play it.

A standalone rules ZIP can contain only the manifest and edits to
`gameplay.json`, `programs.json`, `workplace.json`, `office.json`,
`presentation.json`, `publicity.json`, `appearances.json` or `career.json` plus supporting images. With an
installed pack, choose **Preview with my world** to merge those fields,
then **Apply both**. Every array supplied in the ZIP replaces a complete
list. For a change to just one member of an existing list, give the agent
that list or the current ZIP and ask it to keep the other entries.
Choosing **Apply pack** directly starts from built-in defaults.

Agents working with the source tree can check a ZIP using Godot from
`apps/solo-founder`. The validator uses the same importer as the game.
It checks structure and bounds. A playthrough still matters for pricing,
difficulty, movement and camera framing.

```sh
godot --headless --path . --script res://tools/check_pack.gd -- "dist/Athens Founders.zip"
```

## Make a pack with ChatGPT

1. Press **K** in the studio or open **Customize** from the title screen
   or pause menu.
2. Choose **Download starter ZIP** for the original templates and the
   guides. To keep a world you’ve already customized, choose **Save current
   ZIP with assets** instead. If the pack is too close to the size or file
   limits to include guides, the game exports the original ZIP. In that
   case, attach the starter too.
3. Attach the ZIP in ChatGPT. Say which pack to start from, what
   should change and what should stay. Ask for one downloadable ZIP.
4. Download the returned file. Open **Customize**, choose **Import ZIP to
   preview** and select the file without unzipping it.

### A personal interface

Set `hud` in [ui.json](../custom/ui.json) to `focused` for Project, Choose task and Team. Both layouts show your founder’s follower count. Set it to `expanded` to lay out individual task buttons. The default `auto` keeps the expanded controls for packs that already arrange the desk or pause menu. The interface preview also includes Project, Team, Company, Funding and the camera tools.

> Read UI.txt. Keep my loft and team. Use a dark navy interface with mint
> buttons and my attached font for headings. Put the camera tools on the
> left on desktop. Use a compact action bar with Sketch, Grow and Career.
> Add B for Sketch and start new companies with the clock paused. Keep
> room for the founder in the middle on mobile. Return a playable ZIP.

Start from [ui.json](../custom/ui.json). [UI.txt](../custom/UI.txt) lists
screen IDs, layout groups, types, bounds and actions. Use **Preview
interface** and try clicking a control to see its action. The preview
uses a sample company. Choose **Done** to return to the confirmation.

For an interface-only ZIP, **Preview with my world** keeps your installed
loft and replaces its UI settings. Confirm with **Apply both**. The game
validates the combined archive before showing it. An image name conflict
or an oversized pack leaves the installed copy intact. To back up the
result use **Save current ZIP with assets**. It can contain private photos.

Buttons and shortcuts use the game's approved actions and ordinary task
checks. The controls for applying, discarding and resetting a pack keep
their original style. Use **K** at the title or desk to reach them.

The interface uses the same version 1 ZIP as the scene. A future MCP tool
can produce this same archive for preview. There is no server connection
or tool execution in today's importer.

### A new home and a different lunch each day

> Set my home to Drama. On day one serve souvlaki with a freddo espresso.
> Give me a different meal each day after that. Preserve the floor, desk,
> characters and workout routine. Include all settings in the ZIP.

See [LOCATIONS.txt](../custom/LOCATIONS.txt) for city slots, framing, sky
images, editable food models and meal IDs. Leave `scene.models.meal` blank
to use a rotation. Use **L** to inspect the new view and menu. Choose
**Pack setting** to return to an imported location after a move.

### Human teammates and workspaces

> Give my next company a hybrid policy. Rename the first coworking space
> Harbor Works, set the desk rate to $20 and make the private office fit
> four people. Give the engineer a meeting about testing the signup screen.
> Keep my current founder and AI team. Return a playable ZIP.

Edit [workplace.json](../custom/workplace.json) using
[WORKPLACE.txt](../custom/WORKPLACE.txt). Choose 1–16 candidates, up to four active employees per city,
1–12 workspace brands, job duties, output, meeting effects and hybrid
days. [OFFICE.txt](../custom/OFFICE.txt) covers desks, room objects,
walking routes, cameras, lighting and appearances. Keep the order of
existing slots when changing their names or duties. Existing
salaries, lease rates and seat limits stay with a save. An opening choice
in `profile.json` can set `policy` to `remote`, `hybrid` or `office`.
Preview the menu under **Preview interface**. See the [workplace guide](workplace.md).

### Brand your headquarters and flights

> Use my transparent logo on the headquarters wall and jet. Make the sign navy with copper accents. Let me open HQ after my first launch as a solo founder. Make flights last three seconds.

Add the PNG to `images/`. Set `headquarters.logo` in [workplace.json](../custom/WORKPLACE.txt) to its ZIP path and `headquarters.min_people` to 0. Set `hq.panel_color`, `hq.accent`, `flight.color` and `flight.seconds` in [office.json](../custom/OFFICE.txt). Use 0 seconds for instant trips. The retreat's map coordinates and label live in `flight.retreat`. It uses the tropical beach scene.

Players can draw over the default choice in **People → Workspace**. A drawing belongs to a company save. Reset the drawing and choose **Use logo** to switch back to the current ZIP.

### Set the office limit

> Give each company two office slots. Make New York cost 120% of the base rent and give a staffed New York office 14% growth on office days. Keep the rest of my world intact.

Try [Two Offices](../examples/two-offices/workplace.json) or import `dist/Two Offices.zip`. Choose **Preview with my world** to combine the rule changes with an existing pack. A smaller `office_limit` preserves leases in old saves and blocks expansion until you have room. New rents use the region's `cost_pct`. Existing contracts keep their rates. Choose `office_effect` together with `skill` as described in [WORKPLACE.txt](../custom/WORKPLACE.txt).

### Move a branch and plan a team retreat

> Turn the Drama office into a Lisbon studio. Move the map pin, change the view and lunch menu, and give the four candidates Portuguese names. Let three hires across two cities unlock a beach day for $200 plus $50 per hire. Keep the other offices intact.

Reuse one of the nine city IDs in `locations.json` and `workplace.json`.
In `workplace.json`, edit `regions` for map coordinates, names, portraits and
skill bonuses. In `office.json`, edit `regional_staff` for 3D appearances
and `gatherings` for event rules, dialogue, props and rewards.
[WORKPLACE.txt](../custom/WORKPLACE.txt) and [OFFICE.txt](../custom/OFFICE.txt)
include example edits. Check the result under **People → World → Events**.

### Design the commute and after-work gym

> Keep my current city. Have my founder say “I’m off to meet the team!” and drive a teal car for 20 minutes to work. Make outdoor lunches the default and name the café Olive Grove. Add a lantern to the gym, keep the mat clear and write two lines about customer interviews for coffee with the designer.

Edit `office.json` under `journey`. Set `transport` to `car` or `tram` and use `departure_line` for the founder’s words. The `car` section accepts a name, paint color and 3D objects. See [OFFICE.txt](../custom/OFFICE.txt) for the doorway dimensions, destinations, travel times and chat lines. Set the workday and break lengths in `gameplay.json`. [Try an office day](workplace.md#an-office-day) to see the changes. A saved company keeps its existing lunch and commute selections until the player changes them.

### Candidate photos, skills and product outcomes

> Give my designer the attached headshot. Set design to 90 and customer success to 75. For my ride app, count requesting the first ride as activation. Make customer care a little more effective at earning upgrades. Keep the other candidates and show me what to check in Metrics.

Include the photo in `images/` and reference it in the candidate's `portrait`. In [workplace.json](../custom/WORKPLACE.txt), use `skills.engineering`, `skills.design`, `skills.growth` and `skills.success` from 0 to 100. Omitted skills follow that role’s default profile. In [startups.json](../custom/STORY.txt), set `first_action` on the chosen project. Edit the `metrics` weights in [gameplay.json](../custom/GAMEPLAY.txt). For example, `{"metrics":{"success_expansion":9}}` gives 100 customer success points a nine-point upgrade bonus.

**Preview interface** includes a sample Metrics panel. After applying a ZIP, try **People → Hire** and **Y** to compare projected changes with [actual results after sleep](product-metrics.md). Older trial groups keep their original purchase intent. The optional `metrics` UI action opens the report.

### Accelerator offers and office hours

> Rename the fellowship Harbor Table. Use a teal sign, offer $3,200 for
> 5% over five days and make the first lesson about testing the smallest
> useful feature. Keep my other programs, founder and office intact.

Edit [programs.json](../custom/programs.json) using [PROGRAMS.txt](../custom/PROGRAMS.txt).
Define admissions, check size, equity, mentors, lessons, session rewards
and the timing and effects of Demo Day. The [presentation guide](../custom/PRESENTATION.txt)
covers the acceptance photo and 3D stage. You can put the `programs` action in a shortcut or toolbar slot in
`ui.json`. Applications keep the terms and lessons from the day you apply.
To check new settings without changing a save, open **Preview interface**
and page to **Programs**.

### Buyer offers, people and the night transition

> Give me two potential buyers and five local founders to meet after an
> exit. Write a realistic question for each pitch. Make their answers give
> me clues about whether customers come back. Make offers last five days.

See [CAREER.txt](../custom/CAREER.txt) for the editable terms, founder
conversations, fund size and timing. Existing investments retain their terms.
In `story.json`, `night.title` and `night.sleep` label the evening actions.
The black screen uses `night.morning` and `night.subtitle`. You can include
`{day}` and `{location}` in either line.

### A different haircut and chair

![The bob and brass-trimmed velvet chair in the studio](velvet-chair.jpg)

> Read START_HERE.md in the starter ZIP. Give my founder a chin-length
> auburn bob and a deep green velvet chair. Start with woman_bob.json and
> velvet_chair.json. Keep the founder’s face, outfit and desk. Change the
> actual 3D models and include their full files in one playable ZIP.

### A new workout

> Read START_HERE.md and ANIMATIONS.txt. Give my founder alternating
> pull-ups and dance breaks. Include the pull-up bar and line up both
> hands with it. Make the team nod during meetings. Keep the studio and
> story intact and return one playable ZIP.

### A move to another place

> Start from my current pack and use the starter ZIP for guidance. Move my
> studio to Syros, overlooking Ermoupoli harbour. Give me a pita with feta,
> tomato and olives for lunch. Put a model sailboat on the desk. Let me
> choose between matching ferry passengers for shared rides and helping a
> bakery manage the morning rush. Keep my team and return one playable ZIP.

For a recreation of your office, attach a reference photo or video and give
one known measurement, such as desk width. Ask ChatGPT to build the furniture
as 3D pieces and leave the source footage out of the ZIP. Only share files
you’re comfortable sending. The game doesn’t upload anything to chat.

## Preview, apply or go back

**Look around** opens the cameras. Drag to rotate and scroll to zoom.
Press **C** or **→** or tap the camera button to cycle through the studio,
desk, bay, three offices, founder, lunch, workout and bedroom. Check the
hair from several angles, the seating position and the food in the
founder’s hands. These views leave the game clock paused.

**Preview animations** appears for packs with playable sequences in either room.
Try **Motion Studio.zip**. Use **Space** to pause or play, drag the timeline
or press **←** and **→** to inspect a pose, and press **N** or **C** for
the next sequence. Drag outside the controls to orbit. **Done** or **Esc**
returns to the pack preview. The player stages a temporary job or meeting for
team clips. Your actual hires and job assignments stay unchanged.

![Aegean Studio lunch with a custom handheld pita](greek-lunch.jpg)

Return with **Preview** and choose **Apply pack** or **Discard preview**.
An invalid import or discarded preview leaves your previous pack in place.
If the game rejects the ZIP, give ChatGPT the file and the exact error
message. For a visual revision, include a screenshot of the detail you’d
like to change. To clear the whole pack, choose **Restore original game**
and confirm **Restore original**.

Applying a pack changes the world, team and dialogue across saves on this
device. Opening questions, names and startup defaults apply to new companies.
Existing companies keep their names, cash, time, work and progress.
A job already in progress keeps its booked duration and financial terms.
New jobs, overnight forecasts and future investor reviews use the new
rules. Signed deals and submitted program terms stay with the save. The game
stores the active ZIP separately from company saves in browser local storage
or `user://custom-pack.zip` on desktop. If storage is unavailable or full,
save a copy before closing. Review it before sharing. It includes unused
assets and any personal photos in the pack.

## Ready-made ZIPs

Run `python3 build.py --packs-only` in the game directory to create these
archives in `dist/`. Each ZIP includes instructions for follow-up edits in
chat. The links below open the editable source folders.

| ZIP | What to try |
| --- | --- |
| [Solo Founder Starter.zip](../custom/) | Original settings, guides, editable models and animation clips |
| [Athens Founders.zip](../examples/athens/) | New tasks, a hybrid schedule, a custom sketch challenge, five candidates and a six-week accelerator |
| [Launch Week.zip](../examples/launch-week/) | A day-one demo dinner, a creator repost challenge and a smaller independent fund |
| [Midnight Studio.zip](../examples/interface/) | A compact task bar, left camera tools, new typography, city button and shortcuts |
| [Studio Makeover.zip](../examples/makeover/) | A founder with a bob haircut and a velvet chair |
| [Motion Studio.zip](../examples/motion/) | Six workouts, a brisk walk, a nod during meetings and a swinging lantern |
| [Cat Founder.zip](../examples/cat/) | A tabby founder with a moving tail |
| [Dragon Founder.zip](../examples/dragon/) | A dragon founder and a cat at Pulse’s desk |
| [First Light.zip](../examples/atelier/) | A Copenhagen atelier with oak furniture, paper lanterns and a potter’s first sale |
| [Aegean Studio.zip](../examples/greece/) | A harbour view on Syros, olive trees, a model boat, a pita lunch and two ferry stories |
| [Tokyo After Hours.zip](../examples/tokyo/) | A night skyline and a choice between a shared ride home and a concert film |

## How the ZIP fits together

This section is for people editing files themselves or checking a returned
pack. Every import starts from the original game. Missing fields keep their
defaults, nested objects merge by key and arrays replace whole lists.

### Founder and chair

Put `manifest.json` at the root of the ZIP. Use a name of 1–60 characters
and keep the format and numeric version.

```json
{"format":"solo-founder","version":1,"name":"Studio Makeover"}
```

Add `scene.json` alongside the manifest. The makeover uses these two models.

```json
{
  "models": {
    "founder": "models/woman_bob.json",
    "chair": "models/velvet_chair.json"
  }
}
```

Copy those two files from the starter into the ZIP’s `models/` folder.
Built-in templates also work by name. Including the copies makes the pack
editable on its own. Each model file holds a complete `parts` array.
To recolor the hair, change `color` on the woman model’s parts labelled
`"group":"hair"`. This optional label helps identify related pieces.
Use up to 32 ASCII letters, digits and underscores, starting with a letter
or underscore. Chair labels include `upholstery`, `trim`, `base` and `casters`.
Keep the `joint` values so the hair moves with the head.

For a new desk finish, copy `models/desk.json`, change the desired colors
and `roughness` in its parts, and set `"desk":"models/desk.json"` inside
`scene.json`’s `models` object. Every slot using that file shares the change.
Use a separate filename for a variant. An empty string restores a slot’s
original appearance. `"none"` hides a furniture item.

### Other characters and meals

This alternative `scene.json` gives the founder a blue hoodie and a pita
for lunch. Include `models/woman.json` and `models/greek_lunch.json`.

```json
{
  "models": {"founder":"models/woman.json","meal":"models/greek_lunch.json"},
  "founder": {"hoodie":"#205B9A"}
}
```

To put a dragon at Pulse’s desk and in meetings, include `models/dragon.json`
and use this `team.json`. A portrait changes the photo or badge. The model
controls the moving character.

```json
{"members":{"pulse":{"model":"models/dragon.json"}}}
```

### Add a new decoration

To replace the right-hand stack of books with a shelf and a blue ceramic
sphere, create `models/shelf.json` in the ZIP.

```json
{
  "parts": [
    {"shape":"box","position":[-0.13,0.05,0],"size":[0.02,0.10,0.16],"color":"#9F643D"},
    {"shape":"box","position":[0.13,0.05,0],"size":[0.02,0.10,0.16],"color":"#9F643D"},
    {"shape":"box","position":[0,0.11,0],"size":[0.34,0.02,0.18],"color":"#D5A26F"},
    {"shape":"sphere","group":"orb","position":[0,0.18,0],"size":[0.12,0.12,0.12],"color":"#20589B","roughness":0.22}
  ]
}
```

Place it with this `scene.json`. If you’re adding to an existing pack, keep
the other model selections and include the existing `objects` entries too.

```json
{
  "models": {"books_right":"none"},
  "objects": [
    {"room":"studio","model":"models/shelf.json","position":[1.2,0.74,-0.5]}
  ]
}
```

Each object takes a `room` (`studio` or `office`), a `model` path and a
`position` in metres. Optional `rotation` uses degrees and `scale` defaults
to `[1,1,1]`. Office objects appear in all three team rooms. X goes right,
Y up and negative Z toward the main window. The shelf uses room coordinates.
Each board is positioned relative to the shelf. Keep decorations clear
of cameras and walking paths. In **Walk** mode the founder routes around
the resting shapes of solid studio objects. Moving a decoration during an
animation leaves its original footprint in place. The scheduled routines
still use fixed paths. Keep the workstations and their click targets aligned.

Leave the floor clear at the desk, the workout anchor, the table at
`[1.65,0,2.35]`, the edge of the bed at `[-0.98,0,1.96]` and the restroom
door at `[0.34,0,2.98]`. Try **Walk → Go to → Wander** to check the layout.

### Animate characters and objects

Put `animations.json` beside the manifest. The starter’s [clip library](../custom/animations.json)
includes movements you can select by name. This example alternates dance
and push-ups, adds a nod in meetings and lifts the shelf’s blue sphere
five centimetres before lowering it. The `orb` group moves with the clip.
Keep the shelf first in the `scene.json` objects list.

```json
{
  "bindings": {
    "founder.exercise": ["dance", "push_ups"],
    "agents.meeting": "nod"
  },
  "clips": {
    "float_orb": {
      "seconds": 4,
      "keys": [
        {"t":0, "position":[0,0,0]},
        {"t":0.5, "position":[0,0.05,0]},
        {"t":1, "position":[0,0,0]}
      ]
    }
  },
  "objects": [{"target":"objects.0", "group":"orb", "clip":"float_orb"}]
}
```

- **Characters** use event names. `agent.pulse.meeting` overrides
  `agents.meeting` for Pulse. Only `founder.exercise` takes a list, with
  up to 16 clips cycling by game day. A single name repeats every day.
  For bar exercises, set `models.gym` in `scene.json` to
  `models/pullup_bar.json` as in [Motion Studio](../examples/motion/scene.json).
- **Objects** target a furniture slot with a JSON model, a model path for
  all its copies, or a placement such as `objects.0` for the first entry.
  Omit `group` to move the whole model. Set `pivot` in local metres and
  optional `event` to restrict motion to an activity such as lunch. Each
  object or group accepts one track. Simple `scene.props` stay static.
- **Timing** runs from `t=0` to `t=1`. Object offsets use metres and
  rotations use degrees. Keep character and object channels in separate
  clips. Scheduled breaks follow the game clock, and walking follows the
  character’s stride. Changing a clip’s length leaves task times and
  rewards intact. Check reach and clearance against the fixed skeleton.

When adapting a pack, keep the other bindings and object tracks you want.
The game adds custom clips to the library by name. A matching name replaces
the entire clip. See [ANIMATIONS.txt](../custom/ANIMATIONS.txt) for channels
and event names.

### File reference

| Optional file | What it controls |
| --- | --- |
| [profile.json](../custom/profile.json) | Founder, company, location, photo, default project and up to three opening questions |
| [team.json](../custom/team.json) | Office labels, names, roles, tools, portraits and 3D characters via `members.pulse.model` and the other teammate IDs |
| [scene.json](../custom/scene.json) | Skyline, lighting, clothes, desk items, layout, models, placed objects and simple props |
| [locations.json](../custom/locations.json) | Default city, names, window views, framing and daily food and drink pairings |
| [career.json](../custom/career.json) | Buyers, deadlines, listing terms, conversations, independent and LP funds, office leases and staff |
| [publicity.json](../custom/publicity.json) | Five channels, posting tips, discovery, fatigue, reposts, trials, turnout and introductions. [Editing guide](../custom/PUBLICITY.txt) |
| [appearances.json](../custom/appearances.json) | Founder and company templates for admissions, launches, updates, reposts and Demo Day. Also meeting titles, stage props, scene timing, guests, event prices and responses. [Editing guide](../custom/APPEARANCES.txt) |
| [gameplay.json](../custom/gameplay.json) | Schedule, costs, sketch requirements, agent output, audience, fundraising and custom timed tasks |
| [workplace.json](../custom/workplace.json) | Office limit, local rent and benefits, map pins, candidates, leases, HQ logo, work policy, duties, pay and meetings |
| [office.json](../custom/office.json) | 3D offices and HQ, regional staff, cameras, lighting, commute, flights and events |
| [presentation.json](../custom/presentation.json) | Badges, team photos, poses, rooftop props and Demo Day |
| [programs.json](../custom/programs.json) | Accelerator requirements, funding, mentoring and Demo Day rules. See [PROGRAMS.txt](../custom/PROGRAMS.txt). |
| [ui.json](../custom/ui.json) | Fonts, palette, title, controls, layouts, menus, shortcuts and startup preferences |
| `fonts/name.ttf` or `fonts/name.otf` | Optional local fonts for body text, headings and individual controls |
| [animations.json](../custom/animations.json) | Keyframes, character events and moving furniture or decorations |
| [ventures.json](../custom/VENTURES.txt) | AI cards, art, pitches, brainstorm groups, conversations, reviews, six drawing briefs, demo labels and four customer decisions per venture |
| [scenarios.json](../custom/SCENARIOS.txt) | Numeric behavior, sample inputs and feedback for eight playable phone prototypes |
| [business.json](../custom/business.json) | Opening order, pricing, delivery costs, first deals, growth and expansion actions, demand bonuses and pay-as-you-grow costs |
| [requests.json](../custom/REQUESTS.txt) | Investor rotation, deadlines, briefs, grant amounts and qualifying release scores |
| [startups.json](../custom/startups.json) | Classic startup cards, artwork, pitches, ideas, customer needs and markets |
| [campaigns.json](../custom/campaigns.json) | Per-company funding, narration, day-one goals, optional contracts and their outcomes. See [CAMPAIGNS.txt](../custom/CAMPAIGNS.txt). |
| [story.json](../custom/story.json) | Prologue, 32 customer decisions, meeting dialogue, evening review and next-day titles |
| [models/name.json](../custom/models/) | Complete geometry for a character, piece of furniture or decoration |
| `images/name.jpg` or `images/name.png` | A local picture for an icon, skyline, portrait, startup or model texture |

To customize one growth decision, try this prompt with the starter ZIP.

> Read VENTURES.txt and UI.txt. Keep my focused desk. Make the film studio host evening premieres. Set its growth action to “Host a premiere” and give it 50% extra demand after 17:00. Offer extra seats at $20 each when the screenings fill up. Update the customer story and task descriptions to match. Leave the other companies as they are.

Set `terms.cinema.actions` in [business.json](../custom/business.json) for the rules and edit [ventures.json](../custom/ventures.json) for the customer text. Classic ideas use `classic.<id>` in the same business file and [story.json](../custom/story.json) for their choices. The engine keeps the action IDs `pitch` and `scale` so shortcuts and saved jobs still work.

For example, ask a coding agent to make the model lab a better place to learn. Have it change the patch tests and their pass counts in `scenarios.json`, update labels and the first customer’s brief in `ventures.json`, lower the compute cost in `business.json`, and give that customer a deadline in `requests.json`. The same validated JSON can be used by a future MCP tool. The game currently imports ZIPs locally.

Keep startup and teammate IDs unchanged. They connect to phone interactions
and saved jobs. Packs use a fixed vocabulary of controls and outcomes.
The engine handles gesture recognition, phone app logic, cap table math,
the $1B milestone and save compatibility. New executable logic needs a
source change. ZIPs contain data only. No MCP server is required or bundled.

## Limits and reference

- **ZIP** — Stored or deflated ZIP32, up to 3 MiB compressed and 6 MiB
  expanded. Use one root manifest or one wrapping folder. Up to 144 entries,
  3 MiB per file and 256 KiB per UTF-8 document or model file.
  Omit passwords, archive comments, executable permissions and duplicate
  paths. Only supported documents, model JSON, fonts and images are accepted.
- **Fonts** — Up to two single-face outline fonts, 1 MiB each. Include
  any required notices in `fonts/OFL.txt`, `fonts/LICENSE.txt` or a file
  such as `fonts/Headline-OFL.txt`. Use trusted fonts you can redistribute.
- **Images** — Up to 48 static PNG or JPEG files directly in `images/`.
  Limit each to 4096 × 2048 and all pictures to 16,777,216 pixels combined.
  Use simple ASCII names and match paths exactly.
- **Models** — Files directly in `models/` use 1–64 ASCII letters, numbers,
  underscores or hyphens before `.json`. Use 1–256 parts per file and up to
  6,144 instantiated parts overall. Each office workstation repeats 12 times.
  Characters need `body` and `head` joints, positions within ±1.5 m and
  dimensions of 0.001–2 m. Furniture uses `root`, positions within ±12 m
  and dimensions of 0.001–16 m.
- **Geometry** — Choose box, sphere, cylinder, cone, capsule or triangle
  mesh. Each part needs shape, center position, full size and color. Use
  3–1,024 vertices and 1–2,048 triangles per custom mesh, up to 8,192
  triangles per model. Textures use included images.
- **Placement** — Up to 64 entries in `scene.objects` plus 32 simple
  `scene.props`. Position components range from −12 to 12 metres for placed
  objects, rotations from −360 to 360 degrees and scale from 0.01 to 4.
- **Animation** — Up to 64 clips including the library, 128 character
  bindings and 64 object tracks. Use 2–128 keys per clip in strictly
  increasing time order, 0.2–120 seconds and 1–16 whole cycles.

The starter includes [START_HERE.md](../custom/START_HERE.txt),
[MODELS.txt](../custom/MODELS.txt), [ANIMATIONS.txt](../custom/ANIMATIONS.txt),
[CHARACTERS.txt](../custom/CHARACTERS.txt), [FURNITURE.txt](../custom/FURNITURE.txt),
[SCENE.txt](../custom/SCENE.txt), [STORY.txt](../custom/STORY.txt),
[LOCATIONS.txt](../custom/LOCATIONS.txt), [CAREER.txt](../custom/CAREER.txt),
[GAMEPLAY.txt](../custom/GAMEPLAY.txt), [WORKPLACE.txt](../custom/WORKPLACE.txt),
[OFFICE.txt](../custom/OFFICE.txt), [PROGRAMS.txt](../custom/PROGRAMS.txt),
[PRESENTATION.txt](../custom/PRESENTATION.txt) and [UI.txt](../custom/UI.txt).
These guides cover joint positions, furniture dimensions, valid settings
and text limits. You can omit them from a finished pack.
