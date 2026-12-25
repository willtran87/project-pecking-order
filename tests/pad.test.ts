import assert from "node:assert/strict";
import { test } from "node:test";
import { Hands, inHand, namesFor, nearest, type Box, type Held } from "../src/ui/pad.ts";

const pad = (buttons: number[] = [], axes: number[] = [0, 0, 0, 0]): Held => ({
  axes,
  buttons: Array.from({ length: 17 }, (_, i) => ({ pressed: buttons.includes(i), value: buttons.includes(i) ? 1 : 0 })),
});

test("A button counts once, however long it is held", () => {
  const hands = new Hands();
  assert.deepEqual(hands.read(pad([0]), 0.016).deeds, ["press"]);
  assert.deepEqual(hands.read(pad([0]), 0.016).deeds, []);
  const up = hands.read(pad(), 0.016);
  assert.equal(up.letGo, true);
  assert.equal(hands.read(pad(), 0.016).letGo, false);
  assert.deepEqual(hands.read(pad([0, 9]), 0.016).deeds, ["press", "pause"]);
});

test("A held direction steps once, waits, then keeps stepping", () => {
  const hands = new Hands();
  const ways: number[] = [];
  for (let i = 0; i < 60; i++) if (hands.read(pad([13]), 0.0166).way === "down") ways.push(i);
  assert.equal(ways[0], 0);
  assert.ok(ways[1]! > 18, `it repeated after ${ways[1]} frames`);
  assert.ok(ways.length >= 5 && ways.length <= 8, `${ways.length} steps in a second`);
});

test("A stick that does not rest quite in the middle does nothing", () => {
  const hands = new Hands();
  const { way, look } = hands.read(pad([], [0.12, -0.15, 0.1, 0.18]), 1);
  assert.equal(way, null);
  assert.deepEqual(look, { x: 0, y: 0, zoom: 0 });
  assert.equal(hands.read(pad([], [0.2, -0.9, 0, 0]), 0.016).way, "up");
  assert.equal(hands.read(pad([], [0, 0, 1, 0]), 0.016).look.x, 1);
});

test("The outline goes to what is straight ahead before what is close by", () => {
  const box = (left: number, top: number, width = 100, height = 40): Box => ({ left, top, right: left + width, bottom: top + height });
  const from = box(100, 100);
  assert.equal(nearest(from, [box(100, 200), box(230, 145)], "down"), 0);
  assert.equal(nearest(from, [box(100, 200), box(230, 100)], "right"), 1);
  assert.equal(nearest(from, [box(100, 200)], "up"), -1);
  // The rows of the shop are as wide as the tabs together, and the tabs are over them.
  const tabs = [box(0, 0, 90), box(90, 0, 90), box(180, 0, 90)];
  assert.ok(nearest(box(0, 60, 270), tabs, "up") >= 0);
});

test("With two plugged in, it listens to the one being used", () => {
  const idle = { index: 0, ...pad([]) };
  const used = { index: 1, ...pad([0]) };
  assert.equal(inHand([idle, used], -1)?.index, 1);
  assert.equal(inHand([idle, { ...used, ...pad([]) }], 1)?.index, 1);
  assert.equal(inHand([idle], 1)?.index, 0);
  assert.equal(inHand([], 1), undefined);
});

test("The buttons go by what is written on them", () => {
  assert.equal(namesFor("Xbox 360 Controller (XInput STANDARD GAMEPAD)").press, "A");
  assert.equal(namesFor("DualSense Wireless Controller (STANDARD GAMEPAD Vendor: 054c Product: 0ce6)").press, "Cross");
  assert.equal(namesFor("Pro Controller (STANDARD GAMEPAD Vendor: 057e Product: 2009)").press, "B");
  assert.equal(namesFor("Something else").back, "B");
});
