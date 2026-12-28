extends Node3D
# Aiming, firing, ammunition and reloading. Test World only for now (Mitchell, Dec 28); main.gd does not start it in the real game.
# The guns wait on a bench by a small practice range near Shela's house. You carry one handgun (key 7) and one long gun (key 8); the mouse
# wheel goes through everything you can hold. Right click aims, left click fires, R reloads.
#
# NUMBERS ARE FOR TESTING ONLY. Mitchell has not decided damage, magazine sizes or how much ammunition can be carried. They are all in GUNS and AMMO.

const _Pose = preload("res://scripts/tw_gun_pose.gd")
const _Hud = preload("res://scripts/tw_gun_hud.gd")
const _Rack = preload("res://scripts/tw_weapon_rack.gd")
const _MeleePose = preload("res://scripts/tw_melee_pose.gd")
const FT := 0.3048
const SFX := "res://assets/audio/sfx/"
const MASK := 1 | 4                        # world, then people and animals

# name shown, model, kind of ammunition, magazine, damage per bullet, bullets per shot, seconds between shots, holds the trigger = keeps firing,
# spread in degrees (from the hip, aiming), full damage range in feet, view while aiming, kick of the view in degrees.
# front, butt, muzzle, mag: places on the model in metres (CB-equipment js/firearms.js).
const GUNS := {
	"handgun": {"name": "Handgun", "model": "tw_gun_handgun", "side": true, "ammo": "light", "size": 12, "damage": 14.0, "pellets": 1, "gap": 0.20, "auto": false,
		"spread": [2.6, 0.45], "range": 100.0, "fov": 52.0, "kick": 0.9, "reload": 1.7, "how": "mag", "moves": "Slide", "travel": 0.028,
		"shot": ["pi_hand_single_near_04"], "pistol": true, "front": Vector3(0.020, -0.016, 0.012), "butt": -0.05, "muzzle": Vector3(0, 0.053, 0.183), "mag": Vector3(0, -0.065, -0.006), "port": Vector3(-0.017, 0.062, 0.05)},
	# energy: blue bolt, no brass. test: Test World only, because energy weapons come after Act 1 of the story.
	"pulse_pistol": {"name": "Pulse Pistol", "model": "tw_gun_pulse_pistol", "side": true, "ammo": "cell", "size": 16, "damage": 16.0, "pellets": 1, "gap": 0.24, "auto": false, "energy": true, "test": true,
		"spread": [2.2, 0.35], "range": 120.0, "fov": 52.0, "kick": 0.5, "reload": 1.8, "how": "mag", "moves": "", "travel": 0.0,
		"shot": ["pulse_shot_1", "pulse_shot_2"], "pistol": true, "front": Vector3(0.020, -0.016, 0.012), "butt": -0.05, "muzzle": Vector3(0, 0.0355, 0.187), "mag": Vector3(0, -0.058, -0.022), "port": Vector3(-0.017, 0.055, 0.05)},
	"holdout_pistol": {"name": "Holdout Pistol", "model": "tw_gun_holdout_pistol", "side": true, "ammo": "light", "size": 7, "damage": 11.0, "pellets": 1, "gap": 0.18, "auto": false,
		"spread": [3.2, 0.70], "range": 60.0, "fov": 54.0, "kick": 1.0, "reload": 1.5, "how": "mag", "moves": "Slide", "travel": 0.020,
		"shot": ["gun_shot_holdout"], "pistol": true, "front": Vector3(0.018, -0.014, 0.010), "butt": -0.05, "muzzle": Vector3(0, 0.0375, 0.097), "mag": Vector3(0, -0.062, -0.014), "port": Vector3(-0.012, 0.048, 0.03)},
	"carbine_rifle": {"name": "Carbine Rifle", "model": "tw_gun_carbine_rifle", "side": false, "ammo": "rifle", "size": 30, "damage": 13.0, "pellets": 1, "gap": 0.11, "auto": true,
		"spread": [2.8, 0.28], "range": 300.0, "fov": 46.0, "kick": 0.42, "reload": 2.2, "how": "mag", "moves": "Handle", "travel": 0.040,
		"shot": ["ar_single_near_01", "ar_single_near_02", "ar_single_near_03"], "pistol": false, "front": Vector3(0, 0.063, 0.240), "butt": -0.275, "muzzle": Vector3(0, 0.090, 0.560), "mag": Vector3(0, -0.088, 0.115), "port": Vector3(-0.02, 0.092, 0.07)},
	"salvage_rifle": {"name": "Salvage Rifle", "model": "tw_gun_salvage_rifle", "side": false, "ammo": "rifle", "size": 15, "damage": 20.0, "pellets": 1, "gap": 0.28, "auto": false,
		"spread": [3.6, 0.80], "range": 200.0, "fov": 48.0, "kick": 1.1, "reload": 2.5, "how": "mag", "moves": "Handle", "travel": 0.045,
		"shot": ["gun_shot_salvage"], "pistol": false, "front": Vector3(0, 0.0625, 0.255), "butt": -0.325, "muzzle": Vector3(0, 0.086, 0.640), "mag": Vector3(0, -0.095, 0.120), "port": Vector3(-0.025, 0.09, 0.09)},
	# lever: a part that turns on a pin (hinge, degrees). The right hand goes with it.
	"lever_rifle": {"name": "Lever-Action Rifle", "model": "tw_gun_lever_rifle", "side": false, "ammo": "rifle", "size": 8, "damage": 34.0, "pellets": 1, "gap": 0.72, "auto": false,
		"spread": [3.0, 0.22], "range": 350.0, "fov": 46.0, "kick": 1.7, "reload": 0.56, "how": "shells", "moves": "Lever", "travel": 0.0, "hinge": Vector3(0, 0.026, 0.122), "swing": -46.0, "lever": true,
		"shot": ["sr_single_near_02"], "pistol": false, "front": Vector3(0, 0.038, 0.275), "butt": -0.325, "muzzle": Vector3(0, 0.086, 0.640), "mag": Vector3(-0.012, 0.030, 0.105), "mag_home": Vector3(-0.022, 0.052, 0.095), "mag_turn": 90.0, "port": Vector3(0, 0.112, 0.10)},
	# opens: the barrels swing down on a pin, the empty shells jump out and two fresh ones go in from above
	"double_barrel": {"name": "Double-Barrel Shotgun", "model": "tw_gun_double_barrel", "side": false, "ammo": "shell", "size": 2, "damage": 8.0, "pellets": 9, "gap": 0.30, "auto": false,
		"spread": [4.6, 2.8], "range": 55.0, "fov": 52.0, "kick": 3.2, "reload": 0.60, "how": "shells", "moves": "Barrels", "travel": 0.0, "hinge": Vector3(0, 0.036, 0.100), "swing": 34.0, "opens": true, "twin": 0.0118,
		"shot": ["gun_shot_double"], "pistol": false, "front": Vector3(0, 0.034, 0.230), "butt": -0.345, "muzzle": Vector3(0, 0.078, 0.715), "mag": Vector3(0.010, 0.098, 0.080), "mag_home": Vector3(0.0, 0.090, 0.095), "mag_turn": 124.0, "over": true, "port": Vector3(0, 0.10, 0.09)},
	"pump_shotgun": {"name": "Pump Shotgun", "model": "tw_gun_pump_shotgun", "side": false, "ammo": "shell", "size": 6, "damage": 7.0, "pellets": 9, "gap": 0.85, "auto": false,
		"spread": [4.2, 2.4], "range": 60.0, "fov": 52.0, "kick": 2.6, "reload": 0.62, "how": "shells", "moves": "Pump", "travel": 0.085, "pump": true,
		"shot": ["sg_single_near_04"], "pistol": false, "front": Vector3(0, 0.040, 0.335), "butt": -0.33, "muzzle": Vector3(0, 0.094, 0.605), "mag": Vector3(0, 0.012, 0.11), "mag_home": Vector3(0, 0.03, 0.10), "port": Vector3(-0.02, 0.088, 0.10)},
	"scoped_rifle": {"name": "Scoped Rifle", "model": "tw_gun_scoped_rifle", "side": false, "ammo": "rifle", "size": 5, "damage": 60.0, "pellets": 1, "gap": 1.35, "auto": false,
		"spread": [3.4, 0.02], "range": 900.0, "fov": 14.0, "scope": true, "kick": 2.2, "reload": 2.6, "how": "mag", "moves": "Bolt", "travel": 0.075, "bolt": Vector3(-0.052, 0.042, -0.022),
		"shot": ["sr_single_near_04"], "pistol": false, "front": Vector3(0, 0.036, 0.260), "butt": -0.345, "muzzle": Vector3(0, 0.084, 0.765), "mag": Vector3(0, 0.004, 0.112), "port": Vector3(-0.02, 0.09, 0.08)},
	# ---- Batches 3 to 5 (tools, raider and military guns)
	"rivet_gun": {"name": "Rivet Gun", "model": "tw_gun_rivet_gun", "side": false, "ammo": "rivet", "size": 20, "damage": 16.0, "pellets": 1, "gap": 0.28, "auto": false,
		"spread": [3, 0.9], "range": 45.0, "fov": 52.0, "kick": 0.8, "reload": 2, "how": "mag", "moves": "", "travel": 0,
		"shot": ["rivet_shot"], "pistol": false, "front": Vector3(0, -0.029, 0.16), "butt": -0.13, "muzzle": Vector3(0, 0.09, 0.425), "mag": Vector3(0, 0.166, 0.122), "port": Vector3(0, 0.1, 0.1), "over": true, "leaves": "rivet", "nocase": true},
	"bolt_launcher": {"name": "Bolt Launcher", "model": "tw_gun_bolt_launcher", "side": false, "ammo": "spike", "size": 1, "damage": 140.0, "pellets": 1, "gap": 1, "auto": false,
		"spread": [3.6, 0.5], "range": 200.0, "fov": 48.0, "kick": 3, "reload": 2.6, "how": "mag", "moves": "", "travel": 0,
		"shot": ["spike_shot"], "pistol": false, "front": Vector3(0, 0.052, 0.13), "butt": -0.34, "muzzle": Vector3(0, 0.092, 0.66), "mag": Vector3(0, 0.074, 0.44), "port": Vector3(0, 0.1, 0.1), "leaves": "spike", "nocase": true, "blade": 0.55},
	"machine_pistol": {"name": "Machine Pistol", "model": "tw_gun_machine_pistol", "side": true, "ammo": "light", "size": 24, "damage": 9.0, "pellets": 1, "gap": 0.42, "auto": false,
		"spread": [3.4, 1], "range": 60.0, "fov": 54.0, "kick": 0.7, "reload": 1.9, "how": "mag", "moves": "Slide", "travel": 0.022,
		"shot": ["gun_shot_machine_pistol"], "pistol": true, "front": Vector3(0.0125, -0.034, 0.1), "butt": -0.05, "muzzle": Vector3(0, 0.046, 0.208), "mag": Vector3(0, -0.15, -0.042), "port": Vector3(-0.016, 0.055, 0.035), "burst": 3, "burst_gap": 0.065, "near": 0.075},
	"compact_smg": {"name": "Compact Submachine Gun", "model": "tw_gun_compact_smg", "side": false, "ammo": "light", "size": 30, "damage": 8.0, "pellets": 1, "gap": 0.075, "auto": true,
		"spread": [3, 0.8], "range": 80.0, "fov": 50.0, "kick": 0.35, "reload": 2, "how": "mag", "moves": "Handle", "travel": 0.045,
		"shot": ["gun_shot_smg"], "pistol": false, "front": Vector3(0.013, -0.012, 0.108), "butt": -0.245, "muzzle": Vector3(0, 0.078, 0.262), "mag": Vector3(0, -0.14, 0.111), "port": Vector3(-0.024, 0.084, 0.078), "vfront": true},
	"security_smg": {"name": "Security Submachine Gun", "model": "tw_gun_security_smg", "side": false, "ammo": "light", "size": 40, "damage": 8.0, "pellets": 1, "gap": 0.07, "auto": true,
		"spread": [2.6, 0.55], "range": 90.0, "fov": 48.0, "kick": 0.28, "reload": 2.2, "how": "mag", "moves": "", "travel": 0,
		"shot": ["gun_shot_security"], "pistol": false, "front": Vector3(0.014, 0.002, 0.13), "butt": -0.232, "muzzle": Vector3(0, 0.076, 0.28), "mag": Vector3(0, 0.135, -0.05), "port": Vector3(-0.025, 0.07, 0.03), "vfront": true, "over": true},
	"sawed_off": {"name": "Sawed-Off Shotgun", "model": "tw_gun_sawed_off", "side": true, "ammo": "shell", "size": 2, "damage": 7.0, "pellets": 9, "gap": 0.28, "auto": false,
		"spread": [6, 4.2], "range": 35.0, "fov": 56.0, "kick": 3.4, "reload": 0.6, "how": "shells", "moves": "Barrels", "travel": 0,
		"shot": ["gun_shot_sawed_off"], "pistol": true, "front": Vector3(0.019, -0.012, 0.002), "butt": -0.05, "muzzle": Vector3(0, 0.066, 0.335), "mag": Vector3(0.01, 0.086, 0.078), "port": Vector3(0, 0.09, 0.09), "hinge": Vector3(0, 0.022, 0.098), "swing": 34.0, "opens": true, "twin": 0.0124, "mag_home": Vector3(0, 0.078, 0.093), "mag_turn": 124.0, "over": true},
	"drum_shotgun": {"name": "Drum Shotgun", "model": "tw_gun_drum_shotgun", "side": false, "ammo": "shell", "size": 12, "damage": 6.0, "pellets": 8, "gap": 0.3, "auto": false,
		"spread": [4.4, 2.6], "range": 60.0, "fov": 52.0, "kick": 2.2, "reload": 3, "how": "mag", "moves": "Handle", "travel": 0.05,
		"shot": ["gun_shot_drum"], "pistol": false, "front": Vector3(0, 0.052, 0.225), "butt": -0.299, "muzzle": Vector3(0, 0.092, 0.625), "mag": Vector3(0, -0.086, 0.134), "port": Vector3(-0.025, 0.098, 0.106), "blade": 0.72},
	"tactical_carbine": {"name": "Tactical Carbine", "model": "tw_gun_tactical_carbine", "side": false, "ammo": "rifle", "size": 30, "damage": 14.0, "pellets": 1, "gap": 0.095, "auto": true,
		"spread": [2.4, 0.2], "range": 320.0, "fov": 42.0, "kick": 0.36, "reload": 2, "how": "mag", "moves": "", "travel": 0,
		"shot": ["gun_shot_tactical"], "pistol": false, "front": Vector3(0.015, 0.012, 0.258), "butt": -0.275, "muzzle": Vector3(0, 0.092, 0.585), "mag": Vector3(0, -0.106, 0.121), "port": Vector3(-0.018, 0.088, 0.07), "vfront": true},
	"battle_rifle": {"name": "Battle Rifle", "model": "tw_gun_battle_rifle", "side": false, "ammo": "rifle", "size": 20, "damage": 24.0, "pellets": 1, "gap": 0.55, "auto": false,
		"spread": [2.8, 0.24], "range": 420.0, "fov": 44.0, "kick": 0.9, "reload": 2.4, "how": "mag", "moves": "Handle", "travel": 0.05,
		"shot": ["gun_shot_battle"], "pistol": false, "front": Vector3(0, 0.058, 0.215), "butt": -0.299, "muzzle": Vector3(0, 0.092, 0.728), "mag": Vector3(0, -0.068, 0.14), "port": Vector3(-0.02, 0.098, 0.118), "burst": 3, "burst_gap": 0.08, "blade": 0.72},
	"marksman_rifle": {"name": "Marksman Rifle", "model": "tw_gun_marksman_rifle", "side": false, "ammo": "rifle", "size": 10, "damage": 42.0, "pellets": 1, "gap": 0.42, "auto": false,
		"spread": [3.2, 0.04], "range": 700.0, "fov": 22.0, "kick": 1.5, "reload": 2.4, "how": "mag", "moves": "Handle", "travel": 0.045,
		"shot": ["gun_shot_marksman"], "pistol": false, "front": Vector3(0, 0.035, 0.195), "butt": -0.314, "muzzle": Vector3(0, 0.09, 0.764), "mag": Vector3(0, -0.036, 0.13), "port": Vector3(-0.02, 0.092, 0.1), "scope": true, "blade": 0.72},
	"light_mg": {"name": "Light Machine Gun", "model": "tw_gun_light_mg", "side": false, "ammo": "rifle", "size": 100, "damage": 14.0, "pellets": 1, "gap": 0.085, "auto": true,
		"spread": [3.4, 0.7], "range": 350.0, "fov": 48.0, "kick": 0.38, "reload": 4, "how": "mag", "moves": "Handle", "travel": 0.05,
		"shot": ["gun_shot_lmg"], "pistol": false, "front": Vector3(0, 0.05, 0.212), "butt": -0.304, "muzzle": Vector3(0, 0.096, 0.825), "mag": Vector3(0, -0.088, 0.12), "port": Vector3(-0.024, 0.07, 0.1), "blade": 0.72},
	"heavy_gatling": {"name": "Heavy Gatling", "model": "tw_gun_heavy_gatling", "side": false, "ammo": "rifle", "size": 200, "damage": 12.0, "pellets": 1, "gap": 0.045, "auto": true,
		"spread": [2.6, 1.3], "range": 300.0, "fov": 52.0, "kick": 0.18, "reload": 5, "how": "mag", "moves": "", "travel": 0,
		"shot": ["gun_shot_gatling"], "pistol": false, "front": Vector3(0, 0.1675, 0.13), "butt": -0.25, "muzzle": Vector3(0, 0.074, 0.92), "mag": Vector3(0.03, -0.178, 0.11), "port": Vector3(-0.05, -0.05, 0.13), "heavy": true, "spin": 0.7},
	# ---- Batches 6 and 7 (sci-fi, energy, Legendary): Test World only, because they come after Act 1 of the story
	"scifi_pistol": {"name": "Sci-Fi Pistol", "model": "tw_gun_scifi_pistol", "side": true, "ammo": "light", "size": 15, "damage": 18.0, "pellets": 1, "gap": 0.17, "auto": false,
		"spread": [2.2, 0.3], "range": 130.0, "fov": 50.0, "kick": 0.8, "reload": 1.6, "how": "mag", "moves": "Slide", "travel": 0.02,
		"shot": ["gun_shot_scifi_pistol"], "pistol": true, "front": Vector3(0.02, -0.016, 0.012), "butt": -0.05, "muzzle": Vector3(0, 0.058, 0.2), "mag": Vector3(0, -0.08, -0.016), "port": Vector3(-0.017, 0.066, 0.03), "test": true},
	"scifi_revolver": {"name": "Sci-Fi Revolver", "model": "tw_gun_scifi_revolver", "side": true, "ammo": "light", "size": 6, "damage": 44.0, "pellets": 1, "gap": 0.42, "auto": false,
		"spread": [2.8, 0.35], "range": 160.0, "fov": 48.0, "kick": 2.4, "reload": 2.3, "how": "mag", "moves": "Cylinder", "travel": 0,
		"shot": ["gun_shot_revolver"], "pistol": true, "front": Vector3(0.02, -0.016, 0.012), "butt": -0.05, "muzzle": Vector3(0, 0.066, 0.258), "mag": Vector3(0.034, 0.046, 0.03), "port": Vector3(0, 0, 0), "hinge": Vector3(0, 0.062, 0.036), "turns": 60.0, "loader": true, "mag_home": Vector3(0.034, 0.066, 0.002), "test": true, "nocase": true},
	"scifi_rifle": {"name": "Sci-Fi Rifle", "model": "tw_gun_scifi_rifle", "side": false, "ammo": "rifle", "size": 36, "damage": 15.0, "pellets": 1, "gap": 0.1, "auto": true,
		"spread": [2.2, 0.18], "range": 380.0, "fov": 40.0, "kick": 0.34, "reload": 2.1, "how": "mag", "moves": "", "travel": 0,
		"shot": ["gun_shot_scifi_rifle"], "pistol": false, "front": Vector3(0, 0.021, 0.18), "butt": -0.319, "muzzle": Vector3(0, 0.086, 0.56), "mag": Vector3(0, -0.038, 0.121), "port": Vector3(-0.024, 0.09, 0.08), "test": true, "blade": 0.72},
	"scifi_sniper": {"name": "Sci-Fi Sniper Rifle", "model": "tw_gun_scifi_sniper", "side": false, "ammo": "rifle", "size": 5, "damage": 95.0, "pellets": 1, "gap": 1.3, "auto": false,
		"spread": [3.6, 0.01], "range": 1400.0, "fov": 9.0, "kick": 2.8, "reload": 2.7, "how": "mag", "moves": "Bolt", "travel": 0.07,
		"shot": ["gun_shot_scifi_sniper"], "pistol": false, "front": Vector3(0, 0.04, 0.195), "butt": -0.369, "muzzle": Vector3(0, 0.092, 1.005), "mag": Vector3(0, -0.038, 0.135), "port": Vector3(-0.02, 0.095, 0.06), "scope": true, "bolt": Vector3(-0.05, 0.084, -0.028), "test": true, "blade": 0.72},
	"arc_carbine": {"name": "Arc Carbine", "model": "tw_gun_arc_carbine", "side": false, "ammo": "cell", "size": 60, "damage": 5.0, "pellets": 1, "gap": 0.09, "auto": true,
		"spread": [1.6, 1], "range": 40.0, "fov": 50.0, "kick": 0.05, "reload": 1.9, "how": "mag", "moves": "", "travel": 0,
		"shot": ["arc_zap"], "pistol": false, "front": Vector3(0, 0.04, 0.185), "butt": -0.262, "muzzle": Vector3(0, 0.084, 0.488), "mag": Vector3(0, -0.05, 0.122), "port": Vector3(0, 0, 0), "test": true, "energy": true, "color": "blue", "arc": 52.0, "shot_every": 0.36},
	"last_verdict": {"name": "The Last Verdict", "model": "tw_gun_last_verdict", "side": true, "ammo": "light", "size": 9, "damage": 34.0, "pellets": 1, "gap": 0.26, "auto": false,
		"spread": [1.8, 0.12], "range": 200.0, "fov": 46.0, "kick": 1.2, "reload": 1.5, "how": "mag", "moves": "Slide", "travel": 0.022,
		"shot": ["gun_shot_verdict"], "pistol": true, "front": Vector3(0.02, -0.016, 0.012), "butt": -0.05, "muzzle": Vector3(0, 0.042, 0.172), "mag": Vector3(0, -0.064, -0.014), "port": Vector3(-0.013, 0.055, 0.025), "test": true},
	"undertaker": {"name": "The Undertaker", "model": "tw_gun_undertaker", "side": true, "ammo": "light", "size": 6, "damage": 58.0, "pellets": 1, "gap": 0.55, "auto": false,
		"spread": [2.8, 0.4], "range": 120.0, "fov": 48.0, "kick": 3, "reload": 2, "how": "mag", "moves": "Slide", "travel": 0.026,
		"shot": ["gun_shot_undertaker"], "pistol": true, "front": Vector3(0.02, -0.016, 0.012), "butt": -0.05, "muzzle": Vector3(0, 0.05, 0.191), "mag": Vector3(0, -0.076, -0.014), "port": Vector3(-0.02, 0.066, 0.03), "test": true},
	"paradox": {"name": "The Paradox", "model": "tw_gun_paradox", "side": true, "ammo": "light", "size": 8, "damage": 40.0, "pellets": 1, "gap": 0.3, "auto": false,
		"spread": [2.2, 0.3], "range": 160.0, "fov": 48.0, "kick": 1.4, "reload": 1.8, "how": "mag", "moves": "Slide", "travel": 0.016,
		"shot": ["paradox_shot"], "pistol": true, "front": Vector3(0.02, -0.016, 0.012), "butt": -0.05, "muzzle": Vector3(0, 0.047, 0.201), "mag": Vector3(0, -0.068, -0.016), "port": Vector3(0, 0, 0), "test": true, "energy": true, "color": "amber"},
	"titanbreaker": {"name": "Titanbreaker", "model": "tw_gun_titanbreaker", "side": false, "ammo": "heavy", "size": 8, "damage": 110.0, "pellets": 1, "gap": 0.9, "auto": false,
		"spread": [4, 0.6], "range": 260.0, "fov": 48.0, "kick": 4, "reload": 3.4, "how": "mag", "moves": "", "travel": 0,
		"shot": ["gun_shot_titan"], "pistol": false, "front": Vector3(0, -0.117, 0.165), "butt": -0.349, "muzzle": Vector3(0, 0.07, 0.875), "mag": Vector3(0, -0.116, 0.194), "port": Vector3(-0.045, 0.1, 0.1), "test": true, "nocase": true, "big": true, "blade": 0.72},
	"desperation": {"name": "Desperation", "model": "tw_gun_desperation", "side": false, "ammo": "cell", "size": 24, "damage": 30.0, "pellets": 1, "gap": 0.2, "auto": false,
		"spread": [2, 0.15], "range": 420.0, "fov": 40.0, "kick": 0.5, "reload": 2.2, "how": "mag", "moves": "", "travel": 0,
		"shot": ["desperation_shot"], "pistol": false, "front": Vector3(0, 0.026, 0.19), "butt": -0.309, "muzzle": Vector3(0, 0.086, 0.71), "mag": Vector3(0, -0.048, 0.127), "port": Vector3(0, 0, 0), "test": true, "energy": true, "color": "violet", "blade": 0.72},
	"astral_judgment": {"name": "Astral Judgment", "model": "tw_gun_astral_judgment", "side": false, "ammo": "slug", "size": 4, "damage": 240.0, "pellets": 1, "gap": 1.2, "auto": false,
		"spread": [3, 0.01], "range": 2000.0, "fov": 16.0, "kick": 3.2, "reload": 2.8, "how": "mag", "moves": "", "travel": 0,
		"shot": ["astral_shot"], "pistol": false, "front": Vector3(0, 0.01, 0.225), "butt": -0.352, "muzzle": Vector3(0, 0.086, 0.925), "mag": Vector3(0, -0.058, 0.167), "port": Vector3(0, 0, 0), "test": true, "energy": true, "color": "blue", "scope": true, "charge": 0.9, "beam": true, "blade": 0.72},
}
const AMMO := {"light": ["Light rounds", 240], "rifle": ["Rifle rounds", 400], "shell": ["Shells", 60], "cell": ["Power cells", 180], "rivet": ["Rivets", 120], "spike": ["Steel spikes", 12], "heavy": ["Heavy rounds", 32], "slug": ["Astrinium slugs", 12]}
# Hand weapons from the rack: name, damage for testing, two hands.
const MELEE := {"Dagger": ["Dagger", 14.0, false], "Machete": ["Machete", 20.0, false], "Hatchet": ["Hatchet", 18.0, false], "FireAxe": ["Fire Axe", 34.0, true], "ShockBaton": ["Shock Baton", 16.0, false]}      # name, most you can carry (testing)

