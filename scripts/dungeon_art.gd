extends Node
## Atlas slices plus Crypt Classic extras (items, monsters, UI, VFX). Extra PNGs beat atlas stems.

const ATLAS_PATH := "res://assets/dungeon/atlas.png"
const LIST_PATH := "res://assets/dungeon/tile_list.txt"
## Shared idle advance for wheel seats and fight callout (200ms per frame).
const IDLE_FRAME_SEC := 0.2
const BEGGAR_HOLD := preload("res://scripts/fx/beggar_hold.gd")
## Monsters with a held-item pose strip (`<id>_wheel_hold_f0..f3.png`).
const HOLD_POSE_IDS: Array[String] = ["beggar"]

const MONSTER_STEM := {
	"wizard": "wizzard_m",
	"golem": "big_zombie",
	"goblin": "goblin",
	"skeleton": "skelet",
	"hornet_swarm": "imp",
	"lich": "necromancer",
	"ogre": "ogre",
	"berserker": "orc_warrior",
	"dire_wolf": "chort",
	"bandit": "masked_orc",
	"damsel_in_distress": "slug",
	"slime_boss": "swampy",
	"leech_league": "doc",
	"wraith": "angel",
	"mimic": "chest_mimic",
	"spider_queen": "ice_zombie",
	"commander": "orc_shaman",
	"dragon": "big_demon",
	"needleback": "wogol",
	"gelatinous_cube": "pumpkin_dude",
	"gargoyle": "knight_m",
	"harpy": "elf_f",
	"kobold_trapper": "lizard_m",
	"clockwork_knight": "dwarf_m",
	"basilisk": "lizard_f",
	"hollow": "tiny_zombie",
	"beggar": "dwarf_f",
	"junkie": "dwarf_m",
	"wick": "wizzard_f",
	"anvil": "knight_f",
	"juggernaut": "knight_f",
	"cleric": "wizzard_f",
}

const ITEM_STEM := {
	"throwing_knife": "weapon_knife",
	"shield": "weapon_knight_sword",
	"sai": "weapon_duel_sword",
	"medallion": "flask_yellow",
	"helmet": "flask_blue",
	"da_boot": "weapon_spear",
	"bloody_gauntlets": "flask_red",
	"bracers": "weapon_baton_with_spikes",
	"left_bracer": "weapon_baton_with_spikes",
	"knucklers": "weapon_hammer",
	"spiked_flail": "weapon_mace",
	"sledgehammer": "weapon_big_hammer",
	"grimoire": "weapon_green_magic_staff",
	"breastplate": "weapon_knight_sword",
	"smoke_bomb": "bomb_f0",
	"fangs": "weapon_cleaver",
	"poison_flask": "flask_green",
	"healing_potion": "flask_big_red",
	"crossbow": "weapon_bow",
	"pocketwatch": "weapon_golden_sword",
	"double_axe": "weapon_double_axe",
	"victory_flask": "flask_big_yellow",
	"grappling_hook": "weapon_spear",
	"spiked_shield": "weapon_knight_sword",
	"grief_jar": "flask_big_blue",
	"longbow": "weapon_bow_2",
	"lantern": "flask_big_green",
	"mirror_shard": "flask_blue",
	"caltrops": "weapon_throwing_axe",
	"net": "weapon_spear",
	"echo_bell": "flask_big_yellow",
	"quiet_bell": "flask_yellow",
	"iron_chain": "weapon_spear",
	"counting_beads": "flask_yellow",
	"measuring_tape": "weapon_golden_sword",
	"arrow_head": "weapon_arrow",
	"danger_magnet": "weapon_arrow",
}

## Item id → strike stem under assets/dungeon/anim/items/<stem>_f*.png
## (batch A) or assets/dungeon/fx/items/<item>/<stem>_f*.png (batch B).
const ITEM_STRIKE := {
	"throwing_knife": "throwing_knife_spin",
	"knucklers": "knucklers_punch",
	"spiked_flail": "spiked_flail_swing",
	"da_boot": "da_boot_stomp",
	"spinning_top": "spinning_top_spin",
	"sledgehammer": "sledgehammer_swing",
	"wrecking_ball": "wrecking_ball_swing",
	"cleaver": "cleaver_chop",
	## Blightblade plain strike arc under fx/items/blightblade/.
	## Hotbar: assets/dungeon/items/blightblade.png. Flourish: anim/items/blightblade_flourish_f*.
	## Venom flare (Poison bonus > 0): blightblade_venom_flare_f*. Slash portrait staged under
	## anim/slash/ but items keep the gutter icon banner (ANIM-slash-portrait).
	"blightblade": "blightblade_slash_fx",
	## Batch B defeat signatures.
	"tesla_coil": "tesla_coil_zap",
	"napalm": "napalm_burst",
	"catapult": "catapult_fling",
	"last_match": "last_match_flame",
	"measuring_tape": "measuring_tape_snap",
	"love_potion": "love_potion_hearts",
	"orb": "orb_pulse",
	"polymorph": "polymorph_poof",
	"hex": "hex_flare",
}

## Item id → projectile / spin flight stem (batch B #12). Arrow shared.
const ITEM_PROJECTILE := {
	"longbow": "arrow_flight",
	"crossbow": "arrow_flight",
	"arrow_head": "arrow_flight",
	"shrapnel_crossbow": "arrow_flight",
	"shrapnel_longbow": "arrow_flight",
	"glass_cannon": "arrow_flight",
	"big_shard": "arrow_flight",
	"medium_shard": "arrow_flight",
	"small_shard": "arrow_flight",
	"shuriken": "shuriken_spin",
	"chakram": "chakram_spin",
	"double_axe": "double_axe_spin",
	"bola": "bola_spin",
	"ofuda": "ofuda_fan",
}

## Item id → utility moment stem played at announce (batch B #19).
const ITEM_UTILITY_FX := {
	"net": "net_throw",
	"smoke_bomb": "smoke_bomb_puff",
	"bag_of_holding": "bag_of_holding_gulp",
	"gelatinous_cube_curse": "cube_devour",
	"flying_saucer": "flying_saucer_zoom",
	"scary_mask": "scary_mask_fx",
	## Anchor cash-out on Use (grow VFX is played from _anchor_on_move_step).
	"anchor": "anchor_cashout",
}

