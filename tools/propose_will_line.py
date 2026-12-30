"""Build data/will-order.json as a numbered 1-item + 1-monster line.

Starter packets (pool 1 teachers first) all unlock together after the tutorial.
Later packets drip through Grandpa's Will. Same-rank pairs first; leftovers
that cannot match rank still pair so they can unlock, and the board flags them.
"""
from __future__ import annotations

import json
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PAIR_EXTRA = {"bracers"}
TYPE_OF = {"atk": "Attack", "blk": "Defense", "heal": "Defense", "defeat": "Cheese"}

# First six starter packets: tutorial verbs on both sides, same rank.
STARTER_HINTS = [
    ("throwing_knife", "goblin"),
    ("shield", "golem"),
    ("da_boot", "wizard"),
    ("net", "hornet_swarm"),
    ("smoke_bomb", "eel"),
    ("lollipop", "living_armor"),
]


def _load(name: str) -> dict:
    return json.loads((ROOT / "data" / name).read_text(encoding="utf-8"))


def _write(path: Path, data: dict) -> None:
    text = json.dumps(data, indent="\t", ensure_ascii=False) + "\n"
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(text, encoding="utf-8")
    tmp.replace(path)


def mill_cards(catalog: dict, runtime: dict) -> tuple[list[dict], list[dict], list[dict]]:
    ghosts: list[dict] = []
    out: dict[str, list[dict]] = {"item": [], "monster": []}
    for kind in ("item", "monster"):
        live = set(runtime.get(kind + "s") or [])
        for c in catalog.get(kind + "s") or []:
            cid = str(c.get("id") or "")
            if cid not in live or str(c.get("status") or "live") in ("hold", "retired"):
                continue
            if bool((c.get("flags") or {}).get("hide")):
                continue
            pool = int(c.get("pool") or 0)
            row = {
                "id": cid,
                "kind": kind,
                "name": c.get("name") or cid,
                "tier": int(c.get("tier") or 1),
                "pool": pool,
                "card_color": c.get("card_color") or "",
            }
            if pool < 1 or cid in PAIR_EXTRA:
                ghosts.append(row)
                continue
            out[kind].append(row)
    return out["item"], out["monster"], ghosts


def family(card: dict) -> str:
    return TYPE_OF.get(str(card.get("card_color") or ""), "Utility")


def _by_id(cards: list[dict]) -> dict[str, dict]:
    return {c["id"]: c for c in cards}


def _take(pool: dict[int, list[dict]], rank: int, cid: str) -> dict | None:
    bag = pool.get(rank) or []
    for i, c in enumerate(bag):
        if c["id"] == cid:
            return bag.pop(i)
    return None


def _rank_bags(cards: list[dict]) -> dict[int, list[dict]]:
    bags: dict[int, list[dict]] = {1: [], 2: [], 3: []}
    for c in cards:
        bags[int(c["tier"] or 1)].append(c)
    for r in bags:
        bags[r].sort(key=lambda c: (int(c.get("pool") or 9), c["id"]))
    return bags


def _pick_item(bag: list[dict], recent: list[str]) -> dict:
    if not bag:
        raise ValueError("empty item bag")
    blocked = set(recent[-2:])
    for i, c in enumerate(bag):
        if family(c) not in blocked:
            return bag.pop(i)
    return bag.pop(0)


def _even_mix(base: list, extra: list) -> list:
    """Spread extra through base so leftovers are not a clump at the end."""
    base = list(base)
    extra = list(extra)
    if not extra:
        return base
    if not base:
        return extra
    out: list = []
    step = len(base) / len(extra)
    ei = 0
    for bi, row in enumerate(base):
        while ei < len(extra) and bi >= round((ei + 0.5) * step):
            out.append(extra[ei])
            ei += 1
        out.append(row)
    while ei < len(extra):
        out.append(extra[ei])
        ei += 1
    return out