var main: Node
var crater: Crater
var player: Player
var hud: Control
var reserve := {"light": 0, "rifle": 0, "shell": 0, "cell": 0, "rivet": 0, "spike": 0, "heavy": 0, "slug": 0}
var melee := ""                         # the hand weapon taken from the rack (key 9)
var _had := {}
var _saved := {}                       # from a save file
var _place: Array = []                 # where the bench stands and which way it faces, kept in the save so it never moves
var loaded := {}                       # gun -> bullets in it
var carried := {"side": "", "long": ""}
var cur := ""                          # the gun in hand, or ""
var out := false                       # a gun is in hand and can be used right now
var aiming := false
var scoped := false
var friendly := false                  # the gun points at someone who must not be shot

var _models := {}                      # gun -> model on the character
var _sk: Skeleton3D
var _pose
var _raise := 0.0
var _raised_t := 0.0                   # keeps the gun up for a moment after a shot from the hip
var _cool := 0.0
var _kick := 0.0
var _bloom := 0.0
var _climb := Vector2.ZERO             # how far the last shots pushed the view; most of it settles back
var _want_shot := 0.0
var _trigger_was := false
var _reload := {}                      # t, stage list, empty
var _queued := false
var _burst := 0                         # shots of a burst still to come
var _spin := 0.0                        # turning barrels: 0 still, 1 at firing speed
var _charge := 0.0                      # charged shot: 0 to 1
var _sound_t := 0.0
var _mpose
var _swing_was := 0.0
var rack
var _cycle := -1.0                     # pump or bolt working after a shot
var _aim_at := Vector3.ZERO
var _reverse := false
var _view_w := 0.0
var _hid := false
var _slot_was := 0
var _hint_t := 0.0

