# Spinheritance Balance Scorecard

Rules: `res://design/experience_rules.json`
Generated: 2026-12-24T05:01:18

**Result: BALANCE_SCORECARD_OK**

## Passes
- item_power_budgets checked=83
- monster_pacing checked=75
- boss_escalation peaks={ 4: 14, 1: 10, 3: 12, 2: 6, 5: 14 } (end>=start check)
- campaign_mix_reference biomes=5 live_counts={ "b1": { "minion": 5, "elite": 4, "boss": 3 }, "b4": { "minion": 5, "elite": 5, "boss": 6 }, "b2": { "minion": 6, "elite": 4, "boss": 4 }, "b5": { "minion": 6, "elite": 6, "boss": 4 }, "b3": { "minion": 5, "elite": 8, "boss": 4 } }
- icon_paths checked=158 item_map=108 monster_map=85
- will_coverage missing=0 will_ids=130
- biome_chain campaign=["b1", "b2", "b3", "b4", "b5"]
- lantern_abyss b5 will set present
- copy_polish scanned_fields=2167
- narrative_graph nodes=18 edges=18 entities=13

## Violations
- (none)
