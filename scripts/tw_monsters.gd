extends Node3D
# Act 1 monsters in the real game: Dromak and Minsect (Outer_Corefall_Creature_Stats_v1.xlsx, Mitchell's edits and answers, Dec 28).
# Vaelith and the three Alegsa are Act 2 and are not here. Models: assets/models/<key>.glb (PC only). A missing model is skipped.
#
# The rules, all from the sheet:
#  - watch ring: it turns to follow the player. Warn ring: a threat display (and a step back for the Dromak). Defend ring: it attacks.
#  - any hit (bat, knife, quad, gun) makes it attack at once; one Minsect hit makes the whole swarm attack.
#  - it never retreats from a fight. It stops chasing once it is 150 ft past the edge of its own wander zone, walks back and heals.
#  - it never attacks the player on or near the story places (TwWildlife.story_safe), the same rule as the wolf.
#  - everything dies and respawns. The body stays 3 real minutes unless harvested. Drops are things to sell, no crafting.
#  - damage: the sheet's health, armour (percent of damage ignored), attack damage and seconds between attacks.
# No experience points yet (the game has no level system); the value is kept in XP below for when it does.
# NPCs: a monster attacks any person who comes inside its defend ring, and people can die (Npc.creature_hit; they come back home after 10 real minutes).
# Minsects: a few (DAY_N) are about in daylight, the whole swarm at night (sunset to sunrise). Minsects fly while they chase (phase 2). Not done yet: a sell screen (phase 3).

const FT := 0.3048
const KEEP_BODY := 180.0
const ACTIVE_RADIUS := 150.0           # metres: farther than this a monster is frozen and hidden
const SHOW_RADIUS := 80.0              # metres: farther than this it is not drawn
const CHASE_PAST := 150.0              # feet past the edge of its wander zone
const WANDER_SPEED := 1.3              # metres a second while it wanders
const LOOPS := ["Idle", "Walk", "Run", "Stalk", "Walk back", "Turn left", "Turn right", "Crouch_ still"]
const LIFT := {"dromak": Color(1.42, 1.50, 1.52), "minsect": Color(1.75, 1.95, 2.10)}

# n = how many, zones = [centre in feet, radius in feet], walk and run in feet a second, rings in feet, dmg = [attack 1, attack 2],
# gap = seconds between attacks, reach = metres at which it starts an attack, hit_at = seconds into the attack clip when it lands.
const KINDS := {
	"dromak": {"n": 2, "hp": 70.0, "armor": 0.30, "walk": 14.0, "run": 22.0, "watch": 90.0, "warn": 60.0, "defend": 30.0,
		"dmg": [12.0, 8.0], "gap": 1.6, "reach": 4.6, "hit_at": 0.35, "lunge": 7.0, "knock": 0.4, "respawn": 900.0, "xp": 40,
		"size": Vector3(1.0, 1.2, 1.9), "swarm": false, "fights": true,
		"zones": [[Vector2(-640, 120), 260.0], [Vector2(690, -330), 240.0]],
		"warn_clip": "Threat", "attack_clip": "Bite lunge", "attack2_clip": "Bite", "hit_clips": ["Hit"], "die_clip": "Collapse",
		"face": {"Threat": "Face · Full roar", "Bite lunge": "Face · Attack sequence", "Hit": "Face · Injured", "Collapse": "Face · Asleep", "Stalk": "Face · Suspicious"},
		"drops": [["claw", 1, 2], ["tooth", 1, 2]], "label": "Dromak"},
	"minsect": {"n": 12, "hp": 25.0, "armor": 0.10, "walk": 16.0, "run": 18.0, "watch": 80.0, "warn": 40.0, "defend": 20.0,
		"dmg": [4.0, 4.0], "gap": 1.0, "reach": 1.6, "hit_at": 0.25, "lunge": 0.0, "knock": 0.0, "respawn": 300.0, "xp": 6, "day_n": 2,
		"size": Vector3(0.45, 0.9, 0.45), "swarm": true, "fights": true, "fly": 24.0, "fly_h": 1.83, "fly_min": 20.0, "fly_max": 30.0,   # up to 6 ft up, 20 to 30 ft of air at a time
		"zones": [[Vector2(520, 420), 300.0]],
		"warn_clip": "Fists up", "attack_clip": "Jab", "attack2_clip": "Jab", "hit_clips": ["Hit_ head", "Hit_ chest", "Hit"], "die_clip": "Fall down", "relax_arms": 1.1,
		"face": {"Fists up": "Wings · Open", "Jab": "Wings · Flutter", "Hit_ head": "Wings · Flutter", "Fall down": "Wings · Fold"}, "rest": "Wings · Fold",
		"drops": [["stinger", 1, 1], ["wing_plate", 1, 1]], "label": "Minsect"},
}
const _Pose = preload("res://scripts/tw_pose.gd")
const _Lv = preload("res://scripts/tw_monster_levels.gd")
const _Prices = preload("res://scripts/item_prices.gd")
const DROP_NAMES := {"claw": "claw", "tooth": "tooth", "stinger": "stinger", "wing_plate": "wing plate"}