static func spawn(m: Node, c: Crater, p: Player, saved := {}) -> Node3D:
	var n = new()
	n._saved = saved
	n.main = m
	n.crater = c
	n.player = p
	m.add_child(n)
	return n

func _ready() -> void:
	for a in [["reload", KEY_R, JOY_BUTTON_Y]]:
		if not InputMap.has_action(a[0]):
			InputMap.add_action(a[0])
			var k := InputEventKey.new()
			k.physical_keycode = a[1]
			InputMap.action_add_event(a[0], k)
			var j := InputEventJoypadButton.new()
			j.button_index = a[2]
			InputMap.action_add_event(a[0], j)
	for g in GUNS:
		loaded[g] = 0
	_restore()
	player.gun = self
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	hud = _Hud.new()
	hud.guns = self
	layer.add_child(hud)
	_make_effects()
	if GameSettings.pad_mode:
		main.hud.help_label.text = "Guns: %s aim   %s fire   Y reload   D-pad left ration   D-pad right first aid   Back inventory\n" % [GameSettings.pad_label("block"), GameSettings.pad_label("pad_attack")] + main.hud.help_label.text
		main.hud.help_label.offset_top = -126.0
	else:
		main.hud.help_label.text = "Guns: right click aim   Left click fire   R reload\n7 handgun   8 long gun   9 hand weapon   Mouse wheel change weapon   I inventory\n" + main.hud.help_label.text
		main.hud.help_label.offset_top = -132.0
	await get_tree().create_timer(2.0).timeout          # the ground and buildings must be in the physics world first
	_build_range()
	rack = _Rack.spawn(self)
	_show_bench()
	if String(_saved.get("cur", "")) in carried.values():
		draw(String(_saved.get("cur", "")))

# What goes in the save file. Plain numbers and text only.
func state() -> Dictionary:
	var place: Array = [_place[0].x, _place[0].y, _place[0].z, _place[1].x, _place[1].z] if not _place.is_empty() else _saved.get("place", [])
	return {"carried": carried, "loaded": loaded, "reserve": reserve, "had": _had.keys(), "cur": cur, "place": place, "melee": melee}

func _restore() -> void:
	var c: Dictionary = _saved.get("carried", {})
	for s in carried:
		if GUNS.has(String(c.get(s, ""))):
			carried[s] = String(c[s])
	for g in GUNS:
		loaded[g] = clampi(int((_saved.get("loaded", {}) as Dictionary).get(g, 0)), 0, int(GUNS[g]["size"]))
	for k in AMMO:
		reserve[k] = clampi(int((_saved.get("reserve", {}) as Dictionary).get(k, 0)), 0, int(AMMO[k][1]))
	for g in _saved.get("had", []):
		_had[String(g)] = true
	if MELEE.has(String(_saved.get("melee", ""))):
		melee = String(_saved["melee"])
	var p: Array = _saved.get("place", [])
	if p.size() == 5:
		_place = [Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(p[3]), 0.0, float(p[4])).normalized()]

func _exit_tree() -> void:
	if player != null and is_instance_valid(player) and player.gun == self:
		player.gun = null

# ------------------------------------------------------------------ carrying
func spec() -> Dictionary:
	return GUNS.get(cur, {})

func take(g: String) -> void:
	var slot := "side" if GUNS[g]["side"] else "long"
	if carried[slot] == g:
		return
	if cur == carried[slot]:
		put_away()
	carried[slot] = g
	if not _had.has(g):                                    # each gun comes loaded, with two spare magazines the first time
		_had[g] = true
		loaded[g] = GUNS[g]["size"]
		var kind: String = GUNS[g]["ammo"]
		reserve[kind] = maxi(reserve[kind], int(GUNS[g]["size"]) * 2)
	_show_bench()
	draw(g)
	_sound("gun_mag_in", player.global_position + Vector3.UP, -8.0)
	main.hud.toast("%s: right click aims, left click fires, R reloads. Key %d or the mouse wheel brings it out." % [GUNS[g]["name"], 7 if slot == "side" else 8], 6.0)

func draw(g: String) -> void:
	if g == "" or not _free():
		return
	_stop_reload()
	if cur == "":
		_slot_was = maxi(main.selected_slot, 0)
	player.put_down_melee()
	cur = g
	_raise = 0.0
	_cycle = -1.0
	_cool = 0.35
	_attach()
	main.selected_slot = -1
	main._refresh_slots()

# ---- hand weapons from the rack
func take_melee(id: String) -> void:
	if melee == id:
		var held: bool = player.weapon_name == id
		melee = ""
		if held:
			main._use_slot(0)
		_show_bench()
		main.hud.toast("%s put back." % MELEE[id][0], 2.5)
		return
	melee = id
	_show_bench()
	draw_melee()
	_sound("melee_swing_1", player.global_position + Vector3.UP, -8.0)
	main.hud.toast("%s: left click swings. Key 9 or the mouse wheel brings it out." % MELEE[id][0], 5.0)

func draw_melee() -> void:
	if melee == "" or not _free():
		return
	if cur == "" and main.selected_slot >= 0:
		_slot_was = main.selected_slot
	player.set_weapon(melee, float(MELEE[melee][1]))           # also puts the gun away
	main.selected_slot = -1
	main._refresh_slots()

# The hand closes round whatever hand weapon is out, and the second hand takes a two-handed one. Also the swing sound and the shock.
func _melee_step() -> void:
	var node: Node3D = player._weapon_node if player._weapon_node != null and is_instance_valid(player._weapon_node) else null
	if node != null and (_mpose == null or not is_instance_valid(_mpose) or _mpose.get_parent() != node.get_parent()):
		if _mpose != null and is_instance_valid(_mpose):
			_mpose.queue_free()
		_mpose = _MeleePose.new()
		node.get_parent().add_child(_mpose)
		if not _mpose.setup():
			_mpose.queue_free()
			_mpose = null
	if _mpose != null and is_instance_valid(_mpose):
		_mpose.held = node
		_mpose.active = node != null and not out
		_mpose.both = MELEE.has(player.weapon_name) and MELEE[player.weapon_name][2]
		_mpose.swinging = player.attack_cooldown > 0.12
	if player.attack_cooldown > _swing_was + 0.2 and node != null:
		_sound("melee_swing_%d" % (1 + randi() % 2), player.global_position + Vector3.UP * 1.2, -4.0, 0.82 if player.weapon_name == "FireAxe" else randf_range(0.95, 1.1))
		if player.weapon_name == "ShockBaton":
			_sound("arc_zap", player.global_position + Vector3.UP * 1.2, -6.0, randf_range(0.95, 1.1))
			var tip: Vector3 = node.global_position + node.global_transform.basis.y.normalized() * 0.4 if node.get_child_count() == 0 else (node.get_child(0) as Node3D).global_transform * Vector3(0, 0.44, 0)
			_light.light_color = Color(0.45, 0.80, 1.0)
			_light.global_position = tip
			_light.light_energy = 1.2
			_flash_t = 0.09
			for i in 3:
				_ribbon(_zigzag(tip, tip + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2), randf_range(-0.2, 0.2)), 0.03), 0.007, 0.09, "blue")
	_swing_was = player.attack_cooldown

