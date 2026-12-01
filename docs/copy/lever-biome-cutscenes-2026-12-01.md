# Lever biome cutscenes — Slice 6 (2026-12-01)

Grandfather writing in a letter to the player. Warm, dry, rueful, a little old-fashioned.
Short sentences. Concrete objects. Never explains the joke.

**Beat shape (unchanged):** splash `1` → splash `2` → hall `rumble_wake` → `map` → reveal `reveal.1` + plate reminder `reveal.cabinet`.
(`reveal.2` stays registered; portal plays `reveal.1` + `reveal.cabinet` after #574.)

**Lore thread (hint only, never stated outright):** Grandfather’s luck and loot came from a deal in the deep; the Abyss is where it comes due; the true bottom wants the long road from the beginning; something small and bright will matter later. Do not name the lantern. Do not name the deal.

**Tease escalation**

| Lever opens | Slug keys | Abyss tease level |
|---|---|---|
| Crystal Cavern | `crystal` | Faint rumor — “talk of a blacker place,” “only talk” |
| Ashen Crypt | `ashen` | Clearer warning — “true bottom,” long memory |
| Cinder Forge | `cinder` | Near-certain dread — Abyss named; unfinished debt; thin light |

Verdant Hollow is always open (no unlock cutscene). Shadow Abyss has no lever; opening it from the Cinder lever uses `shadow.*` keys. Only `shadow.reveal.cabinet` is rewritten here for the cabinet reminder.

---

## Crystal Cavern (`nib.portal.crystal.*`)

| Key | Line |
|---|---|
| `nib.portal.crystal.1` | I left you the levers for a reason. |
| `nib.portal.crystal.2` | Crystal Cavern sits past Verdant Hollow. Cold stone. Pretty light. Some nights I still hear talk of a blacker place farther down — only talk, mind you. |
| `nib.portal.crystal.rumble_wake` | Hear that chime? The cavern has woken. |
| `nib.portal.crystal.map` | Crystal Cavern is on the map. You may start there now. Verdant Hollow still opens if you want the long walk down. |
| `nib.portal.crystal.reveal.1` | These grow in Crystal Cavern. Look them over. |
| `nib.portal.crystal.reveal.2` | Any of them may turn up on your way down. Cold to the touch. |
| `nib.portal.crystal.reveal.cabinet` | Bring five unique finds home to Crystal Cavern's cabinet. That opens the way to Ashen Crypt. |

**Tease:** faint rumor of a blacker place; dismissed as “only talk.”

---

## Ashen Crypt (`nib.portal.ashen.*`)

| Key | Line |
|---|---|
| `nib.portal.ashen.1` | Another door. I hoped you would not need this one so soon. |
| `nib.portal.ashen.2` | Ashen Crypt lies past the crystals. Dust and old wax. Whatever waits at the true bottom does not like company — and it keeps a longer memory than I do. |
| `nib.portal.ashen.rumble_wake` | A lid sliding. Something in the crypt sat up. |
| `nib.portal.ashen.map` | Ashen Crypt is marked. You may begin there. Or start in Verdant Hollow and earn every step. |
| `nib.portal.ashen.reveal.1` | These were left in Ashen Crypt. Not all of them kindly. |
| `nib.portal.ashen.reveal.2` | Any of them may turn up on your way down. Wipe the ash first. |
| `nib.portal.ashen.reveal.cabinet` | Bring five unique finds home to Ashen Crypt's cabinet. That opens the way to Cinder Forge. |

**Tease:** “true bottom” + long memory — clearer warning, still no deal spelled out.

---

## Cinder Forge (`nib.portal.cinder.*`)

| Key | Line |
|---|---|
| `nib.portal.cinder.1` | The heat reaches even here. I left this door for last. |
| `nib.portal.cinder.2` | Cinder Forge burns past the crypt. The Abyss is close now — I feel it in the floorboards. I started a debt down there I never finished. You will understand when the light runs thin. |
| `nib.portal.cinder.rumble_wake` | Hammers. The Forge is lit again. |
| `nib.portal.cinder.map` | Cinder Forge sits on the map. Start there if you are ready. The Hollow will still take you the long way, if your knees prefer it. |
| `nib.portal.cinder.reveal.1` | These come out of Cinder Forge. Still warm. |
| `nib.portal.cinder.reveal.2` | Any of them may turn up on your way down. Let them cool in your hand. |
| `nib.portal.cinder.reveal.cabinet` | Bring five unique finds home to Cinder Forge's cabinet. That opens the way to the Abyss. |

**Tease:** Abyss named; unfinished debt; “when the light runs thin” (small bright thing — not named).

---

## Abyss unlock reminder only (`shadow.reveal.cabinet`)

Played when the portal reveal next floor is Shadow Abyss (slug `shadow`). Abyss has no lever; it becomes startable from five unique Cinder Forge finds. The line teases the Verdant-origin true ending without saying Abyss cannot be started directly.

| Key | Line |
|---|---|
| `nib.portal.shadow.reveal.cabinet` | Five unique finds from Cinder Forge open the Abyss. There is no lever waiting there — you may begin at the bottom once those five are home. The true end still wants the long road from Verdant Hollow, something bright held the whole way. |

---

## Generics (fallback)

| Key | Line |
|---|---|
| `nib.portal.1` | I left you the levers for a reason. |
| `nib.portal.2` | Past {prev}, the way opens into {next}. Mind your footing. |
| `nib.portal.rumble_wake` | That rumble? Something below has taken notice. |
| `nib.portal.map` | {next} is on the map now. You may begin there — or walk the long road from Verdant Hollow, if that suits you. |
| `nib.portal.reveal.1` | These wait in {next}. Look closely. |
| `nib.portal.reveal.2` | Any of them may turn up on your way down. Keep your pockets ready. |
| `nib.portal.reveal.cabinet` | Bring five unique finds home to {cabinet}'s cabinet. That opens the way to {next}. |

Tokens used by the sequence: `{hero}`, `{biome}`, `{prev}`, `{next}`, `{cabinet}`, `{quota}`, `{count}`.

---

## Slice 9 / SPI-14 PR2 — Abyss-open Grandpa's Lantern ceremony (`nib.cabin.tithe.*`)

Played once the first time Cinder Forge’s cabinet hits five unique finds (Abyss becomes startable per #571). Existing saves already at Cinder 5 get the same letter on next cabin entry — never a silent grant.

Camera pans back to the cabin starting area. An arrow points at the fireplace mantel lantern. Nib’s wording (Nathan, light polish only):

| Key | Line |
|---|---|
| `nib.cabin.tithe.1` | Hey, I found something for you. |
| `nib.cabin.tithe.2` | Your grandfather always told me that this lantern was the source of his luck. But I'm beginning to realize that it might have been a curse, bestowed upon him from a being beyond the abyss. So I have one last mission for you before you can inherit the cabin for good. You must light this torch here in the cabin and take it all the way down through the Grumble, through each of the five dungeons. Use it if you need to survive. But in order to complete this quest, you will need to keep it lit the entire way so you can dispose of it at the source. Good luck. May the luck of Bartleby go with you. |
| `nib.cabin.tithe.3` | I've already lit the lantern here for you. |
| `nib.cabin.tithe.4` | It waits on the mantel. Start from Verdant Hollow — keep it lit the whole way down. |

On unlock: `tithe_lantern_owned = true`, lantern appears on the **mantel** (lit; placeholder art until Pixel). Pegboard hooks stay empty for this lantern. Hover:

| Key | Line |
|---|---|
| `cabin.tithe.mantel` | Grandpa's Lantern — already lit for your Verdant start |
| `cabin.tithe.peg.lit` | Grandpa's Lantern — bring on the next delve |
| `cabin.tithe.peg.dim` | Grandpa's Lantern — leave it home |

Ownership is permanent. Using the lantern in a run discards it for that run only; it returns to the mantel. Grant rules (SPI-14 PR1): Verdant Hollow full-start only, one of six opening slots.

---

## Slice 10 — Tithe throw ending (`nib.ending.tithe.*`)

True ending when the player clears the Abyss on a **Verdant Hollow → full chain** run and still **holds** the Tithe Lantern (not used or discarded). Reuses ending cutscene frames with a dark tint (Pixel replaces art later). Click/Space skips.

Grandfather writing. Warm, dry, rueful. Reveals the deal only here — luck and loot came from the thing in the Abyss; the lantern is what it is owed.

| Key | Line |
|---|---|
| `nib.ending.tithe.1` | I threw the lantern like a fetch toy into the dark. |
| `nib.ending.tithe.2` | It chased the light — gleeful, like a collection plate finally coming due. |
| `nib.ending.tithe.3` | All my luck and loot? That was the deal. The Abyss always wanted its light back. |
| `nib.ending.tithe.4` | You carried it the whole way down. I am sorry. And grateful. |

After the throw beat: same `ABYSS-XXXX-XXXX` victory code as the normal Abyss victory (verifier unchanged).

**Normal Abyss clear without the true ending** (lantern used/discarded, or run started mid-chain) keeps the existing victory screen and code, plus:

| Key | Line |
|---|---|
| `playtest.victory.tithe_hint` | Something is missing. Next time, start at Verdant Hollow and keep Grandfather's lantern all the way down. |
