# Current feedback storage (2026-12-27)

Every survey, F2 note, right-click comment and victory claim is stored in full in the
Cloudflare D1 table feedback_submissions. The player gets a successful Send once that
record is saved, even if the optional GitHub Issue cannot be created. Test and editor
submissions stay in D1 and do not open GitHub Issues.

- Feedback: https://swipe-playtest-inbox.vaelequin.workers.dev/feedback
  (requires the private FEEDBACK_ADMIN_TOKEN Worker secret; the game's shared token cannot read it)
- Player stats: https://swipe-playtest-inbox.vaelequin.workers.dev/dashboard/telemetry.html
- Rankings: https://swipe-playtest-inbox.vaelequin.workers.dev/dashboard/tier-lists.html
- Matchups: https://swipe-playtest-inbox.vaelequin.workers.dev/dashboard/matchups.html
- Player board: https://swipe-playtest-inbox.vaelequin.workers.dev/dashboard/board.html

After changing a dashboard in playtest/, run node tools/playtest-inbox/build-dashboards.js
and deploy the Worker.

The original GitHub setup below is optional mirroring.

# Playtest inbox setup (click this, then that)

Friends hit **Send** in the playtest build. A tiny Cloudflare page then opens a GitHub Issue on `Nathan-Elequin/swipe` so Cursor can read it.

You do this **once**. Two websites (GitHub, Cloudflare) plus a terminal in this folder. Nothing gets installed into the game except a URL at the end.

A **PAT** is just a password GitHub prints once, so that Cloudflare page can open Issues as you. It is not a repo setting. You will copy it, paste it into Cloudflare, and never put it in the game.

---

## 1. GitHub: make the password (PAT)

1. Open this page while logged into GitHub: [https://github.com/settings/tokens/new](https://github.com/settings/tokens/new)
2. If GitHub asks you to pick a token type, choose **Generate new token (classic)**.
3. **Note:** `swipe playtest inbox`
4. **Expiration:** `90 days` (fine). `No expiration` is also fine if you do not want to redo this.
5. Scroll to **repo**. Check **only** `public_repo`. Leave everything else unchecked.
6. Scroll to the bottom. Click **Generate token**.
7. GitHub shows a string that starts with `ghp_`. **Copy it now.** You will not see it again.
8. Paste it into a notepad for two minutes. You will use it in step 3.

If the page says you need to confirm your password, do that, then Generate token again.

---

## 2. Cloudflare: make a free account

1. Open [https://dash.cloudflare.com/sign-up](https://dash.cloudflare.com/sign-up)
2. Sign up with the email you actually check. Free plan. You do not need a domain.
3. If it asks you to add a website, skip / choose **I'm not adding a site** / go to the dashboard anyway.

---

## 3. Double-click the setup file (no typing a path)

You do not need to "open a terminal at a folder."

1. Press **Win + E** (File Explorer).
2. Click the address bar at the top (the long bar that shows a path).
3. Paste this and press Enter:

`C:\Users\Natha\Documents\boss-rush\tools\playtest-inbox`

4. Double-click **`setup.cmd`**. If Windows says the file is unsafe, click **More info → Run anyway**.
5. A black window opens. Read it. Press a key when it says to.
6. When it asks for the GitHub password, paste the `ghp_…` string and press Enter. The letters will not show. That is normal.
7. When it asks for the shared token, paste `swipe-playtest-friends` and press Enter.
8. At the end, copy the `https://….workers.dev` line. Paste that URL in the Cursor chat.

If double-click does nothing useful, in that same Explorer window click the address bar, type `powershell`, press Enter, then paste:

`.\setup.cmd`

---

## 4. Put the URL in the game

Open `data/playtest-inbox.json`. Set `"url"` to the workers.dev address from step 3D. Leave `"token"` as `swipe-playtest-friends`.

Or paste the URL in chat and I will write the file.

---

## 5. GitHub: make the `playtest` label once

1. Open [https://github.com/Nathan-Elequin/swipe/labels](https://github.com/Nathan-Elequin/swipe/labels)
2. **New label**
3. Name: `playtest`
4. Create label

If Issues already let you type a new label when creating one, you can skip this. Doing it now avoids a failed first Send.

---

## 6. itch: a second, unlisted page

Do **not** upload to https://nathan-elequin.itch.io/swipe. Push only https://nathan-elequin.itch.io/spinheritance-playtest

1. [https://itch.io/game/new](https://itch.io/game/new)
2. Title: `Swipe Playtest` (or similar)
3. **Visibility:** Restricted / unlisted / draft — friends need the link, strangers should not find it
4. Kind of project: **HTML**
5. In Godot: **Project → Export → Web Playtest → Export Project** to `build/web-playtest/index.html`
6. Zip the **contents** of `build/web-playtest` (the folder that has `index.html` in it)
7. Upload that zip on the new itch page. Save. Copy the itch URL. That is what friends open.

---

## Check that Send works

In a terminal (replace the URL):

```
curl -X POST https://YOUR-workers.dev-URL -H "Content-Type: application/json" -H "X-Swipe-Playtest: swipe-playtest-friends" -d "{\"note\":\"hello from Nathan\",\"card_name\":\"Healing Potion\"}"
```

Then open [https://github.com/Nathan-Elequin/swipe/issues?q=label%3Aplaytest](https://github.com/Nathan-Elequin/swipe/issues?q=label%3Aplaytest). You should see `[playtest] Healing Potion`.

If Send in the game says it copied to the clipboard instead, the workers.dev URL is missing from `data/playtest-inbox.json`, or you exported before saving that file.

---

## Tier lists (not GitHub)

F2 **Send** on the ranking board posts `kind: "ranks"`. The Worker stores that in Cloudflare D1 (`swipe-tier-lists`). It does **not** open an Issue.

- Editor / F5 Sends are marked test and stay out of averages.
- Open `playtest/tier-lists.html` in Zen to see histograms and discard a Send.
- Refresh the local snapshot: `tools\playtest-inbox\pull-tier-lists.ps1`

## Silent telemetry (picks, fights, wins)

The same Worker also stores quiet events (`kind: "telemetry"`) in D1. The game only sends them when `data/playtest-inbox.json` has `"telemetry": true`. F5 is marked test and stays out of the live tables. Self-tests, the play-test bot and anything else run headless or with `--script` send nothing. Friends never see a prompt.

The read side changes only when the Worker is deployed again (`npx wrangler deploy` in this folder). If the dashboard shows nothing but `session_start`, or ignores the row count you pick, the deployed Worker is older than this folder.

Open `playtest/telemetry.html` in Zen, paste the Worker URL and the shared token, Load live.

What the dashboard shows:

- **First look** (opens first) — players who opened the game, finished the tutorial, started a run, finished a run, and started a second run; then the answers to "would you buy it" and "why this over others". Every feedback Send also leaves a copy of its typed answers in D1 (as a `feedback` row), so the board can read them. The answers are found by field name: any key containing `buy`, `price` or `pay` is the first question, any containing `why` or `over` the second.
- **Monsters and items** — each monster against how often it ends a run it appears in, each item against how often its holder lives, and the worst item and monster pairings (seen at least 3 times).

- **Survive / Popularity / Keep** — one bar per card, grouped by rank (items Common / Uncommon / Rare, monsters Minion / Elite / Boss).
- **Where runs end** — how runs ended (defeated, left for home, quit mid-run), which dungeon number they ended in, how often each dungeon is cleared, what ended each defeat (a monster, Poison, an item's own cost, or a Curse), and the share of defeats with no item left to try. A run left by closing the tab is reported by the game the next time it opens (`run_end` with `outcome: "closed"`).
- **Players** — runs started per player, how many started a second run, how many came back another time, session length.
- **Minutes** — typical minutes to clear each dungeon, in the soup room, and per outing. A silence over 5 minutes counts as 5. Worked out in `play-minutes.js`.

The Worker reads these event names: `run_start`, `run_end`, `dungeon_cleared`, `funnel` (step `dungeon_enter`), `draft_offered`, `draft_picked`, `fight_start`, `item_used`, plus the older `draft_trial` and `dungeon_end` so stored history still counts. The counting lives in `telemetry-summary.js`; the full list of events and their fields is at the top of that file.

Today's events name a card but not its rank. The dashboard reads ranks from `playtest/telemetry-ranks.js`. After cards are added or change rank, refresh it:

```
node tools/playtest-inbox/build-card-ranks.js
```

Check the counting without touching the live Worker (sends a sample of current events through the Worker code and checks every number):

```
cd tools/playtest-inbox
node --test
```

After `wrangler d1 create swipe-tier-lists`, put the database id in `wrangler.toml`, then:

```
npx wrangler d1 execute swipe-tier-lists --file=schema.sql --remote
npx wrangler deploy
```

## Matchups (forced-choice community ratings)

The game posts batches of picks and full ranking boards. Editor/F5 Sends are marked test and stay out of Community.

- `POST` `{ kind: "matchups", source, build, player, picks: [Pick] }` → `{ ok: true }`
  - Pick may include optional `close: true` (Close win → 0.75/0.25 in community BT; omit = normal win). Win/game counts stay integers.
- `POST` `{ kind: "matchup_board", source, build, player, session, card_kind, card_tier, seeded, rows }` → `{ ok: true }`
- `GET ?view=matchups&card_kind=item&card_tier=1` → Community (or `{}` when there is no live data)
- `GET ?view=matchups` → private aggregate dashboard JSON (all live cohorts)

Storage lives in `matchup_picks` and `matchup_boards` (created idempotently by the Worker; also listed in `schema.sql`). Same `(session, round)` pick or same board `session` updates in place.

### Deploy / migration (do not skip)

From `tools/playtest-inbox` on a machine logged into Cloudflare:

1. Apply additive tables (safe to re-run):  
   `npx wrangler d1 execute swipe-tier-lists --file=schema.sql --remote`
2. Rebuild dashboards if you edited `playtest/matchups.html`:  
   `node build-dashboards.js`
3. Deploy the Worker:  
   `npx wrangler deploy`
4. Smoke: open `/dashboard/matchups.html`, or  
   `curl -H "X-Swipe-Playtest: $TOKEN" "https://swipe-playtest-inbox.vaelequin.workers.dev/?view=matchups&card_kind=item&card_tier=1"`

This folder's agents do **not** run the deploy; someone with wrangler credentials does steps 1–3 after merge.

---

## If you get stuck

- **`npx` is not recognized** — install Node LTS from https://nodejs.org then reopen the terminal.
- **GitHub token page wants Fine-grained** — click the **classic** option on that same tokens area, or go to [https://github.com/settings/tokens](https://github.com/settings/tokens) → **Generate new token** → **Generate new token (classic)**.
- **Deploy prints an error about login** — run `npx wrangler login` again, click Allow, then `npx wrangler deploy`.
- **Issue is not created** — the `ghp_` paste in `GITHUB_TOKEN` is wrong, or the `playtest` label is missing. Do not put `ghp_` in `playtest-inbox.json`.
