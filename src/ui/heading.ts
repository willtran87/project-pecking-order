// What the browser's tab says, for a player with something else in front of the office.

import { AWAY_CAP_SECONDS, AWAY_MIN_SECONDS, MANAGER_CAP_SECONDS } from "../sim/balance.ts";
import { tidy, type Game } from "../sim/game.ts";
import { clockTime, eggs } from "../sim/offers.ts";

/** How the day is going, while the page can be seen. */
export function heading(g: Game): string {
  const { visit, clock, truck, moving, eggs: held } = g.state;
  if (moving) return "Moving day";
  if (visit) {
    if (visit.stage === "choose") return `${eggs(visit.shortfall)} short. Who goes?`;
    if (visit.stage === "nobody") return "5:00, nobody came";
    return visit.stage === "wait" ? "The farmer is waiting" : "The farmer is here";
  }
  const now = clockTime(clock);
  if (truck) return `${now}, nothing due`;
  const { amount } = g.due;
  if (held >= amount) return `${now}, ready`;
  // To two figures, so that it does not flicker.
  return g.projected >= amount ? `${now}, on pace` : `${now}, ${eggs(tidy(amount - g.projected))} short`;
}

/** What has become of the office, while the page is hidden. The day stands still, so the time would be old news. */
export function awayHeading(g: Game, seconds: number): string {
  if (seconds < AWAY_MIN_SECONDS) return "";
  if (seconds > AWAY_CAP_SECONDS && g.sheCanRun) {
    return `${g.state.manager!.name} ${seconds < MANAGER_CAP_SECONDS ? "is running things" : "has gone home"}`;
  }
  return seconds < AWAY_CAP_SECONDS || g.sheCanRun ? `${eggs(g.state.overtime + g.overtimeFor(seconds))} overtime eggs` : "Overtime is full";
}
