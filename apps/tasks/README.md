# Glowbom Tasks

Organize personal tasks on a board or in a list. Start with **To do**, **Doing** and **Done**. Try moving a sample card, or choose **New task** to add your own.

- Open a card to edit its title, notes, checklist, due date or label. Close the browser while editing and the draft reopens when you return. Choose **Cancel** to discard the draft.
- Drag a card to another column or position. The arrow button also lets you move it with a keyboard or touch. The circle completes a task or reopens it in the first column.
- Search the text on your cards or filter by label. **Clear sample tasks** removes only untouched examples after confirmation.

## Make a board of your own

Choose **Customize** to change the columns, labels, card fields, icon and appearance. **Try Bakery Orders** shows how to track cookie orders from the first request through pickup.

Preview a setup with temporary examples. **Save as copy** opens an empty board. Use **Customize** to switch back to any saved version. Each version keeps its own cards, draft and choice of board or list.

To work with an AI assistant, open **Customize with an agent**, copy the instructions and describe what you want to change. An assistant with Glowbom MCP can use its Tasks tools. Any assistant can edit the [setup JSON](FORMAT.md). Choose **Import ZIP** to preview the result.

## Where your work lives

This app uses local storage in the current browser on this site. Clearing site data removes your work. Cards do not sync between devices. Only the setup and icon go into the instructions and settings export. Keep private details out of names and icons you share.

If another tab saves first or storage fills up, keep this tab open and download a private backup before reloading. The backup contains your cards and is for manual recovery. Import ZIP accepts only setup files.

## Run and check

Use Node.js 22.12 or newer and npm. From this folder, run the following commands.

```sh
npm ci
npm test
npm run build
npm run dev
```

Open the local address printed by Vite. The build writes a static app, starter, example and schema to `dist/`.

## Source

The interface uses React, TypeScript, Lucide icons and Vite. Zod checks the files.

- `src/App.tsx`, `src/Editor.tsx` and `src/styles.css` show the board and editor.
- `src/board.ts` handles tasks and movement. `src/storage.ts` protects local saves.
- `src/config.ts` and `src/Setup.tsx` define board settings and examples.
- `src/main.tsx` and `src/remix.ts` handle previews, copies, imports and exports.

See the [project book](project-book/README.md) for design decisions and checks.

## Share a setup

In **Customize with an agent**, select **Export ZIP**. Use **Import ZIP** to review a setup before saving a separate copy. This also opens older JSON files. The ZIP contains only `tasks.json`. Keep your personal data separate.
