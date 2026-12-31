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
- [Timer & World Clock](clock/README.md) combines a countdown with world clocks. Set your own presets and cities.
- [Habits](habits/README.md) tracks daily routines and streaks. Create a routine and keep your check-ins private.
- [Drama](drama/README.md) plays original serial stories. Create episodes and package the script, images and clips together.
- [Canvas](canvas/README.md) connects notes, drawings and photos on a whiteboard. Share a board as an editable ZIP.
- [Calendar](calendar/README.md) plans events and weekly routines. Share your setup without your appointments.
- [World](world/README.md) is a 3D Godot game. Run across the Golden Gate Bridge, follow the waterfront in Kavala or climb from the springs of [Drama, Greece](https://glowbom.com/apps/world/#drama) to Korylovos.
- [Karaoke](karaoke/README.md) lets you add audio and lyrics, time each lyric line, sing in full screen, save the project, and export common karaoke files.
- [Solo Founder](solo-founder/README.md) is a 3D Godot game where you choose from eight startup ideas, sketch and test your app, and hire a team to grow a billion-dollar company.

Each app has its own README with simple instructions for running and using it.

## Customize with AI

[Set up Glowbom MCP and try a Moon quiz](../README.md#use-glowbom-apps-with-a-coding-agent). Your coding agent can find an app, read its guide and get a starter file. For a 3D example, [set the time to sunset in Drama, Greece](world/README.md#customize-world-with-glowbom-mcp).

In Calculator, Quiz, Notes, Tasks, Money, Drawing, Timer & World Clock, Habits, Drama, Canvas and Calendar, choose **Customize** to try an example or change the name, icon and appearance. For other changes, open **Customize with an agent**. Copy the instructions, describe the change to your agent and choose **Import ZIP** to open the file it returns. Preview your version before you save a copy. Each copy starts with its own history.

The setup file includes your icon and any templates. Keep personal details out of the setup. Money includes the default budget and category names, so review them before sharing. Your notes, tasks, transactions, drawings, quiz progress, timer state, habit check-ins, calendar events and calculation history stay in the browser.

Keep each app’s ZIP separate. Drama can include local images and clips. A Canvas board ZIP includes the board and its images. Choose Export settings ZIP to leave them out. A Karaoke project ZIP includes your audio. Check the contents before sharing. Older JSON setups and .karaoke files still work. A source ZIP is for editing the code in a separate project.

These apps are designed to be easy to understand, customize, and extend with AI coding tools. The [`AGENTS.md`](AGENTS.md) file explains the shared structure, technology choices, and checks an AI system should follow.

After cloning the repository, you can start with a prompt like this:

> Read `apps/AGENTS.md` and the selected app's README. Run its existing checks, then add [describe your change] without changing unrelated behavior or saved project formats. Verify the result and suggest a conventional commit message.
