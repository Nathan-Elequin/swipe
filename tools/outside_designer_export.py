#!/usr/bin/env python3
"""Export live catalog tables for the outside-designer package.

stdlib only. Reads data/catalog.json (+ campaign.json for biome labels) and
writes Markdown + CSV into design/outside-designer-package/.

Usage (from repo root):
  python3 tools/outside_designer_export.py
"""

from __future__ import annotations

import csv
import json
import sys
from collections import Counter, defaultdict
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CATALOG_PATH = ROOT / "data" / "catalog.json"
CAMPAIGN_PATH = ROOT / "data" / "campaign.json"
OUT_DIR = ROOT / "design" / "outside-designer-package"

ITEM_FIELDS = [
    "id",
    "name",
    "status",
    "pool",
    "biome",
    "tier",
    "rarity",
    "mode_pool",
    "card_color",
    "ability",
    "explainer",
    "call_name",
    "reminder",
    "log_hint",
    "atk_base",
    "hp_base",
    "atk_formula",
    "hp_formula",
    "count",
    "priority",
    "ops_kind",
    "ops_json",
    "flow",
    "notes",
    "flags_art",
    "flags_dev",
    "flags_hide",
    "review",
    "author_lock",
]

MONSTER_FIELDS = [
    "id",
    "name",
    "status",
    "pool",
    "biome",
    "tier",
    "rarity",
    "mode_pool",
    "ability",
    "explainer",
    "call_name",
    "reminder",
    "log_hint",
    "hp_base",
    "atk_base",
    "hp_formula",
    "atk_formula",
    "count",
    "priority",
    "ops_kind",
    "ops_json",
    "flow",
    "notes",
    "flags_art",
    "flags_dev",
    "flags_hide",
    "review",
    "author_lock",
]

POOL_ASIDE = {-1, 0}


def load_json(path: Path) -> dict:
    with path.open(encoding="utf-8") as f:
        data = json.load(f)
    if not isinstance(data, dict):
        raise SystemExit(f"{path} is not a JSON object")
    return data


def biome_map(campaign: dict) -> dict[int, str]:
    out: dict[int, str] = {}
    pools = campaign.get("card_pools") or campaign.get("bucket_pools") or {}
    biomes = {str(b.get("id")): str(b.get("name", b.get("id"))) for b in campaign.get("biomes") or []}
    for pool_s, biome_id in pools.items():
        try:
            pool_i = int(pool_s)
        except (TypeError, ValueError):
            continue
        out[pool_i] = f"{biome_id} ({biomes.get(str(biome_id), biome_id)})"
    return out


def flat_num(row: dict, key: str, nested: str | None = None):
    if row.get(key) is not None and row.get(key) != "":
        return row.get(key)
    if nested and isinstance(row.get(nested), dict):
        return row[nested].get("base")
    return ""


def ops_bits(row: dict) -> tuple[str, str]:
    ops = row.get("ops")
    if not isinstance(ops, dict) or not ops:
        return "", ""
    return str(ops.get("kind") or ""), json.dumps(ops, ensure_ascii=False, separators=(",", ":"))


def flags(row: dict) -> dict:
    f = row.get("flags") if isinstance(row.get("flags"), dict) else {}
    return {
        "flags_art": bool(f.get("art", False)),
        "flags_dev": bool(f.get("dev", False)),
        "flags_hide": bool(f.get("hide", False)),
    }


