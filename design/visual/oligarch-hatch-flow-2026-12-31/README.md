# Oligarch Wealth Tax hatch (live Spin flow)

After Spin lands on Oligarch, every hotbar seat under the highest currently-clickable rarity shows the shared gray diagonal hatch (including situational seats that are not `can_use` right now). Unique and the top clickable rarity stay clear.

`after_spin_oligarch_hatch.png` is painted from live post-Spin lock flags (Godot Image) because headless SubViewport capture returns empty pixels in this environment. The selftest asserts `UnplayableHatch.visible` on the real hotbar cards before paint.
