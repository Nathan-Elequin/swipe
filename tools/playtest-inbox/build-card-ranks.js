// Writes playtest/telemetry-ranks.js: each card's rank and name, read from
// data/catalog.json. The dashboard uses it because today's playtest events carry
// a card's id but not its rank. Re-run after cards change rank or are added:
//
//   node tools/playtest-inbox/build-card-ranks.js

import { readFileSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

const root = new URL("../../", import.meta.url);
const catalog = JSON.parse(readFileSync(new URL("data/catalog.json", root), "utf8"));

function table(cards) {
  const out = {};
  for (const card of cards || []) {
    const id = String(card.id || "").trim();
    if (!id) continue;
    out[id] = [Number(card.tier) || 0, String(card.name || id)];
  }
  return out;
}

const ranks = { items: table(catalog.items), monsters: table(catalog.monsters) };
const target = new URL("playtest/telemetry-ranks.js", root);
writeFileSync(target, "window.RANKS=" + JSON.stringify(ranks) + ";\n", "utf8");
console.log(
  Object.keys(ranks.items).length + " items, " + Object.keys(ranks.monsters).length + " monsters -> " + fileURLToPath(target)
);
