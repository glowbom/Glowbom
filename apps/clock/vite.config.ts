import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
import { filesForBuild } from "./src/remix";

export default defineConfig({
  base: "./",
  plugins: [react(), {
    name: "app-templates",
    apply: "build",
    generateBundle() {
      for (const [fileName, source] of Object.entries(filesForBuild())) {
        this.emitFile({ type: "asset", fileName, source });
      }
    },
  }],
});
