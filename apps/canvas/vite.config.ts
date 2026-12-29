import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
import { filesForBuild } from "./src/remix";
import { example, starter, schema } from "./src/config";
import { exportZip } from "./src/archive";

export default defineConfig({
  base: "./",
  plugins: [react(), {
    name: "app-templates",
    apply: "build",
    async generateBundle() {
      for (const [fileName, source] of Object.entries(filesForBuild())) {
        this.emitFile({ type: "asset", fileName, source });
      }
      for (const [name, config] of Object.entries({ starter, example })) {
        const blob = await exportZip(schema.parse(config), new Map());
        this.emitFile({type:"asset", fileName:name + ".zip", source:new Uint8Array(await blob.arrayBuffer())});
      }
    },
  }],
});
