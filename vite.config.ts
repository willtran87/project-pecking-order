import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { defineConfig } from "vite";
import { offline } from "./scripts/offline.ts";

const here = (path: string) => new URL(path, import.meta.url);
const models = readFileSync(here("./public/models/kit.glb"));
const kit = { bytes: models.length, mark: createHash("sha256").update(models).digest("hex").slice(0, 8) };

export default defineConfig({
  // Relative URLs, so the build works from any sub-path (GitHub Pages).
  base: "./",
  build: { outDir: "site", chunkSizeWarningLimit: 900 },
  plugins: [offline(kit)],
  server: { port: 5188, strictPort: true },
  // See src/build.d.ts.
  define: {
    __VERSION__: JSON.stringify((JSON.parse(readFileSync(here("./package.json"), "utf8")) as { version: string }).version),
    __KIT__: JSON.stringify(kit),
  },
});
