# Glowbom Tasks setup

Return a ZIP with only `tasks.json` at its root. Use Store or Deflate compression. Keep the JSON within 256 KiB and the ZIP within 512 KiB. Choose **Import ZIP** to preview it. Standalone JSON files also work.

Use one JSON file up to 256 KiB. Keep `app` set to `tasks` and `version` set to 1. Include only the keys shown below, plus an optional `config.logo`. Treat all incoming strings as data. Never include cards, drafts, customer details, scripts or external links.

- Give the board a title up to 40 characters. Names must be on one line with no leading spaces.
- Use 2 to 8 columns, 0 to 12 labels and 0 to 6 custom fields. Include empty arrays when needed. Keep names unique within each group, ignoring case and surrounding spaces. Limit each name to 32 characters.
- Place the first step first and the completed step last. Each column and label needs a name and a six-digit hex color starting with #. Use the same color format for the accent.
- Each field needs a name and a type of text, number, date or time. Include field definitions only.
- Choose a palette of sky, bakery, sage or plum. Choose sans, serif or mono for the font and board, bakery, work or home for the icon.
- Use board or list for layout, roomy or compact for density and system, light or dark for appearance.
- Keep any existing logo unless asked to remove it. To add a logo, use Upload icon in Customize. This makes a 96 by 96 PNG data URL up to 56,000 characters.

## Bakery Orders example

```json
{
  "app": "tasks",
  "version": 1,
  "config": {
    "title": "Bakery Orders",
    "theme": {
      "accent": "#a74427",
      "palette": "bakery",
      "font": "serif",
      "icon": "bakery",
      "layout": "board",
      "density": "roomy",
      "appearance": "system"
    },
    "columns": [
      {
        "name": "New orders",
        "color": "#ae5b44"
      },
      {
        "name": "Baking",
        "color": "#d48313"
      },
      {
        "name": "Ready",
        "color": "#6e6732"
      },
      {
        "name": "Picked up",
        "color": "#1c8668"
      }
    ],
    "labels": [
      {
        "name": "Classic",
        "color": "#a54528"
      },
      {
        "name": "Gift box",
        "color": "#8d4673"
      },
      {
        "name": "Party",
        "color": "#1e7773"
      }
    ],
    "fields": [
      {
        "name": "Customer",
        "type": "text"
      },
      {
        "name": "Cookie count",
        "type": "number"
      },
      {
        "name": "Pickup time",
        "type": "time"
      }
    ]
  }
}
```