const FX_FRAME_DIRS := [
	"res://assets/dungeon/vfx/hit",
	"res://assets/dungeon/vfx/defeat",
	"res://assets/dungeon/vfx/take",
	"res://assets/dungeon/vfx/block",
	"res://assets/dungeon/anim/items",
	"res://assets/dungeon/fx",
	"res://assets/dungeon/fx/items/arrow",
	"res://assets/dungeon/fx/items/shuriken",
	"res://assets/dungeon/fx/items/chakram",
	"res://assets/dungeon/fx/items/double_axe",
	"res://assets/dungeon/fx/items/ofuda",
	"res://assets/dungeon/fx/items/tesla_coil",
	"res://assets/dungeon/fx/items/napalm",
	"res://assets/dungeon/fx/items/catapult",
	"res://assets/dungeon/fx/items/last_match",
	"res://assets/dungeon/fx/items/measuring_tape",
	"res://assets/dungeon/fx/items/love_potion",
	"res://assets/dungeon/fx/items/orb",
	"res://assets/dungeon/fx/items/polymorph",
	"res://assets/dungeon/fx/items/hex",
	"res://assets/dungeon/fx/items/net",
	"res://assets/dungeon/fx/items/smoke_bomb",
	"res://assets/dungeon/fx/items/bag_of_holding",
	"res://assets/dungeon/fx/items/flying_saucer",
	"res://assets/dungeon/fx/items/scary_mask",
	"res://assets/dungeon/fx/monsters/gelatinous_cube",
	"res://assets/dungeon/fx/items/shrapnel_gun",
	"res://assets/dungeon/fx/items/anchor",
	"res://assets/dungeon/fx/items/bola",
	"res://assets/dungeon/fx/items/wand_of_nope",
	"res://assets/dungeon/fx/items/wrecking_ball",
	"res://assets/dungeon/fx/items/cleaver",
	"res://assets/dungeon/fx/items/big_boulder",
	"res://assets/dungeon/fx/items/lollipop",
	"res://assets/dungeon/fx/items/pain_mail",
	"res://assets/dungeon/fx/items/blight_flight",
	"res://assets/dungeon/fx/items/blightblade",
	"res://assets/dungeon/fx/items/glass_cannon",
	"res://assets/dungeon/fx/monsters/junkie",
	"res://assets/dungeon/fx/monsters/scaredcrow",
	"res://assets/dungeon/fx/monsters/bounty_hunter",
	"res://assets/dungeon/fx/monsters/brainiac",
	"res://assets/dungeon/fx/items/bounty",
	"res://assets/dungeon/vfx/blizzard",
	"res://assets/dungeon/fx/monsters/cloud_of_daggers",
	"res://assets/dungeon/fx/monsters/goblin_queen",
	"res://assets/ui/wheel",
	"res://assets/ui/wheel/fx",
	"res://assets/ui/hub",
	"res://assets/ui/icons/pips",
	"res://assets/ui/endless",
	"res://assets/ui/transitions",
	"res://assets/ui/tutorial",
]

const ITEM_PNG := {
	"shield": "res://assets/dungeon/items/shield.png",
	"helmet": "res://assets/dungeon/items/helmet.png",
	"breastplate": "res://assets/dungeon/items/breastplate.png",
	"pain_mail": "res://assets/dungeon/items/pain_mail.png",
	"blight_flight": "res://assets/dungeon/items/blight_flight.png",
	"blightblade": "res://assets/dungeon/items/blightblade.png",
	"glass_cannon": "res://assets/dungeon/items/glass_cannon.png",
	"big_shard": "res://assets/dungeon/items/big_shard.png",
	"medium_shard": "res://assets/dungeon/items/medium_shard.png",
	"small_shard": "res://assets/dungeon/items/small_shard.png",
	"medallion": "res://assets/dungeon/items/medallion.png",
	"da_boot": "res://assets/dungeon/items/boot.png",
	"bloody_gauntlets": "res://assets/dungeon/items/bloody_gauntlets.png",
	"bracers": "res://assets/dungeon/items/bracers.png",
	"left_bracer": "res://assets/dungeon/items/left_bracer.png",
	"spider_egg": "res://assets/dungeon/items/spider_egg.png",
	"grimoire": "res://assets/dungeon/items/grimoire.png",
	"pocketwatch": "res://assets/dungeon/items/pocketwatch.png",
	"healing_potion": "res://assets/dungeon/items/healing_potion.png",
	"poison_flask": "res://assets/dungeon/items/poison_flask.png",
	"icon_drink_heal": "res://assets/dungeon/items/icon_drink_heal.png",
	"icon_drink_poison": "res://assets/dungeon/items/icon_drink_poison.png",
	"smoke_bomb": "res://assets/dungeon/items/smoke_bomb.png",
	"throwing_knife": "res://assets/dungeon/items/throwing_knife.png",
	"spiked_flail": "res://assets/dungeon/items/spiked_flail.png",
	"sledgehammer": "res://assets/dungeon/items/sledgehammer.png",
	"double_axe": "res://assets/dungeon/items/double_axe.png",
	"victory_flask": "res://assets/dungeon/items/victory_flask.png",
	"grappling_hook": "res://assets/dungeon/items/grappling_hook.png",
	"grief_jar": "res://assets/dungeon/items/grief_jar.png",
	"longbow": "res://assets/dungeon/items/longbow.png",
	"lantern": "res://assets/dungeon/items/lantern.png",
	"tithe_lantern": "res://assets/dungeon/items/tithe_lantern.png",
	"mirror_shard": "res://assets/dungeon/items/mirror_shard.png",
	"caltrops": "res://assets/dungeon/items/caltrops.png",
	"net": "res://assets/dungeon/items/net.png",
	"echo_bell": "res://assets/dungeon/items/echo_bell.png",
	"quiet_bell": "res://assets/dungeon/items/quiet_bell.png",
	"bola": "res://assets/dungeon/items/bola.png",
	"iron_chain": "res://assets/dungeon/items/iron_chain.png",
	"counting_beads": "res://assets/dungeon/items/counting_beads.png",
	"abacus": "res://assets/dungeon/items/abacus.png",
	"cleaver": "res://assets/dungeon/items/cleaver.png",
	"wrecking_ball": "res://assets/dungeon/items/wrecking_ball.png",
	"big_boulder": "res://assets/dungeon/items/big_boulder.png",
	"crowbar": "res://assets/dungeon/items/crowbar.png",
	"ofuda": "res://assets/dungeon/items/ofuda.png",
	"steel_drum": "res://assets/dungeon/items/steel_drum.png",
	"fan_knives": "res://assets/dungeon/items/fan_knives.png",
	"ballistic_knives": "res://assets/dungeon/items/fan_knives.png",
	"measuring_tape": "res://assets/dungeon/items/measuring_tape.png",
	"last_match": "res://assets/dungeon/items/last_match.png",
	"mute_stone": "res://assets/dungeon/items/mute_stone.png",
	"sai": "res://assets/dungeon/items/sai.png",
	"fangs": "res://assets/dungeon/items/fangs.png",
	"freeze_ray": "res://assets/dungeon/items/freeze_ray.png",
	"knucklers": "res://assets/dungeon/items/knucklers.png",
	"crossbow": "res://assets/dungeon/items/crossbow.png",
	"spiked_shield": "res://assets/dungeon/items/spiked_shield.png",
	"cursed_scroll": "res://assets/dungeon/items/cursed_scroll.png",
	"arrow_head": "res://assets/dungeon/items/arrow_head.png",
	"danger_magnet": "res://assets/dungeon/items/danger_magnet.png",
	"shuriken": "res://assets/dungeon/items/shuriken.png",
	"miasma": "res://assets/dungeon/items/miasma.png",
	"bag_of_marbles": "res://assets/dungeon/items/bag_of_marbles.png",
	"marble": "res://assets/dungeon/items/marble.png",
	"cats_eye_marble": "res://assets/dungeon/items/cats_eye_marble.png",
	"hex": "res://assets/dungeon/items/hex.png",
	"nebula": "res://assets/dungeon/items/nebula.png",
	"ouroboros_band": "res://assets/dungeon/items/ouroboros_band.png",
	"homunculus": "res://assets/dungeon/items/homunculus.png",
	"ale_flagon": "res://assets/dungeon/items/ale_flagon.png",
	"napalm": "res://assets/dungeon/items/napalm.png",
	"lucky_nickel": "res://assets/dungeon/items/lucky_nickel.png",
	"double_buckler": "res://assets/dungeon/items/double_buckler.png",
	"blood_pact": "res://assets/dungeon/items/blood_pact.png",
	"swift_sneaks": "res://assets/dungeon/items/swift_sneaks.png",
	"toll": "res://assets/dungeon/items/toll.png",
	"pacemaker": "res://assets/dungeon/items/pacemaker.png",
	"catapult": "res://assets/dungeon/items/catapult.png",
	"polymorph": "res://assets/dungeon/items/polymorph.png",
	"stone_wall": "res://assets/dungeon/items/stone_wall.png",
	"blood_chalice": "res://assets/dungeon/items/blood_chalice.png",
	"blood_bank": "res://assets/dungeon/items/blood_bank.png",
	"chakram": "res://assets/dungeon/items/chakram.png",
	"fairy_in_a_bottle": "res://assets/dungeon/items/fairy_in_a_bottle.png",
	"signpost": "res://assets/dungeon/items/signpost.png",
	"sling": "res://assets/dungeon/items/sling.png",
	"spinning_top": "res://assets/dungeon/items/spinning_top.png",
	"rust": "res://assets/dungeon/items/rust.png",
	"bag_of_holding": "res://assets/dungeon/items/bag_of_holding.png",
	"bag_of_holding_closed": "res://assets/dungeon/items/bag_of_holding_closed.png",
	## Reuse live Cube monster sprite for the Curse Token Item (Pixel FX pack hooks separately).
	"gelatinous_cube_curse": "res://assets/dungeon/extra/gelatinous_cube.png",
	"flare_gun": "res://assets/dungeon/items/flare_gun.png",
	"recycler": "res://assets/dungeon/items/recycler.png",
	"orb": "res://assets/dungeon/items/orb.png",
	"flying_saucer": "res://assets/dungeon/items/flying_saucer.png",
	"venom_veins": "res://assets/dungeon/items/venom_veins.png",
	"croc_duster": "res://assets/dungeon/items/croc_duster.png",
	"warhorn": "res://assets/dungeon/items/warhorn.png",
	"ballistic_knife_vest": "res://assets/dungeon/items/ballistic_knife_vest.png",
	"rubber_vest": "res://assets/dungeon/items/rubber_vest.png",
	"kiss_of_death": "res://assets/dungeon/items/kiss_of_death.png",
	"shardplate": "res://assets/dungeon/items/shardplate.png",
	"love_potion": "res://assets/dungeon/items/love_potion.png",
	"tesla_coil": "res://assets/dungeon/items/tesla_coil.png",
	"padlock": "res://assets/dungeon/items/padlock.png",
	"hammock": "res://assets/dungeon/items/hammock.png",
	"wastebasket": "res://assets/dungeon/items/wastebasket.png",
	"boomerang": "res://assets/dungeon/items/boomerang.png",
	"exhaustion": "res://assets/dungeon/items/exhaustion.png",
	"shrapnel_gun": "res://assets/dungeon/items/shrapnel_gun.png",
	"lollipop": "res://assets/dungeon/items/lollipop.png",
	"anchor": "res://assets/dungeon/items/anchor.png",
	"bounty": "res://assets/dungeon/items/bounty.png",
	"bounty_done": "res://assets/dungeon/items/bounty_completed.png",
	"bounty_completed": "res://assets/dungeon/items/bounty_completed.png",
	"bounty_completed_check": "res://assets/dungeon/items/bounty_completed_check.png",
	"wand_of_nope": "res://assets/dungeon/items/wand_of_nope.png",
	"scary_mask": "res://assets/dungeon/items/scary_mask.png",
}

