# Quiz

Play a five-question round of **Quick trivia** or **Ocean life** in your browser. See why each answer is right and turn the quiz into your own study guide or party game.

## Play

1. Choose a topic and select an answer. In the original quiz, your first choice counts.
2. Read the explanation and choose **Next question**. You can leave through **All topics** and resume a round later.
3. Choose **See results** after the last question. **Review answers** shows the whole round. **Try again** starts a new round for that topic and replaces its last score.

## Customize

Choose **Customize** to change the name and appearance. Try **Orbit Club** for a space quiz with shuffled questions and feedback at the end. The space questions use NASA's [planet guide](https://science.nasa.gov/solar-system/planets/), [Mars facts](https://science.nasa.gov/mars/facts/), [Venus facts](https://science.nasa.gov/venus/venus-facts/), [Mercury facts](https://science.nasa.gov/mercury/facts/) and [Moon facts](https://science.nasa.gov/moon/facts/).

For new questions or rules, use **Customize with an agent** or edit an exported file using the [pack guide](FORMAT.md). Choose **Import ZIP** to preview a file. **Cancel** leaves your saved work alone. **Save as copy** keeps the new setup as a separate quiz. Switch between versions in **Customize**.

## What stays on this device

Quiz uses this browser's local storage for saved versions and the last round of each topic in each version. It keeps your current question, the order of questions and choices, your selections and the screen you left. Preview rounds are temporary. Clearing site data removes local saves. If saving is blocked, you can still play in the current tab.

Exporting or copying instructions includes the setup, questions and answer key. It leaves out your progress and scores. Review the content before sharing. Saving a copy does not publish it.

## Run, test and build

Use Node.js 22 LTS and npm in this folder.

```sh
npm ci
npm test
npm run build
npm run dev -- --host 127.0.0.1
```

Open the local address Vite prints. The production build writes a static site to `dist/`. Serve that directory over HTTP. The app needs no server API or account.

## Source

- [src/App.tsx](src/App.tsx) contains the React screens and local progress handling. [src/Poster.tsx](src/Poster.tsx) draws the topic illustrations, and [src/styles.css](src/styles.css) sets the appearance.
- [src/config.ts](src/config.ts) defines the TypeScript settings, Zod validation and both quizzes.
- [src/game.ts](src/game.ts) handles scoring, shuffling and resume checks. [src/game.test.ts](src/game.test.ts) exercises them with Vitest.
- [src/main.tsx](src/main.tsx) and [src/remix.ts](src/remix.ts) handle customization and version storage. [vite.config.ts](vite.config.ts) emits the JSON files during a build.
- [Project Book](project-book/README.md) records the design decisions.

## Share a setup

In **Customize with an agent**, select **Export ZIP**. Use **Import ZIP** to review a setup before saving a separate copy. This also opens older JSON files. The ZIP contains only `quiz.json`. Keep your personal data separate.
