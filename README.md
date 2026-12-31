# Glowbom

Turn your ideas into software. Create projects, work with AI agents, and try what you build.

Start with **Glowbom Mobile** on iPhone, iPad, or Apple Vision Pro, connected to Glowbom Desktop on your Mac.

**[Get started with Glowbom Mobile →](https://glowbom.com/mobile/)**

[Documentation](https://glowbom.com/docs/) · [Set up Glowbom MCP](#use-glowbom-apps-with-a-coding-agent) · [Report a bug or suggest a feature](https://github.com/glowbom/Glowbom/issues/new/choose) · [Open-source code](https://github.com/glowbom/glowbom-oss)

This repository is the public home for Glowbom Labs. It hosts product feedback, [small apps](apps/README.md), and [earlier work](https://github.com/glowbom/Glowbom/tree/master/archive). [Karaoke](apps/karaoke/README.md) is the current app example.

<a href="https://glowbom.com/mobile/">
  <img src="https://glowbom.com/mobile/home-720.webp" width="230" alt="Glowbom on iPhone with a paired Mac, project creation, chat, and recent projects">
  <img src="https://glowbom.com/mobile/result-720.webp" width="230" alt="Alien Leap NYC, a game made with Glowbom, running in the iPhone browser">
</a>

## Start on your device

1. [Get Glowbom Mobile](https://glowbom.com/mobile/) for iPhone, iPad, or Apple Vision Pro through TestFlight.
2. [Install Glowbom Desktop](https://glowbom.com/desktop/early-access/) on your Mac.
3. [Pair your device](https://glowbom.com/docs/companion/), then open or create a project.

Keep Desktop open and your Mac awake on the same Wi-Fi as your device.

Follow builds, preview your app, and read your project notes in Project Book. With [Glowbom Tasks](https://glowbom.com/docs/tasks/), you can send tasks and messages to your agents, share files, and review their work from your device.

## Explore Glowbom

| Product | Where to start |
| --- | --- |
| **Mobile and Vision Pro** | [Work with your Mac projects from your device](https://glowbom.com/mobile/). |
| **Desktop for Mac** | [Create projects and work with your local coding agents](https://glowbom.com/desktop/early-access/). |
| **Web** | [Draw an idea in your browser](https://glowbom.com/draw/). |
| **OSS** | [Run the open backend, CLI, and Agent + Buzz browser interface locally](https://github.com/glowbom/glowbom-oss). |

Glowbom OSS works without Desktop or a Glowbom account for local coding. Desktop and the companion apps are separate products; their full interfaces are not included in the OSS repository.

## Bugs, questions, and ideas

This is the shared issue tracker for Glowbom. You can report problems or suggest improvements for Mobile, Vision Pro, Desktop, Web, OSS, and the apps in this repository.

[Browse existing issues](https://github.com/glowbom/Glowbom/issues) or [open a new issue](https://github.com/glowbom/Glowbom/issues/new/choose). Choose the product and include its version and your device when you can. Reports are public, so leave out passwords, API keys, pairing codes, and private account details.

## Apps from Glowbom Labs

We also share small tools that we build for our own work. Browse the [apps folder](apps/README.md), including [Karaoke](apps/karaoke/README.md), a tool for working with audio, lyrics, and timing.

## Use Glowbom Apps with a coding agent

The Glowbom Model Context Protocol (MCP) server gives your agent read-only access to
[Glowbom Apps](https://glowbom.com/apps/). It requires no Glowbom account or credits.

Add `https://api.glowbom.com/mcp` as an HTTP server in your agent’s MCP settings.
If you use a command-line agent, run the matching command in your project folder instead.

Codex

```sh
codex mcp add glowbom --url https://api.glowbom.com/mcp
```

Claude Code

```sh
claude mcp add --transport http glowbom https://api.glowbom.com/mcp
```

Start a new chat and try this prompt.

> Use Glowbom to list the available apps. Then use the Quiz starter to make a five-question quiz about the Moon. Give me a ZIP that I can import.

The agent can call four tools.

| Tool | What it returns |
| --- | --- |
| `list_apps` | App IDs and available template names |
| `get_app_instructions` | The guide and import steps for one app |
| `get_app_template` | A starter, example, format guide or schema for one app |
| `get_project_template` | The starter ZIP link for a new iOS, Android or web project |

Your agent creates the ZIP with its own file tools. Open [Quiz](https://glowbom.com/apps/quiz/)
and choose **Import ZIP** to preview it. If your agent cannot use MCP, give it
[the app guides](https://glowbom.com/apps/llms.txt).

## Earlier work

The [archive](https://github.com/glowbom/Glowbom/tree/master/archive) preserves earlier guides, demos, videos, and experiments. These describe previous versions of Glowbom. For current setup and features, use the [documentation](https://glowbom.com/docs/).