## Art facing before any mirror. R = drawn looking right, L = drawn looking left.
## Anything missing is front-facing and must not be flipped.
const MONSTER_FACES := {
	"wizard": "R",
	"goblin": "R",
	"goblin_queen": "R",
	"ogre": "R",
	"dragon": "R",
	"shark": "L",
	"harpy": "L",
	"sandbag": "L",
	"scorpion": "L",
	"oligarch": "L",
	"bandit": "R",
	"vampire": "R",
	"berserker": "R",
	"dire_wolf": "R",
	"leech_league": "R",
	"slime_boss": "R",
	"spider_queen": "R",
	"needleback": "R",
	"gelatinous_cube": "R",
	"gargoyle": "R",
	"kobold_trapper": "R",
	"clockwork_knight": "R",
	"beggar": "R",
	"junkie": "R",
	"anvil": "R",
	"bodyguard": "R",
	"cowardly_king": "R",
	"merchant": "R",
	"cleric": "R",
	"martyr": "R",
	"prism": "R",
	"plague_doctor": "R",
	"hired_hand": "R",
	"bounty_hunter": "R",
	"barkeep": "R",
	"hydra": "R",
	"triclops": "R",
	"shambling_mound": "R",
	"almighty_worm": "R",
	"cultist": "R",
	"bushido": "R",
	"death_bell": "R",
	"phoenix_egg": "R",
	"phoenix": "R",
	"amalgam": "R",
	"scaredcrow": "R",
	"fairy": "R",
	"eel": "R",
	"druid": "R",
	"mouse": "R",
	"magicat": "R",
	"rust_bucket": "R",
	"golem": "R",
	"skeleton": "R",
	"lich": "R",
	"damsel_in_distress": "R",
	"commander": "R",
	"basilisk": "R",
	"hollow": "R",
	"wick": "R",
	"juggernaut": "R",
	"poison_frog": "R",
	"speed_demon": "R",
	## Visual Picker enter-splash: Ice Queen art faces right; flip when want=L.
	"ice_queen": "R",
	"crystal_warden": "R",
	"pincushion": "R",
	"wallflower": "R",
}