# Called by the player whenever a melee weapon is chosen, and when the gun key is pressed again.
func put_away() -> void:
	_stop_reload()
	cur = ""
	out = false
	aiming = false
	_apply_show()

func holster() -> void:
	if cur == "":
		return
	put_away()
	main._use_slot(_slot_was if _slot_was in [0, 1] else 0)

# The mouse wheel and the controller bumpers: fists or bat, knife, handgun, long gun.
func cycle(d: int) -> void:
	if not _free():
		return
	var list: Array = [0]
	if main.inventory["knife"]:
		list.append(1)
	if melee != "":
		list.append("melee")
	for s in ["side", "long"]:
		if carried[s] != "":
			list.append(carried[s])
	var now = cur if cur != "" else ("melee" if melee != "" and player.weapon_name == melee else maxi(main.selected_slot, 0))
	var to = list[posmod(maxi(list.find(now), 0) + d, list.size())]
	if to is String and to == "melee":
		draw_melee()
	elif to is String:
		draw(to)
	else:
		main._use_slot(to)

func _free() -> bool:
	return not (player.dead or player.frozen or player.riding != null or main.inventory_test != null or main.hud.dialogue_open or not player.is_physics_processing())

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or main.inventory_test != null or main.menu != null:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_7, KEY_8]:
		var g: String = carried["side" if event.keycode == KEY_7 else "long"]
		if g == "":
			main.hud.toast("You are not carrying a %s. The gun bench is near Shela's house." % ("handgun" if event.keycode == KEY_7 else "long gun"), 4.0)
		elif g == cur:
			holster()
		else:
			draw(g)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_9:
		if melee == "":
			main.hud.toast("You have no hand weapon from the rack. It stands near the gun bench.", 4.0)
		elif player.weapon_name == melee:
			main._use_slot(0)
		else:
			draw_melee()
	elif event is InputEventJoypadButton and event.pressed and GameSettings.pad_mode and _free() and event.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		main._use_slot(2 if event.button_index == JOY_BUTTON_DPAD_LEFT else 3)      # a ration, or first aid
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle(-1)

# ------------------------------------------------------------------ the gun on the character
func _attach() -> void:
	var sks := player.model.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	if _sk != sks[0] or not is_instance_valid(_pose):
		_sk = sks[0]
		_models.clear()
		_pose = _Pose.new()
		_pose.active = false
		_sk.add_child(_pose)
		if not _pose.setup():
			push_warning("TwGuns: this body has no matching hand bones")
			return
	if not _models.has(cur):
		var m := ModelUtil.spawn(GUNS[cur]["model"])
		if m == null:
			main.hud.toast("Gun model not found: %s. Close and reopen the Godot project so it imports the new files." % GUNS[cur]["model"], 10.0)
			cur = ""
			return
		_tidy(m)
		_sk.add_child(m)
		_models[cur] = m
	var model: Node3D = _models[cur]
	_pose.spec = GUNS[cur]
	_pose.gun = model
	_pose.mag = model.find_child("Shell" if GUNS[cur]["how"] == "shells" else ("Loader" if GUNS[cur].get("loader", false) else "Mag"), true, false)
	_pose.mag_in_hand = false
	_apply_show()

# Loose pieces that are only seen in the hand are hidden, and the painted pictures are compressed so many weapons fit in video memory.
static var _packed := {}
static func _tidy(m: Node3D) -> void:
	for n in ["Shell", "Loader"]:
		var loose := m.find_child(n, true, false) as Node3D
		if loose != null:
			loose.visible = false
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null or mat.albedo_texture == null:
				continue
			var tex := mat.albedo_texture
			if not _packed.has(tex):
				_packed[tex] = preload("res://scripts/texture_pack.gd").colour(tex.get_image()) if not tex.get_image().is_compressed() else tex
				_packed[_packed[tex]] = _packed[tex]
			mat.albedo_texture = _packed[tex]
			if mat.emission_enabled:
				mat.emission_energy_multiplier = 1.0

func _apply_show() -> void:
	for g in _models:
		if is_instance_valid(_models[g]):
			_models[g].visible = g == cur and out and not scoped
	if is_instance_valid(_pose):
		_pose.active = out

func _part(n: String) -> Node3D:
	return _models[cur].find_child(n, true, false) as Node3D if _models.has(cur) else null

func muzzle() -> Vector3:
	var tip: Vector3 = spec().get("muzzle", Vector3.ZERO) + Vector3(float(spec().get("twin", 0.0)) * (1.0 if int(loaded.get(cur, 0)) % 2 == 1 else -1.0), 0, 0)      # two barrels take turns
	return _sk.global_transform * (_pose.gun_xf * tip) if is_instance_valid(_pose) and out else player.global_position + Vector3.UP * 1.4

# ------------------------------------------------------------------ every physics step (called from the player, before it moves)
func step(delta: float) -> void:
	_melee_step()
	_cool = maxf(_cool - delta, 0.0)
	_sound_t = maxf(_sound_t - delta, 0.0)
	_kick = maxf(_kick - delta * (9.0 if spec().get("side", false) else 7.0), 0.0)
	_bloom = maxf(_bloom - delta * 6.0, 0.0)
	if _climb != Vector2.ZERO:
		var back := _climb * (1.0 - exp(-7.0 * delta))
		_climb = Vector2.ZERO if _climb.length() < 0.0002 else _climb - back
		player.yaw -= back.x
		player.pitch = clampf(player.pitch - back.y, -1.2, 0.6)
	_raised_t = maxf(_raised_t - delta, 0.0)
	_want_shot = maxf(_want_shot - delta, 0.0)
	_hint_t = maxf(_hint_t - delta, 0.0)
	var loose := int(main.inventory.get("rounds", 0))          # rounds found in hidden caches fit the handgun
	if loose > 0 and reserve["light"] < int(AMMO["light"][1]):
		var n := mini(loose, int(AMMO["light"][1]) - reserve["light"])
		reserve["light"] += n
		main.inventory["rounds"] = loose - n
		main._refresh_slots()
	var was := out
	out = cur != "" and _free() and not player.climbing
	if cur != "" and (_sk == null or not is_instance_valid(_sk) or not player.model.is_ancestor_of(_sk)):
		_attach()                                  # the body was swapped
	if not out:
		aiming = false
		scoped = false
		_raise = 0.0
		if was:
			_stop_reload()
			_apply_show()
		if was or _view_w > 0.0:
			_view(delta)
		return
	if not was:
		_apply_show()
	var s := spec()
	var busy := not _reload.is_empty()
	aiming = Input.is_action_pressed("block") and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or GameSettings.pad_mode) and not busy
	_find_aim()
	_trigger(delta, s, busy)
	_turn_barrels(delta, s)
	if Input.is_action_just_pressed("reload"):
		start_reload()
	elif _queued and _cycle < 0.0:
		start_reload()
	_reload_step(delta)
	_cycle_step(delta)
	if is_instance_valid(_pose) and is_instance_valid(_pose.mag) and _pose.mag is Node3D:
		if s.get("loader", false):
			_pose.mag.visible = _pose.mag_in_hand
		elif s.get("leaves", "") == "spike":
			_pose.mag.visible = loaded[cur] > 0 or _pose.mag_in_hand
	var up := aiming or _raised_t > 0.0 or _want_shot > 0.0
	_raise = move_toward(_raise, 1.0 if up and _reload.is_empty() else 0.0, delta * (7.0 if up else 4.0))
	var sc: bool = aiming and s.get("scope", false) and _raise > 0.92
	if sc != scoped:
		scoped = sc
		_apply_show()
	if is_instance_valid(_pose):
		_pose.raise = _raise
		_pose.kick = _kick
		_pose.aim_world = (_aim_at - (player.global_position + Vector3.UP * 1.45)).normalized()
	_view(delta)

func raised() -> bool:
	return out and _raise > 0.05

func slow() -> bool:                            # walking pace while aiming or reloading
	return out and (aiming or _raised_t > 0.0 or not _reload.is_empty())

# While the gun is up the character faces the aim. The legs turn toward the way they walk; walking back plays the steps in reverse.
func leg_turn(dir: Vector3) -> float:
	_reverse = false
	if dir.length() < 0.1:
		return 0.0
	var rel := wrapf(atan2(dir.x, dir.z) - (player.yaw + PI), -PI, PI)
	if absf(rel) > 1.75:
		_reverse = true
		rel = wrapf(rel + PI, -PI, PI)
	return clampf(rel, -1.0, 1.0)

func after_clips() -> void:
	var ap := ModelUtil.find_player(player.model)
	if ap != null:
		ap.speed_scale = -1.0 if _reverse and raised() and ap.current_animation.to_lower().contains("walk") else 1.0

# ------------------------------------------------------------------ the view
func _view(delta: float) -> void:
	var want := 1.0 if aiming else (0.35 if raised() else 0.0)
	if rack != null and rack.looked != "":                                                   # over the shoulder, so the player does not stand in front of the choice
		want = 0.9
	_view_w = move_toward(_view_w, want, delta * 6.0)
	var w := smoothstep(0.0, 1.0, _view_w)
	var cam := player.camera
	if scoped:
		player.cam_pivot.position = Vector3(0, 1.60 - (0.45 if player.crouching else 0.0), 0) + Basis(Vector3.UP, player.yaw) * Vector3(0.10, 0, -0.25)
		player.arm.spring_length = 0.0
		cam.fov = lerpf(cam.fov, float(spec()["fov"]), 1.0 - exp(-18.0 * delta))
		var t := Time.get_ticks_msec() * 0.001                                                   # breathing
		var calm := 0.35 if player.crouching else 1.0
		player.cam_pivot.rotation += Vector3(sin(t * 1.3) * 0.0014, sin(t * 0.83) * 0.0017, 0.0) * calm
	else:
		var side := Basis(Vector3.UP, player.yaw) * Vector3(0.52, 0.06, 0.0) * w
		var from := player.global_position + Vector3(0, 1.55, 0)
		if w > 0.01:                                                                           # never through a wall beside you
			var q := PhysicsRayQueryParameters3D.create(from, from + side * 1.5, 1, [player.get_rid()])
			var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty():
				side *= clampf((from.distance_to(hit["position"]) - 0.15) / maxf(side.length(), 0.01), 0.0, 1.0)
		player.cam_pivot.position = Vector3(0, 1.55, 0) + side
		player.arm.spring_length = minf(player.arm.spring_length, lerpf(3.4, 1.75, w))
		var f: float = GameSettings.fov
		if out and aiming:
			f = minf(f, 52.0 if spec().get("scope", false) else float(spec()["fov"]))
		if absf(cam.fov - f) > 0.02:
			cam.fov = lerpf(cam.fov, f, 1.0 - exp(-12.0 * delta))
	if scoped != _hid:                                       # only ever undoes its own hiding: scenes hide the body too
		_hid = scoped
		player.model_holder.visible = not scoped
	player.look_scale = clampf(cam.fov / GameSettings.fov, 0.12, 1.0) if out and aiming else 1.0

