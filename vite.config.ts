import { defineConfig } from "vite";

export default defineConfig({
  // Relative URLs, so the build works from any sub-path (GitHub Pages).
  base: "./",
  build: { outDir: "site", chunkSizeWarningLimit: 900 },
  server: { port: 5188, strictPort: true },
});
