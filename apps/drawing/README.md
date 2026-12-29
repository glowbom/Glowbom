# Glowbom Drawing

Make a freehand sketch or pixel art in a browser. Add to the sample landscape or choose **Clear sample** and confirm to start fresh. Undo brings it back.

Choose a color, set the width and draw with a mouse, touch or pen. Use **Eraser** to remove marks. The grid button shows drawing guides. **Download PNG** saves a 1200 by 800 image with the paper color and no guides.

With the canvas in focus, move with the arrow keys. Hold Shift to draw or press Space for a dot. Use Command+Z or Control+Z to undo. Add Shift to redo.

## Make a copy

Choose **Customize** and **Try Pixel Studio** for a grid of 30 by 20 cells. Change the mode, color swatches, paper, guides, icon and appearance. Try the preview before you save. Preview strokes are temporary. **Save as copy** opens a new blank canvas. Switch to an earlier copy under **Customize**.

Use **Customize with an agent** to copy instructions for Glowbom or another assistant. The [setup guide](FORMAT.md) explains the JSON file. The file includes your setup and icon. Private drawings stay in this browser.

## Storage

Each version has one canvas in local storage on this site. The browser saves the strokes, undo history, color, width and guide setting. Clearing site data removes your work. Save important pictures with **Download PNG**.

If storage fills up, free space and choose **Retry save**. If another tab has changed the drawing, download a PNG or a private backup before you reload. The backup contains private strokes for manual recovery. Import ZIP accepts only setup files.

## Run, test and build

Use Node.js 22.12 or newer and npm. Run these commands from this folder.

```sh
npm ci
npm test
npm run build
npm run dev -- --host 127.0.0.1
```

Open the address that Vite prints. The static app and setup files build to `dist/`. This app uses React, TypeScript, Vite, Lucide, Canvas and Zod.

- `src/App.tsx` handles the tools, pointer input, keyboard and download.
- `src/drawing.ts` handles stroke history, rendering and samples.
- `src/storage.ts` protects local sketches.
- `src/config.ts` and `src/Setup.tsx` define and edit settings.
- `src/main.tsx` and `src/remix.ts` handle imports, previews and copies.

See the [project book](project-book/README.md) for checks and design decisions.

## Share a setup

In **Customize with an agent**, select **Export ZIP**. Use **Import ZIP** to review a setup before saving a separate copy. This also opens older JSON files. The ZIP contains only `drawing.json`. Keep your personal data separate.
