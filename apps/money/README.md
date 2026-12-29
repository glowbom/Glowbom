# Glowbom Money

Record expenses and income in a monthly ledger. See the difference between your income and expenses for that month and how your spending breaks down by category. Money has no bank connection.

## Record an entry

Choose **Add entry**, then **Expense** or **Income**. Enter a positive amount, description, category and date. Use up to two decimal places. Choose **Save entry**. The app opens the month of that entry.

Select an entry to edit it. **Cancel** discards the draft. The trash button asks for confirmation before removing the entry. A draft reopens after a reload.

Use the arrows to change months. Choose **Set budget** to track spending against a limit for that month. A zero limit turns tracking off. Income changes the monthly net amount. Only expenses count against the budget.

## Make your own copy

Choose **Customize** to set the currency, default monthly budget, categories, icon and appearance. Try **Bakery Budget** for a small shop with sample entries. Preview changes are temporary. **Save as copy** starts with an empty ledger. **Cancel** returns to your previous version. Switch versions inside **Customize**.

Each copy uses one currency. Money does no currency conversion. Choose a currency before you start entering amounts.

## Local records and sharing

This browser stores your copies, transactions, monthly limits and drafts on this site. Clearing site data removes them. Other people with access to this browser profile can read them. Use up to 20,000 transactions per copy. Storage space depends on your browser.

Choose **Customize with an agent** to copy instructions or export the [setup file](FORMAT.md). Both include the default budget, category names, appearance and icon. Neither includes transactions, individual monthly limits or drafts. Check the information before sharing. Use **Import ZIP** to review a setup.

If your changes cannot be saved, keep this tab open. Free browser space and retry. If a second tab saved changes, download a private backup before reloading. Keep it safe. It contains personal records for manual recovery. Import accepts setup files only.

## Run and test

Use Node.js 22.12 or newer and npm. Run these commands from this folder.

```sh
npm ci
npm test
npm run build
npm run dev
```

Open the local address printed by Vite. The build writes the app and the ZIP and JSON files to `dist/`.

## Source

The interface uses React, TypeScript, Lucide icons and Vite. Zod validates the files.

- `src/App.tsx`, `src/Editor.tsx` and `src/styles.css` show the monthly totals and forms.
- `src/ledger.ts` handles cents and dates. `src/storage.ts` protects saved entries.
- `src/config.ts` and `src/Setup.tsx` define settings for new copies.
- `src/main.tsx` and `src/remix.ts` handle preview, copies, imports and exports.

Read the [project book](project-book/README.md) for decisions and checks.

## Share a setup

In **Customize with an agent**, select **Export ZIP**. Use **Import ZIP** to review a setup before saving a separate copy. This also opens older JSON files. The ZIP contains only `money.json`. Keep your personal data separate.
