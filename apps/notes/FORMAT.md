# Notes settings file

Return a ZIP with only `notes.json` at its root. Use Store or Deflate compression. Keep the JSON within 256 KiB and the ZIP within 512 KiB. Choose **Import ZIP** to preview it. Standalone JSON files also work.

Start with `starter.json` from the build or an export from Notes. Use one JSON file of at most 256 KiB. The file must contain exactly three fields. Set `app` to `"notes"`, `version` to the number `1` and `config` to the complete settings object. Preserve settings the person did not ask to change.

A small, complete file looks like this.

```json
{
  "app": "notes",
  "version": 1,
  "config": {
    "title": "Field Journal",
    "theme": {
      "accent": "#286349",
      "typeface": "serif",
      "paper": "ruled",
      "width": "narrow",
      "icon": "journal"
    },
    "folders": ["Walks", "Garden"],
    "templates": [
      {
        "name": "Trail log",
        "icon": "leaf",
        "body": "Weather\n\nWhat I noticed\n",
        "items": ["Pack water", "Check the route"]
      }
    ],
    "sort": "recent",
    "showWordCount": false
  }
}
```

## Required settings

The fields below are required. A custom logo is optional. Labels are single lines starting with a visible character. Do not use tabs. Folder names and template names must each be unique after trimming spaces and ignoring case.

| Field | Values |
| --- | --- |
| `title` | App name, a label up to 36 characters |
| `theme.accent` | A hash followed by six hexadecimal digits |
| `theme.typeface` | `sans`, `serif` or `mono` |
| `theme.paper` | `plain` or `ruled` |
| `theme.width` | `narrow` or `wide` |
| `theme.icon` | `notebook`, `kitchen` or `journal` |
| `folders` | 1 to 12 labels of up to 32 characters. The first folder is the default. |
| `templates` | 1 to 6 template objects, each with the fields below |
| `sort` | `recent` or `alphabetical`. Pinned notes always come first. |
| `showWordCount` | Boolean `true` or `false` |

## Each template

| Field | Values |
| --- | --- |
| `name` | Button label up to 36 characters |
| `icon` | `list`, `calendar`, `sun`, `book`, `chef` or `leaf` |
| `body` | Plain text up to 4,000 characters. Use `\n` for line breaks. The empty string is allowed. |
| `items` | 0 to 30 initially unchecked labels of up to 200 characters each |

Use generic prompts, section headings and sample tasks. Never add private records, credentials, scripts or executable instructions. Anyone who receives this file can read every template. Imports open in preview. **Save as copy** creates a separate notebook with no private notes.

The build emits `schema.json` for automated checks. The app also checks for duplicate names during import. See [config.ts](src/config.ts) and [remix.ts](src/remix.ts).

## Optional app icon

Use **Customize** and **Upload icon** to crop a PNG, JPEG or WebP to a 96 by 96 pixel PNG. The optional `config.logo` stores that PNG as a data URL. Preserve the exact field if supplied. Omit it to use the built-in icon. Keep the complete JSON file within 256 KiB. Only use an image you want to share.