var main: Node
var crater: Crater
var player: Player
var test_horde := false               # Test World: one small Minsect horde near the start instead of the real placement
var _respawn: Array = []               # [seconds left, kind, zone index]
var _rng := RandomNumberGenerator.new()

static func spawn(m: Node, c: Crater, p: Player, test_horde := false) -> Node3D:
	var n = new()
	n.test_horde = test_horde
	n.main = m
	n.crater = c
	n.player = p
	m.add_child(n)
	return n

func _ready() -> void:
	_rng.randomize()
	await get_tree().create_timer(1.9).timeout        # the ground and buildings must be in the physics world first
	if test_horde:
		_make_horde()
		return
	for key in KINDS:
		var k: Dictionary = KINDS[key]
		for i in int(k["n"]):
			_make(key, i % (k["zones"] as Array).size(), true, i >= int(k.get("day_n", k["n"])))

func _process(delta: float) -> void:
	for r in _respawn.duplicate():
		r[0] -= delta
		if r[0] <= 0.0:
			if _make(r[1], r[2], false, bool(r[3]), r[4]):
				_respawn.erase(r)
			else:
				r[0] = 10.0

func gone(m) -> void:
	_respawn.append([float(m.spec["respawn"]), m.key, m.zone, m.night_only, m.spec])

# Test World: eight Minsects that graze, wander and hop-fly in the open ground east or west of the quiet middle strip.
# (Monsters never turn on the player inside the story-safe places, which include a wide strip down the middle, so the
# horde sits clear of it: walk out past about 200 ft east or west of the shed to reach it.) Always about, day and night.
func _make_horde() -> void:
	var spec: Dictionary = (KINDS["minsect"] as Dictionary).duplicate()
	spec["horde"] = true
	spec["n"] = 8
	var best: Array = []
	var best_c := Vector2.ZERO
	for _t in 80:
		var c := Vector2(_rng.randf_range(340.0, 520.0) * (1.0 if _rng.randf() < 0.5 else -1.0), _rng.randf_range(-700.0, 600.0))
		if not TwWildlife.walkable(c) or TwWildlife.story_safe(Vector3(c.x * FT, 0.0, c.y * FT)):
			continue
		spec["zones"] = [[c, 100.0]]
		var spots: Array = []
		for _k in 8:
			var sp := _free_spot("minsect", 0, 0.0, spec)
			if sp != Vector3.INF:
				spots.append(sp)
		if spots.size() > best.size():
			best = spots
			best_c = c
		if spots.size() >= 8:
			break
	if best.is_empty():
		main._say("Test World: no room found for the Minsect horde.", 6.0)
		return
	spec["zones"] = [[best_c, 100.0]]
	_horde_spec = spec
	var side := "east" if best_c.x > 0.0 else "west"
	main._say("Test World: %d Minsects graze about %d ft %s of the middle, around (%d, %d) ft." % [best.size(), int(absf(best_c.x - 40.0)), side, int(best_c.x), int(best_c.y)], 12.0)
	for sp in best:
		_make("minsect", 0, true, false, spec, sp)
var _horde_spec: Dictionary = {}

func is_day() -> bool:
	var h: float = main.hour
	return h >= WorldData.SUNRISE_HOUR and h < WorldData.SUNSET_HOUR

func _make(key: String, zi: int, first: bool, night_only := false, use_spec := {}, at := Vector3.INF) -> bool:
	var kind: Dictionary = use_spec if not use_spec.is_empty() else KINDS[key]
	var spot := at if at != Vector3.INF else _free_spot(key, zi, 40.0 if first else 90.0, kind)
	if spot == Vector3.INF:
		return false
	var body := ModelUtil.spawn(key, true)
	if body == null:
		push_warning("TwMonsters: assets/models/%s.glb is missing" % key)
		return true            # nothing to show: do not try again
	var m := Monster.new()
	m.key = key
	m.zone = zi
	m.night_only = night_only
	m.spec = kind
	m.lvl = _Lv.roll(str(main.crater_id), key, _rng)
	m.host = self
	m.player = player
	m.model = body
	m.position = spot + Vector3(0, 0.1, 0)
	add_child(m)
	return true

