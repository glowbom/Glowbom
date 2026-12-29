# Glowbom Drama

Play a short series, change its ending or turn your own script, videos and images into a new series. There is no account or upload step. The bundled stories use timed dialogue and still images. Bring your own clips for video playback.

## Watch and edit

1. Choose **Play episode 1** to watch The Last Call. Pause the story, choose a scene with the slider or jump to an episode. Use **Back to series** to return to the poster. A later visit offers **Resume** if you left partway through.
2. Open **Customize**. Try **Signal House** or change the series, title, colors, font, appearance and app icon. Open **Episodes and scenes** to edit the writing, rearrange scenes or attach a picture or video.
3. Choose **Preview**. Choose **Save as copy** to keep your version alongside the original or **Cancel** to go back. Open saved versions inside **Customize**.
4. Use **Download series ZIP** for a backup. Drop a series ZIP onto the app or choose **Import series**. Review the [file guide](FORMAT.md) before preparing your own ZIP. An agent can edit the script and package your files. The app does not generate images or videos.

## Storage

Saved series settings and the last playback position for each version use local storage. Media files use IndexedDB on this site. The app reads stored ZIP media through local file slices and plays videos from temporary browser URLs. A large import can open for preview even if the browser lacks room for a saved copy. Keep your original ZIP. If saving fails, download the preview and free space or split it into shorter episodes. Clearing site data or closing a private session can remove your copies.

Use the same browser profile, site and port to reopen a saved series. The app sends no media to a server. You choose what to share with a separate coding agent. Review copied instructions and exports before sharing them. The script may contain private details.

## Run, test and build

Use Node.js 22.12 or newer and npm. From this folder run these commands.

```sh
npm ci
npm test
npm run build
npm run dev -- --host 127.0.0.1
```

Open the address Vite prints. Serve the static build in dist/ over HTTPS or on localhost. The app uses React, TypeScript, Lucide, Zod, zip.js and native browser media playback.

- [App.tsx](src/App.tsx) plays episodes and saves your place.
- [Setup.tsx](src/Setup.tsx) edits episodes, scenes and attachments.
- [archive.ts](src/archive.ts) reads and writes ZIP files and saves media locally.
- [config.ts](src/config.ts) defines both stories and the accepted data.
- [main.tsx](src/main.tsx) and [remix.ts](src/remix.ts) handle previews, copies and agent handoff.
- [Project book](project-book/README.md) explains the design and acceptance checks.

