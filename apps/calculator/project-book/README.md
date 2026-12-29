# Calculator Project Book

## Purpose

Someone who starts with a keypad should be able to turn it into a useful tool for a specific task and return to their previous work. A baker can change the number of cookies and see all three ingredient weights together.

## Design decisions

- The regular keypad follows arithmetic precedence. The latest 20 answers are available for reuse.
- A formula copy replaces the keypad with labeled inputs and live results. The sample shortbread recipe uses 300 g flour, 100 g sugar and 200 g butter for 24 cookies. It illustrates scaling one recipe. Other recipes can have different proportions.
- The [setup file](../FORMAT.md) carries names, visual choices, formulas and defaults. The app interprets a small set of arithmetic symbols. It never runs a file as program code.
- Saved versions have separate browser storage. A preview starts with the proposed defaults and keeps its trial entries in memory. Saving makes a new copy of the setup. The original calculations and earlier copies stay available.
- There is no account or synchronization service. Export a setup to use it in a different browser.

## Checks when changing the app

Run `npm test` and `npm run build`. Check keyboard and touch input, divide by zero, recalling an answer and persistence after reload. In Cookie Kitchen, enter 12 and expect 150 g flour, 50 g sugar and 100 g butter. Try zero and then recover with a valid count. Cancel a preview, save a different copy and switch back. Check both appearances at small and large sizes.
