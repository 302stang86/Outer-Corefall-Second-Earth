class_name TwWildlife
extends Node
# Test World only: wild and stray animals for the first crater. They wander inside large, overlapping zones (rabbits and deer away from the
# houses, stray dogs and cats near them), run from the player (and run sooner from a quad), are stopped by buildings, fences, the pond and
# the crater wall, can be hit with the player's weapon, can be harvested for raw meat (rabbits and deer), and come back five real
# minutes after they are gone. Animals far from the player are frozen and hidden so they cost nothing.
# Counts follow the approved plan (6 deer, 10 rabbits, 4 stray dogs, 4 cats, 3 foxes, 2 wolves). Foxes hunt rabbits and keep away from people;
# wolves hunt rabbits and deer and attack the player who comes close. A predator that kills rests for five real minutes before it hunts
# again, and a wolf that has bitten a few times backs off. A wolf also knocks down a survivor who comes near (never hurts them) and then backs off.

const _Sfx = preload("res://scripts/tw_sfx.gd")
const FT := 0.3048
# Experience for a kill the player caused (Mitchell: more for harder animals, none for the harmless ones).
const XP := {"rabbit": 0, "deer": 4, "dog": 0, "cat": 0, "fox": 3, "wolf": 20}
const RESPAWN := 300.0               # real seconds
const KEEP_BODY := 180.0             # a kill stays visible this long if nobody harvests it
const ACTIVE_RADIUS := 150.0         # metres: farther than this an animal is frozen and hidden

# model, how many, zone centres (feet) with radius (feet), size, walk and run speed, how close the player gets before it runs (metres),
# hit points, raw meat from a harvest, running clip
const _CemPlan = preload("res://scripts/tw_cemetery_plan.gd")
const _Lv = preload("res://scripts/tw_monster_levels.gd")
const SPECIES := {
	"rabbit": {"n": 10, "scale": 0.6, "walk": 0.9, "run": 6.5, "flee": 11.0, "hp": 6.0, "meat": 1, "clip": "Hop", "run_clip": "Hop", "cap": [0.16, 0.4],
		"zones": [[Vector2(-600, 300), 420.0], [Vector2(450, 0), 420.0], [Vector2(-300, -350), 380.0], [Vector2(200, 500), 300.0]]},
	"deer": {"n": 6, "scale": 0.85, "walk": 1.3, "run": 9.0, "flee": 26.0, "hp": 30.0, "meat": 3, "clip": "Walk", "run_clip": "Run", "cap": [0.4, 1.4],
		"zones": [[Vector2(-700, -150), 480.0], [Vector2(600, -300), 480.0], [Vector2(0, -800), 420.0], [Vector2(-300, 100), 350.0]]},
	"dog": {"n": 4, "scale": 0.55, "walk": 1.4, "run": 6.5, "flee": 6.0, "hp": 20.0, "meat": 0, "clip": "Walk", "run_clip": "Run", "cap": [0.3, 0.8],
		"zones": [[Vector2(-100, 950), 260.0], [Vector2(450, 950), 260.0]]},
	"cat": {"n": 4, "scale": 0.3, "walk": 1.0, "run": 6.0, "flee": 8.0, "hp": 8.0, "meat": 0, "clip": "Walk", "run_clip": "Run", "cap": [0.2, 0.5],
		"zones": [[Vector2(-250, 1000), 200.0], [Vector2(500, 930), 220.0], [Vector2(150, 1050), 220.0]]},
	"fox": {"n": 3, "scale": 0.32, "walk": 1.2, "run": 7.5, "flee": 14.0, "hp": 14.0, "meat": 0, "clip": "Walk", "run_clip": "Run", "cap": [0.2, 0.5],
		"prey": ["rabbit"], "hunt": 20.0, "zones": [[Vector2(-500, 0), 500.0], [Vector2(500, -200), 500.0], [Vector2(0, -600), 450.0]]},
	"wolf": {"n": 2, "scale": 0.62, "walk": 1.4, "run": 8.0, "flee": 0.0, "hp": 45.0, "meat": 0, "clip": "Walk", "run_clip": "Run", "cap": [0.35, 1.0],
		"prey": ["rabbit", "deer"], "hunt": 32.0, "aggro": 22.0, "bite": 9.0, "fights": true, "zones": [[Vector2(-680, -250), 300.0], [Vector2(720, -300), 260.0]]},
}

