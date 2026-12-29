# Glowbom Habits

Track daily routines in your browser. Check the circle beside a habit to record it. Choose the circle again to review an undo. Choose a previous day or week to correct earlier check-ins. A streak ending yesterday stays visible until today ends.

## Your routines

Use **Add habit** for a private goal. Choose the habit name to edit it. Renaming keeps its history. Archive a habit to remove it from your list and weekly totals. Restore it from **Archived habits** to bring back every date. Up to 100 active and archived habits fit in each tracker.

Open **Customize** to change the starter habits, daily message, first day of the week, icon and theme. Try **Fresh Start** for an alcohol-free goal, walking and reflection. Preview has temporary sample check-ins. **Save as copy** starts a fresh tracker. **Cancel** returns to your previous version. Switch saved versions in **Customize**.

## Local data

Each version on this site keeps its own check-ins, private habit edits and unfinished draft in local browser storage. Clearing site data removes them. Others using the same browser profile may see your records. There is no account or cloud sync.

Only the starter setup, including habit names, message and icon, goes into agent instructions and [shared setup files](FORMAT.md). Check the names before sharing. **Customize with an agent** lets you copy instructions or export your setup. Import the returned setup to preview it.

If saving fails, keep the tab open, free browser space and retry. If another tab changed the tracker, save a private backup before reloading. Backups are for manual recovery and include your private history. The setup importer cannot restore them.

## Development

Use Node.js 22.12 or newer and npm. Run these commands in this folder.

```sh
npm ci
npm test
npm run build
npm run dev -- --host 127.0.0.1
```

Vite prints the local address and writes production files to dist/. The app uses React, TypeScript, Lucide, Vite and Zod.

- src/App.tsx, src/Editor.tsx and src/styles.css show the tracker, weekly history and habit editor.
- src/habits.ts handles local dates, check-ins and streaks. src/storage.ts protects local activity.
- src/config.ts and src/Setup.tsx define the portable settings and editor.
- src/main.tsx and src/remix.ts manage imports, previews and independent copies.

See the [project book](project-book/README.md) for design decisions and checks.

## Share a setup

In **Customize with an agent**, select **Export ZIP**. Use **Import ZIP** to review a setup before saving a separate copy. This also opens older JSON files. The ZIP contains only `habits.json`. Keep your personal data separate.
