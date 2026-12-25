class_name TwNpcLife
extends Node
# Test World only: the five survivors have a day. In daylight each one walks between chores (Hollis tends the field, Brenna mends fences,
# Tobias works the pond, Wren checks the camp, Cade rests), now and then they gather at the middle of the camp and talk, in the evening they go
# home to their house gate and stay there, and Cade (the night lookout) keeps the watch at night instead. A person who sees a wolf or fox hunting
# close by runs home. They are never attacked by animals yet, and they stop for the player to talk. Shela is not touched.

const FT := 0.3048
const DAY_START := 4.5
const DAY_END := 13.5               # evening: everyone but Cade heads home (the sun sets at 14)

var crater: Crater
var main: Node
var player: Player
var _t := 0.0
var _folks: Dictionary = {}          # name -> {npc, home, stations, i, dwell, afraid, mode}

static func spawn(m: Node, c: Crater, p: Player) -> TwNpcLife:
	var l := TwNpcLife.new()
	l.main = m
	l.crater = c
	l.player = p
	m.add_child(l)
	return l

func _w(p_ft: Vector2) -> Vector3:
	var m := p_ft * FT
	return Vector3(m.x, crater.terrain.height_at(m.x, m.y), m.y)

func _ready() -> void:
	await get_tree().create_timer(2.0).timeout
	var s := WorldData.SURVIVORS_FT
	var meet := s + Vector2(0, 42)
	var fld := WorldData.FIELD_FT
	var gate_a := s + Vector2(-120, 112)      # just outside the south gate of each yard
	var gate_b := s + Vector2(0, 162)
	var gate_c := s + Vector2(120, 117)
	var pond := WorldData.POND_FT
	var plan := {
		"Hollis": {"home": gate_a, "st": [[fld + Vector2(-20, -78), "Interact", fld], [fld + Vector2(112, 0), "PickUp", fld], [meet + Vector2(-6, 0), "Talk", meet], [fld + Vector2(40, -78), "Crouch", fld]]},
		"Brenna": {"home": gate_b, "st": [[s + Vector2(0, 62), "Interact", s + Vector2(0, 80)], [s + Vector2(-120, 12), "PickUp", s + Vector2(-120, 30)], [meet + Vector2(6, 2), "Talk", meet], [s + Vector2(110, 18), "Interact", s + Vector2(110, 40)]]},
		"Wren": {"home": gate_c, "st": [[s + Vector2(70, 36), "Crouch", s + Vector2(70, 50)], [meet + Vector2(0, 7), "Talk", meet], [s + Vector2(-60, 30), "Interact", s + Vector2(-60, 45)]]},
		"Tobias": {"home": gate_a + Vector2(14, 0), "st": [[PondShape.shore_point(0.25, 18.0), "Interact", pond], [PondShape.shore_point(1.6, 18.0), "PickUp", pond], [PondShape.shore_point(3.0, 18.0), "Interact", pond], [meet + Vector2(-2, -6), "Talk", meet]]},
		"Cade": {"home": gate_b + Vector2(14, 0), "st": [[s + Vector2(0, -22), "Idle", s + Vector2(0, -200)], [s + Vector2(-90, -14), "Idle", s + Vector2(-90, -200)], [s + Vector2(90, -14), "Idle", s + Vector2(90, -200)]], "night": true},
	}
	if GameState.test_world_active:
		# Test World (ChatGPT chores spec): two more small chores each, at the places they already visit, with the clips they already have.
		# No hand props are attached (none exist yet); the animations do the work.
		(plan["Hollis"]["st"] as Array).append_array([[fld + Vector2(-20, -78), "Crouch", fld], [fld + Vector2(112, 0), "Interact", fld]])          # look over the crop rows, tend the field edge
		(plan["Brenna"]["st"] as Array).append_array([[s + Vector2(0, 62), "Crouch", s + Vector2(0, 80)], [s + Vector2(110, 18), "PickUp", s + Vector2(110, 40)]])      # check fence posts, sort repair supplies
		(plan["Tobias"]["st"] as Array).append_array([[PondShape.shore_point(0.25, 18.0), "Crouch", pond], [PondShape.shore_point(3.0, 18.0), "PickUp", pond]])      # inspect the bank, pick up debris
		(plan["Wren"]["st"] as Array).append_array([[s + Vector2(70, 36), "Interact", s + Vector2(70, 50)], [s + Vector2(-60, 30), "PickUp", s + Vector2(-60, 45)]])      # check supplies, tidy the walkway
		(plan["Cade"]["st"] as Array).append_array([[s + Vector2(0, -22), "Interact", s + Vector2(0, -200)], [s + Vector2(-90, -14), "Interact", s + Vector2(-90, -200)]])      # check the post equipment
	for n in crater.survivors:
		var npc := n as Npc
		if npc == null or not plan.has(npc.npc_name):
			continue
		var d: Dictionary = plan[npc.npc_name]
		_folks[npc.npc_name] = {"npc": npc, "home": d["home"], "st": d["st"], "i": -1, "dwell": randf_range(1.0, 8.0), "afraid": 0.0, "night": bool(d.get("night", false)), "where": ""}
		npc.life_on = true
		npc.life_goal = npc.global_position