const MONSTER_PNG := {
	"goblin": "res://assets/dungeon/extra/goblin.png",
	"goblin_queen": "res://assets/dungeon/extra/goblin_queen.png",
	"kobold_trapper": "res://assets/dungeon/extra/kobold_trapper.png",
	"bear_trap": "res://assets/dungeon/anim/facing/bear_trap_facing_idle_f0.png",
	"hornet_swarm": "res://assets/dungeon/extra/hornet_swarm.png",
	"leech_league": "res://assets/dungeon/extra/leech_league.png",
	"wick": "res://assets/dungeon/extra/wick.png",
	"mimic": "res://assets/dungeon/extra/mimic.png",
	"needleback": "res://assets/dungeon/extra/needleback.png",
	"gelatinous_cube": "res://assets/dungeon/extra/gelatinous_cube.png",
	"anvil": "res://assets/dungeon/extra/anvil.png",
	"brick": "res://assets/dungeon/extra/brick.png",
	"dire_wolf": "res://assets/dungeon/extra/dire_wolf.png",
	"basilisk": "res://assets/dungeon/extra/basilisk.png",
	"wizard": "res://assets/dungeon/extra/wizard.png",
	"cleric": "res://assets/dungeon/extra/cleric.png",
	"skeleton": "res://assets/dungeon/extra/skeleton.png",
	"lich": "res://assets/dungeon/extra/lich.png",
	"living_armor": "res://assets/dungeon/extra/living_armor.png",
	"vampire": "res://assets/dungeon/extra/vampire.png",
	"wraith": "res://assets/dungeon/extra/wraith.png",
	"berserker": "res://assets/dungeon/extra/berserker.png",
	"bandit": "res://assets/dungeon/extra/bandit.png",
	"commander": "res://assets/dungeon/extra/commander.png",
	"bodyguard": "res://assets/dungeon/extra/bodyguard.png",
	"juggernaut": "res://assets/dungeon/extra/juggernaut.png",
	"damsel_in_distress": "res://assets/dungeon/extra/damsel.png",
	"beggar": "res://assets/dungeon/extra/beggar.png",
	"junkie": "res://assets/dungeon/extra/junkie.png",
	"cowardly_king": "res://assets/dungeon/extra/cowardly_king.png",
	"merchant": "res://assets/dungeon/extra/merchant.png",
	"harpy": "res://assets/dungeon/extra/harpy.png",
	"gargoyle": "res://assets/dungeon/extra/gargoyle.png",
	"ice_queen": "res://assets/dungeon/extra/ice_queen.png",
	"clockwork_knight": "res://assets/dungeon/extra/clockwork_knight.png",
	"cloud_of_daggers": "res://assets/dungeon/extra/cloud_of_daggers.png",
	"golem": "res://assets/dungeon/extra/golem.png",
	"ogre": "res://assets/dungeon/extra/ogre.png",
	"dragon": "res://assets/dungeon/extra/dragon.png",
	"slime_boss": "res://assets/dungeon/extra/slime_boss.png",
	"spider_queen": "res://assets/dungeon/extra/spider_queen.png",
	"hollow": "res://assets/dungeon/extra/hollow.png",
	"martyr": "res://assets/dungeon/extra/martyr.png",
	"prism": "res://assets/dungeon/extra/prism.png",
	"plague_doctor": "res://assets/dungeon/extra/plague_doctor.png",
	"hired_hand": "res://assets/dungeon/extra/hired_hand.png",
	"barkeep": "res://assets/dungeon/extra/barkeep.png",
	"hydra": "res://assets/dungeon/extra/hydra.png",
	"zombie": "res://assets/dungeon/extra/zombie.png",
	"shambling_mound": "res://assets/dungeon/extra/shambling_mound.png",
	"almighty_worm": "res://assets/dungeon/extra/almighty_worm.png",
	"cultist": "res://assets/dungeon/extra/cultist.png",
	"bushido": "res://assets/dungeon/extra/bushido.png",
	"shark": "res://assets/dungeon/extra/shark.png",
	"death_bell": "res://assets/dungeon/extra/death_bell.png",
	"triclops": "res://assets/dungeon/extra/triclops_v2.png",
	"phoenix_egg": "res://assets/dungeon/extra/phoenix_egg.png",
	"phoenix": "res://assets/dungeon/extra/phoenix.png",
	"amalgam": "res://assets/dungeon/extra/amalgam.png",
	"scaredcrow": "res://assets/dungeon/extra/scaredcrow.png",
	"fairy": "res://assets/dungeon/extra/fairy.png",
	"eel": "res://assets/dungeon/extra/eel.png",
	"druid": "res://assets/dungeon/extra/druid.png",
	"mouse": "res://assets/dungeon/extra/mouse.png",
	"magicat": "res://assets/dungeon/extra/magicat.png",
	"bounty_hunter": "res://assets/dungeon/extra/bounty_hunter.png",
	"blood_diamond": "res://assets/dungeon/extra/blood_diamond.png",
	"brainiac": "res://assets/dungeon/extra/brainiac.png",
	"pincushion": "res://assets/dungeon/extra/pincushion.png",
	"snowball": "res://assets/dungeon/extra/snowball.png",
	"powder_keg": "res://assets/dungeon/extra/powder_keg.png",
	"loner": "res://assets/dungeon/extra/loner.png",
	"ohhhhhgr": "res://assets/dungeon/extra/ohhhhhgr.png",
	"admirer": "res://assets/dungeon/extra/admirer.png",
	"magneton": "res://assets/dungeon/extra/magneton.png",
	"bookworm": "res://assets/dungeon/extra/bookworm.png",
	"wallflower": "res://assets/dungeon/extra/wallflower.png",
	"oddjob": "res://assets/dungeon/extra/oddjob.png",
	"crystal_warden": "res://assets/dungeon/extra/crystal_warden.png",
	"fairweather": "res://assets/dungeon/extra/fairweather.png",
	"rust_bucket": "res://assets/dungeon/extra/rust_bucket.png",
	"poison_frog": "res://assets/dungeon/extra/poison_frog.png",
	"oligarch": "res://assets/dungeon/extra/oligarch.png",
	"sandbag": "res://assets/dungeon/extra/sandbag.png",
	"scorpion": "res://assets/dungeon/extra/scorpion.png",
	"fungal_colony": "res://assets/dungeon/extra/fungal_colony.png",
	"glass_asp": "res://assets/dungeon/extra/glass_asp.png",
	"imp": "res://assets/dungeon/extra/imp.png",
	"huntsman": "res://assets/dungeon/extra/huntsman.png",
	"quicksand_crab": "res://assets/dungeon/extra/quicksand_crab.png",
	"phantom": "res://assets/dungeon/extra/phantom.png",
	"collector": "res://assets/dungeon/extra/collector.png",
	"speed_demon": "res://assets/dungeon/extra/speed_demon.png",
	"shadow_puppet": "res://assets/dungeon/extra/shadow_puppet.png",
	"minotaur": "res://assets/dungeon/extra/minotaur.png",
	"snitch": "res://assets/dungeon/extra/snitch.png",
	"lurker": "res://assets/dungeon/extra/lurker.png",
}

var atlas: Texture2D
var rects: Dictionary = {}
var vfx: Dictionary = {}
var ui: Dictionary = {}
var extra_items: Dictionary = {}
var extra_monsters: Dictionary = {}
var ready_ok: bool = false


func setup() -> void:
	atlas = load(ATLAS_PATH) as Texture2D
	_parse_list()
	_load_extras()
	ready_ok = atlas != null and not rects.is_empty()


func _parse_list() -> void:
	var f := FileAccess.open(LIST_PATH, FileAccess.READ)
	if f == null:
		push_error("Missing tile list")
		return
	while not f.eof_reached():
		var line: String = f.get_line().strip_edges()
		if line == "":
			continue
		var p: PackedStringArray = line.split(" ")
		if p.size() < 5:
			continue
		rects[str(p[0])] = Rect2(float(p[1]), float(p[2]), float(p[3]), float(p[4]))


func _load_extras() -> void:
	vfx["star"] = _load_tex("res://assets/dungeon/vfx/star.png")
	vfx["star2"] = _load_tex("res://assets/dungeon/vfx/star2.png")
	vfx["spark"] = _load_tex("res://assets/dungeon/vfx/spark.png")
	vfx["spark2"] = _load_tex("res://assets/dungeon/vfx/spark2.png")
	vfx["circle"] = _load_tex("res://assets/dungeon/vfx/circle.png")
	vfx["smoke"] = _load_tex("res://assets/dungeon/vfx/smoke.png")
	vfx["magic"] = _load_tex("res://assets/dungeon/vfx/magic.png")
	vfx["fire"] = _load_tex("res://assets/dungeon/vfx/fire.png")
	vfx["flame"] = _load_tex("res://assets/dungeon/vfx/flame.png")
	vfx["dirt"] = _load_tex("res://assets/dungeon/vfx/dirt.png")
	vfx["twirl"] = _load_tex("res://assets/dungeon/vfx/twirl.png")
	ui["panel_brown"] = _load_tex("res://assets/dungeon/ui/panel_brown.png")
	ui["panel_beige"] = _load_tex("res://assets/dungeon/ui/panel_beige.png")
	ui["panel_inset"] = _load_tex("res://assets/dungeon/ui/panelInset_brown.png")
	ui["btn_brown"] = _load_tex("res://assets/dungeon/ui/buttonLong_brown.png")
	ui["btn_brown_down"] = _load_tex("res://assets/dungeon/ui/buttonLong_brown_pressed.png")
	ui["btn_beige"] = _load_tex("res://assets/dungeon/ui/buttonLong_beige.png")
	ui["btn_beige_down"] = _load_tex("res://assets/dungeon/ui/buttonLong_beige_pressed.png")
	ui["btn_blue"] = _load_tex("res://assets/dungeon/ui/buttonLong_blue.png")
	ui["btn_blue_down"] = _load_tex("res://assets/dungeon/ui/buttonLong_blue_pressed.png")
	ui["cursor_hand"] = _load_tex("res://assets/dungeon/ui/cursorHand_beige.png")
	for id in ITEM_PNG.keys():
		extra_items[str(id)] = _load_tex(str(ITEM_PNG[id]))
	for id2 in MONSTER_PNG.keys():
		extra_monsters[str(id2)] = _load_tex(str(MONSTER_PNG[id2]))


