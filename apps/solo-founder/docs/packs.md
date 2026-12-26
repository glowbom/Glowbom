# Solo Founder game packs

A pack is a ZIP containing a manifest, your changes and optional images. Try
[Tokyo After Hours](../examples/tokyo/) or start from [the templates](../custom/).
Run `python3 build.py --packs-only` in the game directory to create both ZIPs.
The game also makes the starter ZIP from the same files.

## Your first edit

Unzip the starter. Keep the original templates in a separate folder for
reference. To make a small pack you only need two files.

**manifest.json**

```json
{"format":"solo-founder","version":1,"name":"Morning shift"}
```

**profile.json**

```json
{
  "founder": "Avery",
  "location": "Vancouver, Canada",
  "startup": "orbit",
  "questions": [{
    "prompt": "What do you see from the window?",
    "choices": [
      {"label": "Smoke over the mountains", "startup": "orbit"},
      {"label": "The first bus arriving", "startup": "rides"}
    ]
  }]
}
```

Select both files and compress them together. Choose **Customize** and
**Import ZIP to preview**. Apply it and start a new company. Your answer
selects a startup card. The founder and company are still editable.

To change the actual view, add a wide picture at `images/view.jpg` and a
`scene.json` containing `{"sky":"images/view.jpg"}`. For a portrait, add a
centered photo at `images/me.jpg` and set `"portrait":"images/me.jpg"` in
`profile.json`. It appears in the preview, opening questions and a desk frame.
The photo doesn't change the 3D face.

## What can change

| File | What it controls |
| --- | --- |
| [profile.json](../custom/profile.json) | Founder, company, location, photo, default project and up to three questions with choices |
| [team.json](../custom/team.json) | Three office labels and twelve teammates' names, roles, tools, host descriptions and portraits |
| [scene.json](../custom/scene.json) | Skyline, lighting, clothes, desk items, palms, wide and portrait office layouts, and up to 32 decorative shapes |
| [startups.json](../custom/startups.json) | Eight startup cards, artwork, pitches, brainstorm ideas, customer needs and market descriptions |
| [story.json](../custom/story.json) | Opening scenes, 32 customer decisions, meeting introductions, replies and conversations |

Each import starts from the original game. Missing fields keep their built-in
values. Dictionaries merge by key and arrays replace whole lists. To build
on an existing pack, save the current ZIP and edit that copy. It may contain
personal photos. The three guides in the clean starter are
[START_HERE.md](../custom/START_HERE.txt), [SCENE.txt](../custom/SCENE.txt)
and [STORY.txt](../custom/STORY.txt). They include the supported ranges,
character limits and examples. The game ignores their contents on import.

Keep the same teammate and startup IDs. They map to saved job slots, phone
interactions and game rules. Sketch recognition, rewards, financing terms
and the goal stay in the game code. Layout checks reject blocked meeting
routes. Keep decorative props out of walkways because they have no collision.
The importer accepts primitive shapes and static images. It doesn't load
external models, scripts, remote URLs or other Godot projects.

## ZIP requirements

Use a standard stored or deflated ZIP32 archive with a single manifest at the
root or inside one enclosing folder. Use short ASCII filenames, no executable
attributes, password or archive comment. Only the documents above, the
manifest and pictures directly inside `images/` are supported. Use static PNG
or JPEG, up to 4096 × 2048 pixels per picture and 16,777,216 pixels in total.
The ZIP may contain up to 24 images and 64 entries. Keep each document under
256 KiB, each file within 3 MiB, the ZIP within 3 MiB and the expanded contents
within 6 MiB. A small JPEG works well for most portraits.

The game checks the ZIP structure and file sizes, decodes pictures and
validates all sections before it shows a preview. Discarding restores the
previous settings. Applying stores the original ZIP locally. Exporting the
current pack includes everything in that archive, even unused pictures.
An invalid import leaves your previous world and saves in place.

## Integrations

The versioned ZIP is the interchange format. A future Glowbom MCP tool
could generate the same files and hand the archive to the existing validator
and preview. This release has no remote connection, credentials or automatic
uploads.
