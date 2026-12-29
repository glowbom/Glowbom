# Notes

Write notes and checklists, pin favorites and search by title, text or list item. You can turn Notes into a recipe book, a travel journal or another notebook with its own folders and templates.

## Write a note

1. Select **New note** for a blank page. To start with a list, meeting or journal, select a template. Once you have a note, the arrow next to **New note** opens the templates.
2. Add a title and write. Select **Add item** to create a checklist. Press Enter in a list item to add a row below it.
3. Pick a folder in the editor. Use the pin to keep a note at the top of the list.
4. Wait for **Saved in this browser**. On a phone, use the back arrow to return to the list. Search or filter by folder to reopen a note.

**Download note** saves the title, checklist and writing as a text file. **Delete note** asks for confirmation. Choose **Cancel** to keep it.

## Make a copy

Open **Customize** and choose **Try Recipe Book** or set your own name and theme. Preview the result, then choose **Save as copy** or **Cancel**. Preview notes disappear on exit. Each saved copy starts empty. In **Customize**, use **Open a saved version** to return to an earlier notebook.

For more changes, open **Customize with an agent**. Copy the instructions into an agent or use **Export ZIP**. Ask for custom templates and folders, then use **Import ZIP** to review its file. The [file guide](FORMAT.md) explains the settings.

## What stays on your device

Notes are stored in IndexedDB, separately for each version. The settings and last selected note ID use browser local storage. The app does not upload your writing. The setup export and copied instructions include the app setup, including template text. They leave out your notes and completed tasks. Keep personal details out of templates.

Use the same browser, profile and site address to reopen your work. Clearing site data or closing a private session can erase it. Keep text downloads of important notes. If a save fails, keep the tab open and retry after freeing space. If another tab changed the same note, download your edits before reloading.

## Run and check

Use Node.js 22.12 or newer and npm. Run these commands in this folder.

```sh
npm ci
npm run dev
```

Open the local address printed by Vite. Run the automated checks and make a static build with these commands.

```sh
npm test
npm run build
```

Serve the contents of `dist/` over HTTPS or on localhost. The build includes the starter, example and schema JSON files.

## Source guide

- [App.tsx](src/App.tsx) and [Editor.tsx](src/Editor.tsx) render the React interface. [styles.css](src/styles.css) controls the layout and appearance.
- [notes.ts](src/notes.ts) handles creation, search, sorting and downloads. [storage.ts](src/storage.ts) saves changes in order and checks for other edits.
- [config.ts](src/config.ts) defines the Zod schema, starter and example. [main.tsx](src/main.tsx) and [remix.ts](src/remix.ts) handle copies, imports and exports.
- [notes.test.ts](src/notes.test.ts) and [remix.test.ts](src/remix.test.ts) run with Vitest. Vite builds the TypeScript project.
- [Project Book](project-book/README.md) explains the design choices.

## Share a setup

In **Customize with an agent**, select **Export ZIP**. Use **Import ZIP** to review a setup before saving a separate copy. This also opens older JSON files. The ZIP contains only `notes.json`. Keep your personal data separate.