def normalize_item(row: dict, biomes: dict[int, str]) -> dict:
    pool = row.get("pool")
    try:
        pool_i = int(pool) if pool is not None else None
    except (TypeError, ValueError):
        pool_i = None
    ops_kind, ops_json = ops_bits(row)
    fl = flags(row)
    biome = biomes.get(pool_i, "Aside / Token / special") if pool_i in POOL_ASIDE or pool_i is None else biomes.get(pool_i, f"pool {pool_i}")
    if pool_i in POOL_ASIDE:
        biome = "Aside / Token / special"
    return {
        "id": row.get("id", ""),
        "name": row.get("name", ""),
        "status": row.get("status", ""),
        "pool": pool if pool is not None else "",
        "biome": biome,
        "tier": row.get("tier", ""),
        "rarity": row.get("rarity", ""),
        "mode_pool": row.get("mode_pool", ""),
        "card_color": row.get("card_color", ""),
        "ability": row.get("ability") or "",
        "explainer": row.get("explainer") or "",
        "call_name": row.get("call_name") or "",
        "reminder": row.get("reminder") or "",
        "log_hint": row.get("log_hint") or "",
        "atk_base": flat_num(row, "atk_base"),
        "hp_base": flat_num(row, "hp_base"),
        "atk_formula": row.get("atk_formula") or "",
        "hp_formula": row.get("hp_formula") or "",
        "count": row.get("count", ""),
        "priority": row.get("priority", ""),
        "ops_kind": ops_kind,
        "ops_json": ops_json,
        "flow": row.get("flow") or "",
        "notes": row.get("notes") or "",
        "review": row.get("review") or "",
        "author_lock": bool(row.get("author_lock", False)),
        **fl,
    }


def normalize_monster(row: dict, biomes: dict[int, str]) -> dict:
    pool = row.get("pool")
    try:
        pool_i = int(pool) if pool is not None else None
    except (TypeError, ValueError):
        pool_i = None
    ops_kind, ops_json = ops_bits(row)
    fl = flags(row)
    if pool_i in POOL_ASIDE or pool_i is None:
        biome = "Aside / Token / special"
    else:
        biome = biomes.get(pool_i, f"pool {pool_i}")
    return {
        "id": row.get("id", ""),
        "name": row.get("name", ""),
        "status": row.get("status", ""),
        "pool": pool if pool is not None else "",
        "biome": biome,
        "tier": row.get("tier", ""),
        "rarity": row.get("rarity", ""),
        "mode_pool": row.get("mode_pool", ""),
        "ability": row.get("ability") or "",
        "explainer": row.get("explainer") or "",
        "call_name": row.get("call_name") or "",
        "reminder": row.get("reminder") or "",
        "log_hint": row.get("log_hint") or "",
        "hp_base": flat_num(row, "hp_base", "hp"),
        "atk_base": flat_num(row, "atk_base", "atk"),
        "hp_formula": row.get("hp_formula") or "",
        "atk_formula": row.get("atk_formula") or "",
        "count": row.get("count", ""),
        "priority": row.get("priority", ""),
        "ops_kind": ops_kind,
        "ops_json": ops_json,
        "flow": row.get("flow") or "",
        "notes": row.get("notes") or "",
        "review": row.get("review") or "",
        "author_lock": bool(row.get("author_lock", False)),
        **fl,
    }


def md_escape(val) -> str:
    s = "" if val is None else str(val)
    return s.replace("|", "\\|").replace("\n", " ").replace("\r", "")


