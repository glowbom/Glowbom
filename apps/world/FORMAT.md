# World setup

Return a ZIP containing one UTF-8 file called world.json at the root. Use Store or Deflate. Limit the document to 256 KiB and the ZIP to 512 KiB. Import ZIP opens a preview. Save as copy starts a new walk. Cancel restores the previous one.

Use [starter.json](starter.json) or [example.json](example.json) as a complete example. Keep app set to world and version set to 1. Only change fields inside config. Keep other settings as supplied.

- title names the game. district names the area.
- landmarks has exactly three names in order, for the fort, bridge and hilltop. Use 1 to 32 characters for each name, title and district. Keep them on one line with no leading whitespace.
- time is day, sunset or rain. Rain sets the scene at night.
- sky, water, jacket and theme.accent use six-digit colors like #027c70. Light accents use a darker fallback for white button text.
- buildings is a list of four six-digit colors for the buildings along the route.

Do not add code, media, links, player positions or progress. Use the separate Godot project to change the trail, movement, landmarks and game rules.
