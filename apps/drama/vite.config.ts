import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
import { filesForBuild } from "./src/remix";
import { example, starter, storyStill } from "./src/config";
import { exportZip, type Media } from "./src/archive";

export default defineConfig({
  base: "./",
  plugins: [react(), {
    name: "app-templates",
    apply: "build",
    async generateBundle(_, bundle) {
      // Keep the text-only templates available to agents. Bundle the public
      // illustrations with the starter so it can travel without the player.
      for (const [fileName, source] of Object.entries(filesForBuild())) {
        this.emitFile({ type: "asset", fileName, source });
      }
      const series = structuredClone(starter);
      const files: Media = new Map();
      for (const [i, episode] of series.episodes.entries()) {
        for (const [j, scene] of episode.scenes.entries()) {
          const name = storyStill(i, j);
          const path = "media/" + name + ".webp";
          scene.media = path;
          if (files.has(path)) continue;
          const image = Object.values(bundle).find(asset =>
            asset.type === "asset" && asset.names.includes(name + ".webp"));
          if (image?.type !== "asset") throw new Error("Missing starter image " + path);
          files.set(path, new Blob([image.source], { type: "image/webp" }));
        }
      }
      for (const [fileName, blob] of [
        ["starter.zip", await exportZip(series, files)],
        ["example.zip", await exportZip(example, new Map())],
      ] as const) {
        this.emitFile({ type:"asset", fileName, source:new Uint8Array(await blob.arrayBuffer()) });
      }
    },
  }],
});
