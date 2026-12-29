# Glowbom Canvas

Use a whiteboard to map an idea, draw or plan a story. Open the example café plan or choose **Customize → New blank board**. A new board starts in preview. Select **Save as copy** to keep it beside the original.

## Make a board

1. Pick a note, text, shape, arrow or pen in the toolbar. Click or drag on the board. Drag with the hand to pan. Use the zoom controls or pinch to see more detail.
2. Select an item to move, resize, recolor, edit or delete it. An arrow can connect two items. Try moving a note on the sample board.
3. Add a local JPG, PNG or WebP image. Use **Download board ZIP** for an editable backup that includes the board and its images.
4. Choose **Customize** to change the app name, icon, background, grid, text and colors. **Try Story Map** previews a storyboard. Choose **Save as copy** or **Cancel**. Switch between boards in **Customize**.

## Work with an agent

Open **Customize → Customize with an agent** to copy the instructions and paste them into your agent. Ask for a new diagram or a board design. **Import ZIP** lets you review the result. The [file guide](FORMAT.md) describes the board format. A ZIP with local images can be made by an agent that handles files. The Glowbom MCP helper can make boards without images.

The copied instructions and settings exports include the app name, icon and colors with an empty board. **Export ZIP** and **Download board ZIP** include the full layout, text and images. Review the contents before sharing a board.

## Local storage

Your browser saves completed edits and images on this site with IndexedDB. The board can be reopened from the same browser profile and address. Undo history is temporary. Keep a backup before removing site data or closing private browsing. Canvas sends no board content to a server.

If another tab changed this board, save your edits as a copy or download the board ZIP. If storage fills up, keep the tab open, free space and retry. A preview becomes permanent only when you save a copy.

## Run and check

Use Node.js 22.12 or later and npm. Run these commands from the Canvas folder.

```sh
npm ci
npm test
npm run build
npm run dev -- --host 127.0.0.1
```

Open the local address printed by Vite. To host the browser build, serve dist/ over HTTPS or on localhost.

- [App.tsx](src/App.tsx) and [board.ts](src/board.ts) handle gestures and geometry.
- [config.ts](src/config.ts) defines the validated settings, items and examples.
- [Setup.tsx](src/Setup.tsx) and [main.tsx](src/main.tsx) manage preview, customization and copies.
- [archive.ts](src/archive.ts) uses zip.js for local ZIP files. [storage.ts](src/storage.ts) stores boards and images.
- [remix.ts](src/remix.ts) prepares the public templates. The app uses React, TypeScript, Vite, Zod and Lucide.
- The [project book](project-book/README.md) describes the design and checks.
