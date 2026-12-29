# Money project book

Money helps a person answer two questions. How much did I spend this month? Which categories account for that spending?

## Decisions

- Store amounts as integer cents. Sum expenses and income separately. Show the monthly difference without implying an account balance.
- Store dates as local calendar dates. Group entries by their calendar month.
- Leave new ledgers empty. Only the temporary preview uses examples.
- Keep the currency and categories fixed in each copy. Editing the setup creates a separate copy so the meaning of existing entries stays clear.
- Store the draft and all personal amounts locally. The setup can include a default spending limit. Overrides for individual months stay private.

## Checks

Run the [tests and build](../README.md#run-and-test). Check an expense with cents, a deposit and an edit across months. Reload an unfinished draft. Cancel a deletion. Check spending above and below a limit. Switch copies and verify that personal records stay separate. Inspect the setup export. Try unavailable storage and two tabs.
