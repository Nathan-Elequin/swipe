# How to run the outside designer (Nathan)

Plain language. Two options. Use the **strongest Claude model available** to you, with the highest thinking / effort setting the product offers. Do not worry about version codenames.

Repo folder on Cherry: `C:\Users\Natha\Documents\boss-rush`

Package folder: `design\outside-designer-package\`

---

## Option A — Claude Code on Cherry (recommended)

Best when Claude can read the whole repo and verify against `scripts/` and `data/`.

### 1. Install Claude Code (if needed)

1. Open a terminal on Cherry.  
2. Install Claude Code the way Anthropic documents for Windows (their current install page).  
3. Sign in when asked.

### 2. Open the game folder

```text
cd C:\Users\Natha\Documents\boss-rush
```

Make sure this folder is on `playtest/latest` (or the branch that contains `design/outside-designer-package/`). If Cursor already merged the package PR, `main` / `playtest/latest` is fine.

### 3. Pick the strongest model + max thinking

In Claude Code, choose the strongest Claude model available and turn thinking / effort as high as it goes.

### 4. Paste the prompt

1. Open `design\outside-designer-package\PROMPT.md`.  
2. Copy **everything** in that file.  
3. Paste it into Claude Code as the message.  
4. Let it run. It should read the package, then the repo, then write files under `design\outside-designer-package\output\`.

### 5. Open the report

When it finishes, open:

```text
C:\Users\Natha\Documents\boss-rush\design\outside-designer-package\output\report.html
```

Double-click it, or right-click → Open with your browser (Zen is fine).

Also skim:

- `output\report.md`  
- `output\new-content.json`  
- `output\discussion-questions.md`  

### 6. If outputs are missing

- Confirm Claude did not try to edit `data/` or `scripts/` (PROMPT forbids that).  
- Re-paste PROMPT and tell it to write only under `design/outside-designer-package/output/`.  
- Optionally regenerate the tables first:  
  `python tools/outside_designer_export.py`

---

## Option B — claude.ai Project (upload package)

Use when you want a Project chat without the full local repo. Weaker ground truth unless you upload the key source files.

### 1. Create a Project

1. Go to claude.ai.  
2. Create a new Project (name it e.g. “Spinheritance outside designer”).  
3. Choose the strongest Claude model available. Enable extended thinking if the UI offers it.

### 2. Project instructions

Paste the full text of `README.md` into the Project instructions / custom instructions field.

### 3. Upload files

Upload at least:

**Package**

- `README.md`  
- `RULES.md`  
- `ITEMS.md`  
- `MONSTERS.md`  
- `items.csv`  
- `monsters.csv`  
- `OPEN_QUESTIONS.md`  
- `PROMPT.md`  

**Key ground truth (strongly recommended)**

- `data/catalog.json`  
- `data/campaign.json`  
- `data/keyword-defs.json`  
- `data/runtime.json`  
- `scripts/campaign_shell.gd`  
- `scripts/carry_limit.gd`  
- `scripts/draft_gate.gd`  
- `playtest/balance/REPORT.md`  
- `playtest/balance/ASSUMPTIONS.md`  
- `playtest/balance/outliers.md`  
- `design/idea-bank/BANK.md`  
- `design/idea-bank/MECHANICS.md`  
- `design/CREATIVE-BIBLE.md`  
- `design/paper-fight/RUBRIC.md`  

`scripts/main.gd` is huge. If the Project accepts it, upload it. If not, say in the prompt that Adventure combat specials live there and Claude must mark unverified monster interactions as uncertain.

### 4. Paste PROMPT.md

Send the full `PROMPT.md` as your first chat message. Tell it to return:

1. The full HTML report in a downloadable / copyable form (since it cannot write your disk).  
2. `report.md`, `new-content.json`, and `discussion-questions.md` as separate artifacts you can save into `design\outside-designer-package\output\` yourself.

### 5. Save outputs on Cherry

Create files under:

```text
C:\Users\Natha\Documents\boss-rush\design\outside-designer-package\output\
```

Paste Claude’s artifacts into `report.html`, `report.md`, `new-content.json`, `discussion-questions.md`. Open `report.html` in a browser.

---

## After you have the report

1. Read `discussion-questions.md` first.  
2. Skim proposed cards in the HTML.  
3. Anything you want implemented goes through the normal Paper Fight → content board / catalog path — this package does not auto-ship cards.  
4. Optional: ask local Cursor to Paper Fight a shortlist.

---

## Regenerating the roster tables later

From the repo root:

```text
python tools/outside_designer_export.py
```

or:

```text
python3 tools/outside_designer_export.py
```

That refreshes `ITEMS.md`, `MONSTERS.md`, `items.csv`, and `monsters.csv` from `data/catalog.json`.
