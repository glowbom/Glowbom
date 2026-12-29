# Timer & World Clock project book

Compare time across a team while a timer is running. Make a personal copy for study, work or breaks.

## Decisions

- Save a running deadline and paused milliseconds separately. Compute the display from the current time each tick.
- Use the browser's time zone rules. Derive local time on this device without asking for location.
- Keep each timer and duration draft local to its version. A preview cannot change a saved timer. Only the setup and uploaded icon travel with the exported file.
- Sound is optional. A visible result works without audio. The app has no background service.

## Checks

Run the [tests and build](../README.md#run-test-and-build). Check a short custom timer, pause, reload, resume and reset. Reload a draft. Try a date change across cities and a half-hour offset. Preview Team Focus, cancel and switch between saved copies. Test browser storage denial, two tabs, phone width and large text.
