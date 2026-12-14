# Retired game modes (archived 2026-12-11)

The campaign is the only game mode. Challenge Mode (the Long Drop), the old Gatehouse run, and the "Adventure Mode" label are retired. The game does not load this folder.

`main_retired.gd.txt` holds the removed code exactly as it was, so nothing is lost.

## Removals for Nathan to review

**Hand limit**
1. The 50-card hand limit is gone. One limit remains: 10. In the campaign, a gain can briefly push the hand to 11, and then you must discard back down to 10. That is how the campaign already played, because the old 50 limit decided whether a gain stopped to ask first.
2. Developer Test, Play Latest and the tutorial still stop at 10 and ask which item to replace. That is also unchanged.
3. The QA harness no longer forces its own 10-card ask-first rule, and no longer has a 50 cap of its own. It now follows the game's real rule. Scenarios that expected the ask-first prompt in a campaign-style fight may need a second look.
4. The Developer Test item cap still follows the hand limit (10).

**Old modes and their starts**
5. Long Drop / Challenge Mode: its start, its on/off switch, its route on the old route map sheet, its two route-map screenshots, and the green "Begin" button that only showed in that mode.
6. Old Gatehouse run: its start (the 8-seat "mill" with the night-watch opening monsters and the 4-item starter kit), its on/off switch, the starter-pack offer, and helpers only it used: the "newest bucket is guaranteed" monster and item picks, and the free Smoke Bomb in the starter kit.
7. The non-campaign six-seat run start (the one the log called "Adventure Mode").
8. The hidden "Challenge Mode" title button. The never-shown title button no longer starts out labelled "Adventure Mode".
9. The pause menu's never-used "begin" and "adventure" choices, and two unused buttons in the pause menu code.
10. A Play Latest leftover that nothing ever turned on, and an unused "holes clockwise" helper.

**Renamed, not removed** (the campaign still uses this code; the old names made it look like a second mode)
11. Everything named "challenge" or "adventure" in the run code now says "delve". That covers the opening picks, the loot picks, the dungeon deck, wheel holes, the 6 seats, the 3 moves, and the pick-one-of-two panel. The self-tests that look for these names were updated to match. Saves are unaffected: none of these names is stored on disk.

**Kept for you to decide**
12. Card "Modes" tag (All / Adventure-Only / Challenge-Only). Five cards are Adventure-Only: Smoke Bomb, Spider Egg, Danger Magnet, Spider Queen, Clockwork Knight. The tag still matters. Those cards are set aside from bucket counts, and kept out of tutorial and Play Latest draws. Removing the tag would change the game, so it stays, with a note explaining it.
13. The rug secret (Poison Flask) is only turned on by Play Latest. The campaign never turns it on, so Poison Flask never shows up in campaign runs.
14. Player text is author-locked, so it is not touched. These lines are no longer shown anywhere: the "Adventure Mode" title button, the "Challenge Mode" title button, the Long Drop route name, description and mode line, and the "Begin" button label. The old route map sheet (editor screenshots only) still shows "Adventure Mode" under The Gatehouse. Text keys that start with "challenge." are still in use and keep their names.
15. Playtest logging still records draft offers with the kind "challenge", and one music state in the sound map is still called "challenge setup". Both are data names that outside tools may read, so they stay.
