// Finds Blender and runs blender/build_kit.py.
//   npm run models
//   npm run models -- --preview <folder>   renders contact sheets instead of saving the .blend
// Set BLENDER to use a particular install.

import { spawnSync } from "node:child_process";
import { existsSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { gzipSync } from "node:zlib";
import { pack } from "./pack.mjs";

function findBlender() {
  if (process.env.BLENDER) return process.env.BLENDER;
  const base = "C:/Program Files/Blender Foundation";
  if (existsSync(base)) {
    const versions = readdirSync(base).sort((a, b) => b.localeCompare(a, undefined, { numeric: true }));
    for (const v of versions) {
      const exe = join(base, v, "blender.exe");
      if (existsSync(exe)) return exe;
    }
  }
  const mac = "/Applications/Blender.app/Contents/MacOS/Blender";
  return existsSync(mac) ? mac : "blender";
}

const extra = process.argv.slice(2).map((a, i, all) => (all[i - 1] === "--preview" ? resolve(a) : a));
const script = resolve("blender/build_kit.py");
const run = spawnSync(findBlender(), ["-b", "--factory-startup", "--python-exit-code", "1", "-P", script, "--", ...extra], { encoding: "utf8" });
const log = `${run.stdout ?? ""}${run.stderr ?? ""}`;
const failed = run.error || run.status !== 0;
console.log(failed ? log.slice(-4000) : log.split("\n").filter((l) => l.startsWith("KIT")).join("\n"));
if (run.error) console.error(`Could not start Blender: ${run.error.message}. Set BLENDER to its path.`);
if (failed) process.exit(1);

const KIT = resolve("public/models/kit.glb");
const kit = pack(readFileSync(KIT));
writeFileSync(KIT, kit);
console.log(`kit.glb is ${(kit.length / 1e6).toFixed(2)} MB, or ${(gzipSync(kit).length / 1e6).toFixed(2)} MB to download`);