# A dry, open, ground-level spot inside a zone, away from the story places and at least min_player metres from the player.
func _free_spot(key: String, zi: int, min_player: float, kind := {}) -> Vector3:
	var k: Dictionary = kind if not kind.is_empty() else KINDS[key]
	var z: Array = (k["zones"] as Array)[zi]
	var space := (crater.get_world_3d() as World3D).direct_space_state
	for _t in 30:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * float(z[1])
		var pf: Vector2 = (z[0] as Vector2) + Vector2.from_angle(a) * r
		if not TwWildlife.walkable(pf):
			continue
		var p := Vector3(pf.x * FT, 0.0, pf.y * FT)
		if TwWildlife.story_safe(p):
			continue
		p.y = crater.terrain.height_at(p.x, p.z)
		if player != null and p.distance_to(player.global_position) < min_player:
			continue
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 40, 0), p - Vector3(0, 6, 0))
		q.collision_mask = 1
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var col: Object = hit["collider"]
		if not (col is Node and (col as Node).is_in_group("terrain")):
			continue
		p.y = (hit["position"] as Vector3).y
		return p
	return Vector3.INF

func harvested(m) -> void:
	var said: Array = []
	var gear := _gear_drop(m.lvl)
	if gear != "":
		said.append(gear)
	for d in m.spec["drops"]:
		var n: int = _rng.randi_range(int(d[1]), int(d[2]))
		if n <= 0:
			continue
		var k: String = d[0]
		main.inventory[k] = int(main.inventory.get(k, 0)) + n
		said.append("%s x%d" % [DROP_NAMES.get(k, k), n])
	if not said.is_empty():
		main._say("Collected: " + ", ".join(said), 3.5)
		main._refresh_slots()

# Higher level monsters sometimes carry a piece of gear of a better rarity (never GP2). It goes into the bag (Test World inventory).
func _gear_drop(lvl: int) -> String:
	var sc: Object = main._gear.screen if main._gear != null else null
	if sc == null or _rng.randf() > _Lv.gear_chance(lvl):
		return ""
	var rar: String = _Lv.rarity_pick(lvl, _rng)
	var pool: Array = []
	var d: Dictionary = _Prices._data()["items"]
	for id in d:
		if str(d[id].get("rarity", "")) == rar and ["pants", "shirt", "footwear", "gloves", "head", "belt", "eyewear", "wrist"].has(str(d[id].get("slot", ""))) and not main._gear._item(str(id)).is_empty():
			pool.append(str(id))
	if pool.is_empty():
		return ""
	pool.sort()
	var it: Dictionary = main._gear._item(pool[_rng.randi() % pool.size()]).duplicate(true)
	if sc.stored.size() >= sc.inventory_slots():
		return "(bag full, left a %s behind)" % it["name"]
	sc.store(it)
	return str(it["name"])