# ------------------------------------------------------------------ aiming
func _query(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, MASK, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(q)

func _peaceful(col) -> bool:
	return col is Npc and not (col as Npc).attackable and not (col as Npc).hostile

func _find_aim() -> void:
	var cam := player.camera
	var fwd := -cam.global_transform.basis.z
	var gap := maxf((player.global_position + Vector3.UP * 1.4 - cam.global_position).dot(fwd), 0.0)      # nothing between the camera and you
	var from := cam.global_position + fwd * gap
	var far := from + fwd * 600.0
	var hit := _query(from, far)
	_aim_at = far if hit.is_empty() else hit["position"]
	if _aim_at.distance_to(from) < 2.5:
		_aim_at = from + fwd * 2.5
	friendly = not hit.is_empty() and _peaceful(hit["collider"])
	if not friendly and not hit.is_empty() and _raise > 0.5:
		var m := muzzle()
		var near := _query(m, _aim_at)
		friendly = not near.is_empty() and _peaceful(near["collider"])

func spread() -> float:
	var s: Array = spec()["spread"]
	var w := lerpf(float(s[0]), float(s[1]), _view_w if aiming else 0.0)
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	w += minf(v, 5.0) * (0.12 if aiming else 0.35)
	if not player.is_on_floor():
		w += 3.0
	if player.crouching:
		w *= 0.7
	return w + _bloom * (0.4 if aiming else 0.9)

# ------------------------------------------------------------------ firing
func _trigger(_delta: float, s: Dictionary, busy: bool) -> void:
	var held := Input.is_action_pressed("attack") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if GameSettings.pad_mode:
		held = held or Input.is_action_pressed("pad_attack")
	var fresh := held and not _trigger_was
	_trigger_was = held
	if fresh and not aiming and main._nearest_target() != null:
		_trigger_was = true
		_want_shot = 0.0
		return                                                 # a click next to someone or something you can use is still a click on them
	if fresh and friendly:
		if _hint_t <= 0.0:
			_hint_t = 5.0
			main.hud.toast("Hold fire. That person is not a threat.", 2.5)
		return
	if fresh and busy and s["how"] == "shells" and loaded[cur] > 0:
		_reload["stop"] = true                                 # stop putting shells in and shoot
	if fresh:
		_want_shot = 0.35
	if busy or loaded[cur] <= 0 or friendly:
		_burst = 0
	if _burst > 0:
		_want_shot = 0.1
		_raised_t = maxf(_raised_t, 0.3)
	if s.has("spin") or s.has("charge"):                       # nothing leaves the gun until it is turning, or charged
		var ready: bool = held and not busy and not friendly and loaded[cur] > 0 and _cool <= 0.0
		if ready:
			_raised_t = maxf(_raised_t, 0.4)
		if s.has("charge"):
			if ready and _charge == 0.0:
				_sound("astral_charge", muzzle(), -3.0)
			_charge = minf(_charge + _delta / float(s["charge"]), 1.0) if ready else 0.0
			if _charge > 0.0:
				_light.light_color = TINT[s.get("color", "blue")]
				_light.global_position = muzzle()
				_light.light_energy = _charge * 0.7
				_flash_t = 0.03
		if ready and (_spin if s.has("spin") else _charge) < 1.0:
			return
		if ready:
			_want_shot = 0.1
		if not ready and loaded[cur] > 0:
			_want_shot = 0.0
	if held and s["auto"] and loaded[cur] > 0 and not busy and _raised_t > 0.0:
		_want_shot = maxf(_want_shot, 0.05)
	if _want_shot <= 0.0 or busy or _cool > 0.0 or friendly:
		return
	if loaded[cur] <= 0:
		_want_shot = 0.0
		if fresh:
			_sound("pi_rev_empty_near_01", muzzle(), -4.0)
			_cool = 0.25
			if reserve[s["ammo"]] > 0:
				start_reload()
			else:
				main.hud.toast("Out of %s. The ammunition box is on the gun bench." % str(AMMO[s["ammo"]][0]).to_lower(), 3.5)
		return
	if _raise < 0.85:
		_raised_t = maxf(_raised_t, 0.3)
		_want_shot = maxf(_want_shot, 0.05)
		return                                                 # the gun is still coming up
	_shoot(s)

# Turning barrels speed up while the trigger is held and run down after.
func _turn_barrels(delta: float, s: Dictionary) -> void:
	if not s.has("spin"):
		_spin = 0.0
		return
	var on: bool = _trigger_was and _reload.is_empty() and loaded[cur] > 0 and not friendly
	if on and _spin == 0.0:
		_sound("gun_charge", muzzle(), -6.0, 0.7)
	_spin = clampf(_spin + delta / float(s["spin"]) * (1.0 if on else -0.7), 0.0, 1.0)
	var b := _part("Barrels")
	if b != null and _spin > 0.0:
		var axis := Vector3(0, 0.030, 0)
		b.transform = b.transform * (Transform3D(Basis(), axis) * Transform3D(Basis(Vector3.BACK, _spin * 24.0 * delta), Vector3.ZERO) * Transform3D(Basis(), -axis))
		b.transform = b.transform.orthonormalized()

func _shoot(s: Dictionary) -> void:
	_want_shot = 0.0
	loaded[cur] -= 1
	_cool = float(s["gap"])
	_charge = 0.0
	if s.has("burst"):
		_burst = int(s["burst"]) - 1 if _burst <= 0 else _burst - 1
		if _burst > 0:
			_cool = float(s["burst_gap"])
	_raised_t = 1.1
	var wide := spread()
	var from := muzzle()
	var base := (_aim_at - from).normalized()
	if base.dot(-player.camera.global_transform.basis.z) < 0.2:
		base = -player.camera.global_transform.basis.z
	var side := base.cross(Vector3.UP).normalized()
	var up := side.cross(base)
	var marks := {}
	for i in int(s["pellets"]):
		var a := randf() * TAU
		var r := tan(deg_to_rad(wide)) * sqrt(randf()) * (1.0 if int(s["pellets"]) > 1 else randf())
		_bullet(from, (base + side * cos(a) * r + up * sin(a) * r).normalized(), s, i, marks)
	for who in marks:
		if is_instance_valid(who):
			who.take_hit(marks[who], player.global_position)
	if not marks.is_empty():
		hud.hit()
	_kick = 1.0
	_bloom = minf(_bloom + 1.0, 4.0)
	var k := deg_to_rad(float(s["kick"])) * (0.6 if player.crouching else 1.0)
	player.pitch = clampf(player.pitch + k, -1.2, 0.6)
	var sway := k * randf_range(-0.35, 0.35)
	player.yaw += sway
	_climb = (_climb + Vector2(sway, k) * 0.8).limit_length(0.12)
	_flash(from, base, int(s["pellets"]) > 1 or s.get("big", false), _color(s))
	if _sound_t <= 0.0:
		_sound_t = float(s.get("shot_every", 0.0))
		_sound(s["shot"][randi() % (s["shot"] as Array).size()], from, 2.0, randf_range(0.96, 1.04), 260.0)
	if s["moves"] != "" and not s.get("opens", false):
		_cycle = 0.0
	if s["how"] == "mag" and s["moves"] != "Bolt" and not s.get("energy", false) and not s.get("nocase", false):
		_casing(s["ammo"] == "shell")
	_scare(from)

func _color(s: Dictionary) -> String:
	return s.get("color", "blue") if s.get("energy", false) else ""

func _bullet(from: Vector3, dir: Vector3, s: Dictionary, n: int, marks: Dictionary) -> void:
	var to := from + dir * (float(s["arc"]) * FT if s.has("arc") else 700.0)
	var hit := _query(from, to)
	var end: Vector3 = to if hit.is_empty() else hit["position"]
	var who = null if hit.is_empty() else hit["collider"]
	# animals are longer than the simple shape they walk with, so bullets test the shape of the model itself
	for a in get_tree().get_nodes_in_group("wildlife"):
		var p := _through(a, from, end)
		if p != Vector3.INF:
			end = p
			who = a
	if s.has("arc"):
		if hit.is_empty() and who == null:
			end = from + dir * randf_range(2.5, 4.5) + Vector3(randf_range(-0.5, 0.5), randf_range(-0.6, 0.3), randf_range(-0.5, 0.5))
		for i in 2:
			_ribbon(_zigzag(from, end, 0.05 * minf(from.distance_to(end), 5.0)), 0.016 if i == 0 else 0.008, 0.07, "blue")
	elif s.get("beam", false):
		_ribbon([from, end], 0.055, 0.45, _color(s))
		_ribbon(_zigzag(from, end, 0.16), 0.012, 0.30, _color(s))
	elif n < 3 and s.get("leaves", "") != "spike":
		_tracer(from, end, _color(s))
	if who == null:
		return
	if who is Node and (who as Node).has_method("take_hit") and not _peaceful(who):
		var far := from.distance_to(end) / FT
		var full := float(s["range"])
		marks[who] = float(marks.get(who, 0.0)) + float(s["damage"]) * clampf(1.0 - (far - full) / (full * 2.0), 0.35, 1.0)
		if (who as Node).has_method("struck_at"):
			who.struck_at(end, dir)
			_dust(end, -dir, Color(0.75, 0.72, 0.66), 0.5)
		else:
			_dust(end, -dir, Color(0.45, 0.32, 0.27), 0.5)
		return
	if _peaceful(who):
		return                                                 # a stray pellet never hurts someone friendly
	if hit.is_empty():
		return
	var normal: Vector3 = hit["normal"]
	if s.has("leaves") and who is StaticBody3D and not (who is Target):
		_leave(String(s["leaves"]), end, dir, normal, from)
	var ground: bool = who is Node and (who as Node).is_in_group("terrain")
	_dust(end, normal, Color(0.55, 0.45, 0.34) if ground else Color(0.62, 0.60, 0.57), 1.0 if ground else 0.7)
	if not ground and who is StaticBody3D and not s.has("leaves"):
		_mark(end, normal)
	if n == 0:
		_sound("fx_imp_single_near_02", end, -9.0, randf_range(0.9, 1.15), 60.0)

# Where a line passes through an animal's model, or INF.
var _boxes := {}
func _through(a: Node3D, from: Vector3, to: Vector3) -> Vector3:
	if a.global_position.distance_to(from) > from.distance_to(to) + 3.0:
		return Vector3.INF
	var key = a.get("key")
	if not _boxes.has(key):
		var box := AABB()
		var first := true
		var inv := a.global_transform.affine_inverse()
		for m in a.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = inv * m.global_transform * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
		_boxes[key] = AABB(box.position + box.size * Vector3(0.10, 0.06, 0.05), box.size * Vector3(0.80, 0.90, 0.90))
	var inv2 := a.global_transform.affine_inverse()
	var p = (_boxes[key] as AABB).intersects_segment(inv2 * from, inv2 * to)
	return a.global_transform * (p as Vector3) if p != null else Vector3.INF

# Gunfire frightens animals that do not fight.
func _scare(at: Vector3) -> void:
	for a in get_tree().get_nodes_in_group("wildlife"):
		if a.get("alive") == true and not (a.spec as Dictionary).get("fights", false) and a.global_position.distance_to(at) < 50.0:
			var d: Vector3 = a.global_position - at
			d.y = 0.0
			a._dir = d.normalized()
			a._state = "flee"
			a._flee_t = randf_range(3.0, 6.0)

# The slide, pump or bolt working after a shot.
func _cycle_step(delta: float) -> void:
	if _cycle < 0.0 or _models.is_empty() or not is_instance_valid(_pose):
		return
	var s := spec()
	var before := _cycle
	_cycle += delta
	var pull := 0.0
	var hand := 0.0
	var done := 0.16
	if s.get("pump", false):
		done = 0.72
		pull = smoothstep(0.24, 0.40, _cycle) * (1.0 - smoothstep(0.46, 0.64, _cycle))
		if before < 0.24 and _cycle >= 0.24:
			_sound("sg_bolt_near_02", muzzle(), -4.0)
		if before < 0.40 and _cycle >= 0.40:
			_casing(true)
	elif s.get("lever", false):
		done = 0.62
		pull = smoothstep(0.12, 0.30, _cycle) * (1.0 - smoothstep(0.36, 0.56, _cycle))
		if before < 0.14 and _cycle >= 0.14:
			_sound("gun_bolt", muzzle(), -6.0, 1.25)
		if before < 0.28 and _cycle >= 0.28:
			_casing(false)
	elif s["moves"] == "Bolt":
		done = 1.25
		hand = smoothstep(0.15, 0.38, _cycle) * (1.0 - smoothstep(0.98, 1.22, _cycle))
		pull = smoothstep(0.42, 0.60, _cycle) * (1.0 - smoothstep(0.72, 0.90, _cycle))
		if before < 0.38 and _cycle >= 0.38:
			_sound("gun_bolt", muzzle(), -5.0)
		if before < 0.60 and _cycle >= 0.60:
			_casing(false)
	elif s.has("turns"):
		pull = smoothstep(0.02, 0.15, _cycle)
	else:
		pull = sin(clampf(_cycle / done, 0.0, 1.0) * PI)
	_set_pull(pull, hand)
	if _cycle >= done:
		_cycle = -1.0
		_set_pull(0.0, 0.0)

func _set_pull(pull: float, hand: float) -> void:
	_pose.pull = pull
	_pose.right = hand
	var s := spec()
	if s.get("moves", "") != "":
		var p := _part(s["moves"])
		if p != null and s.has("turns"):                         # a cylinder turns one chamber and looks the same again
			var ax: Vector3 = s["hinge"]
			p.transform = Transform3D(Basis(), ax) * Transform3D(Basis(Vector3.BACK, deg_to_rad(float(s["turns"])) * pull), Vector3.ZERO) * Transform3D(Basis(), -ax)
		elif p != null and s.has("hinge"):
			var pin: Vector3 = s["hinge"]
			p.transform = Transform3D(Basis(), pin) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(s["swing"])) * pull), Vector3.ZERO) * Transform3D(Basis(), -pin)
		elif p != null:
			p.position.z = -float(s["travel"]) * pull

