// What order the shop lists things in, and when it may change its mind.

export interface Listed {
  key: string;
  /** Sold out, or already in the office. */
  sold: boolean;
  /** No amount of eggs would buy it right now. */
  blocked: boolean;
}

/** What can be bought first, then what has to wait, then what is already here. */
export function byUse(list: readonly Listed[]): string[] {
  const place = (o: Listed) => (o.sold ? 2 : o.blocked ? 1 : 0);
  return [...list].sort((a, b) => place(a) - place(b)).map((o) => o.key);
}

/**
 * While a hand is on the list nothing may move under it, or the next tap buys
 * something else. Rows keep their places and new ones join at the end.
 */
export function heldStill(now: readonly string[], list: readonly Listed[]): string[] {
  const keys = new Set(list.map((o) => o.key));
  const kept = now.filter((key) => keys.has(key));
  return [...kept, ...byUse(list).filter((key) => !kept.includes(key))];
}
