# Matchup Mode art

Pixel art pre-scaled for a 1680x1040 viewport. Use **Nearest** texture filtering, lossless compression, and no mipmaps. FX (`scripts/matchup/matchup_fx.gd`) loads these only when present.

| File | Size | Notes |
|---|---|---|
| table_bg.png | 1920x1080 | Full-screen background, 16:9. Cover the viewport. |
| card_frame.png | 192x264 | Behind each card. Dark interior for light text. 9-slice margins: 30 px on every side. |
| vs_emblem.png | 192x168 | VS emblem. Keep aspect ratio. |
| point_token.png | 48x64 | Point token. Keep aspect ratio. |
| win_burst.png | 1152x192 | Horizontal strip: 6 frames, each 192x192 px. Play once at 12 fps. |
| row_S.png | 96x96 | Square row label with the letter baked in. Show it as a square TextureRect in place of the letter Label. Do not stretch it across the row. |
| row_A.png | 96x96 | Square row label with the letter baked in. Show it as a square TextureRect in place of the letter Label. Do not stretch it across the row. |
| row_B.png | 96x96 | Square row label with the letter baked in. Show it as a square TextureRect in place of the letter Label. Do not stretch it across the row. |
| row_C.png | 96x96 | Square row label with the letter baked in. Show it as a square TextureRect in place of the letter Label. Do not stretch it across the row. |
| row_D.png | 96x96 | Square row label with the letter baked in. Show it as a square TextureRect in place of the letter Label. Do not stretch it across the row. |
| row_F.png | 96x96 | Square row label with the letter baked in. Show it as a square TextureRect in place of the letter Label. Do not stretch it across the row. |
| tab.png | 192x64 | Blank tab background for a button. Dark interior for light text. 9-slice margins: left 20, top 16, right 20, bottom 16 px. |

win_burst.png: 6 frames of 192x192 px, left to right, suggested 12 fps, non-looping (0.5 s).