# ------------------------------------------------------------------ reloading
func start_reload() -> void:
	if not out or not _reload.is_empty():
		return
	if _cycle >= 0.0:
		_queued = true                         # pressed while the last shot is still cycling: reload right after
		return
	_queued = false
	var s := spec()
	if loaded[cur] >= int(s["size"]):
		return
	if reserve[s["ammo"]] <= 0:
		main.hud.toast("No spare %s. The ammunition box is on the gun bench." % str(AMMO[s["ammo"]][0]).to_lower(), 3.5)
		return
	_want_shot = 0.0
	_raised_t = 0.0
	_reload = {"t": 0.0, "empty": loaded[cur] == 0, "done": {}, "stop": false, "end": false}

func reload_part() -> float:                     # for the screen: 0 to 1, or -1 when not reloading
	if _reload.is_empty():
		return -1.0
	if spec()["how"] == "shells":
		return float(loaded[cur]) / float(spec()["size"])
	return clampf(float(_reload["t"]) / _reload_time(), 0.0, 1.0)

func _reload_time() -> float:
	var s := spec()
	return float(s["reload"]) + (0.45 if _reload["empty"] else 0.0)

# Bullets still in the old magazine go back to what you carry. If you stop early, nothing is lost: the count only changes when the new one clicks in.
func _fill(n: int) -> void:
	var kind: String = spec()["ammo"]
	n = mini(mini(n, int(spec()["size"]) - loaded[cur]), reserve[kind])
	loaded[cur] += n
	reserve[kind] -= n

func _once(key: String, at: float, t: float) -> bool:
	if t < at or _reload["done"].has(key):
		return false
	_reload["done"][key] = true
	return true

func _reload_step(delta: float) -> void:
	if _reload.is_empty() or not is_instance_valid(_pose):
		return
	var s := spec()
	_reload["t"] += delta
	var t: float = _reload["t"]
	var hold: Vector3 = _sk.global_transform * _pose.gun_xf.origin
	if s["how"] == "mag":
		var T := float(s["reload"])
		var all := _reload_time()
		_pose.tilt = smoothstep(0.0, 0.16 * T, t) * (1.0 - smoothstep(all - 0.18 * T, all, t))
		_hand_path(t / T, [[0.0, "fore"], [0.16, "mag"], [0.22, "mag"], [0.42, "belt"], [0.52, "belt"], [0.72, "mag"], [0.80, "mag"], [1.0, "fore"]])
		if _once("out", 0.22 * T, t):
			_pose.mag_in_hand = true
			_sound("gun_mag_out", hold, -5.0)
		if _once("swap", 0.46 * T, t):
			_sound("cloth_48kHz_16bit_0_41s_01_s35", hold, -14.0)
		if _once("in", 0.74 * T, t):
			_pose.mag_in_hand = false
			_sound("gun_mag_in", hold, -5.0)
			_fill(int(s["size"]))
		if _reload["empty"]:
			var u := t - 0.90 * T
			if _once("charge", 0.90 * T + 0.10, t):
				_sound({"handgun": "gun_slide", "holdout_pistol": "gun_slide", "scoped_rifle": "gun_bolt", "scifi_pistol": "gun_slide", "last_verdict": "gun_slide", "undertaker": "gun_slide", "scifi_sniper": "gun_bolt", "scifi_revolver": "gun_bolt"}.get(cur, "pulse_ready" if s.get("energy", false) else "gun_charge"), hold, -14.0 if s.get("energy", false) else -5.0)
			var hand := smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.40, 0.55, u)) if s["moves"] == "Bolt" else 0.0
			_set_pull(smoothstep(0.10, 0.24, u) * (1.0 - smoothstep(0.28, 0.40, u)), hand)
		if t >= all:
			_stop_reload()
		return
	# one shell at a time: pocket, loading port, pocket ...
	var step := float(s["reload"])
	var lead := 0.38
	if not _reload["end"]:
		_pose.tilt = smoothstep(0.0, 0.3, t) * (0.25 if s.get("opens", false) else 1.0)
		if s.get("opens", false):
			_set_pull(smoothstep(0.05, 0.30, t), 0.0)
			if _once("open", 0.05, t):
				_sound("gun_charge", hold, -6.0, 0.85)
			if _once("spent", 0.27, t):
				for i in int(s["size"]) - int(loaded[cur]):
					_casing(true)
		var shell: Node3D = _pose.mag
		if t < lead:
			_hand_path(t / lead, [[0.0, "fore"], [1.0, "belt"]])
			return
		var n := int((t - lead) / step)
		var u := fposmod(t - lead, step) / step
		_hand_path(u, [[0.0, "belt"], [0.12, "belt"], [0.62, "mag"], [0.72, "mag"], [1.0, "belt"]])
		_pose.mag_in_hand = true
		if shell != null:
			shell.visible = u > 0.08 and u < 0.70
		if u >= 0.66 and not _reload["done"].has(n):
			_reload["done"][n] = true
			_sound("gun_shell_%d" % (1 + n % 2), hold, -5.0)
			_fill(1)
			if loaded[cur] >= int(s["size"]) or reserve[s["ammo"]] <= 0 or _reload["stop"]:
				_reload["end"] = true
				_reload["t0"] = t
		return
	var e := t - float(_reload["t0"])
	if _pose.mag != null and e > 0.05:
		_pose.mag.visible = false
	_hand_path(e / 0.32, [[0.0, "mag"], [1.0, "fore"]])
	_pose.tilt = (1.0 - smoothstep(0.1, 0.4, e)) * (0.25 if s.get("opens", false) else 1.0)
	var last := 0.42
	if s.get("opens", false):
		last = 0.55
		_set_pull(1.0 - smoothstep(0.22, 0.40, e), 0.0)
		if _once("close", 0.0, 1.0 if e > 0.34 else -1.0):
			_sound("gun_slide", hold, -4.0, 0.8)
	elif _reload["empty"]:
		last = 0.85
		_set_pull(smoothstep(0.40, 0.54, e) * (1.0 - smoothstep(0.58, 0.74, e)), 0.0)
		if _once("pump", 0.0, 1.0 if e > 0.40 else -1.0):
			_sound("sg_bolt_near_02" if s.get("pump", false) else "gun_bolt", hold, -4.0)
	if e >= last:
		_stop_reload()

func _hand_path(u: float, keys: Array) -> void:
	for i in range(1, keys.size()):
		if u <= float(keys[i][0]) or i == keys.size() - 1:
			var a: float = keys[i - 1][0]
			_pose.left = [keys[i - 1][1], keys[i][1], clampf((u - a) / maxf(float(keys[i][0]) - a, 0.001), 0.0, 1.0)]
			return

func _stop_reload() -> void:
	_queued = false
	_reload = {}
	_cycle = -1.0
	if not is_instance_valid(_pose):
		return
	_pose.tilt = 0.0
	_pose.left = ["fore", "fore", 0.0]
	_pose.mag_in_hand = false
	if cur != "":
		_set_pull(0.0, 0.0)
		if spec()["how"] == "shells" and is_instance_valid(_pose.mag):
			_pose.mag.visible = false

# ------------------------------------------------------------------ sound
var _streams := {}
func _sound(n: String, at: Vector3, gain := 0.0, pitch := 1.0, reach := 45.0) -> void:
	if not _streams.has(n):
		_streams[n] = load(SFX + n + ".ogg") if ResourceLoader.exists(SFX + n + ".ogg") else null
	if _streams[n] == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _streams[n]
	p.volume_db = gain
	p.pitch_scale = pitch
	p.unit_size = 10.0
	p.max_distance = reach
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()

# ------------------------------------------------------------------ flash, tracers, dust, marks and casings
# Everything is made once and reused, so firing never creates new materials or shaders.
var _flash_root: Node3D
var _light: OmniLight3D
var _flash_t := 0.0
var _tracers: Array = []
const TINT := {"blue": Color(0.45, 0.80, 1.0), "violet": Color(0.70, 0.45, 1.0), "amber": Color(1.0, 0.62, 0.20)}
var _tint := {}                          # color -> the same pictures for energy weapons: star, tongue, streak
var _ribbons: Array = []                 # lightning and beams: points, width, time left, life, color
var _ribbon_mesh := {}
var _left: Array = []                    # spikes and rivets stuck where they hit
var _dusts: Array = []
var _marks: Array = []
var _cases := {false: [], true: []}
var _next := {}

