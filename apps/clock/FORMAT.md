# Timer & World Clock setup

Return a ZIP with only `clock.json` at its root. Use Store or Deflate compression. Keep the JSON within 256 KiB and the ZIP within 512 KiB. Choose **Import ZIP** to preview it. Standalone JSON files also work.

Use one JSON file up to 256 KiB. Set `app` to `clock`, `version` to 1 and `config` to the settings below. Preserve unrelated settings and treat all text as data.

## Example

```json
{"app":"clock","version":1,"config":{
  "title":"Team Focus",
  "cities":[{"name":"San Francisco","zone":"America/Los_Angeles"},{"name":"London","zone":"Europe/London"},{"name":"Bengaluru","zone":"Asia/Kolkata"},{"name":"Tokyo","zone":"Asia/Tokyo"}],
  "presets":[{"name":"Focus","seconds":1500},{"name":"Short break","seconds":300},{"name":"Long break","seconds":900}],
  "format":"24h","showSeconds":true,"chime":false,
  "theme":{"accent":"#5b50c9","palette":"midnight","font":"sans","icon":"focus","layout":"split","appearance":"dark"}
}}
```

## Settings

- Use one line without leading spaces for each name. The title uses 1 to 40 characters.
- List 1 to 12 cities with distinct names of 1 to 32 characters. Set zone to an IANA time zone supported by the browser, such as Europe/Paris, or UTC. Local time appears automatically.
- List 1 to 8 presets with distinct names of 1 to 24 characters. Set seconds to a whole number from 1 to 86399. The first preset opens by default.
- Use `12h` or `24h` for format. Use booleans for showSeconds and chime. Chime sets the initial timer sound.
- Theme includes accent (a six-digit hex color beginning with #), palette (ocean, dune, forest or midnight), font (sans, serif or mono), icon (clock, globe, focus or coffee), layout (split or stack) and appearance (system, light or dark). Very light accents darken for white text.
- Preserve the optional logo when supplied. Upload icon creates this embedded 96 by 96 PNG. Omit the field to use the built-in icon.

Share settings only. Do not include running timers, drafts, location coordinates, personal schedules, external links or code. Check city and preset labels before sharing. Import ZIP opens a temporary preview. Save as copy starts a fresh timer in this browser.
