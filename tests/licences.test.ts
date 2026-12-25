import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const read = (path: string) => readFileSync(new URL(`../${path}`, import.meta.url), "utf8").replaceAll("\r\n", "\n");

test("Everything the game is made with has its licence in the file that goes out with it", () => {
  const file = read("public/licences.txt");
  const { dependencies } = JSON.parse(read("package.json")) as { dependencies: Record<string, string> };
  for (const name of Object.keys(dependencies)) {
    assert.ok(file.includes(read(`node_modules/${name}/LICENSE`).trim()), `public/licences.txt is missing ${name}, or has an old copy of its licence`);
  }
});
