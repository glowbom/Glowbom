# Tasks project book

## Purpose

A person can start with a short task list, then adapt the board to a workflow like tracking bakery orders. The same cards work in both views. The last column always counts as complete.

## Decisions

- Keep cards in browser storage under a separate key for each setup. Save the open draft too. Check the last saved value before writing to avoid overwriting changes from another tab.
- Share only the setup. Use sample cards for previews and start saved copies empty, so a new set of columns or fields cannot reinterpret old cards.
- Moving or editing a sample makes it a personal card. Clearing the examples preserves that card.
- Every drag action also has a button for touch and keyboard users.

## How to check a change

Add a checklist, reload during editing, save and move the task. Try a search, a keyboard move and a canceled deletion. Preview Bakery Orders, save a copy and create an order. Switch back to the original and verify the task is there. Confirm neither record appears in the exported setup.

See the [app guide](../README.md) and [setup format](../FORMAT.md).
