// Takes the shop's pictures in a browser and saves them to src/ui/pictures/.
//   npm run pictures      after `npm run models`, when something in the shop has changed
// Set BROWSER to use a particular Chrome, Edge or Chromium.

import { spawn } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { createServer } from "vite";

const OUT = "src/ui/pictures";
const PATIENCE = 60_000;

const browser = [
  process.env.BROWSER,
  "C:/Program Files/Google/Chrome/Application/chrome.exe",
  "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
  "/usr/bin/google-chrome",
  "/usr/bin/chromium",
].find((path) => path && existsSync(path));
if (!browser) {
  console.error("Could not find Chrome or Edge. Set BROWSER to its path.");
  process.exit(1);
}

let arrived;
const pictures = new Promise((resolve) => (arrived = resolve));
const server = await createServer({
  configFile: false,
  // Its own cache, so it cannot disturb a development server that is running.
  cacheDir: "node_modules/.vite-pictures",
  logLevel: "error",
  server: { port: 5190, hmr: false, watch: null },
  plugins: [{
    name: "pictures",
    configureServer: ({ middlewares }) => void middlewares.use("/taken", (request, response) => {
      const parts = [];
      request.on("data", (part) => parts.push(part));
      request.on("end", () => {
        response.end();
        arrived(JSON.parse(Buffer.concat(parts).toString()));
      });
    }),
  }],
});
await server.listen();

const profile = mkdtempSync(join(tmpdir(), "pecking-order-"));
const page = spawn(browser, [
  "--headless=new", "--no-first-run", "--enable-unsafe-swiftshader", `--user-data-dir=${profile}`,
  `${server.resolvedUrls.local[0]}scripts/pictures/page.html`,
], { stdio: "ignore" });
const gone = new Promise((resolve) => page.on("exit", resolve).on("error", resolve));
const late = new Promise((resolve) => setTimeout(resolve, PATIENCE, { error: "The browser sent nothing back." }).unref());

const taken = await Promise.race([pictures, late]);
page.kill();
await gone;
await server.close();
rmSync(profile, { recursive: true, force: true, maxRetries: 10, retryDelay: 200 });

if (taken.error) {
  console.error(taken.error);
  process.exit(1);
}
for (const old of readdirSync(OUT)) if (old.endsWith(".webp") && !(old.slice(0, -5) in taken)) rmSync(join(OUT, old));
let bytes = 0;
for (const [name, url] of Object.entries(taken)) {
  const file = Buffer.from(url.split(",")[1], "base64");
  writeFileSync(join(OUT, `${name}.webp`), file);
  bytes += file.length;
}
// tests/pictures.test.ts uses this to notice when the models have moved on.
writeFileSync(join(OUT, "models.sha256"), `${createHash("sha256").update(readFileSync("public/models/kit.glb")).digest("hex")}\n`);
console.log(`${Object.keys(taken).length} pictures, ${Math.round(bytes / 1024)} KB, in ${OUT}`);
process.exit(0);
