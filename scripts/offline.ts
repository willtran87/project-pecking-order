// Writes site/sw.js, which lets the game open without a connection. Used by vite.config.ts.
//
// The first visit puts every file of the game aside. After that the page itself always
// comes from the network if there is one, so an update is never held back, and everything
// it asks for comes from what was put aside, if it is the same file: the names of the
// files change with what is in them. A new version puts its own files aside and throws
// the old ones out once no tab is using them.

import { createHash } from "node:crypto";
import type { Plugin } from "vite";

/** Seconds to wait for a connection that is there but going nowhere. */
const PATIENCE = 4;

export function worker(files: readonly string[], mark: string): string {
  return `const HERE = "pecking-order ${mark}";
const FILES = ${JSON.stringify(files)};
const PAGE = new URL("./", self.registration.scope).href;

addEventListener("install", (e) => e.waitUntil(caches.open(HERE).then((c) => c.addAll(FILES.map((f) => new Request(new URL(f, PAGE), { cache: "no-cache" }))))));

addEventListener("activate", (e) => e.waitUntil((async () => {
  for (const name of await caches.keys()) if (name.startsWith("pecking-order ") && name !== HERE) await caches.delete(name);
  await clients.claim();
})()));

addEventListener("fetch", (e) => {
  const { request } = e;
  if (request.method !== "GET" || !request.url.startsWith(PAGE)) return;
  if (request.mode === "navigate") {
    // A page of its own, such as the licences, is not the game.
    const url = new URL(request.url);
    if (url.pathname !== new URL(PAGE).pathname && !url.pathname.endsWith("/index.html")) return;
    e.respondWith(page(request));
  } else e.respondWith(caches.match(request, { ignoreVary: true }).then((had) => had ?? fetch(request)));
});

async function page(request) {
  const kept = () => caches.open(HERE).then((c) => c.match(PAGE, { ignoreVary: true }));
  const late = new Promise((done) => setTimeout(done, ${PATIENCE * 1000}));
  // Not the browser's own copy, which GitHub Pages lets it keep for ten minutes.
  const asked = fetch(request, { cache: "no-cache" }).catch(() => null);
  const first = await Promise.race([asked, late.then(kept)]);
  // Neither no answer nor an error from the server is any use to somebody who wants to play.
  return (first?.ok ? first : await kept()) ?? (await asked) ?? Response.error();
}
`;
}

export function offline(kit: { mark: string }): Plugin {
  return {
    name: "offline",
    apply: "build",
    // After the page has been written, because a change to it is a new version too.
    enforce: "post",
    generateBundle(_, bundle) {
      const hash = createHash("sha256").update(kit.mark);
      const files = ["./", `models/kit.glb?${kit.mark}`, "icon.svg", "app.webmanifest", "licences.txt"];
      for (const [name, file] of Object.entries(bundle).sort(([a], [b]) => (a < b ? -1 : 1))) {
        hash.update(name).update(file.type === "chunk" ? file.code : file.source);
        // Browsers that can do this at all have no use for the older kind of font file.
        if (name !== "index.html" && !/\.woff$|vietnamese/.test(name)) files.push(name);
      }
      if (!bundle["index.html"]) this.error("The page has to be there before sw.js can be written");
      this.emitFile({ type: "asset", fileName: "sw.js", source: worker(files, hash.digest("hex").slice(0, 12)) });
    },
  };
}
