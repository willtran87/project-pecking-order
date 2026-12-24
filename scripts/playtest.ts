// Reads the save files that players send back, and says how far each one got,
// who they kept and what they agreed to. See PLAYTEST.md for what to ask them.
//   npm run playtest -- <folder>
//
// The files hold an office and the time it was left, and nothing about the player.
// Name each file after whoever sent it, in whatever way you can tell them apart.

import { readdirSync, readFileSync, statSync } from "node:fs";
import { basename, join } from "node:path";
import { read } from "../src/save.ts";
import { RANKS } from "../src/sim/balance.ts";
import { OFFICES, POLICIES } from "../src/sim/company.ts";
import type { Hen } from "../src/sim/game.ts";
import { traitOf } from "../src/sim/traits.ts";

const folder = process.argv[2];
if (!folder || !statSync(folder, { throwIfNoEntry: false })?.isDirectory()) {
  console.error("Say which folder the save files are in: npm run playtest -- <folder>");
  process.exit(1);
}

const share = (part: number, whole: number): string => (whole ? `${Math.round((part / whole) * 100)}%` : "none");
const about = (h: Hen): string => `${h.name} (${[RANKS[h.rank]!.name.toLowerCase(), traitOf(h)?.name.toLowerCase(), `${h.days} ${h.days === 1 ? "day" : "days"}`].filter(Boolean).join(", ")})`;

const reached = OFFICES.map(() => 0);
const agreed = new Map<string, number>();
const managers: string[] = [];
let opened = 0;

const files = readdirSync(folder).filter((f) => f.endsWith(".json")).sort();
for (const file of files) {
  const who = basename(file, ".json");
  const office = read(readFileSync(join(folder, file), "utf8"));
  if (typeof office === "string") {
    console.log(`\n${who}\n  ${office === "newer" ? "From a newer version of the game than this one." : "Not a save this version can read."}`);
    continue;
  }
  const s = office.game.state;
  const { company, totals } = s;
  opened++;
  reached[company.office]!++;
  if (s.manager) managers.push(who);

  console.log(`\n${who}`);
  console.log(`  ${OFFICES[company.office]!.name}, day ${s.day}, ${s.hens.length} hens${s.truck ? ". The truck is theirs" : ""}`);
  for (const p of company.past) {
    console.log(`  Left ${OFFICES[p.office]!.name} on day ${p.days} with ${p.brought.join(", ")}. ${p.shares} shares, ${p.lost} hens gone with the farmer`);
  }
  for (const id of company.policies) {
    const { name } = POLICIES.find((p) => p.id === id)!;
    agreed.set(name, (agreed.get(name) ?? 0) + 1);
  }
  if (company.policies.length) console.log(`  Agreed: ${company.policies.map((id) => POLICIES.find((p) => p.id === id)!.name).join(", ")}`);
  console.log(`  Targets missed here: ${totals.missed} of ${totals.met + totals.missed} (${share(totals.missed, totals.met + totals.missed)}), ${totals.lost} hens lost`);
  if (s.manager) console.log(`  Manager: ${about(s.manager)}`);
  const old = [...s.hens].sort((a, b) => b.days - a.days).slice(0, 3);
  console.log(`  Longest here: ${old.map(about).join(", ")}`);
}

console.log(`\n${opened} of ${files.length} files read`);
if (opened) {
  console.log(`  Now in: ${reached.flatMap((n, i) => (n ? [`${OFFICES[i]!.name} ${n}`] : [])).join(", ")}`);
  console.log(`  Have a manager: ${managers.length}`);
  if (agreed.size) console.log(`  Agreed: ${[...agreed].sort((a, b) => b[1] - a[1]).map(([name, n]) => `${name} ${n}`).join(", ")}`);
}
