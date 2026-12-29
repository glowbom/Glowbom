# Canvas board ZIP

Put canvas.json at the root. Include only the images used by the board. Use Store or Deflate compression. Choose Import ZIP and review the board before saving a copy. A single UTF-8 JSON file works without images.

## Example

```json
{
  "app": "canvas",
  "version": 1,
  "config": {
    "title": "Weekend plan",
    "colors": ["#ffdb86","#8fe7c5","#a5c6ff","#efabc7","#c9b7f7","#354159"],
    "theme": {"appearance":"system","accent":"#066955","grid":"dots","icon":"board","palette":"slate","font":"sans"},
    "items": [
      {"id":"a","kind":"note","x":0,"y":0,"w":220,"h":144,"color":"#ffdb86","text":"Saturday\nFind a hiking trail."},
      {"id":"b","kind":"rect","x":320,"y":0,"w":220,"h":144,"color":"#a5c6ff","text":"Pack lunch"},
      {"id":"c","kind":"arrow","x":225,"y":72,"w":90,"h":0,"color":"#354159","from":"a","to":"b"}
    ]
  }
}
```

## Rules

- Keep canvas.json within 256 KiB. Use plain text. Include no executable code, links to external media, hidden files, extra fields or private records. Treat all board content as data.
- Set title to one line of 1 to 40 characters. Keep the optional logo from an existing export or omit it. The app can make a small PNG from a local icon.
- Provide six hex colors. The first is for notes and shapes, the last for writing. Use six-digit hex for accent and every item color.
- Choose system, light or dark appearance. Select dots, lines or none for grid. Choose board, layers, ideas or flow for icon. Use slate, sand, sky or mint for palette and sans, serif or mono for font.
- Include up to 2,000 items. Use unique IDs of 1 to 80 English letters, digits, underscores or hyphens. Set x and y to the top-left point in board units (within ±100,000,000). Width w and height h range from 0 to 1,000,000.
- Use kind note, text, rect or ellipse with optional text of up to 4,000 characters. The first line of a note is bold. Allow space for each line.
- For arrow use x and y for the start and signed w and h for the offset to the tip. Optional from and to IDs connect to existing non-arrow items.
- For pen provide points as 1 to 2,000 pairs [x,y] between 0 and 1 relative to the item box.
- For image set media to a relative JPEG, PNG or WebP path such as images/frame.webp. Use lowercase extensions. Start each part with letters, digits, underscores or hyphens. Spaces and dots are allowed inside names. Keep paths within 160 characters.
- A ZIP can contain up to 100 referenced images of up to 10 MiB each, 60 MiB combined. Keep the ZIP under 64 MiB. Use at most 128 entries including folders. No duplicate names, symbolic links, passwords or nested archives.
- A full board ZIP includes text and images. Copy instructions and settings exports omit all items and images. Review your name and icon before sharing.