func _picture(fn: Callable, size := 64) -> ImageTexture:
	var img := Image.create(size, size, true, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			img.set_pixel(x, y, fn.call(Vector2(x + 0.5, y + 0.5) / size * 2.0 - Vector2.ONE))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _sheet(tex: Texture2D, add: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if add else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	return m

func _quad(size: Vector2, mat: Material, center := Vector3.ZERO) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	q.center_offset = center
	q.material = mat
	var m := MeshInstance3D.new()
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func _make_effects() -> void:
	# star-shaped flash seen from the front, and a tongue of flame seen from the side
	var star := _picture(func(p: Vector2) -> Color:
		var r := p.length()
		var a := atan2(p.y, p.x)
		var arm := 0.42 + 0.30 * pow(absf(cos(a * 2.5 + 0.4)), 3.0) + 0.16 * pow(absf(cos(a * 4.0 + 1.1)), 4.0)
		var v := clampf(1.0 - r / arm, 0.0, 1.0)
		return Color(1.0, 0.55 + 0.45 * v, 0.18 + 0.75 * v * v, pow(v, 0.8)))
	var tongue := _picture(func(p: Vector2) -> Color:
		var u := (p.x + 1.0) * 0.5
		var wide := 0.62 * pow(sin(clampf(u * 1.15 + 0.08, 0.0, 1.0) * PI), 0.7) * (1.0 - u * 0.55) + 0.02
		var v := clampf(1.0 - absf(p.y) / wide, 0.0, 1.0) * smoothstep(1.0, 0.75, u)
		return Color(1.0, 0.50 + 0.5 * v, 0.14 + 0.75 * v * v * (1.0 - u), pow(v, 0.9)))
	_flash_root = Node3D.new()
	add_child(_flash_root)
	_flash_root.add_child(_quad(Vector2(0.34, 0.34), _sheet(star, true)))
	for k in 2:                                               # two crossed tongues along the barrel (+Z)
		var q := _quad(Vector2(0.42, 0.16), _sheet(tongue, true), Vector3(0.19, 0, 0))
		q.basis = Basis(Vector3.BACK, PI * 0.5 * k) * Basis(Vector3.UP, -PI * 0.5)
		_flash_root.add_child(q)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.76, 0.45)
	_light.omni_range = 5.0
	_light.shadow_enabled = false
	_light.light_energy = 0.0
	add_child(_light)
	_flash_root.visible = false
	var recolor := func(tex: ImageTexture, name: String) -> StandardMaterial3D:
		var img := tex.get_image()
		img.decompress()
		var to: Color = TINT[name]
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				img.set_pixel(x, y, Color(lerpf(to.r, 1.0, c.b * 0.6), lerpf(to.g, 1.0, c.b * 0.6), lerpf(to.b, 1.0, c.b * 0.6), c.a))
		img.generate_mipmaps()
		return _sheet(ImageTexture.create_from_image(img), true)
	var streak := _picture(func(p: Vector2) -> Color:
		var v := pow(clampf(1.0 - absf(p.y), 0.0, 1.0), 2.0) * smoothstep(-1.0, 0.6, p.x) * smoothstep(1.0, 0.92, p.x)
		return Color(1.0, 0.86, 0.6, v))
	for name in TINT:
		_tint[name] = [recolor.call(star, name), recolor.call(tongue, name), recolor.call(streak, name)]
		var im := MeshInstance3D.new()
		im.mesh = ImmediateMesh.new()
		im.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		im.top_level = true
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.cull_mode = BaseMaterial3D.CULL_DISABLED
		glow.vertex_color_use_as_albedo = true
		im.material_override = glow
		add_child(im)
		_ribbon_mesh[name] = im
	for i in 12:
		var t := _quad(Vector2(1, 1), _sheet(streak, true) if i == 0 else (_tracers[0]["node"].mesh as QuadMesh).material)
		t.visible = false
		t.top_level = true
		add_child(t)
		_tracers.append({"node": t, "t": 0.0, "from": Vector3.ZERO, "to": Vector3.ZERO})
	var puff := _picture(func(p: Vector2) -> Color:
		var n := 0.86 + 0.14 * sin(p.x * 7.0 + 1.3) * sin(p.y * 6.0 + 0.4)
		var v := clampf(1.0 - p.length() / n, 0.0, 1.0)
		return Color(1, 1, 1, v * v * (3.0 - 2.0 * v)))
	var pm := _sheet(puff, false)
	pm.vertex_color_use_as_albedo = true
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.35))
	fade.add_point(Vector2(1, 1.0))
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.75))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	for i in 10:
		var c := CPUParticles3D.new()
		c.emitting = false
		c.one_shot = true
		c.explosiveness = 0.92
		c.amount = 9
		c.lifetime = 0.65
		var qm := QuadMesh.new()
		qm.size = Vector2(0.34, 0.34)
		qm.material = pm
		c.mesh = qm
		c.spread = 32.0
		c.initial_velocity_min = 0.5
		c.initial_velocity_max = 2.4
		c.gravity = Vector3(0, -2.2, 0)
		c.damping_min = 1.5
		c.damping_max = 3.0
		c.scale_amount_min = 0.5
		c.scale_amount_max = 1.2
		c.scale_amount_curve = fade
		c.color_ramp = ramp
		c.angle_max = 360.0
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		_dusts.append(c)
	var hole := _picture(func(p: Vector2) -> Color:
		var r := p.length()
		var a := atan2(p.y, p.x)
		var edge := 0.42 + 0.08 * sin(a * 5.0 + 0.7) + 0.05 * sin(a * 9.0)
		var core := smoothstep(edge, edge - 0.14, r)
		var ring := smoothstep(0.95, edge, r) * 0.35
		return Color(0.05, 0.045, 0.04, maxf(core * 0.92, ring)))
	var hm := _sheet(hole, false)
	hm.roughness = 1.0
	for i in 40:
		var h := _quad(Vector2(0.055, 0.055), hm)
		h.visible = false
		h.top_level = true
		add_child(h)
		_marks.append(h)
	for big in [false, true]:                                 # brass casings and spent shells
		var r := 0.0095 if big else 0.0050
		var l := 0.055 if big else 0.030
		var body := CylinderMesh.new()
		body.top_radius = r
		body.bottom_radius = r
		body.height = l
		body.radial_segments = 14
		body.rings = 1
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.50, 0.12, 0.09) if big else Color(0.72, 0.55, 0.24)
		bm.metallic = 0.0 if big else 0.7
		bm.roughness = 0.45
		body.material = bm
		var rim := CylinderMesh.new()
		rim.top_radius = r * 1.14
		rim.bottom_radius = r * 1.14
		rim.height = l * (0.22 if big else 0.07)
		rim.radial_segments = 14
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(0.72, 0.55, 0.24)
		rm.metallic = 0.7
		rm.roughness = 0.4
		rim.material = rm
		for i in 8:
			var n := Node3D.new()
			n.top_level = true
			n.visible = false
			for x in [[body, 0.0], [rim, -l * 0.5 + rim.height * 0.5]]:
				var mi := MeshInstance3D.new()
				mi.mesh = x[0]
				mi.position.y = x[1]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(mi)
			add_child(n)
			_cases[big].append({"node": n, "v": Vector3.ZERO, "spin": Vector3.ZERO, "t": 0.0, "floor": 0.0})

func _pick(key: String, list: Array):
	_next[key] = (int(_next.get(key, -1)) + 1) % list.size()
	return list[_next[key]]

func _flash(at: Vector3, dir: Vector3, big: bool, color := "") -> void:
	_light.light_color = TINT[color] if color != "" else Color(1.0, 0.76, 0.45)
	for i in _flash_root.get_child_count():
		(_flash_root.get_child(i) as MeshInstance3D).material_override = _tint[color][mini(i, 1)] if color != "" else null
	_light.global_position = at + dir * 0.2
	_light.light_energy = 1.3 if big else 0.8
	_flash_t = 0.05
	if scoped:
		return
	_flash_root.global_transform = Transform3D(_pose._look(dir, Vector3.UP) * Basis(Vector3.BACK, randf() * TAU), at).scaled_local(Vector3.ONE * (1.5 if big else randf_range(0.8, 1.05)))
	_flash_root.visible = true

func _tracer(from: Vector3, to: Vector3, color := "") -> void:
	if from.distance_to(to) < 4.0:
		return
	var t: Dictionary = _pick("tracer", _tracers)
	t["from"] = from
	t["to"] = to
	t["t"] = 0.0
	(t["node"] as MeshInstance3D).material_override = _tint[color][2] if color != "" else null
	t["len"] = from.distance_to(to)
	t["node"].visible = true

func _zigzag(from: Vector3, to: Vector3, wild: float) -> Array:
	var n := clampi(int(from.distance_to(to) / 0.22), 4, 60)
	var pts: Array = [from]
	for i in range(1, n):
		var u := float(i) / n
		pts.append(from.lerp(to, u) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * wild * sin(u * PI))
	pts.append(to)
	return pts

func _ribbon(pts: Array, width: float, life: float, color: String) -> void:
	_ribbons.append({"pts": pts, "w": width, "t": life, "life": life, "c": color})

func _draw_ribbons(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	for c in _ribbon_mesh:
		(_ribbon_mesh[c].mesh as ImmediateMesh).clear_surfaces()
	for r in _ribbons:
		r["t"] -= delta
	_ribbons = _ribbons.filter(func(r): return r["t"] > 0.0)
	if cam == null:
		return
	for r in _ribbons:
		var im := _ribbon_mesh[r["c"]].mesh as ImmediateMesh
		var a: float = r["t"] / r["life"]
		var edge: Color = TINT[r["c"]]
		var pts: Array = r["pts"]
		for lay in [[2.6, Color(edge, 0.30 * a)], [1.0, Color(edge.lerp(Color.WHITE, 0.65), a)]]:      # soft glow, then the bright core
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in pts.size():
				var p: Vector3 = pts[i]
				var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)])
				var side := d.cross(cam.global_position - p)
				side = side.normalized() if side.length() > 0.0001 else Vector3.UP
				var far := maxf(1.0, cam.global_position.distance_to(p) * 0.06)                    # stays visible far away
				im.surface_set_color(lay[1])
				im.surface_add_vertex(p + side * r["w"] * lay[0] * 0.5 * far)
				im.surface_set_color(lay[1])
				im.surface_add_vertex(p - side * r["w"] * lay[0] * 0.5 * far)
			im.surface_end()

# A spike or a rivet stays in what it hit. The spike trails its cable for a moment.
func _leave(kind: String, at: Vector3, dir: Vector3, normal: Vector3, from: Vector3) -> void:
	var n := Node3D.new()
	n.top_level = true
	add_child(n)
	if kind == "rivet":
		var m := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.011
		ball.height = 0.014
		ball.radial_segments = 14
		ball.rings = 6
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.66, 0.50, 0.27)
		bm.roughness = 0.6
		ball.material = bm
		m.mesh = ball
		n.add_child(m)
		n.global_transform = Transform3D(_pose._look(normal, Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT) * Basis(Vector3.RIGHT, PI * 0.5), at + normal * 0.002)
	else:
		var part := _part("Mag")
		if part == null:
			n.queue_free()
			return
		for mi in ([part] if part is MeshInstance3D else []) + part.find_children("*", "MeshInstance3D", true, false):
			var c := MeshInstance3D.new()
			c.mesh = mi.mesh
			n.add_child(c)
		var turn: Basis = _pose._look(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT)
		n.global_transform = Transform3D(turn, at + dir * 0.13 - turn * Vector3(0, 0.092, 0.646))
		var rope := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.004
		cyl.bottom_radius = 0.004
		cyl.height = 1.0
		cyl.radial_segments = 6
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(0.16, 0.17, 0.19)
		cyl.material = rm
		rope.mesh = cyl
		rope.top_level = true
		add_child(rope)
		var tail := at - dir * 0.2
		var d := tail - from
		var look: Basis = _pose._look(d.normalized(), Vector3.UP)
		rope.global_transform = Transform3D(Basis(look.x, look.z * d.length(), -look.y), from + d * 0.5)
		get_tree().create_timer(0.7).timeout.connect(rope.queue_free)
	_left.append(n)
	if _left.size() > 24:
		_left.pop_front().queue_free()

func _dust(at: Vector3, normal: Vector3, col: Color, size: float) -> void:
	var c: CPUParticles3D = _pick("dust", _dusts)
	c.global_position = at + normal * 0.03
	c.direction = normal
	c.color = col
	c.scale_amount_min = 0.5 * size
	c.scale_amount_max = 1.2 * size
	c.restart()

func _mark(at: Vector3, normal: Vector3) -> void:
	var m: MeshInstance3D = _pick("mark", _marks)
	var up := Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT
	var x := up.cross(normal).normalized()
	m.global_transform = Transform3D(Basis(x, normal.cross(x), normal) * Basis(Vector3.BACK, randf() * TAU), at + normal * 0.004)
	m.visible = true

