# Solo Founder game packs

Use a ZIP to bring a new founder, workplace or story into the game. You can
describe the changes to ChatGPT in everyday language. To try a finished
example first, import **Studio Makeover.zip** and look at the founder’s
hair and chair.

## Make a pack with ChatGPT

1. Press **K** in the studio or open **Customize** from the title screen
   or pause menu.
2. Choose **Download starter ZIP** for the original templates and six
   guides. To keep a world you’ve already customized, choose **Save current
   ZIP with assets** instead. If the pack is too close to the size or file
   limits to include guides, the game exports the original ZIP. In that
   case, attach the starter too.
3. Attach the ZIP in ChatGPT. Say which pack to start from, what
   should change and what should stay. Ask for one downloadable ZIP.
4. Download the returned file. Open **Customize**, choose **Import ZIP to
   preview** and select the file without unzipping it.

### A different haircut and chair

![The bob and brass-trimmed velvet chair in the studio](velvet-chair.jpg)

> Read START_HERE.md in the starter ZIP. Give my founder a chin-length
> auburn bob and a deep green velvet chair. Start with woman_bob.json and
> velvet_chair.json. Keep the founder’s face, outfit and desk. Change the
> actual 3D models and include their full files in one playable ZIP.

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

![Aegean Studio lunch with a custom handheld pita](greek-lunch.jpg)

Return with **Preview** and choose **Apply pack** or **Discard preview**.
An invalid import or discarded preview leaves your previous pack in place.
If the game rejects the ZIP, give ChatGPT the file and the exact error
message. For a visual revision, include a screenshot of the detail you’d
like to change. To clear the whole pack, choose **Restore original game**
and confirm **Restore original**.

Applying a pack changes the world, team and dialogue across saves on this
device. Opening questions, names and startup defaults apply to new companies.
Existing companies keep their names, cash, time, work and progress. The game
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
| [Solo Founder Starter.zip](../custom/) | Original settings, six guides and editable models |
| [Studio Makeover.zip](../examples/makeover/) | A founder with a bob haircut and a velvet chair |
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
    {"shape":"sphere","position":[0,0.18,0],"size":[0.12,0.12,0.12],"color":"#20589B","roughness":0.22}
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
of cameras and walking paths. They have no collision. Existing click targets
stay in their original places.

### File reference

| Optional file | What it controls |
| --- | --- |
| [profile.json](../custom/profile.json) | Founder, company, location, photo, default project and up to three opening questions |
| [team.json](../custom/team.json) | Office labels, names, roles, tools, portraits and 3D characters via `members.pulse.model` and the other teammate IDs |
| [scene.json](../custom/scene.json) | Skyline, lighting, clothes, desk items, layout, models, placed objects and simple props |
| [startups.json](../custom/startups.json) | Eight startup cards, artwork, pitches, ideas, customer needs and markets |
| [story.json](../custom/story.json) | Prologue, 32 customer decisions and meeting dialogue |
| [models/name.json](../custom/models/) | Complete geometry for a character, piece of furniture or decoration |
| `images/name.jpg` or `images/name.png` | A local image for `scene.sky`, `profile.portrait`, a teammate, a startup or a part’s `texture` |

Keep startup and teammate IDs unchanged. They connect to phone interactions
and saved jobs. Sketch recognition, rewards, financing and the goal stay in
the game code.

## Limits and reference

- **ZIP** — Stored or deflated ZIP32, up to 3 MiB compressed and 6 MiB
  expanded. Use one root manifest or one wrapping folder. Up to 64 entries,
  3 MiB per file and 256 KiB per UTF-8 document or model file.
  Omit passwords, archive comments, executable permissions and duplicate
  paths. Only supported documents, model JSON and images are accepted.
- **Images** — Up to 24 static PNG or JPEG files directly in `images/`.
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

The starter includes [START_HERE.md](../custom/START_HERE.txt),
[MODELS.txt](../custom/MODELS.txt),
[CHARACTERS.txt](../custom/CHARACTERS.txt), [FURNITURE.txt](../custom/FURNITURE.txt),
[SCENE.txt](../custom/SCENE.txt) and [STORY.txt](../custom/STORY.txt).
These guides cover joint positions, furniture dimensions, valid settings
and text limits. You can omit them from a finished pack.
