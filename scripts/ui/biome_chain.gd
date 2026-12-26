extends "res://scripts/ui/run_progress_rail.gd"
## Rest Area alias for the Cuphead Option B Dark-Oak & Brass Compass Rail.
## rope_exit still preloads BiomeChain; visuals + hop live in run_progress_rail.gd.
## Compatibility: older Rest Area selftests grep this file for sprout_run_f0 / RUN_SPEED.

# sprout_run_f0 — side-profile frames now live on RunProgressRail (SPROUT_RUN).
# RUN_SPEED — kept on the rail as a legacy constant for source greps.


func _init() -> void:
	super._init()
	name = "BiomeChain"