## Perf: path -> Texture2D (or null when missing), shared by every DungeonArt.
## Frame-strip helpers probe `_f0.._fN` until a miss on every refresh; each
## probe was a ResourceLoader.exists() filesystem hit (~270 per item use).
static var _tex_cache: Dictionary = {}


func _load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_tex_cache[path] = tex
	return tex


## Static frame-list cache shared across DungeonArt instances (wheel / strike / utility).
static var _fx_frames_cache: Dictionary = {}


## Common stems warmed once at dungeon start so spin / seat / strike paths stay cheap.
const FX_WARM_STEMS := [
	"land_burst", "wheel_pointer_tick", "wheel_pointer_land",
	"take_thud", "take_bite", "take_claw",
	"heart_break", "heart_refill",
	"seat_slain", "seat_blocked", "seat_escaped",
	"block_clang", "heal_sparkle", "iris_ring", "defeat_poof", "soul_wisp",
	"blood_splat", "hit_light", "hit_heavy",
	"hub_shield_crack",
]

## Take / item-resolve stems for the spread web warm (PR1). Hit / blood / poof
## already sit in FX_WARM_STEMS; ITEM_STRIKE fills the first-use strike hitch.
const RESOLVE_WARM_CORE := [
	"hit_light", "hit_heavy", "blood_splat", "defeat_poof",
]


static func warm_fx_cache() -> void:
	var loader = new()
	for stem in FX_WARM_STEMS:
		loader.fx_frames(str(stem))


## Ordered unique stems for title-time spread warm (textures into `_fx_frames_cache`).
## Does not replace `warm_fx_cache` — callers still run that at boot.
static func resolve_warm_stems() -> PackedStringArray:
	var out := PackedStringArray()
	var seen: Dictionary = {}
	for stem in RESOLVE_WARM_CORE:
		var id: String = str(stem).strip_edges()
		if id == "" or seen.has(id):
			continue
		seen[id] = true
		out.append(id)
	for card_id in ITEM_STRIKE.keys():
		var strike: String = str(ITEM_STRIKE[card_id]).strip_edges()
		if strike == "" or seen.has(strike):
			continue
		seen[strike] = true
		out.append(strike)
	return out


## Load one resolve stem into the shared frame cache. Returns the frame list
## (possibly empty if the PNG strip is missing).
static func warm_resolve_stem(stem: String) -> Array:
	var id: String = str(stem).strip_edges()
	if id == "":
		return []
	return new().fx_frames(id)


## Load `<dir>/<stem>_f0.png`, `_f1`… until a frame is missing. Tries FX_FRAME_DIRS.
func fx_frames(stem: String) -> Array:
	var id: String = str(stem).strip_edges()
	if id == "":
		return []
	if _fx_frames_cache.has(id):
		return (_fx_frames_cache[id] as Array).duplicate()
	var out: Array = []
	var base_dir := ""
	for dir in FX_FRAME_DIRS:
		var probe: Texture2D = _load_tex("%s/%s_f0.png" % [dir, id])
		if probe != null:
			base_dir = str(dir)
			out.append(probe)
			break
	if base_dir == "":
		_fx_frames_cache[id] = []
		return out
	for i in range(1, 24):
		var t: Texture2D = _load_tex("%s/%s_f%d.png" % [base_dir, id, i])
		if t == null:
			break
		out.append(t)
	_fx_frames_cache[id] = out.duplicate()
	return out


func item_strike_stem(card_id: String) -> String:
	return str(ITEM_STRIKE.get(str(card_id).strip_edges(), ""))


func item_strike_frames(card_id: String) -> Array:
	var stem: String = item_strike_stem(card_id)
	if stem == "":
		return []
	return fx_frames(stem)


func item_projectile_stem(card_id: String) -> String:
	return str(ITEM_PROJECTILE.get(str(card_id).strip_edges(), ""))


func item_projectile_frames(card_id: String) -> Array:
	var stem: String = item_projectile_stem(card_id)
	if stem == "":
		return []
	return fx_frames(stem)


func item_utility_stem(card_id: String) -> String:
	return str(ITEM_UTILITY_FX.get(str(card_id).strip_edges(), ""))


func item_utility_frames(card_id: String) -> Array:
	var stem: String = item_utility_stem(card_id)
	if stem == "":
		return []
	return fx_frames(stem)


func slice(name: String) -> AtlasTexture:
	if atlas == null or not rects.has(name):
		return null
	var at := AtlasTexture.new()
	at.atlas = atlas
	at.region = rects[name]
	at.filter_clip = true
	return at


func tile(name: String) -> Texture2D:
	return slice(name)


func frames(stem: String) -> Array:
	var out: Array = []
	for suffix in ["idle_anim", "anim", "run_anim", "open_anim"]:
		out = _seq(stem, suffix)
		if not out.is_empty():
			return out
	var one: AtlasTexture = slice(stem)
	if one != null:
		out.append(one)
	return out


func run_frames(stem: String) -> Array:
	var out: Array = _seq(stem, "run_anim")
	if out.is_empty():
		out = frames(stem)
	return out


func hit_frame(stem: String) -> Texture2D:
	var t: AtlasTexture = slice("%s_hit_anim_f0" % stem)
	if t != null:
		return t
	var idle: Array = frames(stem)
	if idle.is_empty():
		return null
	return idle[0]


func _seq(stem: String, suffix: String) -> Array:
	var out: Array = []
	for i in 8:
		var t: AtlasTexture = slice("%s_%s_f%d" % [stem, suffix, i])
		if t == null:
			break
		out.append(t)
	return out


func monster_flip_h(id: String, want: String = "L") -> bool:
	var facing: String = str(MONSTER_FACES.get(id.strip_edges(), "F"))
	if facing != "L" and facing != "R":
		return false
	if want != "L" and want != "R":
		return false
	return facing != want


func monster_stem(card_id: String) -> String:
	return str(MONSTER_STEM.get(card_id, ""))


func _facing_strip(card_id: String) -> Array:
	var id: String = str(card_id).strip_edges()
	var out: Array = []
	if id == "":
		return out
	for i in 6:
		var t: Texture2D = _load_tex("res://assets/dungeon/anim/facing/%s_facing_idle_f%d.png" % [id, i])
		if t == null:
			break
		out.append(t)
	return out


## PixelLab slash plates under anim/slash/{id}_slash_f*.png (f0..). Empty if f0 missing.
func _slash_strip(card_id: String) -> Array:
	var id: String = str(card_id).strip_edges()
	var out: Array = []
	if id == "":
		return out
	for i in 12:
		var t: Texture2D = _load_tex("res://assets/dungeon/anim/slash/%s_slash_f%d.png" % [id, i])
		if t == null:
			break
		out.append(t)
	return out