var crater: Crater
var player: Player
var main: Node
var _animals: Array = []
var _respawn: Array = []             # [time left, species, zone index]
var _rng := RandomNumberGenerator.new()

# Story ground where wolves never go for the player: the crash site and its trail, Shela's farm, the survivors' camp, the shed and the main road between them.
static func story_safe(p: Vector3) -> bool:
	var f := Vector2(p.x, p.z) / FT
	if _CemPlan.inside(f, 25.0):      # the cemetery is a quiet place: wolves never go for the player there
		return true
	for k in [Vector2(100, -1350), Vector2(-200, 1050), Vector2(500, 900), Vector2(60, 1050), Vector2(-350, 960)]:
		if f.distance_to(k) < 330.0:
			return true
	return absf(f.x - 40.0) < 170.0 and f.y > -1450.0 and f.y < 1150.0

static func spawn(m: Node, c: Crater, p: Player) -> TwWildlife:
	var w := TwWildlife.new()
	w.main = m
	w.crater = c
	w.player = p
	m.add_child(w)
	return w

func _ready() -> void:
	_rng.randomize()
	await get_tree().create_timer(1.5).timeout        # the ground and buildings must exist in the physics world before animals are placed
	for key in SPECIES:
		var sp: Dictionary = SPECIES[key]
		if key == "wolf" and not GameState.test_play:
			continue            # Mitchell: a crater has wolves or foxes, never both. The first crater keeps its foxes (the Test World keeps both)
		for i in int(sp["n"]):
			_make(key, i % (sp["zones"] as Array).size(), true)

func _process(delta: float) -> void:
	for r in _respawn.duplicate():
		r[0] -= delta
		if r[0] <= 0.0:
			var spot := _free_spot(r[1], r[2], 40.0 if not SPECIES[r[1]].has("prey") else 90.0)
			if spot != Vector3.INF:
				_respawn.erase(r)
				_make(r[1], r[2], false, spot)
			else:
				r[0] = 5.0
	_animals = _animals.filter(func(a): return is_instance_valid(a))

# Picks a dry, open, ground-level spot inside a zone: not in the pond, not inside a building, and at least min_player metres from the player.
func _free_spot(key: String, zi: int, min_player: float) -> Vector3:
	var sp: Dictionary = SPECIES[key]
	var z: Array = (sp["zones"] as Array)[zi]
	var space := (crater.get_world_3d() as World3D).direct_space_state
	for _t in 24:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * float(z[1])
		var pf: Vector2 = (z[0] as Vector2) + Vector2.from_angle(a) * r
		if not TwWildlife.walkable(pf):
			continue
		var p := Vector3(pf.x * FT, 0.0, pf.y * FT)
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
			continue                                  # something built is here (roof, fence, prop)
		p.y = (hit["position"] as Vector3).y
		return p
	return Vector3.INF

# True where an animal may stand: on the crater floor, away from the wall, and out of the pond.
static func walkable(p_ft: Vector2) -> bool:
	if p_ft.length() > WorldData.FLOOR_RADIUS_FT - 90.0:
		return false
	return PondShape.n(p_ft) > 1.12

func _make(key: String, zi: int, first: bool, at: Vector3 = Vector3.INF) -> void:
	var far := 90.0 if sp_has_prey(key) else (25.0 if not first else 15.0)
	var p := at if at != Vector3.INF else _free_spot(key, zi, far)
	if p == Vector3.INF:
		_respawn.append([5.0, key, zi])
		return
	var a := Animal.new()
	a.key = key
	a.zone = zi
	a.spec = SPECIES[key]
	if _Lv.ANIMALS.has(key):
		a.lvl = _Lv.roll(str(main.crater_id), key, _rng)
	a.wild = self
	a.player = player
	a.position = p + Vector3(0, 0.1, 0)
	main.add_child(a)
	_animals.append(a)

func sp_has_prey(key: String) -> bool:
	return (SPECIES[key] as Dictionary).has("prey")

func gone(a: Animal) -> void:
	_respawn.append([RESPAWN, a.key, a.zone])

func harvested(a: Animal) -> void:
	var n: int = int(a.spec["meat"])
	if n > 0:
		main.inventory["meat"] = int(main.inventory.get("meat", 0)) + n
		main._say("Harvested: raw meat x%d" % n, 3.5)
		main._refresh_slots()