func _is_day() -> bool:
	var h: float = main.hour
	return h >= DAY_START and h < DAY_END

func _process(delta: float) -> void:
	_t += delta
	for k in _folks:
		var f: Dictionary = _folks[k]
		var npc: Npc = f["npc"]
		if npc == null or not is_instance_valid(npc) or npc.gone or npc.hostile or npc.fleeing:
			continue
		if npc.in_talk or npc.riding != null or npc.ride_to != null or npc.follow_target != null:
			continue
		f["afraid"] = maxf(float(f["afraid"]) - delta, 0.0)
		if int(_t * 2.0) != int((_t - delta) * 2.0):
			_scan(f, npc)
		if float(f["afraid"]) > 0.0:
			_go_home(f, npc, 4.8, "Idle")
			continue
		var awake_now: bool = _is_day() != bool(f["night"])      # Cade is the other way round
		if not awake_now:
			_go_home(f, npc, 1.5, "Idle")
			continue
		f["where"] = ""
		npc.life_speed = 1.3
		if npc.life_arrived:
			f["dwell"] = float(f["dwell"]) - delta
			if float(f["dwell"]) <= 0.0:
				_next(f, npc)
		elif float(f["dwell"]) <= 0.0 or f["i"] < 0:
			_next(f, npc)

func _go_home(f: Dictionary, npc: Npc, speed: float, clip: String) -> void:
	var home := _w(f["home"])
	if f["where"] != "home" or npc.life_goal.distance_to(home) > 0.5:
		f["where"] = "home"
		f["i"] = -1
		npc.life_goal = home
		npc.life_face = home + Vector3(0, 0, 20.0)
		npc.life_clip = clip
		f["dwell"] = 0.0
	npc.life_speed = speed

func _next(f: Dictionary, npc: Npc) -> void:
	var st: Array = f["st"]
	var i := int(f["i"])
	var j := randi() % st.size()
	if st.size() > 1 and j == i:
		j = (j + 1) % st.size()
	f["i"] = j
	var s: Array = st[j]
	npc.life_goal = _w(s[0])
	npc.life_face = _w(s[2])
	npc.life_clip = String(s[1])
	f["dwell"] = randf_range(25.0, 55.0) if String(s[1]) != "Talk" else randf_range(15.0, 30.0)

# Wolves and foxes that are hunting close by send a person running home.
func _scan(f: Dictionary, npc: Npc) -> void:
	for a in get_tree().get_nodes_in_group("predator"):
		var an := a as Node3D
		if an == null or not an.visible:
			continue
		var sp = an.get("spec")
		if sp == null or not bool((sp as Dictionary).get("fights", false)):
			continue                       # only wolves frighten people
		if an.global_position.distance_to(npc.global_position) < 26.0:
			f["afraid"] = 12.0
			return