## Current unique art: facing, then wheel, then extra still, then Kenney atlas.
## Extra PNGs and slash strips are the early Kenney pass and must not win.
func monster_idle(card_id: String) -> Array:
	if str(card_id) == "shadow_puppet":
		return _shadow_shrug_frames()
	var face: Array = _facing_strip(card_id)
	if not face.is_empty():
		return face
	var wheel: Array = monster_wheel_frames(card_id)
	if not wheel.is_empty():
		return wheel
	if extra_monsters.has(card_id) and extra_monsters[card_id] != null:
		return [extra_monsters[card_id]]
	var atlas: Array = frames(monster_stem(card_id))
	if atlas.is_empty() and placeholder_ids.has(card_id):
		return [placeholder("monster")]
	return atlas


func monster_run(card_id: String) -> Array:
	## Prefer dedicated run plates when present (Bounty Hunter courier walk).
	var id: String = str(card_id).strip_edges()
	var out: Array = []
	if id != "":
		for i in range(0, 8):
			var t: Texture2D = _load_tex("res://assets/dungeon/anim/run/%s_run_f%d.png" % [id, i])
			if t == null:
				break
			out.append(t)
	if not out.is_empty():
		return out
	return monster_idle(card_id)


func monster_still(card_id: String) -> Texture2D:
	var idle: Array = monster_idle(card_id)
	if idle.is_empty():
		return null
	return idle[0]


func monster_wheel_frames(card_id: String) -> Array:
	var id: String = str(card_id).strip_edges()
	var out: Array = []
	if id == "":
		return out
	# Prefer the facing-derived idle strip under anim/wheel (usually 4 frames;
	# bear_trap has 1). Older packs installed these as copies of facing idle.
	for i in range(0, 8):
		var t: Texture2D = _load_tex("res://assets/dungeon/anim/wheel/%s_wheel_idle_f%d.png" % [id, i])
		if t == null:
			break
		out.append(t)
	if not out.is_empty():
		return out
	# Fall back to breathe pair, then the still base.
	var f0: Texture2D = _load_tex("res://assets/dungeon/anim/wheel/%s_wheel_breathe_f0.png" % id)
	var f1: Texture2D = _load_tex("res://assets/dungeon/anim/wheel/%s_wheel_breathe_f1.png" % id)
	if f0 != null:
		out.append(f0)
	if f1 != null:
		out.append(f1)
	if out.is_empty():
		var base: Texture2D = _load_tex("res://assets/dungeon/anim/wheel/%s_wheel_base.png" % id)
		if base != null:
			out.append(base)
	# New monsters often ship facing idle f0–f3 before a wheel pack exists.
	# Use the full facing strip so seats animate; never collapse to f0 alone.
	if out.is_empty() or out.size() == 1:
		var face: Array = _facing_strip(id)
		if face.size() > out.size():
			return face
	return out


func monster_facing_idle(card_id: String) -> Array:
	return monster_idle(card_id)


## How many frames a leaning "pull" seat strip has. All of them or none.
const WHEEL_PULL_FRAMES := 4


## Leaning "pull" seat strip: anim/wheel/{id}_wheel_pull_f0..f3.png, drawn facing
## right (the wheel mirrors it on its right half). Magneton only, today. Empty
## until all four PNGs are in the folder; the wheel then keeps the upright
## {id}_wheel_idle strip. Same canvas as the idle strip (48 x 48 for a Minion).
func monster_wheel_pull_frames(card_id: String) -> Array:
	var id: String = str(card_id).strip_edges()
	var out: Array = []
	if id == "":
		return out
	for i in WHEEL_PULL_FRAMES:
		var t: Texture2D = _load_tex("res://assets/dungeon/anim/wheel/%s_wheel_pull_f%d.png" % [id, i])
		if t == null:
			return []
		out.append(t)
	return out


## Held-item pose strip (Beggar with his stolen item): `<id>_wheel_hold_f0..f3.png`
## beside the wheel idle strip. Empty unless every frame is on disk, so callers
## fall back cleanly to the idle strip while the art is still being drawn.
func monster_hold_frames(card_id: String) -> Array:
	var id: String = str(card_id).strip_edges()
	var out: Array = []
	if id == "":
		return out
	for i in BEGGAR_HOLD.HOLD_FRAME_COUNT:
		var t: Texture2D = _load_tex(BEGGAR_HOLD.HOLD_FRAME_PATH % [id, i])
		if t == null:
			return []
		out.append(t)
	return out


## Seat strip for one monster — same result wheel_frames_all() stores for that id
## (byte-dup skip + facing fallback). Rebuilds the seen walk in MONSTER_PNG order.
func monster_seat_frames(card_id: String) -> Array:
	var want: String = str(card_id).strip_edges()
	if want == "":
		return []
	var seen := {}
	var last: Array = []
	for mid in MONSTER_PNG.keys():
		last = _seat_frames_for(str(mid), seen)
		if str(mid) == want:
			return last
	return []


func _seat_frames_for(id: String, seen: Dictionary) -> Array:
	# Seat art is the difficulty-sized facing crop: 48 native (Weak/Tough) or
	# 64 native (Deadly), drawn at WHEEL_SPRITE_SCALE. Prefer the full idle
	# strip so boss_wheel._wheel_tex can loop it at IDLE_FRAME_SEC. A wheel base
	# that is a byte copy of an earlier monster is skipped (Phoenix once
	# shipped the egg's wheel file).
	var path := "res://assets/dungeon/anim/wheel/%s_wheel_base.png" % id
	var sig := _file_sig(path)
	var frames: Array = monster_wheel_frames(id)
	if not frames.is_empty() and sig != "" and not seen.has(sig):
		seen[sig] = id
		return frames
	if not frames.is_empty() and sig == "":
		return frames
	# Last resort: full facing idle strip (not f0 alone — that freezes seats).
	var face: Array = _facing_strip(id)
	if not face.is_empty():
		return face
	return frames


func wheel_frames_all() -> Dictionary:
	var d := {}
	var seen := {}
	for id in MONSTER_PNG.keys():
		var frames: Array = _seat_frames_for(str(id), seen)
		if not frames.is_empty():
			d[str(id)] = frames
	d["shadow_puppet"] = _shadow_shrug_frames()
	for hold_id in HOLD_POSE_IDS:
		var hold: Array = monster_hold_frames(hold_id)
		if not hold.is_empty():
			d[BEGGAR_HOLD.frames_key(hold_id)] = hold
	return d


