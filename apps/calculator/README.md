# Calculator

Use the keypad for everyday math or make a calculator for a particular job. **Cookie Kitchen** is an example that resizes a batch of shortbread.

## Do a calculation

Tap the keys or type numbers and the operators `+`, `-`, `*` and `/`. Press **=** or Enter for the answer. Multiplication and division happen before addition and subtraction.

- **±** changes the sign of the number you are entering.
- **%** turns a number into a percentage. Try `200 + 15 % =` to get 230 or `200 × 15 % =` to get 30.
- **Backspace** corrects an entry. **AC** or Escape starts a fresh calculation.
- Select one of the last 20 answers in **History** to use it again.

The keypad accepts up to 12 digits per number. It rounds answers to 12 significant digits. Like other calculators that use floating-point arithmetic, results can be approximate.

## Try a different calculator

1. Choose **Customize** in the top corner, then **Try Cookie Kitchen**.
2. Enter 12 cookies. The sample recipe calls for 150 g flour, 50 g sugar and 100 g butter.
3. Choose **Save as copy** to keep the setup or **Cancel** to return. The copy starts at the recipe's default of 24 cookies. Use **Customize** to switch between saved versions.

To change a name, layout or color yourself, choose **Customize**, change the settings and select **Preview**. For new calculations, open **Customize with an agent**, copy the instructions and ask for the changes. Bring the returned file back with **Import ZIP**. You can also write the file yourself using [the format guide](FORMAT.md).

## Where your work stays

The browser keeps each version's keypad entry, history or formula inputs separately on this site. Trying a preview leaves your saved work alone. Clearing browser data removes the saved copies and their entries.

**Export ZIP** saves the calculator setup, including any labels, formulas and initial values you set. It leaves out your calculations and current inputs. Read the setup before sharing it. The app makes no requests to an AI service.

## Run locally

Use Node.js 20, 22 or 24 with npm. From this folder run

```sh
npm ci
npm test
npm run build
npm run dev
```

Open the local address printed by Vite. The build puts the browser app, starter, example and JSON schema in `dist/`. Serve that folder as a static website.

## Source

The app uses React, TypeScript, Vite, Lucide icons and Zod. Vitest runs the tests.

- [App.tsx](src/App.tsx) contains the keypad and history. [keypad.ts](src/keypad.ts) handles each key.
- [Formula.tsx](src/Formula.tsx) displays custom inputs and results. [math.ts](src/math.ts) evaluates arithmetic for both modes.
- [config.ts](src/config.ts) defines the setup and examples. [styles.css](src/styles.css) supplies the themes.
- [main.tsx](src/main.tsx) and [remix.ts](src/remix.ts) handle copies and files. [useWork.ts](src/useWork.ts) saves entries.
- [Project Book](project-book/README.md) explains the design choices and checks.

## Share a setup

In **Customize with an agent**, select **Export ZIP**. Use **Import ZIP** to review a setup before saving a separate copy. This also opens older JSON files. The ZIP contains only `calculator.json`. Keep your personal data separate.
