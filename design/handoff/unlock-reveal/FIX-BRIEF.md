Restore Spinheritance's locked New Unlocks screen (Godot 4.7.2, viewport 1680x1040).
Repo: Nathan-Elequin/swipe. Start from the latest origin/playtest/latest.

WHY
On Dec 24 Nathan locked a two-panel New Unlocks screen: Items = Option A "Heirloom Trunk Reveal"; Monsters = a separate panel based on Option C "Spotlight Stage", but more looming. PR #925 (ec2f5bcf, Dec 24) only restyled the existing grids from #898/#899: flat brown and dark panels, a 64x40 trunk icon in scripts/bucket_reveal.gd, and monster cards with no stage lighting. Do NOT simply revert to ec2f5bcf. Build the design Nathan actually picked.
- Dec 25, 29963743 (#950): added clip_contents to bucket cards. A common item wrapper is 86.6x105.7 px while its inner panel grows to 90x159 px, so names and abilities are cut off.
- Dec 26, a130b775 (#1018): replaced the two-panel Will reveal with a sequential center-chest flip screen. Keep its useful features, but put them inside the locked two-panel design.
Later title/copy changes (88079b91, #1040) and preserved local edits (efe6e05f, #1059) are not the cause of the flat bucket screen. efe6e05f did disable the Will hover popup; restore that popup.

REFERENCE
- playtest/repot/inbox/REQ-20261224-new-unlocks-biome-ignition.md
- If the original picker images are attached: unlocks_opt_A.png (items) and unlocks_opt_C.png (monsters). Ignore their diagnostic option labels, and do not recreate the giant star seen in the old #925 Will screen.

IMPLEMENT ONE SHARED VIEW
Create a shared presentation component, e.g. scripts/ui/unlock_reveal_view.gd, using scripts/ui/unlock_reveal_style.gd. Route every item/monster unlock through it:
1. scripts/main.gd _road_finish_to_cabin() -> _tutorial_play_unlock() -> _tutorial_unlock_entries() -> _bucket_reveal.play(0, ...) (tutorial finished or skipped; full Pool 1, currently 17 items + 14 monsters).
2. scripts/main.gd _reveal_new_buckets() -> _bucket_reveal.play(b, entries) (non-campaign bucket unlocks).
3. scripts/main.gd _will_turn_over() -> _will_show_notch() -> scripts/ui/will_reveal_card.gd play() / _lay_out() / _lay_unlocks() (campaign Grandpa's Will notches).
4. Any other runtime caller of scripts/bucket_reveal.gd or scripts/ui/will_reveal_card.gd.
Keep each existing controller as an adapter so its signals (bucket finished, Will closed), dismissal, and unlock timing stay intact. Do not change unlock rules, saves, or when unlocks enter the pool.
Keep biome-only Portal Ignition unchanged: board_sequences.gd _play_bucket_reveal() passes portal_ctx, and bucket_reveal.gd treats any non-empty portal_ctx as portal_only; Will gold notches use _lay_biome(). If a biome unlock also has item/monster entries that the game currently shows on a separate page, use the shared view for those entries only.

LEFT PANEL — HEIRLOOM TRUNK
- Warm cabin interior (existing assets/dungeon/home/rooms/room_main.png or assets/dungeon/home/cabin_interior.png), framed as a wooden cabin, slightly darkened behind text for readability.
- A large, fully opaque open heirloom trunk centered along the bottom of this panel (assets/dungeon/home/props/trunk.png -> trunk_open.png; open sprite is 168x112). Make it roughly 40-60% of the panel width, using integer scaling where possible and Nearest filtering. Remove the tiny 64x40 icon at 70% opacity in bucket_reveal.gd _half().
- The lid opens and items rise out of the trunk into an arc above it.
- Each item: sprite, full name in Crimson Pro Bold, Common copper / Uncommon silver / Rare gold border and badge, plus the existing ability summary AND keyword chips. Use STYLE.fill_ability_block() / painted_ability(); bucket cards currently show only keyword chips from STYLE.keyword_chips_bb().

RIGHT PANEL — LOOMING SPOTLIGHT STAGE
- Separate from the trunk: dark stage, visible downward spotlight beams and floor pools. STYLE.draw_spotlight() exists but no screen calls it; extend it into real beams. No chest, trunk, or item source on this side.
- Monsters are attracted toward the loot on the left: they emerge from darkness as silhouettes, step forward under their spotlight (leaning/turning slightly toward the left panel where the art allows), and stay in their live animated idle. Fall back to the still sprite if no idle frames exist.
- Minion < Elite < Boss in visual size, without overlap. Show Minion/Elite/Boss badge, Crimson Pro Bold name, existing ability name/call, keyword chips, and the full existing ability text.
- Put HP and Attack numbers inside the heart and sword icons directly under the sprite (reuse StatIcon from will_reveal_card.gd, extracting it to a shared file if needed).

LAYOUT AND SIZE
- Show Items and Monsters on the same page. If one side is empty, let the other use the available space without losing its own theme.
- Never force all 31 post-tutorial unlocks into one row per rarity. Paginate each panel through its own entries, ordered by rarity/rank, with up to about 3 large unlocks per panel per page. Advance the two panels together or allow independent paging, but every unlock must be reachable exactly once. Use existing Next / Onward / Got it strings or unlabeled arrow/dot controls; do not invent wording.
- Reserve separate areas for title, panels, trunk, Will bar, footer text, and the dismiss button. The dismiss button must never overlap the panels (the current Onward button overlaps their bottom edges).
- Size cards from their content. Remove the fixed wrapper clipping added in 29963743 (_make_item_card, _make_monster_card) and the old sizing (_tile_for, _apply_tile) for this view. Clipping a panel's decorative background to that panel is fine. Do not clip names, badges, abilities, or stats.
- Handle single unlock, items only, monsters only, uneven counts, long names and long abilities. If an ability is unusually long, paginate or allow readable scrolling within a clearly marked area rather than cutting it off.

KEEP LATER IMPROVEMENTS
- Will bar with biome-colored segments, counters, and next-area callout (scripts/ui/unlock_reveal_bar.gd, unlock_reveal_model.gd): keep it across the top on Will reveals. Show it on post-tutorial/bucket reveals only if real Will data is available for that save.
- Item card backs flip into items as they rise out of the trunk (MODEL.flip_order cadence is fine for small Will notches). Monsters emerge from their own spotlights instead; a monster card back must not come out of the chest. Revealed entries stay visible on their page until the player dismisses or changes pages.
- Keep reveal sounds (scripts/ui/unlock_reveal_sfx.gd) on both paths without doubling existing bucket sounds.
- Restore the real in-game hover popup for both paths, with no white background. Connect it to main.gd _on_unlock_card_hovered() / _on_unlock_card_unhovered() (or the larger in-game card popup from a130b775), clamp with scripts/ui/tooltip_clamp.gd, and draw above the modal. Also restore hover immediately after a flip and keyboard inspection removed in efe6e05f if practical. Keep unrevealed entries hidden from hover.
- Keep Reduce Motion behavior and skip controls: first press reveals the current page, later presses advance or close. Repeated clicks must not lose or duplicate unlocks or soft-lock.
- Never bring back the giant glitched star.

RULES
- No copy changes. Spin owns player-facing words. Keep current titles from data/player-copy.json and flag any wording needs to Spin.
- Never show the word "Tier". Items: Common / Uncommon / Rare. Monsters: Minion / Elite / Boss.
- Match existing pixel scale and palette. If new art is truly needed, use the approved generation pipeline with live references; never hand-code pixel grids.
- No runtime preloads from scripts/dev/. Never touch data/editor-pending.json. Don't commit stray .import/.uid files. Never force-push or delete branches. If syncing Cherry, commit and push Nathan's local edits first; never stash them.

VERIFY
Add a selftest that opens the real controllers for all routes and asserts the shared trunk panel and separate spotlight panel exist, the monster panel contains no trunk, and every unlock is reachable. After adding controls to the tree, wait for resize and several process frames, then assert that every card, name, badge, ability, and stat rect lies inside its panel, cards don't overlap, and nothing overlaps the dismiss button. Cover full Pool 1, small mixed, items-only, monsters-only, and biome portals.
Update scripts/dev/bucket_reveal_redesign_selftest.gd, dec24_visual_audit_batch3_selftest.gd (it currently asserts the source contains "wrap.clip_contents = true"; replace that with a real containment check), wave3_batch3_selftest.gd, will_reveals_selftest.gd, will_screen_selftest.gd, portal_end_reveal_selftest.gd, will_unlock_timing_selftest.gd, review reel tests, and any Review Reel stops. Run parse gate and tools/qa/run_full_pool1_reveal_probe.sh.
Capture 1680x1040 screenshots of the full post-tutorial reveal (first and last page), a Will reveal mid-animation and settled, item and monster hover, items-only, monsters-only, and an unchanged biome portal. Use sandboxed user data. Label staged captures as staged; real-player QA means a fresh save through the real player path with godot-mcp input only. Run Godot jobs one at a time.
Merge into playtest/latest following the repo rules.

Launch note: grok-4.5, effort low, fast off — shared weekly pool.
