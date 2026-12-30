# Turn a walk into a running game

You need World, a video of your walk and an agent that can inspect video and create ZIP files. You can try the [Kavala map](kavala.json) without sharing a video.

## Record the tutorial

1. **Show the original.** Open World in San Francisco. Point out the bridge and the runner.
2. **Copy the instructions.** Choose **Copy instructions** under the game. To keep an existing runner or other custom settings, use **Customize** → **Customize with an agent** → **Copy instructions** inside the game.
3. **Attach the walk.** In a new chat, paste the instructions, attach your video and add the request below. Share only footage you want that agent to see. If it cannot read video, attach ordered screenshots instead.
4. **Try the result.** Download the ZIP the agent returns. Keep it zipped. In World, choose **Import ZIP**. Move along the route and compare the scenery with the footage.
5. **Save the new city.** Choose **Save as copy**. Open **Customize** to switch between your original and the new version. Choose **Export ZIP** under **Customize with an agent** to share the map. Export omits the video and player progress.

> Change my world into Kavala, Greece, using this video of my morning walk. Follow the bends and slopes. Put the harbor, boats, hilltop fortress, waterfront apartments and beach on the correct sides. Keep my runner and controls. Leave out cars and people. Start at dawn. Give me a World ZIP I can import.

## What to show on screen

- Compare the boats and fortress at the opening with the 3D harbor. Move down the tiled quay, past the shops and palms.
- Show the railings and apartment balconies along the coast, then the beach. The light brightens as you run.
- The recording returns to the harbor. The game uses the outward walk as one course. Finish all three markers to run it in reverse.
- For a quick demonstration without waiting for an agent, choose **Customize** → **Try Kavala**. Or import the sample Kavala ZIP. The sample is a hand-tuned interpretation of the supplied walk. Your agent may choose different distances and details.

## If the scene still shows San Francisco

Send the agent the exported settings and the exact error, if any. Ask it to include a complete `config.map` with `path`, `width`, `zones` and `props`. The [map guide](FORMAT.md) describes the supported shapes and limits. Changing names or colors alone keeps San Francisco. A valid ZIP has just one file named `world.json` at its root.

The agent estimates an open route from visible landmarks. It cannot recover unseen streets or exact survey measurements. World draws the route from data with a library of 3D objects. Video processing happens in the chat you choose. The game itself never uploads or embeds the footage.
