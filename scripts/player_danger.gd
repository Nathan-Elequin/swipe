extends RefCounted
class_name PlayerDanger
## Passive 3: which wheel seats currently threaten Sprout's last HP.
## Pure rules — main.gd supplies Attack totals and On-Spin facts; boss_wheel draws the skulls.
##
## Attack: Take against that seat (with current Block) would end the run.
## On-Spin: a seat whose guaranteed Spin hit would end the run (Mouse Scurry when it fires).

const DeathAsk := preload("res://scripts/death_ask.gd")


## True when facing this seat and clicking Take would spend the last HP.
static func attack_kills(incoming: int, hp: int) -> bool:
	return DeathAsk.take_kills(incoming, hp)


## Mouse Scurry: On Spin onto Mouse while you have more HP than Mouse, it Attacks then Flees.
## `mouse_atk_after_block` is the damage that would land (Block already applied).
static func mouse_scurry_kills(player_hp: int, mouse_hp: int, mouse_atk_after_block: int, silenced: bool) -> bool:
	if silenced or player_hp <= 0 or mouse_hp <= 0:
		return false
	if player_hp <= mouse_hp:
		return false
	return DeathAsk.take_kills(mouse_atk_after_block, player_hp)


## One seat's passive danger flag for the wheel skull tell.
static func seat_danger(opts: Dictionary) -> bool:
	if bool(opts.get("shrouded", false)):
		return false
	if bool(opts.get("attack_lethal", false)):
		return true
	if bool(opts.get("spin_lethal", false)):
		return true
	return false