# ---------------------------------------------------------------------------------------------------------------------------------
class Animal extends CharacterBody3D:
	var key := "rabbit"
	var zone := 0
	var spec: Dictionary = {}
	var wild: TwWildlife
	var player: Player
	var alive := true
	var hp := 10.0
	var lvl := 0                            # fox and wolf level (tw_monster_levels.gd); 0 = this animal has no level
	var max_hp := 10.0
	var _tag: Label3D
	var _tag_t := 0.0
	var model: Node3D
	var _state := "idle"                    # idle, walk, flee
	var _t := 1.0
	var _dir := Vector3.FORWARD
	var _target := Vector3.ZERO
	var _flee_t := 0.0
	var _turn_cd := 0.0
	var _check := 0.0
	var _active := true
	var _body_t := 0.0
	var _clip := ""
	var _harvest: Interactable
	var _ap: AnimationPlayer
	var _react := 0                       # Test World: 0 none, 1 flinch, 2 stagger, 3 side fall (ChatGPT animal reaction spec, simple first version)
	var _react_t := 0.0
	var _react_dur := 1.0
	var _react_side := 1.0
	var _cool_until := 0.0                  # predators: msec timestamp before which they do not hunt
	var _prey: Node3D = null                # what a hunting predator is after (an animal, or the player)
	var _bites := 0
	var _bite_t := 0.0
	var _pred_pos := Vector3.INF            # nearest predator that scares this animal
	var _pred_t := 0.0

	func _ready() -> void:
		add_to_group("wildlife")
		if spec.has("prey"):
			add_to_group("predator")
		collision_layer = 4          # the player never collides with animals; they still stand on and are stopped by layer 1
		collision_mask = 1
		floor_snap_length = 0.7
		floor_max_angle = deg_to_rad(50.0)
		max_hp = float(spec["hp"]) * (_Lv.health_mult(key, lvl) if lvl > 0 else 1.0)
		hp = max_hp
		var cap := CapsuleShape3D.new()
		cap.radius = float((spec["cap"] as Array)[0])
		cap.height = float((spec["cap"] as Array)[1])
		var cs := CollisionShape3D.new()
		cs.shape = cap
		cs.position.y = cap.height * 0.5
		add_child(cs)
		model = ModelUtil.spawn(key, true)
		if model == null:
			model = ModelUtil.placeholder(Color(0.6, 0.55, 0.45))
		model.scale = Vector3.ONE * float(spec["scale"])
		add_child(model)
		if lvl > 0:
			_make_tag()
		if GameState.test_world_active and (key == "fox" or key == "wolf"):
			_paint_coat(model)      # Test World: painted palette for the fox and wolf (ChatGPT painted fur spec)
		var ap := ModelUtil.find_player(model) as AnimationPlayer
		_ap = ap
		if ap != null:
			for c in ap.get_animation_list():
				var an := ap.get_animation(c)
				var k := String(c).to_lower()
				if an != null and (k == "idle" or k == "walk" or k == "run" or k == "hop"):
					an.loop_mode = Animation.LOOP_LINEAR
		rotation.y = randf() * TAU
		_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		_t = randf_range(0.5, 4.0)
		_play("Idle")

	func _play(c: String) -> void:
		if c == _clip:
			return
		_clip = c
		ModelUtil.play(model, c)

	func _flat(v: Vector3) -> Vector3:
		return Vector3(v.x, 0.0, v.z)

	# Something an animal must not walk into: the pond, the crater wall, or open air past the edge.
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
			if TwWildlife.walkable(pf):
				_target = Vector3(pf.x * TwWildlife.FT, 0.0, pf.y * TwWildlife.FT)
				return
		_target = global_position

	# A hit that does not kill: a quick flinch, a stagger, or a fall onto one side and back up. Only the picture of the animal moves
	# (the body and the animal's brain are untouched), so nothing can get stuck.
	func _react_pose() -> void:
		var u := 1.0 - clampf(_react_t / maxf(_react_dur, 0.01), 0.0, 1.0)
		var sc := float(spec["scale"])
		match _react:
			1:
				model.position.y = 0.08 * sc * sin(u * PI)
				model.rotation.x = -0.12 * sin(u * PI)
			2:
				model.rotation.z = _react_side * 0.22 * sin(u * PI * 3.0) * (1.0 - u)
				model.rotation.x = 0.1 * sin(u * PI * 2.0)
			3:
				# down in the first 15 percent, lying until 70 percent, then back up
				var k := smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.7, 1.0, u))
				model.rotation.z = _react_side * 1.2 * k
				model.position.y = 0.18 * sc * k
				model.position.x = _react_side * -0.1 * sc * k

	func _bite_dmg() -> float:
		return float(spec.get("bite", 8.0)) * (_Lv.damage_mult(key, lvl) if lvl > 0 else 1.0)

	func _make_tag() -> void:
		_tag = Label3D.new()
		_tag.text = "%s  Lv %d" % [key.capitalize(), lvl]
		_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_tag.pixel_size = 0.004
		_tag.font_size = 40
		_tag.outline_size = 10
		_tag.position = Vector3(0, float((spec["cap"] as Array)[1]) + 0.5, 0)
		_tag.modulate = _Lv.tag_color(lvl, int(wild.main.level))
		add_child(_tag)

	func _process(delta: float) -> void:
		if _tag == null:
			return
		_tag_t -= delta
		if _tag_t <= 0.0:
			_tag_t = 0.5
			_tag.modulate = _Lv.tag_color(lvl, int(wild.main.level))
			_tag.visible = alive and global_position.distance_to(player.global_position) < 40.0

	func take_hit(amount: float, from: Vector3) -> void:
		if not alive:
			return
		hp -= amount
		if key == "fox" and hp > 0.0:
			_Sfx.play(self, "fox_hit_yelp", global_position, -2.0, 1.15, 0.6)
		_dir = _flat(global_position - from).normalized()
		if hp > 0.0 and GameState.test_world_active and _react < 3:
			var ratio := amount / maxf(max_hp, 1.0)
			_react = 3 if ratio >= 0.5 else (2 if ratio >= 0.2 else 1)
			_react_dur = [0.0, 0.35, 0.8, 2.4][_react]
			_react_t = _react_dur
			var side := global_transform.basis.x.dot(_flat(global_position - from))
			_react_side = 1.0 if side >= 0.0 else -1.0
		if hp <= 0.0:
			_die()
		elif bool(spec.get("fights", false)) and player != null and not player.dead:
			_prey = player                       # a wolf that is hit fights back
			_state = "hunt"
			_cool_until = 0.0
		else:
			_state = "flee"
			_flee_t = 6.0

	func shove(v: Vector3) -> void:
		if alive:
			move_and_collide(v)

	func _die() -> void:
		alive = false
		if player != null and player.credit and int(XP.get(key, 0)) > 0:
			wild.main.add_xp(roundi(float(XP[key]) * (_Lv.xp_mult(key, lvl) if lvl > 0 else 1.0)))
		remove_from_group("wildlife")
		add_to_group("wildlife_dead")
		collision_layer = 0
		velocity = Vector3.ZERO
		_play("Idle")
		var ap := ModelUtil.find_player(model) as AnimationPlayer
		if ap != null:
			ap.pause()
		model.rotation.z = PI * 0.5
		model.position.y = 0.12 * float(spec["scale"]) + float((spec["cap"] as Array)[0]) * 0.5
		_body_t = TwWildlife.KEEP_BODY
		if int(spec["meat"]) > 0:
			_harvest = Interactable.new()
			_harvest.prompt = "Harvest " + key
			_harvest.position = Vector3(0, 0.5, 0)
			_harvest.on_interact = _harvested
			add_child(_harvest)

	func _harvested(_p: Player) -> void:
		wild.harvested(self)
		_remove()

	func _remove() -> void:
		wild.gone(self)
		queue_free()

	# Runs twice a second: a hungry predator picks something to chase, and prey notices a predator close by.
	func _paint_coat(root: Node) -> void:
		var sh := load("res://shaders/tw_animal_coat.gdshader") as Shader
		if sh == null:
			return
		var m := ShaderMaterial.new()
		m.shader = sh
		if key == "wolf":
			m.set_shader_parameter("c0", Vector3(0.0423, 0.0452, 0.0382))      # 3A3C37 darkest guard hair
			m.set_shader_parameter("c1", Vector3(0.0908, 0.0953, 0.0802))      # 555750 back and saddle
			m.set_shader_parameter("c2", Vector3(0.2195, 0.2086, 0.1714))      # 817E73 base coat
			m.set_shader_parameter("c3", Vector3(0.4179, 0.3813, 0.2961))      # ADA694 neck and flank highlights
			m.set_shader_parameter("stops", Vector4(0.05, 0.125, 0.22, 0.34))
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = m

	func _look_around() -> void:
		var now := Time.get_ticks_msec()
		if spec.has("prey"):
			if _state == "hunt" or float(now) < _cool_until:
				return
			var best: Node3D = null
			var bd := float(spec["hunt"])
			for a in get_tree().get_nodes_in_group("wildlife"):
				var an := a as Animal
				if an == null or an == self or not an.alive or not (spec["prey"] as Array).has(an.key):
					continue
				var d := global_position.distance_to(an.global_position)
				if d < bd:
					bd = d
					best = an
			if spec.has("aggro") and player != null and not player.dead and not TwWildlife.story_safe(player.global_position):
				var dp := global_position.distance_to(player.global_position)
				if dp < float(spec["aggro"]) and dp < bd:
					bd = dp
					best = player
			if spec.has("aggro"):
				for o in get_tree().get_nodes_in_group("npc"):
					var pn := o as Npc
					if pn == null or pn.gone or pn.riding != null or not pn.life_on or TwWildlife.story_safe(pn.global_position):
						continue
					var dn := global_position.distance_to(pn.global_position)
					if dn < float(spec["aggro"]) and dn < bd:
						bd = dn
						best = pn
			if best != null:
				_prey = best
				_state = "hunt"
				_bites = 0
		else:
			var rr := float(spec["flee"]) * 1.2
			for a in get_tree().get_nodes_in_group("predator"):
				var an := a as Animal
				if an != null and an.alive and global_position.distance_to(an.global_position) < rr:
					_pred_pos = an.global_position
					_pred_t = 1.0
					break

	# One step of a hunt; returns the speed to move at.
	func _hunt_step(delta: float) -> float:
		if _prey == null or not is_instance_valid(_prey) or float(Time.get_ticks_msec()) < _cool_until:
			_state = "idle"
			_t = 2.0
			return 0.0
		var pn := _prey as Npc
		if pn != null and (pn.gone or pn.riding != null):
			_state = "idle"
			_t = 2.0
			_prey = null
			return 0.0
		var an := _prey as Animal
		if an != null and not an.alive:
			_state = "idle"
			_t = 2.0
			return 0.0
		if _prey == player and player.dead:
			_state = "idle"
			_t = 4.0
			return 0.0
		var to := _flat(_prey.global_position - global_position)
		var d := to.length()
		if d > float(spec.get("hunt", 30.0)) * 1.6:
			_state = "idle"                      # lost it
			_t = 3.0
			_prey = null
			return 0.0
		if _prey == player and spec.has("aggro"):
			# Mitchell: a chase ends once the hunter is 150 ft past the edge of its own wander zone; it walks back and rests a while
			var zn: Array = (spec["zones"] as Array)[zone]
			var out := Vector2(global_position.x, global_position.z).distance_to((zn[0] as Vector2) * FT) - float(zn[1]) * FT
			if out > 150.0 * FT:
				_state = "idle"
				_t = 3.0
				_prey = null
				_cool_until = float(Time.get_ticks_msec()) + 30000.0
				return 0.0
		_dir = _steer(to.normalized()) if d > 0.01 else _dir
		if d < 1.5:
			if an != null:
				an.take_hit(999.0, global_position)          # caught it: the kill stays where it fell, and the predator rests
				_cool_until = float(Time.get_ticks_msec()) + 300000.0
				_state = "idle"
				_t = 8.0
				_prey = null
				return 0.0
			if pn != null:
				# a person can be bitten and killed (they come back home after 10 real minutes); some bites knock them down
				_bite_t -= delta
				if _bite_t <= 0.0:
					_bite_t = 1.2
					pn.creature_hit(_bite_dmg(), global_position)
					_Sfx.play(self, "wolf_bite", pn.global_position, 0.0, 0.9, 0.5)
					if not pn.gone and randf() < 0.4:
						TwRagdoll.knock_npc(pn, _flat(pn.global_position - global_position).normalized() * 3.5 + Vector3(0, 2.5, 0))
					_bites += 1
					if pn.gone or _bites >= 8:
						_cool_until = float(Time.get_ticks_msec()) + (300000.0 if pn.gone else 90000.0)
						_bites = 0
						_state = "idle"
						_t = 6.0
						_prey = null
				return 0.0
			_bite_t -= delta
			if _bite_t <= 0.0:
				_bite_t = 1.2
				player.take_damage(_bite_dmg(), global_position)
				_Sfx.play(self, "wolf_bite", global_position, 0.0, 0.9, 0.5)
				if not player.dead and randf() < 0.4:
					_Sfx.play(self, "wolf_knockdown", player.global_position, 0.0, 0.85, 1.0)
					TwRagdoll.knock_from(player, global_position, 3.5, 2.5)      # Test World: some bites knock the player down
				_bites += 1
				if _bites >= 8:
					_bites = 0
					_cool_until = float(Time.get_ticks_msec()) + 90000.0
					_state = "idle"
					_t = 6.0
					_prey = null
			return 0.0
		return float(spec["run"])

	func _physics_process(delta: float) -> void:
		if not alive:
			_body_t -= delta
			if _body_t <= 0.0:
				_remove()
			return
		_check -= delta
		if _check <= 0.0:
			_check = 0.5
			var far := player != null and global_position.distance_to(player.global_position) > TwWildlife.ACTIVE_RADIUS
			if far == _active:
				_active = not far
				visible = _active
				if _ap != null:
					_ap.active = _active          # a far animal does not even animate
		if not _active:
			return
		if _check == 0.5:
			_look_around()
		var react_k := 1.0
		if _react > 0:
			_react_t -= delta
			_react_pose()
			if _react_t <= 0.0:
				_react = 0
				model.rotation = Vector3.ZERO
				model.position = Vector3.ZERO
			elif _react == 3:
				velocity.x = 0.0
				velocity.z = 0.0
				velocity.y = velocity.y - 14.0 * delta if not is_on_floor() else -1.0
				move_and_slide()
				_play("Idle")
				return
			elif _react == 2:
				react_k = 0.3
		var to_p := Vector3.ZERO
		var dist := 1e9
		if player != null:
			to_p = _flat(global_position - player.global_position)
			dist = to_p.length()
		var flee_r := float(spec["flee"]) * (1.8 if (player != null and player.riding != null) else 1.0)
		if _state != "hunt" and _pred_t > 0.0:
			_pred_t -= delta
			if _pred_pos != Vector3.INF:
				_state = "flee"
				_flee_t = 2.0
				_dir = _flat(global_position - _pred_pos).normalized()
				_pred_pos = Vector3.INF
		if _state != "hunt" and dist < flee_r and (key != "dog" and key != "cat" or dist < flee_r * 0.6 or (player != null and player.riding != null)):
			_state = "flee"
			_flee_t = 3.0
			_dir = to_p.normalized() if dist > 0.01 else _dir
		_turn_cd = maxf(_turn_cd - delta, 0.0)
		var speed := 0.0
		match _state:
			"idle":
				_t -= delta
				if _t <= 0.0:
					_pick_target()
					_state = "walk"
			"walk":
				var to_t := _flat(_target - global_position)
				if to_t.length() < 1.5:
					_state = "idle"
					_t = randf_range(2.0, 7.0)
				else:
					_dir = _steer(to_t.normalized())
					speed = float(spec["walk"])
			"hunt":
				speed = _hunt_step(delta)
			"flee":
				_flee_t -= delta
				_dir = _steer(_dir)
				speed = float(spec["run"])
				if _flee_t <= 0.0 and dist > flee_r * 1.3:
					_state = "idle"
					_t = randf_range(1.0, 3.0)
				elif _flee_t <= 0.0:
					_flee_t = 1.0
		if is_on_wall() and _turn_cd <= 0.0 and speed > 0.0:
			_dir = _dir.rotated(Vector3.UP, (1.0 if randf() < 0.5 else -1.0) * randf_range(1.0, 2.0))
			_turn_cd = 0.5
		var h := _dir * speed * react_k
		velocity.x = h.x
		velocity.z = h.z
		velocity.y = velocity.y - 14.0 * delta if not is_on_floor() else -1.0
		move_and_slide()
		if speed > 0.0:
			rotation.y = lerp_angle(rotation.y, atan2(_dir.x, _dir.z), minf(10.0 * delta, 1.0))
			_play(String(spec["run_clip"]) if (_state == "flee" or _state == "hunt") else String(spec["clip"]))
		else:
			_play("Idle")