def write_csv(path: Path, fields: list[str], rows: list[dict]) -> None:
    with path.open("w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=fields, extrasaction="ignore")
        w.writeheader()
        for row in rows:
            w.writerow({k: row.get(k, "") for k in fields})


def pool_sort_key(pool) -> tuple:
    try:
        return (0, int(pool))
    except (TypeError, ValueError):
        return (1, str(pool))


def write_items_md(path: Path, rows: list[dict], generated: str) -> None:
    live = [r for r in rows if r["status"] == "live" and not r["flags_hide"]]
    other = [r for r in rows if r not in live]
    lines = [
        "# Items — exported from `data/catalog.json`",
        "",
        f"Generated: `{generated}`",
        "",
        "Regenerate with `python3 tools/outside_designer_export.py`.",
        "",
        "## Counts",
        "",
        f"- Catalog rows: **{len(rows)}**",
        f"- Live + visible (not `flags.hide`): **{len(live)}**",
        f"- Other (todo / hold / retired / hidden): **{len(other)}**",
        "",
        "Pool 1–5 maps to biomes via `data/campaign.json` `card_pools`. Pool −1 / 0 are Aside / Token / special.",
        "",
        "**Ground truth note:** Ability text and numbers below are from the catalog. Many behaviors are implemented in `scripts/main.gd` (ITEM ops table + specials). Empty `ops` does not mean the card is inert — verify in code.",
        "",
    ]
    by_pool: dict = defaultdict(list)
    for r in live:
        by_pool[r["pool"]].append(r)
    for pool in sorted(by_pool.keys(), key=pool_sort_key):
        group = sorted(by_pool[pool], key=lambda x: (int(x["tier"] or 0), str(x["name"])))
        biome = group[0]["biome"] if group else ""
        lines.append(f"## Pool {pool} — {biome}")
        lines.append("")
        lines.append("| Tier | Id | Name | Color | Ability | Explainer | Ops kind | Count |")
        lines.append("| ---: | --- | --- | --- | --- | --- | --- | ---: |")
        for r in group:
            lines.append(
                "| {tier} | `{id}` | {name} | {color} | {ability} | {explainer} | {ops} | {count} |".format(
                    tier=md_escape(r["tier"]),
                    id=md_escape(r["id"]),
                    name=md_escape(r["name"]),
                    color=md_escape(r["card_color"]),
                    ability=md_escape(r["ability"]),
                    explainer=md_escape(r["explainer"]),
                    ops=md_escape(r["ops_kind"] or "—(code)"),
                    count=md_escape(r["count"]),
                )
            )
        lines.append("")
    if other:
        lines.append("## Non-live / hidden")
        lines.append("")
        lines.append("| Status | Hide | Id | Name | Pool | Ability |")
        lines.append("| --- | --- | --- | --- | ---: | --- |")
        for r in sorted(other, key=lambda x: (str(x["status"]), str(x["id"]))):
            lines.append(
                "| {status} | {hide} | `{id}` | {name} | {pool} | {ability} |".format(
                    status=md_escape(r["status"]),
                    hide=md_escape(r["flags_hide"]),
                    id=md_escape(r["id"]),
                    name=md_escape(r["name"]),
                    pool=md_escape(r["pool"]),
                    ability=md_escape(r["ability"]),
                )
            )
        lines.append("")
    path.write_text("\n".join(lines), encoding="utf-8")


def write_monsters_md(path: Path, rows: list[dict], generated: str) -> None:
    live = [r for r in rows if r["status"] == "live" and not r["flags_hide"]]
    other = [r for r in rows if r not in live]
    lines = [
        "# Monsters — exported from `data/catalog.json`",
        "",
        f"Generated: `{generated}`",
        "",
        "Regenerate with `python3 tools/outside_designer_export.py`.",
        "",
        "## Counts",
        "",
        f"- Catalog rows: **{len(rows)}**",
        f"- Live + visible (not `flags.hide`): **{len(live)}**",
        f"- Other (todo / hold / retired / hidden): **{len(other)}**",
        "",
        "HP/ATK columns are catalog bases. Formulas (Dire Wolf ATK = your HP, Slime ATK = HP, etc.) live in Ability text and `scripts/main.gd` monster specials.",
        "",
        "Player-facing UI never shows the words Tier / ATK / Weak / Tough / Deadly; those are design labels only.",
        "",
    ]
    by_pool: dict = defaultdict(list)
    for r in live:
        by_pool[r["pool"]].append(r)
    for pool in sorted(by_pool.keys(), key=pool_sort_key):
        group = sorted(by_pool[pool], key=lambda x: (int(x["tier"] or 0), str(x["name"])))
        biome = group[0]["biome"] if group else ""
        lines.append(f"## Pool {pool} — {biome}")
        lines.append("")
        lines.append("| Tier | Id | Name | HP | ATK | Call name | Ability | Count |")
        lines.append("| ---: | --- | --- | ---: | ---: | --- | --- | ---: |")
        for r in group:
            lines.append(
                "| {tier} | `{id}` | {name} | {hp} | {atk} | {call} | {ability} | {count} |".format(
                    tier=md_escape(r["tier"]),
                    id=md_escape(r["id"]),
                    name=md_escape(r["name"]),
                    hp=md_escape(r["hp_base"]),
                    atk=md_escape(r["atk_base"]),
                    call=md_escape(r["call_name"]),
                    ability=md_escape(r["ability"]),
                    count=md_escape(r["count"]),
                )
            )
        lines.append("")
    if other:
        lines.append("## Non-live / hidden")
        lines.append("")
        lines.append("| Status | Hide | Id | Name | Pool | HP | ATK | Ability |")
        lines.append("| --- | --- | --- | --- | ---: | ---: | ---: | --- |")
        for r in sorted(other, key=lambda x: (str(x["status"]), str(x["id"]))):
            lines.append(
                "| {status} | {hide} | `{id}` | {name} | {pool} | {hp} | {atk} | {ability} |".format(
                    status=md_escape(r["status"]),
                    hide=md_escape(r["flags_hide"]),
                    id=md_escape(r["id"]),
                    name=md_escape(r["name"]),
                    pool=md_escape(r["pool"]),
                    hp=md_escape(r["hp_base"]),
                    atk=md_escape(r["atk_base"]),
                    ability=md_escape(r["ability"]),
                )
            )
        lines.append("")
    # Simple distribution appendix
    lines.append("## Stat snapshot (live + visible)")
    lines.append("")
    hp_vals = []
    atk_vals = []
    for r in live:
        try:
            hp_vals.append(float(r["hp_base"]))
        except (TypeError, ValueError):
            pass
        try:
            atk_vals.append(float(r["atk_base"]))
        except (TypeError, ValueError):
            pass
    if hp_vals:
        lines.append(
            f"- HP bases: n={len(hp_vals)}, min={min(hp_vals):g}, max={max(hp_vals):g}, mean={sum(hp_vals)/len(hp_vals):.2f}"
        )
    if atk_vals:
        lines.append(
            f"- ATK bases: n={len(atk_vals)}, min={min(atk_vals):g}, max={max(atk_vals):g}, mean={sum(atk_vals)/len(atk_vals):.2f}"
        )
    lines.append(f"- Tier mix: {dict(Counter(int(r['tier'] or 0) for r in live))}")
    lines.append("")
    path.write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    catalog = load_json(CATALOG_PATH)
    campaign = load_json(CAMPAIGN_PATH) if CAMPAIGN_PATH.exists() else {}
    biomes = biome_map(campaign)
    items = [normalize_item(r, biomes) for r in catalog.get("items") or []]
    monsters = [normalize_monster(r, biomes) for r in catalog.get("monsters") or []]
    generated = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    write_csv(OUT_DIR / "items.csv", ITEM_FIELDS, items)
    write_csv(OUT_DIR / "monsters.csv", MONSTER_FIELDS, monsters)
    write_items_md(OUT_DIR / "ITEMS.md", items, generated)
    write_monsters_md(OUT_DIR / "MONSTERS.md", monsters, generated)

    live_i = sum(1 for r in items if r["status"] == "live" and not r["flags_hide"])
    live_m = sum(1 for r in monsters if r["status"] == "live" and not r["flags_hide"])
    print(f"Wrote {OUT_DIR}/ITEMS.md ({len(items)} rows, {live_i} live+visible)")
    print(f"Wrote {OUT_DIR}/MONSTERS.md ({len(monsters)} rows, {live_m} live+visible)")
    print(f"Wrote {OUT_DIR}/items.csv and monsters.csv")
    return 0


if __name__ == "__main__":
    sys.exit(main())
