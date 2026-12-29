# Glowbom Timer & World Clock

Start a countdown and compare the time in several cities. Everything runs in this browser.

## Use a timer

Choose a preset or select **Custom** and enter a duration from one second to 23 hours, 59 minutes and 59 seconds. Choose **Set timer**, then **Start**. Pause and resume when needed. **Reset** returns to the selected duration. Reset a running or paused timer before picking a new duration.

The timer saves its end time using your device clock. It catches up when you return. Changing the device clock affects the result. For a short bell when time is up, turn on **Sound** and keep this tab open and active. A sleeping device, muted tab, browser restrictions or switching versions can prevent the bell. This app sends no notifications.

## Compare cities

The local clock follows your device. Other clocks show the day and time difference from here. Clock faces use a light color from 6 AM to 6 PM in each city. The browser applies time zone and daylight saving rules. Choose **Edit cities** to create a copy with your own places. You can label a city with a team or office name.

## Make a copy

Use **Customize** to set your cities, preset names and lengths, clock format, seconds, sound, palette, accent, layout, icon and font. Try **Team Focus** for an international team and two break lengths. Preview timers are temporary. **Save as copy** starts a fresh timer. **Cancel** returns to your previous version. Switch saved versions in **Customize**.

Open **Customize with an agent** to copy your current settings and instructions or export a [setup file](FORMAT.md). Use **Import ZIP** to preview an edited setup. Only the settings and icon are shared. Review city and preset names before sharing.

## Storage

This site saves each version, timer, custom duration draft and sound preference in this browser. Clearing browser data removes them. If storage is unavailable, keep the tab open and choose **Retry save** after allowing storage or making space. If another tab changed the same timer, reload to see that version or finish here. Reloading discards unsaved changes.

## Run, test and build

Use Node.js 22.12 or newer and npm. In this folder run

```sh
npm ci
npm test
npm run build
npm run dev -- --host 127.0.0.1
```

Open the address printed by Vite. The static app and its setup files build to `dist/`. The interface uses React, TypeScript, Vite and Lucide. Zod validates the setup and local timer.

- `src/App.tsx` and `src/styles.css` handle the screen and timer controls.
- `src/clock.ts` calculates durations, deadlines and city times. `src/storage.ts` handles persistence.
- `src/config.ts` and `src/Setup.tsx` define and edit settings.
- `src/main.tsx` and `src/remix.ts` handle imports, previews and copies.

Read the [project book](project-book/README.md) for decisions and checks.

## Share a setup

In **Customize with an agent**, select **Export ZIP**. Use **Import ZIP** to review a setup before saving a separate copy. This also opens older JSON files. The ZIP contains only `clock.json`. Keep your personal data separate.