func _casing(big: bool) -> void:
	if not is_instance_valid(_pose) or scoped:
		return
	var c: Dictionary = _pick("case%s" % big, _cases[big])
	var xf: Transform3D = _sk.global_transform * _pose.gun_xf
	var b := xf.basis.orthonormalized()
	c["node"].global_transform = Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), xf * (spec()["port"] as Vector3))
	c["v"] = b * Vector3(randf_range(-2.2, -1.5), randf_range(1.2, 1.9), randf_range(-0.5, 0.1)) + player.velocity
	c["spin"] = Vector3(randf_range(-18, 18), randf_range(-8, 8), randf_range(-18, 18))
	c["t"] = 4.0
	c["floor"] = player.global_position.y + 0.012
	c["node"].visible = true

func _process(delta: float) -> void:
	_draw_ribbons(delta)
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			_flash_root.visible = false
			_light.light_energy = 0.0
	var cam := get_viewport().get_camera_3d()
	for t in _tracers:
		if not t["node"].visible:
			continue
		t["t"] += delta * 420.0                              # metres a second: fast, but still seen
		var head: float = minf(t["t"] + 3.0, t["len"])
		var tail: float = clampf(t["t"] - 5.0, 0.0, t["len"])
		if tail >= t["len"] - 0.1 or cam == null:
			t["node"].visible = false
			continue
		var d: Vector3 = (t["to"] - t["from"]).normalized()
		var mid: Vector3 = t["from"] + d * (head + tail) * 0.5
		var eye := cam.global_position - mid
		var y := eye.cross(d)
		if y.length() < 0.001:
			continue
		y = y.normalized()
		t["node"].global_transform = Transform3D(Basis(d * (head - tail), y * clampf(eye.length() * 0.0022, 0.012, 0.09), d.cross(y)), mid)
	for big in _cases:
		for c in _cases[big]:
			if c["t"] <= 0.0:
				continue
			c["t"] -= delta
			var n: Node3D = c["node"]
			if c["t"] <= 0.0:
				n.visible = false
				continue
			if c["v"] == Vector3.ZERO:
				continue
			c["v"].y -= 9.8 * delta
			n.global_position += c["v"] * delta
			n.global_basis = Basis.from_euler(c["spin"] * delta) * n.global_basis
			if n.global_position.y < c["floor"]:
				n.global_position.y = c["floor"]
				if absf(c["v"].y) < 0.8:
					c["v"] = Vector3.ZERO
				else:
					c["v"] = Vector3(c["v"].x * 0.4, -c["v"].y * 0.32, c["v"].z * 0.4)
					c["spin"] *= 0.5

# ------------------------------------------------------------------ the bench and the practice range
const LIE := {"handgun": -1.06, "holdout_pistol": -0.88, "pulse_pistol": -0.70, "carbine_rifle": -0.46, "salvage_rifle": -0.17, "pump_shotgun": 0.10, "double_barrel": 0.33, "lever_rifle": 0.55, "scoped_rifle": 0.78}        # place along the bench
var _on_bench := {}
var targets: Array = []
var bench: Node3D

func _build_range() -> void:
	if _place.is_empty():
		_place = _find_range()
	var found := _place
	var at: Vector3 = found[0]
	var way: Vector3 = found[1]
	bench = StaticBody3D.new()
	bench.position = at
	bench.rotation.y = atan2(way.x, way.z)
	add_child(bench)
	var top := ModelUtil.spawn("tw_gun_bench")
	if top == null:
		push_warning("TwGuns: assets/models/tw_gun_bench.glb is missing")
		return
	bench.add_child(top)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.36, 0.92, 0.78)
	cs.shape = bs
	cs.position.y = 0.46
	bench.add_child(cs)
	bench.add_to_group("no_climb")
	if main._painted != null:
		main._painted.apply(top)
	for g in LIE:
		var m := ModelUtil.spawn(GUNS[g]["model"])
		if m == null:
			push_warning("TwGuns: assets/models/%s.glb is missing" % GUNS[g]["model"])
			continue
		_tidy(m)
		var x: float = LIE[g]
		# lying on its right side across the bench, pointing down the range
		m.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(), Vector3(x + (0.03 if GUNS[g]["side"] else 0.07), 0.945 if GUNS[g]["side"] else 0.995, 0.0 if GUNS[g]["side"] else -0.12))
		bench.add_child(m)
		_on_bench[g] = m
		var spot := Interactable.new()
		spot.prompt = "Take the " + str(GUNS[g]["name"])
		spot.one_shot = false
		spot.position = Vector3(x, 0.55, -0.45)
		spot.on_interact = func(_p: Player) -> void: _bench_use(g)
		bench.add_child(spot)
	var box := ModelUtil.spawn("tw_ammo_box")
	if box != null:
		box.position = Vector3(1.02, 0.92, 0.05)
		box.scale = Vector3.ONE * 0.62
		bench.add_child(box)
	var ammo := Interactable.new()
	ammo.prompt = "Take ammunition"
	ammo.one_shot = false
	ammo.position = Vector3(1.10, 0.55, -0.45)
	ammo.on_interact = _take_ammo
	bench.add_child(ammo)
	var side := Vector3.UP.cross(way)
	for d in [[45.0, -2.4], [90.0, 0.0], [150.0, 2.8]]:       # feet from the bench, metres to the side
		var p: Vector3 = at + way * float(d[0]) * FT + side * float(d[1])
		p.y = crater.terrain.height_at(p.x, p.z)
		var t := Target.new()
		t.guns = self
		t.position = p
		t.rotation.y = atan2(-way.x, -way.z)
		add_child(t)
		targets.append(t)

func _bench_use(g: String) -> void:
	if carried["side" if GUNS[g]["side"] else "long"] == g:
		if cur == g:
			holster()
		carried["side" if GUNS[g]["side"] else "long"] = ""
		_show_bench()
		main.hud.toast("%s put back." % GUNS[g]["name"], 2.5)
	else:
		take(g)

func _show_bench() -> void:
	for g in _on_bench:
		_on_bench[g].visible = not (g in carried.values())
	if rack != null:
		rack.refresh()

func _take_ammo(_p: Player) -> void:
	var full := true
	for k in AMMO:
		if k == "cell" and not GameState.test_play:
			continue
		if reserve[k] < int(AMMO[k][1]):
			full = false
			reserve[k] = int(AMMO[k][1])
	if not full:
		_sound("gun_ammo_box", player.global_position + Vector3.UP, -6.0)
	main.hud.toast("You already have all the ammunition you can carry." if full else "All ammunition filled, for every weapon here.", 4.0)

# A level spot near Shela's house with the longest clear view away from the buildings and the farm. Looks only at things that never move.
func _find_range() -> Array:
	var began := Time.get_ticks_msec()
	var space := get_world_3d().direct_space_state
	var best := [crater.house_center + Vector3(20, 0, 8), Vector3(1, 0, 0)]
	var top := -INF
	var alive: Array[RID] = []                                 # people and creatures walk about and never decide where the range goes
	for b in get_tree().root.find_children("*", "CharacterBody3D", true, false):
		alive.append(b.get_rid())
	var spots: Array = []
	for r in [20.0, 28.0, 36.0, 44.0]:
		for k in 16:
			spots.append(Vector3(sin(TAU * k / 16.0), 0, cos(TAU * k / 16.0)) * float(r))
	for spot in spots:
		var p: Vector3 = crater.house_center + spot
		p.y = crater.terrain.height_at(p.x, p.z)
		var shape := BoxShape3D.new()
		shape.size = Vector3(3.4, 1.4, 3.4)
		var sq := PhysicsShapeQueryParameters3D.new()
		sq.shape = shape
		sq.transform = Transform3D(Basis(), p + Vector3(0, 1.1, 0))
		sq.collision_mask = 1
		sq.exclude = alive
		if not space.intersect_shape(sq, 8).all(func(h): return h["collider"] is Node and (h["collider"] as Node).is_in_group("terrain")):
			continue
		for k in 24:
			var a := TAU * k / 24.0
			var way := Vector3(sin(a), 0, cos(a))
			if way.dot((p - crater.house_center).normalized()) < 0.2:
				continue                                      # never back toward the house
			var side := Vector3.UP.cross(way)
			var score := 0.0
			for lane in [-3.5, 0.0, 3.5]:
				var from: Vector3 = p + side * lane + Vector3(0, 1.4, 0)
				var end: Vector3 = p + side * lane + way * 62.0
				end.y = crater.terrain.height_at(end.x, end.z) + 1.4
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, end, 1, alive))
				score += 62.0 if hit.is_empty() else from.distance_to(hit["position"])
			for d in [0.0, 14.0, 28.0, 46.0]:                 # fairly level, dry, inside the crater floor
				var q: Vector3 = p + way * d
				score -= absf(crater.terrain.height_at(q.x, q.z) - p.y) * 9.0
				score -= p.distance_to(crater.house_center) * 0.2
				if not TwWildlife.walkable(Vector2(q.x, q.z) / FT):
					score -= 200.0
			# trees beside the lane hang their branches across it, so anything standing near the lane counts against it
			var lane_box := BoxShape3D.new()
			lane_box.size = Vector3(13.0, 2.4, 54.0)
			var lq := PhysicsShapeQueryParameters3D.new()
			lq.shape = lane_box
			lq.transform = Transform3D(Basis(Vector3.UP, a), p + way * 21.0 + Vector3(0, 1.7, 0))
			lq.collision_mask = 1
			lq.exclude = alive
			for h in space.intersect_shape(lq, 512):
				if h["collider"] is Node and not (h["collider"] as Node).is_in_group("terrain"):
					score -= 30.0
					var shapes: Array = (h["collider"] as Node).find_children("*", "CollisionShape3D", true, false)
					if shapes.size() == 1 and shapes[0].shape is BoxShape3D and (shapes[0].shape as BoxShape3D).size.x > 5.0:
						score -= 150.0                        # a fence line or a building
			if score > top:
				top = score
				best = [p, way]
	print("TwGuns: range placed in %d ms, score %d" % [Time.get_ticks_msec() - began, top])
	return best

# A steel plate on chains. It rings and swings when hit.
class Target extends StaticBody3D:
	var guns
	var hits := 0
	var _plate: Node3D
	var _angle := 0.0
	var _speed := 0.0

	func _ready() -> void:
		collision_layer = 1
		collision_mask = 0
		var frame := ModelUtil.spawn("tw_target_frame")
		_plate = ModelUtil.spawn("tw_target_plate")
		if frame == null or _plate == null:
			push_warning("TwGuns: target models are missing")
			return
		add_child(frame)
		add_child(_plate)
		_plate.position = Vector3(0, 1.93, 0)
		if guns.main._painted != null:
			guns.main._painted.apply(frame)
			guns.main._painted.apply(_plate)
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.36
		c.height = 0.05
		cs.shape = c
		cs.position = Vector3(0, 1.27, 0)
		cs.rotation.x = PI * 0.5
		add_child(cs)

	func take_hit(amount: float, _from: Vector3) -> void:
		hits += 1
		_speed += clampf(amount * 0.09, 0.8, 5.0)

	func struck_at(at: Vector3, _dir: Vector3) -> void:
		guns._sound("impact_plate_heavy_48kHz_16bit_0_49s_01_s12", at, -2.0, randf_range(1.35, 1.5), 140.0)

	func _process(delta: float) -> void:
		if _plate == null or (absf(_speed) < 0.002 and absf(_angle) < 0.002):
			return
		_speed += (-_angle * 13.0 - _speed * 0.9) * delta
		_angle = clampf(_angle + _speed * delta, -1.1, 1.1)
		_plate.rotation.x = _angle
