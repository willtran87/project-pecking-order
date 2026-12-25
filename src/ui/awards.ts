// The board with the service awards on it.

import type { Awards } from "../save.ts";
import { AWARDS } from "../sim/awards.ts";
import { OFFICES } from "../sim/company.ts";
import type { Page } from "./menu.ts";

export const held = (awards: Awards): number => AWARDS.filter((a) => awards.has(a.id)).length;

export function awardsPage(awards: Awards, leave?: () => void): Page {
  const n = held(awards);
  const sealed = AWARDS.filter((a) => a.sealed && !awards.has(a.id)).length;
  return {
    head: "Service awards",
    say: `${n} of ${AWARDS.length}. They are yours to keep, even if you open a new office.`,
    body: () => {
      const list = document.createElement("dl");
      list.className = "awards";
      const row = (name: string, what: string, where: string, given: boolean) => {
        const node = document.createElement("div");
        const dt = document.createElement("dt");
        const small = document.createElement("small");
        const dd = document.createElement("dd");
        node.classList.toggle("given", given);
        small.textContent = what;
        dt.append(name, small);
        dd.textContent = where;
        node.append(dt, dd);
        list.append(node);
      };
      for (const { id, name, what, sealed: secret } of AWARDS) {
        const given = awards.get(id);
        if (given === undefined && secret) continue;
        row(name, what, given === undefined ? "Not yet" : given ? `${OFFICES[given.office]!.name}, day ${given.day}` : "On file", given !== undefined);
      }
      if (sealed) row("Confidential", sealed === 1 ? "One more, to be announced" : `${sealed} more, to be announced`, "", false);
      return list;
    },
    lines: [],
    ...(leave ? { out: "Back to work", leave } : {}),
  };
}
