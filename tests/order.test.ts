import assert from "node:assert/strict";
import { test } from "node:test";
import { byUse, heldStill } from "../src/ui/order.ts";

const row = (key: string, sold = false, blocked = false) => ({ key, sold, blocked });

test("the shop lists what can be bought first, and keeps the ladder's order otherwise", () => {
  const list = [row("hire", false, true), row("clerk", false, true), row("coffee", true), row("actuary"), row("director")];
  assert.deepEqual(byUse(list), ["actuary", "director", "hire", "clerk", "coffee"]);
});

test("nothing moves under a hand: sold rows stay put and new ones go last", () => {
  const now = ["coffee", "cooler", "gone"];
  const list = [row("cooler"), row("coffee", true), row("mainframe")];
  assert.deepEqual(heldStill(now, list), ["coffee", "cooler", "mainframe"]);
});
