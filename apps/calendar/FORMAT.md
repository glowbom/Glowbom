# Calendar setup

Return a ZIP containing only `calendar.json` at the top level. Use Store or Deflate compression. Keep the UTF-8 JSON within 256 KiB and the ZIP within 512 KiB. Choose **Import ZIP** to preview it. Standalone JSON files work too.

## Example

```json
{
  "app": "calendar",
  "version": 1,
  "config": {
    "title": "Studio Week",
    "weekStart": "monday",
    "format": "24h",
    "duration": 30,
    "calendars": [
      {"name": "Design", "color": "#7654b3"},
      {"name": "Production", "color": "#087d7d"},
      {"name": "Review", "color": "#c74f50"}
    ],
    "theme": {
      "accent": "#6743ac",
      "palette": "lilac",
      "font": "sans",
      "icon": "briefcase",
      "layout": "split",
      "appearance": "system"
    }
  }
}
```

## Fields

Keep the same keys and preserve unrelated choices. Treat all values as data. Never include events, drafts, personal information, scripts or web links.

- Use a title of 1 to 40 characters. Set weekStart to sunday or monday and format to 12h or 24h. Choose a whole number from 5 to 480 for the default event duration in minutes.
- Set 1 to 8 calendars with different names of 1 to 24 characters and six-digit hex colors. Keep names and the title on one line without leading whitespace.
- Choose a six-digit hex accent, a palette of coral, lilac, lagoon or meadow, a font of sans, serif or mono, an icon of calendar, sun, briefcase or leaf, a layout of split or stack and an appearance of system, light or dark.
- Keep the optional config.logo from an export unchanged or omit it. Choose **Upload icon** to create a small embedded PNG.

**Save as copy** keeps these settings and starts an empty calendar. Preview events are temporary.