func _file_sig(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var buf: PackedByteArray = f.get_buffer(int(f.get_length()))
	f.close()
	if buf.is_empty():
		return ""
	return "%s:%s" % [buf.size(), buf.hex_encode()]


var _portrait_cache: Dictionary = {}
## Top-left of each cropped portrait strip inside its source canvas, by cache key.
var _portrait_origin: Dictionary = {}


## The held-item strip is cached under its own key, pose art on disk or not.
func _portrait_key(card_id: String, hold: bool) -> String:
	var id: String = str(card_id).strip_edges()
	return BEGGAR_HOLD.frames_key(id) if hold else id


## Where the cropped portrait strip sits in the source canvas (pixels). Zero when the
## strip was not cropped. Lets a caller place something by source-canvas coordinates.
func monster_portrait_origin(card_id: String, hold: bool = false) -> Vector2:
	var key: String = _portrait_key(card_id, hold)
	if not _portrait_cache.has(key):
		monster_portrait_frames(card_id, hold)
	return _portrait_origin.get(key, Vector2.ZERO)


## Seat (wheel) idle with backdrop knocked and every frame cropped to one union box.
## Fight callout only. Falls back to facing idle when no seat strip exists.
## `hold` asks for the held-item pose strip; without one on disk it is the seat idle
## strip, so the hand anchors (written against that 48x48 canvas) still apply.
func monster_portrait_frames(card_id: String, hold: bool = false) -> Array:
	var seat_id: String = str(card_id).strip_edges()
	if seat_id == "":
		return []
	var id: String = _portrait_key(seat_id, hold)
	if _portrait_cache.has(id):
		return _portrait_cache[id]
	var src: Array = monster_hold_frames(seat_id) if hold else []
	if src.is_empty():
		src = monster_seat_frames(seat_id)
	if src.is_empty():
		src = monster_facing_idle(seat_id)
	var imgs: Array = []
	for t in src:
		if t == null:
			continue
		var img: Image = t.get_image()
		if img == null:
			continue
		img = img.duplicate()
		_knock_backdrop(img)
		imgs.append(img)
	if imgs.is_empty():
		_portrait_cache[id] = src
		return src
	var union := Rect2i()
	var have := false
	for img in imgs:
		var used: Rect2i = img.get_used_rect()
		if used.size.x < 1 or used.size.y < 1:
			continue
		union = used if not have else union.merge(used)
		have = true
	if not have:
		_portrait_cache[id] = src
		return src
	var out: Array = []
	for img in imgs:
		var region: Rect2i = union.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		if region.size.x < 1 or region.size.y < 1:
			region = Rect2i(Vector2i.ZERO, img.get_size())
		out.append(ImageTexture.create_from_image(img.get_region(region)))
	_portrait_cache[id] = out
	_portrait_origin[id] = Vector2(union.position)
	return out


## Wheel seat / hover / postcard monster face — first cropped portrait frame
## (same source as main._monster_brief tex). Falls back to monster_still.
func monster_portrait_tex(card_id: String) -> Texture2D:
	var frames: Array = monster_portrait_frames(card_id)
	if not frames.is_empty() and frames[0] is Texture2D:
		return frames[0] as Texture2D
	return monster_still(card_id)


## Shared off-tree DungeonArt for UI that is not main.gd (postcard, combat log).
## Keeps one setup() so callers do not invent a second art path.
static var _shared_art: Node = null


static func shared_art() -> Node:
	if _shared_art == null or not is_instance_valid(_shared_art):
		_shared_art = (load("res://scripts/dungeon_art.gd") as GDScript).new()
		if _shared_art.has_method("setup"):
			_shared_art.setup()
	return _shared_art


## Player-facing monster portrait — same helper postcard / combat log / brief use.
static func monster_face(card_id: String) -> Texture2D:
	var art: Node = shared_art()
	if art != null and art.has_method("monster_portrait_tex"):
		return art.monster_portrait_tex(card_id)
	return null


## Player-facing item art — same path as the hand / item cards (item_tex).
static func item_face(card_id: String) -> Texture2D:
	var art: Node = shared_art()
	if art != null and art.has_method("item_tex"):
		return art.item_tex(card_id)
	return null


func _knock_backdrop(img: Image) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w < 4 or h < 4:
		return
	var seed: Color = img.get_pixel(0, 0)
	if seed.a < 0.2:
		return
	var sat: float = maxf(seed.r, maxf(seed.g, seed.b)) - minf(seed.r, minf(seed.g, seed.b))
	if sat > 0.18:
		return
	var tol := 0.14
	var stack: Array[Vector2i] = [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, h - 1), Vector2i(w - 1, h - 1)]
	var seen := {}
	var clear := Color(0, 0, 0, 0)
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		var key: int = p.x + p.y * w
		if seen.has(key):
			continue
		var c: Color = img.get_pixel(p.x, p.y)
		if c.a < 0.15:
			seen[key] = true
			continue
		if absf(c.r - seed.r) > tol or absf(c.g - seed.g) > tol or absf(c.b - seed.b) > tol:
			continue
		seen[key] = true
		img.set_pixel(p.x, p.y, clear)
		stack.append(p + Vector2i(1, 0))
		stack.append(p + Vector2i(-1, 0))
		stack.append(p + Vector2i(0, 1))
		stack.append(p + Vector2i(0, -1))


func monster_slash_frames(card_id: String) -> Array:
	## Action frames for the slash cut-in. Prefer anim/slash/{id}_slash_f0..fN
	## whenever those plates exist (Pixel 2026-11-06: restoring catalog slash sets;
	## PNG-only ships left cut-ins on frozen facing). Else facing, then wheel.
	## Empty → caller uses monster_still punch-in.
	var id: String = str(card_id).strip_edges()
	## Shark slash plates crop through the head. Facing idle is the full fish.
	if id == "shark":
		var shark_face: Array = _facing_strip(id)
		if not shark_face.is_empty():
			return shark_face
	var slash: Array = _slash_strip(id)
	if not slash.is_empty():
		return slash
	var face: Array = _facing_strip(id)
	if not face.is_empty():
		return face
	return monster_wheel_frames(id)


## One-shot Attack callout overlay (Bear Trap jaws). Empty → no-op.
func monster_snap_frames(card_id: String) -> Array:
	var id: String = str(card_id).strip_edges()
	var out: Array = []
	if id == "":
		return out
	for i in 4:
		var t: Texture2D = _load_tex("res://assets/dungeon/anim/%s_snap_f%d.png" % [id, i])
		if t == null:
			break
		out.append(t)
	return out


## Barkeep "A Toast!" one-shot (mug raise + clink). Empty → no-op.
func monster_toast_frames(card_id: String) -> Array:
	var id: String = str(card_id).strip_edges()
	var out: Array = []
	if id == "":
		return out
	for i in 8:
		var t: Texture2D = _load_tex("res://assets/dungeon/anim/%s_toast_f%d.png" % [id, i])
		if t == null:
			break
		out.append(t)
	return out


## Goblin Queen Riot command strip on her seat (f0..f5). Empty → no-op.
func monster_riot_frames(card_id: String) -> Array:
	var id: String = str(card_id).strip_edges()
	var out: Array = []
	if id == "":
		return out
	for i in 8:
		var t: Texture2D = _load_tex("res://assets/dungeon/anim/%s_riot_f%d.png" % [id, i])
		if t == null:
			break
		out.append(t)
	return out


func nib_frames() -> Array:
	## Prefer square bust so dialogue portraits stay unsquished (B3).
	var bust: Texture2D = home_tex("nib/nib_bust_f0")
	if bust != null:
		var out: Array = [bust]
		for i in range(1, 3):
			var f: Texture2D = home_tex("nib/nib_bust_f%d" % i)
			if f != null:
				out.append(f)
		var blink: Texture2D = home_tex("nib/nib_bust_blink")
		if blink != null:
			out.append(blink)
		return out
	var t: Texture2D = _load_tex("res://assets/dungeon/extra/nib.png")
	if t != null:
		return [t]
	return frames("goblin")


func home_tex(stem: String) -> Texture2D:
	var path: String = stem
	if not path.ends_with(".png"):
		path += ".png"
	return _load_tex("res://assets/dungeon/home/%s" % path)


func hero_run_tex(rel: String) -> Texture2D:
	var path: String = rel
	if not path.ends_with(".png"):
		path += ".png"
	return _load_tex("res://assets/dungeon/hero_run/%s" % path)


func hero_run_anim(anim: String) -> Array:
	var out: Array = []
	for i in 8:
		var t: Texture2D = hero_run_tex("run_%s_f%d.png" % [anim, i])
		if t == null:
			break
		out.append(t)
	return out


func hero_run_gear(piece: String, anim: String) -> Array:
	var out: Array = []
	for i in 8:
		var t: Texture2D = hero_run_tex("gear/%s/run_%s_f%d.png" % [piece, anim, i])
		if t == null:
			break
		out.append(t)
	return out


