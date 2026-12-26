# Solo Founder

![Solo Founder, overlooking San Francisco Bay at sunset](preview.jpg)

Build a pickup app from a single desk in San Francisco. Your first potential customer is a bakery. Take the company from $2,000 in savings to a $1 billion valuation while staying solo. All money is fictional.

## Play

Choose **New Game**, name the founder and company, and pick a weekly action. Click a prop in the 3D office or use the buttons along the bottom. Review the outcome and choose **Spend week** to commit. Previewing an action costs nothing.

| Key | Office item | Action |
| --- | --- | --- |
| 1 | Monitor or keyboard | Ship an update to attract more shops per pitch. |
| 2 | Phone | Pitch the bakery, then sell to more shops. |
| 3 | Server rack | Increase the number of shops you can host. |
| 4 | Laptop | Freelance to cover expenses. |

Each shop pays $10 per week and adds $5,000 to your valuation. Weekly bills are $250. Get to 25 shops to cover those bills, then grow to 200,000 to win. If your cash reaches zero, the company closes. Customer stories pause the clock while you choose a response.

Drag the scene to orbit, scroll to zoom, or press **C** to cycle cameras. The reset button restores the current camera. Select the top stats to see the company log. Press **Esc** to back out of a preview or open the game menu. Settings include sound effects and reduced motion.

## Run locally

Use Node.js 20 or newer and a browser with WebGL 2. In this directory, run

```sh
npm ci
npm run dev
```

Open the local URL Vite prints. **Continue** loads companies saved in local storage for this browser and site address. Each new game has a separate save. Reuse the same address and port to keep seeing them. Clearing site data removes saves. The game uses no accounts, network services, or developer keys.

## Check and build

```sh
npm test
npm run build
npm run preview
```

Vitest checks the weekly simulation, both endings and saved data. The build checks TypeScript and creates a static game in `dist/`. Serve that directory over HTTP.

For a portable offline copy, run `npm run portable` after the web build. Open `dist/Solo Founder.html` directly in a browser. This file includes the game, fonts and 3D scene. File storage depends on the browser and file location. Use a consistent local server address for reliable saves. Running `npm run build` replaces the contents of `dist/`.

For an optional end-to-end test, leave the development server running. Install Playwright and its Chromium browser or set `PLAYWRIGHT_MODULE` to an existing Playwright installation. Run the test in a second terminal, substituting your local address.

```sh
BASE_URL=http://127.0.0.1:5173 node tests/game.cjs
```

The browser test uses a fresh temporary profile. Set `SCREENSHOTS` to a directory to capture each camera view and decision.

## Inside the game

The app uses React, TypeScript, Vite and Three.js. The models, illustrations, animations and interface sounds are generated locally. Nunito and Lilita One are bundled through Fontsource. Icons come from Lucide.

- [src/company.ts](src/company.ts) contains the rules and customer stories. [src/company.test.ts](src/company.test.ts) plays two complete campaigns.
- [src/App.tsx](src/App.tsx) controls menus, decisions and keyboard input. [src/storage.ts](src/storage.ts) manages local saves.
- [src/world/stage.ts](src/world/stage.ts) handles the camera, lighting, input and render loop.
- [src/world/office.ts](src/world/office.ts), [founder.ts](src/world/founder.ts) and [awards.ts](src/world/awards.ts) build the room, animated character and collectibles.
- [src/world/bay.ts](src/world/bay.ts) paints the distant skyline and animates its lights. [screen.ts](src/world/screen.ts) draws the desk monitor.