def propose(catalog: dict | None = None, runtime: dict | None = None) -> dict:
    catalog = catalog or _load("catalog.json")
    runtime = runtime or _load("runtime.json")
    items, monsters, ghosts = mill_cards(catalog, runtime)
    item_of = _by_id(items)
    mon_of = _by_id(monsters)
    item_bags = _rank_bags(items)
    mon_bags = _rank_bags(monsters)
    used_i: set[str] = set()
    used_m: set[str] = set()
    packets: list[dict] = []

    def add_pair(item: dict, monster: dict) -> None:
        packets.append({"item": item["id"], "monster": monster["id"]})
        used_i.add(item["id"])
        used_m.add(monster["id"])

    for iid, mid in STARTER_HINTS:
        it = item_of.get(iid)
        mo = mon_of.get(mid)
        if not it or not mo:
            continue
        if it["id"] in used_i or mo["id"] in used_m:
            continue
        if it["tier"] != mo["tier"]:
            continue
        got_i = _take(item_bags, it["tier"], iid)
        got_m = _take(mon_bags, mo["tier"], mid)
        if got_i and got_m:
            add_pair(got_i, got_m)

    # Rest of Verdant (catalog pool 1), same rank.
    for rank in (1, 2, 3):
        i_pool = [c for c in item_bags[rank] if int(c["pool"]) == 1]
        m_pool = [c for c in mon_bags[rank] if int(c["pool"]) == 1]
        while i_pool and m_pool:
            it = i_pool.pop(0)
            mo = m_pool.pop(0)
            item_bags[rank] = [c for c in item_bags[rank] if c["id"] != it["id"]]
            mon_bags[rank] = [c for c in mon_bags[rank] if c["id"] != mo["id"]]
            add_pair(it, mo)

    starter_count = len(packets)
    recent_types: list[str] = []
    t_pairs: dict[int, list[tuple]] = {1: [], 2: [], 3: []}
    for rank in (1, 2, 3):
        while item_bags[rank] and mon_bags[rank]:
            it = _pick_item(item_bags[rank], recent_types)
            mo = mon_bags[rank].pop(0)
            t_pairs[rank].append((it, mo))
            recent_types.append(family(it))

    leftover_i = item_bags[1] + item_bags[2] + item_bags[3]
    leftover_m = mon_bags[1] + mon_bags[2] + mon_bags[3]
    leftover_m.sort(key=lambda c: (int(c["tier"]), int(c["pool"]), c["id"]))
    mismatch: list[tuple] = []
    while leftover_m and leftover_i:
        mo = leftover_m.pop(0)
        leftover_i.sort(
            key=lambda c: (abs(int(c["tier"]) - int(mo["tier"])), -int(c["tier"]), int(c["pool"]), c["id"])
        )
        it = leftover_i.pop(0)
        mismatch.append((it, mo))

    # Extra items (no monster left) still sit on the line as holes in the tail.
    holes = [(it, None) for it in leftover_i]
    leftover_mon_bank = leftover_m

    will_pairs: list[tuple] = []
    rank_cycle = [1, 2, 1, 2, 3]
    cycle_i = 0
    while t_pairs[1] or t_pairs[2]:
        progressed = False
        for _ in range(len(rank_cycle)):
            rank = rank_cycle[cycle_i % len(rank_cycle)]
            cycle_i += 1
            if t_pairs[rank]:
                will_pairs.append(t_pairs[rank].pop(0))
                progressed = True
                break
        if not progressed:
            break
    remain_t3 = t_pairs[3]
    extras = remain_t3 + mismatch + holes
    tail_n = 30
    steal = min(len(will_pairs), max(0, tail_n - len(extras)))
    stolen = will_pairs[-steal:] if steal else []
    if steal:
        will_pairs = will_pairs[:-steal]
    for it, mo in will_pairs + _even_mix(stolen, extras):
        if mo is None:
            packets.append({"item": it["id"], "monster": ""})
            used_i.add(it["id"])
        else:
            add_pair(it, mo)

    bank = [{"kind": "monster", "id": c["id"]} for c in leftover_mon_bank]
    ghost_ids = [{"kind": g["kind"], "id": g["id"]} for g in ghosts]

    will_n = max(0, len(packets) - starter_count)
    # Gold seals sit on the line (1-based packet numbers). Four even chunks after
    # the tutorial; Crystal still opens on the 3rd Will packet, like today.
    checkpoints = []
    if will_n:
        will_ns = list(range(starter_count + 1, len(packets) + 1))
        b2_at = will_ns[min(2, len(will_ns) - 1)]
        checkpoints.append({"n": b2_at, "opens": "b2"})
        q = max(1, len(will_ns) // 4)
        for opens, i in (("b3", q), ("b4", 2 * q), ("b5", 3 * q)):
            n = will_ns[min(i, len(will_ns) - 1)]
            if n <= b2_at or any(c["n"] == n for c in checkpoints):
                continue
            checkpoints.append({"n": n, "opens": opens})

    numbered = []
    for i, p in enumerate(packets, start=1):
        numbered.append({"n": i, "item": p["item"], "monster": p["monster"]})

    return {
        "notes": (
            "Numbered unlock line: each packet is one item and one monster. "
            "Packets 1–starter_count are Verdant Hollow (all open after the tutorial). "
            "The rest drip through Grandpa's Will on a 2-2-1 stair, leftover ranks mixed through the last 30. checkpoints[].n is a packet number "
            "that opens that area as set dressing. Bank holds mill cards with no pair. "
            "Ghosts (pair extras, tokens) show on the board but do not take a number."
        ),
        "starter_count": starter_count,
        "checkpoints": checkpoints,
        "packets": numbered,
        "bank": bank,
        "ghosts": ghost_ids,
    }


def main() -> None:
    doc = propose()
    _write(ROOT / "data" / "will-order.json", doc)
    print(
        "packets=%d starter=%d bank=%d ghosts=%d checkpoints=%s"
        % (
            len(doc["packets"]),
            doc["starter_count"],
            len(doc["bank"]),
            len(doc["ghosts"]),
            ",".join("%s@%s" % (c["opens"], c["n"]) for c in doc["checkpoints"]),
        )
    )


if __name__ == "__main__":
    main()
