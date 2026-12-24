// Small pictures of everything in the shop. `npm run pictures` takes them.

const files = import.meta.glob<string>("./pictures/*.webp", { eager: true, query: "?no-inline", import: "default" });

/** Where each picture is, by its name: "rank-0", "coffee". */
export const PICTURES: ReadonlyMap<string, string> = new Map(
  Object.entries(files).map(([path, url]) => [path.slice("./pictures/".length, -".webp".length), url]),
);

/** Fetch them while the office is loading, so the shop never opens without them. */
export function loadPictures(): void {
  for (const url of PICTURES.values()) new Image().src = url;
}
