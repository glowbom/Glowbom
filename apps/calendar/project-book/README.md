# Calendar project book

Keep personal events separate from shareable settings. Each version owns a schedule and an unfinished draft. Previews use temporary sample events. A new copy starts empty. Only the private download includes event details.

- src/App.tsx and src/Editor.tsx show the month, agenda, calendar filters and editor.
- src/calendar.ts uses calendar dates and local clock values. Weekly events count once toward the limit. An end date includes that day. Private iCalendar downloads use floating times and exclusive all-day end dates.
- src/storage.ts checks the last saved value before writing to avoid replacing changes from another tab.
- src/config.ts and src/Setup.tsx define the portable setup. src/main.tsx, src/remix.ts and src/pack.js handle previews, saved copies and imports.

Test leap days, month boundaries, time validation, weekly series, draft recovery and canceled deletion. Verify both appearance modes, keyboard navigation, long titles, narrow layouts and large text. Check that setup files and agent instructions never include events or notes.
