# Apps

This folder contains small tools that we made for our own work.

We keep them here because other people may find them helpful too. Each app should do one useful job, stay easy to understand, and work without the rest of the Glowbom products.

These apps can be experiments. They do not need to share one design or become large products. If a tool solves a real problem, we can improve it and other people can reuse it.

## Current apps

- [Calculator](calculator/README.md) does everyday math. Try Cookie Kitchen to scale a shortbread recipe, or create a calculator with your own formulas.
- [Quiz](quiz/README.md) includes Quick trivia and Ocean life. Change the questions, scoring rules and artwork.
- [Notes](notes/README.md) saves notes and checklists in your browser. Set up your own folders and templates.
- [Tasks](tasks/README.md) organizes personal tasks on a board or in a list. Try Bakery Orders or change the columns, labels and card fields.
- [Money](money/README.md) tracks income, expenses and monthly budgets. Try Bakery Budget to see an example.
- [Drawing](drawing/README.md) lets you sketch, make pixel art and download a picture as a PNG.
- [Karaoke](karaoke/README.md) lets you add audio and lyrics, time each lyric line, sing in full screen, save the project, and export common karaoke files.
- [Solo Founder](solo-founder/README.md) is a 3D Godot game where you choose from eight startup ideas, sketch and test your app, and hire a team to grow a billion-dollar company.

Each app has its own README with simple instructions for running and using it.

## Customize with AI

In Calculator, Quiz, Notes, Tasks, Money and Drawing, choose **Customize** to try an example or change the name, icon and appearance. For other changes, open **Customize with an agent**. Copy the instructions, describe the change to your agent and import the JSON file it returns. Preview your version before you save a copy. Each copy starts with its own history.

The setup file includes your icon and any templates. Keep personal details out of the setup. Money includes the default budget and category names, so review them before sharing. Your notes, tasks, transactions, drawings, quiz progress and calculation history stay in the browser.

These apps are designed to be easy to understand, customize, and extend with AI coding tools. The [`AGENTS.md`](AGENTS.md) file explains the shared structure, technology choices, and checks an AI system should follow.

After cloning the repository, you can start with a prompt like this:

> Read `apps/AGENTS.md` and the selected app's README. Run its existing checks, then add [describe your change] without changing unrelated behavior or saved project formats. Verify the result and suggest a conventional commit message.