func hero_run_badge(stem: String) -> Texture2D:
	return hero_run_tex("badges/%s.png" % stem)


func sprout_anim(state: String) -> Array:
	var out: Array = []
	for n in 8:
		var tex: Texture2D = _load_tex("res://assets/dungeon/anim/player/sprout_%s_f%d.png" % [state, n])
		if tex == null:
			break
		out.append(tex)
	return out



## Homunculus diagonal-split fuse: target top-left, donor bottom-right, 1 native-px #100e0c seam.
func homunculus_diagonal_fuse(target_tex: Texture2D, donor_tex: Texture2D) -> Texture2D:
	if target_tex == null or donor_tex == null:
		return null
	var timg: Image = target_tex.get_image()
	var dimg: Image = donor_tex.get_image()
	if timg == null or dimg == null:
		return null
	timg = timg.duplicate()
	dimg = dimg.duplicate()
	if timg.get_width() != 64 or timg.get_height() != 64:
		timg.resize(64, 64, Image.INTERPOLATE_NEAREST)
	if dimg.get_width() != 64 or dimg.get_height() != 64:
		dimg.resize(64, 64, Image.INTERPOLATE_NEAREST)
	var seam := Color("100e0c")
	for y in range(64):
		for x in range(64):
			var nx: float = float(x) / 4.0
			var ny: float = float(y) / 4.0
			var gx: int = mini(15, int(nx))
			var gy: int = mini(15, int(ny))
			var on_seam: bool = abs(gx + gy - 15) == 0
			var target_side: bool = (float(gx) / 15.0) + (float(gy) / 15.0) < 1.0
			var src: Color = timg.get_pixel(x, y) if target_side else dimg.get_pixel(x, y)
			if on_seam and src.a > 0.01:
				timg.set_pixel(x, y, seam)
			else:
				timg.set_pixel(x, y, src)
	return ImageTexture.create_from_image(timg)

func item_tex(card_id: String) -> Texture2D:
	if card_id == "shrapnel_crossbow":
		return item_tex("crossbow")
	if card_id == "shrapnel_longbow":
		return item_tex("longbow")
	if extra_items.has(card_id) and extra_items[card_id] != null:
		return extra_items[card_id]
	var name: String = str(ITEM_STEM.get(card_id, ""))
	if name == "":
		## A new item needs no entry in the tables above: a picture saved as
		## assets/dungeon/items/<id>.png is picked up by its file name.
		var by_name: Texture2D = _load_tex("res://assets/dungeon/items/%s.png" % card_id)
		if by_name != null:
			return by_name
		if placeholder_ids.has(card_id):
			return placeholder("item")
		return null
	return slice(name)


## --- Stand-in art for a card nobody has drawn yet. ---
## A new card should be playable the day it is added, before its art exists. The game
## (main.gd, _fill_missing_card_art) lists the cards with no picture of any kind in
## `placeholder_ids`; those get this tile wherever a picture is asked for. It is loud on
## purpose: a "?" on a hatched tile, so nobody mistakes it for finished art.
var placeholder_ids: Dictionary = {}
var _placeholder_tex: Dictionary = {}

const _PLACEHOLDER_Q := [
	"01110",
	"10001",
	"00001",
	"00110",
	"00100",
	"00000",
	"00100",
]


func placeholder(kind: String) -> Texture2D:
	var k: String = "monster" if kind == "monster" else "item"
	if _placeholder_tex.has(k):
		return _placeholder_tex[k]
	var base: Color = Color("5b3a66") if k == "monster" else Color("2f5d62")
	var stripe: Color = base.lightened(0.12)
	var edge: Color = Color("f1e3b8")
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			img.set_pixel(x, y, stripe if ((x + y) / 4) % 2 == 0 else base)
	## Dashed border.
	for i in 32:
		if (i / 3) % 2 == 0:
			img.set_pixel(i, 0, edge)
			img.set_pixel(i, 31, edge)
			img.set_pixel(0, i, edge)
			img.set_pixel(31, i, edge)
	## The "?" at three pixels per dot, centred.
	var ox: int = (32 - 5 * 3) / 2
	var oy: int = (32 - 7 * 3) / 2
	for row in _PLACEHOLDER_Q.size():
		var line: String = _PLACEHOLDER_Q[row]
		for col in line.length():
			if line[col] != "1":
				continue
			for dy in 3:
				for dx in 3:
					img.set_pixel(ox + col * 3 + dx, oy + row * 3 + dy, edge)
	var tex := ImageTexture.create_from_image(img)
	_placeholder_tex[k] = tex
	return tex


func is_placeholder(tex) -> bool:
	return tex != null and _placeholder_tex.values().has(tex)


var _shrug_cache: Array = []


func _shadow_shrug_frames() -> Array:
	## Nobody Across: the painted 4-frame shrug (anim/facing) wins; the
	## procedural silhouette is only a fallback if those PNGs are missing.
	if not _shrug_cache.is_empty():
		return _shrug_cache
	var painted: Array = _facing_strip("shadow_puppet")
	if not painted.is_empty():
		_shrug_cache = painted
		return _shrug_cache
	for f in 3:
		_shrug_cache.append(_make_shrug_tex(f))
	return _shrug_cache


func _make_shrug_tex(frame: int) -> Texture2D:
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ink := Color("100e0c")
	var fill := Color(0, 0, 0, 1)
	var lift: int = frame - 1
	_shrug_disc(img, 24, 11, 6, fill)
	_shrug_rect(img, 21, 16, 6, 14, fill)
	_shrug_rect(img, 20, 29, 3, 10, fill)
	_shrug_rect(img, 25, 29, 3, 10, fill)
	_shrug_arm(img, 21, 18, 8 + lift, 7 - absi(lift), fill)
	_shrug_arm(img, 26, 18, 39 - lift, 7 - absi(lift), fill)
	_shrug_outline(img, ink)
	var tex := ImageTexture.create_from_image(img)
	return tex


func _shrug_disc(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
				_shrug_plot(img, x, y, col)


func _shrug_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_shrug_plot(img, xx, yy, col)


func _shrug_arm(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var n: int = maxi(absi(x1 - x0), absi(y1 - y0))
	if n <= 0:
		_shrug_plot(img, x0, y0, col)
		return
	for i in range(n + 1):
		var t: float = float(i) / float(n)
		var x: int = int(round(float(x0) + t * float(x1 - x0)))
		var y: int = int(round(float(y0) + t * float(y1 - y0)))
		_shrug_plot(img, x, y, col)
		_shrug_plot(img, x, y + 1, col)
		_shrug_plot(img, x - 1, y, col)


func _shrug_plot(img: Image, x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, col)


func _shrug_outline(img: Image, ink: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var marks: Array[Vector2i] = []
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a < 0.5:
				continue
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					if ox == 0 and oy == 0:
						continue
					var nx: int = x + ox
					var ny: int = y + oy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					if img.get_pixel(nx, ny).a < 0.5:
						marks.append(Vector2i(nx, ny))
	for p in marks:
		img.set_pixel(p.x, p.y, ink)


func portraits() -> Dictionary:
	var d := {}
	for id in MONSTER_STEM.keys():
		var t: Texture2D = monster_still(str(id))
		if t != null:
			d[str(id)] = t
	for id2 in MONSTER_PNG.keys():
		var t2: Texture2D = monster_still(str(id2))
		if t2 != null:
			d[str(id2)] = t2
	var shrug: Texture2D = monster_still("shadow_puppet")
	if shrug != null:
		d["shadow_puppet"] = shrug
	return d
