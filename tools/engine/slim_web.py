# Build options for a slimmer web engine. Godot's build reads this when it is copied to
# the root of the engine source as custom.py. Used by .github/workflows/engine-slim.yml.
#
# The game is 2D, single-threaded on the web, English only, and never goes online except
# to send playtest notes over plain HTTP. Everything switched off here is something it
# does not use. Two options are left ON on purpose:
#   - advanced GUI: the game uses RichTextLabel, and the in-game editors use more.
#   - 2D physics: a few screens use areas for hover and clicks.
#
# Option names are from the 4.7 "Optimizing a build for size" page.

disable_3d = "yes"
debug_symbols = "no"

module_godot_physics_3d_enabled = "no"
module_jolt_enabled = "no"
module_navigation_3d_enabled = "no"
module_openxr_enabled = "no"
module_webxr_enabled = "no"
module_multiplayer_enabled = "no"
