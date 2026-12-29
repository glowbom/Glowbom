# Habits setup

Return a ZIP with only `habits.json` at its root. Use Store or Deflate compression. Keep the JSON within 256 KiB and the ZIP within 512 KiB. Choose **Import ZIP** to preview it. Standalone JSON files also work.

Use one JSON object with app "habits", version 1 and config. Use only the listed fields. Start with starter.json or example.json. Keep the setup under 256 KiB.

- title is a name up to 40 characters. message is a daily message up to 100. Use one line each without leading spaces.
- weekStart is monday or sunday.
- habits holds 1 to 16 objects with name, color and icon. Use different names up to 40 characters each. Icon choices are walk, water, book, sun, heart, exercise, leaf, journal, moon and coffee.
- theme has accent, palette (mint, sand, sky or lilac), font (sans, serif or mono), icon (leaf, heart, sun or exercise), layout (split or stack), density (roomy or compact) and appearance (system, light or dark).
- Use six hexadecimal digits starting with # for accent and color.
- logo is optional. Preserve the embedded 96 by 96 PNG made by Customize or omit the field. Never use a remote URL.

Include only the names and message the owner wants to share. Do not include check-ins, private additions, drafts or activity history. A preview shows temporary sample data. Save as copy starts a new independent tracker.

For MCP choose glowbom_app_template with app "habits". Use glowbom_make_app_remix with that app, current set to a full exported file if available, and changes inside config. Supply a complete replacement array when changing habits.
