# Apps

This folder contains small tools that we made for our own work.

We keep them here because other people may find them helpful too. Each app should do one useful job, stay easy to understand, and work without the rest of the Glowbom products.

These apps can be experiments. They do not need to share one design or become large products. If a tool solves a real problem, we can improve it and other people can reuse it.

## Current apps

- [Karaoke](karaoke/README.md) lets you add audio and lyrics, time each lyric line, sing in full screen, save the project, and export common karaoke files.
- [Solo Founder](solo-founder/README.md) is a 3D Godot game where you choose from eight startup ideas, sketch and test your app, and hire a team to grow a billion-dollar company.

Each app has its own README with simple instructions for running and using it.

## Customize with AI

These apps are designed to be easy to understand, customize, and extend with AI coding tools. The [`AGENTS.md`](AGENTS.md) file explains the shared structure, technology choices, and checks an AI system should follow.

After cloning the repository, you can start with a prompt like this:

> Read `apps/AGENTS.md` and the selected app's README. Run its existing checks, then add [describe your change] without changing unrelated behavior or saved project formats. Verify the result and suggest a conventional commit message.
