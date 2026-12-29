# Glowbom Calendar

Choose a date to see its events and the next seven days. The arrow keys move between dates. Page Up and Page Down change months. **Today** returns to the current day.

Choose **New event** for an all-day event or a time range on one date. To repeat every week, choose **Repeat weekly**. Leave the end date blank to keep repeating. Open an event in the agenda to change or delete it. Changes to a weekly event apply to the whole series. Select a calendar below the month to hide or show its events.

## Personal events

Each version stores up to 2,000 events and one unfinished draft in this browser profile. Other people using this profile can see them. Dates run from 1900 through 2099. Times follow the local clock and stay the same when you travel. There is no cloud sync or notification service.

**Export events (.ics)** downloads all saved events in this version, including hidden calendars and notes, for another calendar app. Keep the file private. Clearing site data removes your calendars. If a save fails, keep the tab open, free browser space and retry. If another tab has saved changes, use **Private backup** before reloading. This backup includes drafts and is for manual recovery.

## Share a setup

Use **Customize** to name your calendars and choose colors, week start, time format, default duration, theme and icon. **Try Studio Week** shows sample events. **Save as copy** starts an empty calendar with those settings. **Cancel** returns to your previous calendar. Switch versions in **Customize**.

Open **Customize with an agent** to copy instructions or export a ZIP. Check the calendar names and icon before sharing. **Import ZIP** previews [setup files](FORMAT.md), including standalone JSON. Events and notes stay out of the setup. The setup importer cannot restore private backups or .ics files.

## Development

Use Node.js 22.12 or newer and npm in this folder.

```sh
npm ci
npm test
npm run build
npm run dev -- --host 127.0.0.1
```

Vite prints the local address and writes the production app to dist/. See the [project book](project-book/README.md) for implementation notes.
