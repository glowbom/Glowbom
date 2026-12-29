# Calculator setup files

Return a ZIP with only `calculator.json` at its root. Use Store or Deflate compression. Keep the JSON within 256 KiB and the ZIP within 512 KiB. Choose **Import ZIP** to preview it. Standalone JSON files also work.

Use one JSON file up to 256 KiB. Start with the current exported file when available. Preserve unrelated settings. Include every field shown below and no other fields. Use plain text for labels. Keep private records, scripts, markup and URLs out of the file.

## Working example

```json
{
  "app": "calculator",
  "version": 1,
  "config": {
    "title": "Cookie Kitchen",
    "theme": {
      "accent": "#9d3f24",
      "palette": "bakery",
      "appearance": "system",
      "font": "serif",
      "shape": "pill",
      "layout": "columns"
    },
    "mode": "formula",
    "description": "Sample shortbread recipe for 24 cookies. Start with 300 g flour, 100 g sugar and 200 g butter.",
    "illustration": "cookies",
    "resultsTitle": "Ingredients",
    "inputs": [
      { "id": "cookies", "label": "Cookies", "unit": "", "initial": 24, "min": 1, "max": 1000, "step": 1 }
    ],
    "results": [
      { "id": "flour", "label": "Flour", "unit": "g", "formula": "cookies * 300 / 24", "decimals": 1 },
      { "id": "sugar", "label": "Sugar", "unit": "g", "formula": "cookies * 100 / 24", "decimals": 1 },
      { "id": "butter", "label": "Butter", "unit": "g", "formula": "cookies * 200 / 24", "decimals": 1 }
    ]
  }
}
```

Keep `app` and `version` exactly as shown. For the regular keypad, set `mode` to `standard`, use empty arrays for `inputs` and `results`, and set `resultsTitle` to the desired history heading. For custom calculations, use `formula`, 1 to 8 inputs and 1 to 12 results.

## Appearance

- `title` and `resultsTitle` each need 1 to 48 characters. `description` can be empty or contain up to 240 characters. Explain assumptions such as the recipe size.
- `illustration` accepts `none` or `cookies`.
- `theme.accent` is a six-digit hex color beginning with #. The calculator chooses black or white text for contrast.
- `theme.palette` accepts `jade`, `cobalt`, `berry` or `bakery`.
- `theme.appearance` accepts `system`, `light` or `dark`.
- `theme.font` accepts `sans`, `serif` or `mono`.
- `theme.shape` accepts `rounded`, `square` or `pill`.
- `theme.layout` accepts `columns` or `stack`. Narrow screens always stack the sections.

## Inputs and results

Give every input and result a unique `id` of 1 to 24 characters. Start with a lowercase English letter and use lowercase letters, digits and underscores. Use a nonblank `label` of up to 40 characters. A `unit` such as `g` or `cm` can have up to 16 characters. Use an empty string for no unit.

For each input, set numeric `min`, `initial` and `max` between −1 billion and 1 billion. The minimum must be below the maximum. Start within the range, including the endpoints. Use a numeric `step` from 0.000001 to 1 billion for the plus and minus buttons. People can type other values inside the range.

Each result has a `formula` of 1 to 160 characters and a `decimals` integer from 0 to 6. Results hide trailing zeros. The formula can use input IDs, numbers, parentheses, unary minus and the operators `+`, `-`, `*`, `/`. Write multiplication explicitly. For example, use `width * height * (1 + waste / 100)`. Never reference another result, call a function or use a percent sign. Units are display labels. Put conversions in the arithmetic.

Check that every formula gives a finite number with the initial values. Avoid zero divisors across the input range. To test the file, choose **Customize** and **Import ZIP**, try the preview, then choose **Save as copy** or **Cancel**.

## Optional app icon

Use **Customize** and **Upload icon** to crop a PNG, JPEG or WebP to a 96 by 96 pixel PNG. The optional `config.logo` stores that PNG as a data URL. Preserve the exact field if supplied. Omit it to use the built-in icon. Keep the complete JSON file within 256 KiB. Only use an image you want to share.