# ---------------------------------------------------------------------------------------------------------------------------------
class Monster extends CharacterBody3D:
	var key := ""
	var zone := 0
	var spec: Dictionary = {}
	var lvl := 1                               # monster level (tw_monster_levels.gd)
	var max_hp := 10.0
	var _tag: Label3D
	var _tag_t := 0.0
	var host                                   # the TwMonsters node (untyped: calls its own functions)
	var player: Player
	var model: Node3D
	var alive := true
	var night_only := false                    # a Minsect that is only about at night
	var _dormant := false
	var _wake_t := 0.0
	var _npc                                   # a person it is attacking (Npc), or null
	var _scan_t := 0.0
	var hp := 10.0
	var angry := false                         # hit, or the player stayed in the defend ring: it attacks until it gives up
	var _state := "idle"                       # idle, walk, watch, warn, backoff, chase, attack, return
	var _t := 2.0
	var _target := Vector3.ZERO
	var _warn_t := 0.0
	var _cool := 0.0                           # no new threat display until this runs out
	var _atk_t := 0.0                          # seconds since the attack began; negative while waiting for the next one
	var _atk_hit := false
	var _atk_num := 0
	var _hurt_t := 0.0
	var _check := 0.0
	var _active := true
	var _body_t := 0.0
	var _body: AnimationPlayer
	var _face: AnimationPlayer
	var _harvest: Interactable
	var _lean := Basis()
	var _air := 0.0                            # how high it hovers (metres), 0 = on the ground
	var _flying := false
	var _topple := false
	var _hscale := 1.0                         # each one hovers at its own height, 3 to 6 ft
	var _fly_left := 0.0                       # metres of air left before it has to land and run
	var _ground_t := 0.0                       # time it must stay on the ground after running out of air
	var _swarm_t := 0.0
	var _swarm_cd := 0.0
	var _swarm_dir := 1.0
	var _graze := false
	var _hop_t := 0.0

	func _ready() -> void:
		add_to_group("wildlife")
		add_to_group(key)
		add_to_group("predator")     # people run home from it (tw_npc_life.gd)
		collision_layer = 4          # the player never collides with monsters; they still stand on and are stopped by layer 1
		collision_mask = 1
		floor_snap_length = 0.7
		floor_max_angle = deg_to_rad(50.0)
		max_hp = float(spec["hp"]) * _Lv.health_mult(key, lvl)
		hp = max_hp
		var sz: Vector3 = spec["size"]
		_make_tag(sz.y)
		var cap := CapsuleShape3D.new()
		cap.radius = minf(sz.x, sz.z) * 0.5
		cap.height = maxf(sz.y, cap.radius * 2.0 + 0.05)
		var cs := CollisionShape3D.new()
		cs.shape = cap
		cs.position.y = cap.height * 0.5
		add_child(cs)
		add_child(model)
		# The crater's light is much more contrasty than Creature Studio's, so the painted colours are lifted to match the approved art.
		var lift: Color = LIFT[key]
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).begins_with("Fur"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for s in mi.mesh.get_surface_count():
				var mat = mi.get_active_material(s)
				if mat is BaseMaterial3D:
					mat = mat.duplicate()
					mat.albedo_color = Color(lift.r, lift.g, lift.b, mat.albedo_color.a)
					mi.set_surface_override_material(s, mat)
		_body = ModelUtil.find_player(model)
		if _body != null:
			for clip in _body.get_animation_list():
				_body.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if String(clip) in LOOPS else Animation.LOOP_NONE
			_Pose.strip_body_tracks(_body)
			if float(spec.get("relax_arms", 0.0)) > 0.0:
				_Pose.relax_idle(_body, float(spec["relax_arms"]))
			# Expressions (and the Minsect's wings) run on a second player on top of whatever the body does.
			_face = AnimationPlayer.new()
			_body.get_parent().add_child(_face)
			_face.root_node = _face.get_path_to(_body.get_node(_body.root_node))
			for lib in _body.get_animation_library_list():
				_face.add_animation_library(lib, _body.get_animation_library(lib))
			_look(String(spec.get("rest", "Face · Neutral")))
		rotation.y = randf() * TAU
		_t = randf_range(0.5, 3.0)
		if spec.has("fly"):
			_hscale = randf_range(0.5, 1.0)
			_fly_left = randf_range(float(spec["fly_min"]), float(spec["fly_max"])) * FT
		_play("Idle")

	# ------------------------------------------------------------------ pictures
	func _play(clip: String, fade := 0.3) -> void:
		if _body != null and _body.has_animation(clip) and _body.current_animation != clip:
			_body.play(clip, fade)

	func _play_once(clip: String, fade := 0.08) -> float:
		if _body == null or not _body.has_animation(clip):
			return 0.0
		_body.stop(true)
		_body.play(clip, fade)
		var f: Dictionary = spec["face"]
		if f.has(clip):
			_look(f[clip])
		return _body.get_animation(clip).length

	func _look(clip: String) -> void:
		if _face != null and _face.has_animation(clip):
			_face.play(clip, 0.2)

	func _flat(v: Vector3) -> Vector3:
		return Vector3(v.x, 0.0, v.z)

	# ------------------------------------------------------------------ zone and ground
	func _zone_centre() -> Vector3:
		var z: Array = (spec["zones"] as Array)[zone]
		var c: Vector2 = z[0]
		return Vector3(c.x * FT, 0.0, c.y * FT)

	func _zone_radius() -> float:
		return float(((spec["zones"] as Array)[zone] as Array)[1]) * FT

	func _bad(p: Vector3) -> bool:
		return not TwWildlife.walkable(Vector2(p.x, p.z) / TwWildlife.FT)

	func _steer(want: Vector3) -> Vector3:
		var d := want
		for i in 8:
			if not _bad(global_position + d * 1.6):
				return d
			d = want.rotated(Vector3.UP, (1 if i % 2 == 0 else -1) * (0.5 + 0.35 * (i / 2)))
		return -want

	func _pick_target() -> void:
		var z: Array = (spec["zones"] as Array)[zone]
		for _i in 12:
			var pf: Vector2 = (z[0] as Vector2) + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * float(z[1])
			var p := Vector3(pf.x * FT, 0.0, pf.y * FT)
			if TwWildlife.walkable(pf) and not TwWildlife.story_safe(p):
				_target = p
				return
		_target = _zone_centre()

	# ------------------------------------------------------------------ being hit
	func take_hit(amount: float, from: Vector3) -> void:
		if not alive:
			return
		hp -= amount * (1.0 - float(spec["armor"]))
		if hp <= 0.0:
			_die()
			return
		angry = true
		if bool(spec["swarm"]):
			for o in get_tree().get_nodes_in_group(key):
				var mo := o as Monster
				if mo != null and mo.alive and mo.global_position.distance_to(global_position) < 60.0:
					mo.angry = true
		if _state != "attack":
			_hurt_t = 0.35
			for c in spec["hit_clips"]:
				if _body != null and _body.has_animation(c):
					_play_once(c)
					break
		if _state != "attack":
			_state = "chase"

	func _make_tag(height: float) -> void:
		_tag = Label3D.new()
		_tag.text = "%s  Lv %d" % [spec["label"], lvl]
		_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_tag.pixel_size = 0.004
		_tag.font_size = 40
		_tag.outline_size = 10
		_tag.no_depth_test = false
		_tag.position = Vector3(0, maxf(height, 0.8) + 0.8 + (float(spec.get("fly_h", 0.0)) * 0.5), 0)
		_tag.modulate = _Lv.tag_color(lvl, int(host.main.level))
		add_child(_tag)

	func _process(delta: float) -> void:
		if _tag == null:
			return
		_tag_t -= delta
		if _tag_t <= 0.0:
			_tag_t = 0.5
			_tag.modulate = _Lv.tag_color(lvl, int(host.main.level))
			_tag.visible = alive and global_position.distance_to(player.global_position) < 40.0

	func shove(v: Vector3) -> void:
		if alive:
			move_and_collide(v)

	func _die() -> void:
		alive = false
		angry = false
		_air = 0.0
		_flying = false
		if model != null:
			model.position.y = 0.0
		if player != null and player.credit:
			host.main.add_xp(roundi(float(spec["xp"]) * _Lv.xp_mult(key, lvl)))
		remove_from_group("wildlife")
		remove_from_group(key)
		add_to_group("wildlife_dead")
		collision_layer = 0
		velocity = Vector3.ZERO
		_body_t = KEEP_BODY
		collision_mask = 0
		for cs in find_children("*", "CollisionShape3D", false, false):
			(cs as CollisionShape3D).set_deferred("disabled", true)      # a body is never in anyone's way
		var clip_len := _play_once(String(spec["die_clip"]), 0.1)
		if clip_len <= 0.0 and _body != null:
			clip_len = _play_once("Fall down", 0.1)
		if clip_len <= 0.0:
			_topple = true                        # no death clip in this model: it tips over instead of snapping
		_harvest = Interactable.new()
		_harvest.prompt = "Collect from " + String(spec["label"]).to_lower()
		_harvest.position = Vector3(0, 0.5, 0)
		_harvest.on_interact = _harvested
		add_child(_harvest)

	func _harvested(_p: Player) -> void:
		host.harvested(self)
		_remove()

	func _remove() -> void:
		host.gone(self)
		queue_free()

	# ------------------------------------------------------------------ the brain
	func _can_threat() -> bool:
		return player != null and not player.dead and not TwWildlife.story_safe(player.global_position)

	func _move(dir: Vector3, speed: float, delta: float, face_dir := Vector3.ZERO) -> void:
		var d := _flat(dir)
		if d.length() > 0.01 and speed > 0.0:
			d = _steer(d.normalized())
		var h := d * speed
		if speed > 0.0 and bool(spec["swarm"]):
			h += _separation() * 1.6              # a swarm spreads out instead of piling onto one spot
		velocity.x = h.x
		velocity.z = h.z
		velocity.y = velocity.y - 14.0 * delta if not is_on_floor() else -1.0
		move_and_slide()
		var fd := _flat(face_dir) if face_dir != Vector3.ZERO else d
		if fd.length() > 0.01:
			rotation.y = lerp_angle(rotation.y, atan2(fd.x, fd.z), minf(8.0 * delta, 1.0))

	func _separation() -> Vector3:
		var push := Vector3.ZERO
		for o in get_tree().get_nodes_in_group(key):
			if o == self:
				continue
			var off: Vector3 = _flat(global_position - (o as Node3D).global_position)
			var dd := off.length()
			if dd < 1.3:
				push += off.normalized() * (1.3 - dd) if dd > 0.01 else Vector3(randf() - 0.5, 0.0, randf() - 0.5)
		return push

	# The shape bullets test against: the body, not the wings, and it follows the picture up when it flies.
	func hit_box() -> AABB:
		var sz: Vector3 = spec["size"]
		var lift: float = model.position.y if model != null else 0.0
		return AABB(Vector3(-sz.x * 0.75, lift, -sz.z * 0.75), Vector3(sz.x * 1.5, sz.y * 1.1, sz.z * 1.5))

	func _face_player(delta: float) -> void:
		var to := _flat(player.global_position - global_position)
		if to.length() > 0.01:
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(4.0 * delta, 1.0))

	# Night Minsects are gone in daylight: hidden, not hittable, not attacking. They come back at sunset on a fresh spot.
	func _sleep() -> void:
		_dormant = true
		_air = 0.0
		_flying = false
		if model != null:
			model.position.y = 0.0
		visible = false
		collision_layer = 0
		remove_from_group("wildlife")
		angry = false
		_npc = null
		_state = "idle"
		velocity = Vector3.ZERO
		if _body != null:
			_body.active = false
		if _face != null:
			_face.active = false

	func _wake(delta: float) -> void:
		_wake_t -= delta
		if _wake_t > 0.0:
			return
		_wake_t = 3.0
		var spot: Vector3 = host._free_spot(key, zone, 45.0, spec)
		if spot == Vector3.INF:
			return
		global_position = spot + Vector3(0, 0.1, 0)
		velocity = Vector3.ZERO
		hp = max_hp
		_dormant = false
		_active = true
		collision_layer = 4
		add_to_group("wildlife")
		visible = true
		_t = randf_range(0.5, 2.0)
		if _body != null:
			_body.active = true
		if _face != null:
			_face.active = true

	func _physics_process(delta: float) -> void:
		if not alive:
			_body_t -= delta
			if _topple:
				model.rotation.z = move_toward(model.rotation.z, PI * 0.5, delta * 3.5)
			_ground(delta)
			if _body_t <= 0.0:
				_remove()
			return
		if night_only:
			var day: bool = host.is_day()
			if day and not _dormant and (player == null or global_position.distance_to(player.global_position) > 45.0):
				_sleep()
			elif not day and _dormant:
				_wake(delta)
			if _dormant:
				return
		_check -= delta
		if _check <= 0.0:
			_check = 0.5
			var far := player != null and global_position.distance_to(player.global_position) > ACTIVE_RADIUS
			if far == _active:
				_active = not far
				visible = _active
				if _body != null:
					_body.active = _active
				if _face != null:
					_face.active = _active
			if _active and player != null:
				visible = global_position.distance_to(player.global_position) < SHOW_RADIUS
		if not _active:
			return
		_cool = maxf(_cool - delta, 0.0)
		_hurt_t = maxf(_hurt_t - delta, 0.0)
		var ft := FT
		var to_p := Vector3.ZERO
		var dist := 1e9
		if player != null:
			to_p = _flat(player.global_position - global_position)
			dist = to_p.length()
		var threat := _can_threat()
		var zone_gap := _flat(global_position - _zone_centre()).length() - _zone_radius()
		var run := float(spec["run"]) * ft
		_ground_t = maxf(_ground_t - delta, 0.0)
		_swarm_cd = maxf(_swarm_cd - delta, 0.0)
		if spec.has("fly") and _air > 0.3 and (_state == "chase" or _state == "attack" or _state == "swarm"):
			run = float(spec["fly"]) * ft          # in the air they are faster than they run
		# a person who comes inside the defend ring is attacked too (people can die: Npc.creature_hit)
		_scan_t -= delta
		if _scan_t <= 0.0:
			_scan_t = 0.5
			if _npc != null and (not is_instance_valid(_npc) or _npc.gone or _npc.in_talk or _npc.riding != null):
				_npc = null
				if not angry and _state == "chase":
					_state = "idle"
					_t = 2.0
			if _npc == null and not angry and (_state == "idle" or _state == "walk" or _state == "watch" or _state == "warn" or _state == "backoff"):
				var best := float(spec["defend"]) * ft
				for o in get_tree().get_nodes_in_group("npc"):
					var pn := o as Npc
					if pn == null or pn.gone or pn.in_talk or pn.riding != null:
						continue
					var dn := _flat(pn.global_position - global_position).length()
					if dn <= best:
						best = dn
						_npc = pn
				if _npc != null:
					_state = "chase"
					if bool(spec["swarm"]):
						for o in get_tree().get_nodes_in_group(key):
							var mo := o as Monster
							if mo != null and mo.alive and mo._npc == null and mo.global_position.distance_to(global_position) < 60.0:
								mo._npc = _npc
		if angry:
			_npc = null                         # the player comes first
		var foe_to := to_p
		var foe_d := dist
		if _npc != null:
			foe_to = _flat(_npc.global_position - global_position)
			foe_d = foe_to.length()
		# the player left, died or reached a safe place: it calms down and goes home
		if angry and not threat:
			angry = false
			_state = "return"
		# too far from home: it gives up the chase
		if (angry or _npc != null) and zone_gap > CHASE_PAST * ft:
			angry = false
			_npc = null
			_state = "return"
		if not threat and (_state == "watch" or _state == "warn"):
			_state = "idle"
			_t = 1.0
		# stepping into the defend ring is the same as hitting it
		if threat and not angry and dist <= float(spec["defend"]) * ft and _state != "return":
			angry = true
		if angry and _state != "attack" and _state != "chase" and _state != "swarm":
			_state = "chase"
		if not angry and threat and _npc == null and _state != "return" and _state != "backoff" and _state != "attack" and _state != "chase":
			if dist <= float(spec["warn"]) * ft and _cool <= 0.0:
				if _state != "warn":
					_state = "warn"
					_warn_t = 0.0
					_play_once(String(spec["warn_clip"]), 0.15)
			elif dist <= float(spec["watch"]) * ft and _state != "warn":
				_state = "watch"
			elif _state == "watch":
				_state = "idle"
				_t = 1.0
			elif _state == "warn" and dist > float(spec["warn"]) * ft * 1.2:
				_state = "idle"
				_t = 1.0
		var hurt_k := 0.3 if _hurt_t > 0.0 else 1.0
		match _state:
			"idle":
				_move(Vector3.ZERO, 0.0, delta)
				# a horde grazes: head down, still, for a while
				_play("Crouch_ still" if spec.has("horde") and _graze and _body != null and _body.has_animation("Crouch_ still") else "Idle")
				_t -= delta
				if _t <= 0.0:
					_pick_target()
					_state = "walk"
					if spec.has("horde"):
						_graze = randf() < 0.55
						if randf() < 0.3:
							_state = "hop"
							_hop_t = 0.0
							var hd := _flat(_target - global_position)
							var hmax := randf_range(float(spec["fly_min"]), float(spec["fly_max"])) * FT
							if hd.length() > hmax:
								_target = global_position + hd.normalized() * hmax          # a flight is never more than 20 to 30 ft
			"hop":
				# a short flight to a new feeding spot: lifts off, glides over, settles
				var th := _flat(_target - global_position)
				if th.length() < 2.0 or _hop_t > 7.0:
					_state = "idle"
					_t = randf_range(3.0, 8.0)
					_hop_t = 0.0
					_move(Vector3.ZERO, 0.0, delta)
				else:
					_hop_t += delta
					_move(th, float(spec["fly"]) * ft * 0.55, delta)
					_play("Run")
			"walk":
				var tt := _flat(_target - global_position)
				if tt.length() < 1.5:
					_state = "idle"
					_t = randf_range(2.0, 6.0)
					_move(Vector3.ZERO, 0.0, delta)
				else:
					_move(tt, WANDER_SPEED, delta)
					_play("Walk")
			"watch":
				_move(Vector3.ZERO, 0.0, delta)
				_face_player(delta)
				_play("Idle")
			"warn":
				_move(Vector3.ZERO, 0.0, delta)
				_face_player(delta)
				_warn_t += delta
				if _warn_t > 4.0:
					# the display is over: it steps away from the player for a few seconds, then goes back to what it was doing
					_state = "backoff"
					_warn_t = 0.0
					_cool = 12.0
			"backoff":
				_warn_t += delta
				_move(-to_p, WANDER_SPEED * 1.5, delta, to_p)
				_play("Walk")
				if _warn_t > 3.0:
					_state = "idle"
					_t = 2.0
			"return":
				var back := _flat(_zone_centre() - global_position)
				if back.length() <= _zone_radius() * 0.8:
					_state = "idle"
					_t = 2.0
					hp = max_hp                     # home again: it has healed
					_look(String(spec.get("rest", "Face · Neutral")))
				else:
					_move(back, float(spec["walk"]) * ft * 0.5, delta)
					_play("Walk")
			"chase":
				if not angry and _npc == null:
					_state = "return"
				elif foe_d <= float(spec["reach"]):
					_begin_attack(foe_d)
				elif spec.has("fly") and _air > 0.3 and foe_d <= 3.2 and _swarm_cd <= 0.0:
					# it swarms the target in the air first: circles close for a moment before it strikes
					_state = "swarm"
					_swarm_t = randf_range(1.0, 2.0)
					_swarm_cd = 6.0
					_swarm_dir = 1.0 if randf() < 0.5 else -1.0
				else:
					_move(foe_to, run * hurt_k, delta)
					_play("Run")
					if spec.has("fly") and _air > 0.3 and foe_d > 3.2:
						_fly_left -= run * hurt_k * delta
						if _fly_left <= 0.0:
							_ground_t = 2.5                 # out of air: it lands and runs
			"swarm":
				if not angry and _npc == null:
					_state = "return"
				else:
					_swarm_t -= delta
					var around := foe_to.rotated(Vector3.UP, PI * 0.5 * _swarm_dir).normalized()
					var inward := foe_to.normalized() * clampf((foe_d - 1.5) * 0.8, -1.0, 1.0)
					_move(around + inward, float(spec["fly"]) * ft * 0.6, delta, foe_to)
					_play("Run")
					if _swarm_t <= 0.0:
						_state = "chase"
			"attack":
				_attack_step(delta, foe_to, foe_d)
		_ground(delta)
		_fly_step(delta)

	# Flight (Minsect): it lifts off while it chases, drops to biting height when it attacks and settles when it calms down.
	# The body stays on the ground for collision; only the picture rises, so hits and steering behave as before.
	func _fly_step(delta: float) -> void:
		if not spec.has("fly") or model == null:
			return
		var want := 0.0
		var h := float(spec["fly_h"]) * _hscale
		if _state == "hop" or _state == "swarm":
			want = h
		elif _state == "chase":
			if _ground_t <= 0.0:
				if _fly_left <= 0.0:
					_fly_left = randf_range(float(spec["fly_min"]), float(spec["fly_max"])) * FT
				want = h
		elif _state == "attack":
			want = h * 0.45
		var rate := 3.0 if want > _air else 1.5
		_air = move_toward(_air, want, rate * delta)
		var up := _air > 0.05
		if up != _flying:
			_flying = up
			_look("Wings · Flutter" if up else String(spec.get("rest", "Face · Neutral")))
		if up:
			model.position.y = _air + sin(float(Time.get_ticks_msec()) * 0.02 + float(get_instance_id() % 7)) * 0.06
		else:
			model.position.y = 0.0

	func _begin_attack(foe_d: float) -> void:
		_state = "attack"
		_atk_t = 0.0
		_atk_hit = false
		_atk_num += 1
		var close := foe_d < 1.8
		var clip := String(spec["attack2_clip"]) if close else String(spec["attack_clip"])
		if _body != null and not _body.has_animation(clip):
			clip = String(spec["attack_clip"])
		if _play_once(clip) <= 0.0 and _body != null:
			_play("Idle")

	func _attack_step(delta: float, to_p: Vector3, dist: float) -> void:
		_atk_t += delta
		var hit_at := float(spec["hit_at"])
		var lunge := float(spec["lunge"])
		if _atk_t < hit_at and lunge > 0.0 and dist > 1.4:
			_move(to_p, lunge, delta)           # the lunge carries it onto the player
		else:
			_move(Vector3.ZERO, 0.0, delta, to_p)
		if not _atk_hit and _atk_t >= hit_at:
			_atk_hit = true
			var close := dist < 1.8
			var dmg := float((spec["dmg"] as Array)[1 if close else 0]) * _Lv.damage_mult(key, lvl)
			if _npc != null and is_instance_valid(_npc) and not _npc.gone and dist <= float(spec["reach"]) * 0.8 + 0.8:
				_npc.creature_hit(dmg, global_position)
				if key == "dromak":
					TwSfx.play(self, "wolf_bite", global_position, 0.0, 0.7, 0.5)
				if _npc.gone:
					_npc = null
					_state = "idle"
					_t = 3.0
			elif _npc == null and player != null and not player.dead and dist <= float(spec["reach"]) * 0.8 + 0.8:
				player.take_damage(dmg, global_position)
				if key == "dromak":
					TwSfx.play(self, "wolf_bite", global_position, 0.0, 0.7, 0.5)
				if not player.dead and randf() < float(spec["knock"]) and not close:
					TwSfx.play(self, "wolf_knockdown", player.global_position, 0.0, 0.7, 1.0)
					TwRagdoll.knock_from(player, global_position, 3.5, 2.5)
		if _atk_t >= float(spec["gap"]) and _state == "attack":
			_state = "chase"
			_play("Idle", 0.15)

	# Stands on the ground and leans with the slope.
	func _ground(delta: float) -> void:
		if model == null:
			return
		var p := global_position
		var t = host.crater.terrain
		var f := global_transform.basis.z.normalized()
		var r := global_transform.basis.x.normalized()
		var d := 0.75
		var fy: float = t.height_at(p.x + f.x * d, p.z + f.z * d) - t.height_at(p.x - f.x * d, p.z - f.z * d)
		var ry: float = t.height_at(p.x + r.x * d, p.z + r.z * d) - t.height_at(p.x - r.x * d, p.z - r.z * d)
		var want := Basis.from_euler(Vector3(-atan2(fy, d * 2.0), 0.0, atan2(ry, d * 2.0)))
		_lean = _lean.slerp(want, clampf(delta * 3.0, 0.0, 1.0)).orthonormalized()
		model.transform.basis = _lean.scaled(model.transform.basis.get_scale())
