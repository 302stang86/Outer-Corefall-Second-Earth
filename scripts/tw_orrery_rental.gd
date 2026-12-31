extends Node
# Orrery Pit (Test World only): the e-bike rental at the Vehicle rental (building V1, Rhett Okafor) and the first-visit scene.
#
# First time the player lands in the Pit with Shela: she suggests renting a ride, hands over 25 GP2, walks to Rhett's counter and waits
# for the player to talk to him (a dialogue scene in data/dialogue/shela.json: "orrery_rental").
# Renting costs 25 GP2 and lasts until the player leaves the Pit; coming back starts the rental over (reset() is called on every crater change).
# Three e-bikes stand in front of the shop and can only be ridden while rented. Shela riding her own bike and the other parking points are not built yet.

const _Ebike = preload("res://scripts/tw_ebike.gd")
const FT := 0.3048
const PRICE := 25
const SHOP := "V1"
const BIKE_COLORS := ["orange", "blue", "white"]
const BIKE_A := [-36.0, -16.0, 4.0]      # feet from the middle of the shop's front wall: one in front of each garage door
const BIKE_D := -7.0                     # feet out from the front wall

var main
var pit
var rented := false
var bikes: Array = []
var _homes: Array[Vector3] = []
var _yaws: Array[float] = []
var _state := ""                         # "" | "leading" (Shela walking to the counter) | "waiting" (she stands at the counter)
var _tick := 0.0
var _replans := 0
var _goal := Vector3.ZERO
var _keeper_spot := Vector3.ZERO
var _ui: CanvasLayer
# Shela on a bike: "foot" (follows on foot), "toBike" (walking to the nearest free bike), "riding" (on a bike, following the player).
# The bike steers itself along the player's trail (tw_ebike.gd _ai); the rental puts her back 30 ft behind the player when she is over 100 ft away.
const CATCH_M := 30.0                    # 100 ft
const BEHIND_M := 9.0                    # 30 ft
var trail := {"pts": [], "first": 0}
var _tr_have := false
var _tr_last := Vector3.ZERO
var _rs := "foot"
var _sb = null                           # the bike Shela is riding or walking to
var _rt := 0.0
var _rpl := 0
var _last_pb = null
var _last_ridden = null                  # the last bike the player rode before the current one
var _pref = null                         # a bike the player just left: Shela takes it, she does not go looking for another

# Lets TwPath ask the Pit for ground height in world metres.
class _PitGround:
	extends RefCounted
	var pit
	func height_at(x: float, z: float) -> float:
		return float(pit.call("height_at", x - float(pit.position.x), z - float(pit.position.z)))

func setup(m, p) -> void:
	main = m
	pit = p
	main.hud.dialogue.actions["ORRERY_GP2"] = func(_a): main.call("add_gp2", PRICE, "Shela gave you")
	var inter = pit.get_node_or_null("Interiors")
	if inter == null:
		return
	for i in BIKE_COLORS.size():
		var at: Vector3 = inter.call("spot_world", SHOP, float(BIKE_A[i]), BIKE_D)
		var far: Vector3 = inter.call("spot_world", SHOP, float(BIKE_A[i]), BIKE_D - 10.0)
		var out := far - at
		var yaw := atan2(out.x, out.z)
		_homes.append(at)
		_yaws.append(yaw)
		var bk = _Ebike.spawn(main, main.crater, main.player, String(BIKE_COLORS[i]), at, yaw,
			Callable(self, "_ground_h"), Callable(self, "_surface_at"), Callable(self, "_may_ride"))
		bk.ai_trail = trail
		bikes.append(bk)

func _ground_h(x: float, z: float) -> float:
	return float(pit.call("height_at", x - float(pit.position.x), z - float(pit.position.z)))

func _surface_at(x: float, z: float) -> String:
	var lx := (x - float(pit.position.x)) / FT
	var lz := (z - float(pit.position.z)) / FT
	return "gravel" if Vector2(lx, lz).length() < 1700.0 else "dirt"

func _may_ride() -> bool:
	return rented

# Called on every crater change (leaving or landing): the rental ends and the bikes go back to the shop.
func reset() -> void:
	rented = false
	_state = ""
	_close()
	var shela: Npc = main.crater.shela if main != null and main.crater != null else null
	if shela != null and is_instance_valid(shela):
		shela.route = []
		shela.route_speed = 0.0
		if _rs != "foot" and GameState.get_flag("shela_companion") == true:
			shela.follow_target = main.player
	for i in bikes.size():
		var b = bikes[i]
		if b != null and is_instance_valid(b) and b.npc != null:
			b.dismount_npc()
	_rs = "foot"
	_sb = null
	_last_pb = null
	_last_ridden = null
	_pref = null
	var pts: Array = trail["pts"]
	trail["first"] = int(trail["first"]) + pts.size()
	pts.clear()
	_tr_have = false
	for i in bikes.size():
		_return_home(i)

func _return_home(i: int) -> void:
	var b = bikes[i]
	if b == null or not is_instance_valid(b):
		return
	if b.driver != null:
		b.dismount()
	var hp: Vector3 = _homes[i]
	hp.y = _ground_h(hp.x, hp.z) + 0.1
	b.global_position = hp
	b.rotation = Vector3(0.0, _yaws[i], 0.0)
	b.velocity = Vector3.ZERO
	b.speed = 0.0

# ------------------------------------------------------------------ first visit
func on_landed() -> void:
	if GameState.get_flag("orrery_rental_intro") == true:
		return
	var shela: Npc = main.crater.shela
	if shela == null or GameState.get_flag("shela_companion") != true:
		return
	GameState.set_flag("orrery_rental_intro", true)
	await get_tree().create_timer(1.5).timeout
	if main.hud.dialogue_open or main.player.dead:
		return
	main.call("_freeze", true)
	main.hud.dialogue_finished.connect(_after_scene, CONNECT_ONE_SHOT)
	main.hud.start_conversation(main.player, shela, "shela", "orrery_rental")

func _after_scene() -> void:
	var shela: Npc = main.crater.shela
	var inter = pit.get_node_or_null("Interiors")
	if shela == null or inter == null:
		return
	var df: float = float(inter.call("depth_ft", SHOP))
	_goal = inter.call("spot_world", SHOP, -6.0, df - 12.0)
	_keeper_spot = inter.call("spot_world", SHOP, 0.0, df - 5.0)
	var ft := Vector2(_keeper_spot.x - float(pit.position.x), _keeper_spot.z - float(pit.position.z)) / FT
	main.call("set_dest_mark", Vector2(ft.x, ft.y - 6.0))        # on the counter, at the front of the shop
	_replans = 0
	_state = "leading"
	_plan(shela)

# Shela's walk: around whatever is in the way to the doorway, then straight in to the counter.
func _plan(shela: Npc) -> void:
	var inter = pit.get_node_or_null("Interiors")
	var door_out: Vector3 = inter.call("door_world", SHOP, -7.0)
	var door_in: Vector3 = inter.call("door_world", SHOP, 7.0)
	var g := _PitGround.new()
	g.pit = pit
	var ex: Array[RID] = [shela.get_rid()]
	var none: Array[Vector3] = []
	var pf := TwPath.new(shela.get_world_3d().direct_space_state, g, ex, 1, none)
	var found: PackedVector3Array = pf.find(shela.global_position, door_out)
	var pts: Array = []
	for p in found:
		pts.append(p)
	if pts.is_empty():
		pts.append(door_out)
	pts.append(door_in)
	pts.append(_goal)
	shela.follow_target = null
	shela.wander_points = []
	shela.route_speed = 3.4
	shela.walk_route(pts, [])

func _physics_process(_delta: float) -> void:
	if not rented or main == null or main.player == null:
		return
	var pp: Vector3 = main.player.global_position
	if not _tr_have or Vector2(pp.x - _tr_last.x, pp.z - _tr_last.z).length() >= 1.2:
		_tr_have = true
		_tr_last = pp
		var pts: Array = trail["pts"]
		pts.append(pp)
		if pts.size() > 90:
			pts.pop_front()
			trail["first"] = int(trail["first"]) + 1

func _process(delta: float) -> void:
	_rt -= delta
	if _rt <= 0.0:
		_rt = 0.25
		_ride_tick()
	if _state == "":
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.3
	var shela: Npc = main.crater.shela
	if shela == null or not is_instance_valid(shela):
		_state = ""
		return
	if _state == "leading":
		var dv := _goal - shela.global_position
		dv.y = 0.0
		if dv.length() < 1.3:
			shela.route = []
			shela.route_speed = 0.0
			shela.face(_keeper_spot)
			_state = "waiting"
		elif shela.route.is_empty():
			_replans += 1
			if _replans > 2:
				shela.global_position = _goal + Vector3(0.0, 0.3, 0.0)         # she is jammed: put her at the counter
			else:
				_plan(shela)

# ------------------------------------------------------------------ Shela rides too
func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _ride_tick() -> void:
	if not rented or main == null or main.player == null or _state != "":
		return
	var shela: Npc = main.crater.shela
	if shela == null or not is_instance_valid(shela) or GameState.get_flag("shela_companion") != true or shela.in_talk:
		return
	var pr = main.player.riding
	var pb = pr if (pr != null and bikes.has(pr)) else null
	if pb != _last_pb:
		if pb != null:
			if _last_ridden != null and _last_ridden != pb and is_instance_valid(_last_ridden):
				_pref = _last_ridden     # the player swapped bikes: the one they left is Shela's
			_last_ridden = pb
			_tidy(pb)                    # the player took a different bike: the others go back to the shop
		if _rs == "toBike":
			_cancel_walk(shela)
	_last_pb = pb
	var pp: Vector3 = main.player.global_position
	match _rs:
		"foot":
			if pb == null:
				return
			var nb = _pref if (_pref != null and is_instance_valid(_pref) and _pref != pb and _pref.npc == null and _pref.driver == null) else _nearest_free(shela.global_position, pb)
			if nb == null:
				return
			_sb = nb
			_rpl = 0
			if nb == _pref:
				# the bike the player just stepped off: she hops straight on, no running about
				_pref = null
				if _flat(shela.global_position, nb.global_position) > 6.0:
					shela.global_position = nb.global_position - nb.global_transform.basis.x * 1.0 + Vector3(0.0, 0.3, 0.0)
				nb.board_npc(shela)
				_rs = "riding"
			elif _flat(shela.global_position, pp) > CATCH_M:
				_place_behind(nb, pb)
				nb.board_npc(shela)
				_rs = "riding"
			else:
				_walk_to(shela, nb)
				_rs = "toBike"
		"toBike":
			if pb == null or _sb == null or not is_instance_valid(_sb) or _sb.npc != null or _sb.driver != null:
				_cancel_walk(shela)
			elif _flat(shela.global_position, pp) > CATCH_M:
				shela.route = []
				shela.route_speed = 0.0
				_place_behind(_sb, pb)
				_sb.board_npc(shela)
				_rs = "riding"
			elif _flat(shela.global_position, _sb.global_position) < 1.9:
				shela.route = []
				shela.route_speed = 0.0
				_sb.board_npc(shela)
				_rs = "riding"
			elif shela.route.is_empty():
				_rpl += 1
				if _rpl > 2:
					shela.global_position = _sb.global_position - _sb.global_transform.basis.x * 1.2 + Vector3(0.0, 0.3, 0.0)
				else:
					_walk_to(shela, _sb)
		"riding":
			if _sb == null or not is_instance_valid(_sb) or _sb.npc != shela:
				_rs = "foot"
				shela.follow_target = main.player
				return
			var gap := _flat(_sb.global_position, pp)
			if pb == null:
				# the player is on foot: she rides up beside them, gets off and follows on foot (the bike stays where it is)
				if (gap < 4.0 and absf(_sb.speed) < 1.5) or gap > CATCH_M:
					_sb.dismount_npc()
					shela.follow_target = main.player
					_rs = "foot"
			elif gap > CATCH_M or _sb.ai_stuck:
				_place_behind(_sb, pb)

func _cancel_walk(shela: Npc) -> void:
	shela.route = []
	shela.route_speed = 0.0
	shela.follow_target = main.player
	_rs = "foot"

func _nearest_free(from: Vector3, skip):
	var best = null
	var bd := INF
	for b in bikes:
		if b == skip or not is_instance_valid(b) or b.npc != null or b.driver != null:
			continue
		var d := _flat(from, b.global_position)
		if d < bd:
			bd = d
			best = b
	return best

# Every bike except the one the player is on (and the one Shela is on) goes back to its place at the shop.
func _tidy(pb) -> void:
	for i in bikes.size():
		var b = bikes[i]
		if b == pb or b == _pref or not is_instance_valid(b) or b.npc != null or b.driver != null:
			continue
		_return_home(i)

func _walk_to(shela: Npc, bike) -> void:
	var left: Vector3 = bike.global_transform.basis.x
	var side: Vector3 = bike.global_position - left * 1.0
	var g := _PitGround.new()
	g.pit = pit
	var ex: Array[RID] = [shela.get_rid(), bike.get_rid()]
	var none: Array[Vector3] = []
	var pf := TwPath.new(shela.get_world_3d().direct_space_state, g, ex, 1, none)
	var found: PackedVector3Array = pf.find(shela.global_position, side)
	if found.is_empty():
		side = bike.global_position + left * 1.0
		found = pf.find(shela.global_position, side)
	var pts: Array = []
	for p in found:
		pts.append(p)
	if pts.is_empty():
		pts.append(side)
	shela.follow_target = null
	shela.wander_points = []
	shela.route_speed = 4.8
	shela.walk_route(pts, [])

# Shela and her bike appear about 30 ft behind the player, on the player's own trail (so on open ground), facing the way the player's bike faces.
func _place_behind(sb, pb) -> void:
	var pp: Vector3 = main.player.global_position
	var at: Vector3 = pp - pb.global_transform.basis.z * BEHIND_M
	var pts: Array = trail["pts"]
	for i in range(pts.size() - 1, -1, -1):
		var c: Vector3 = pts[i]
		if _flat(c, pp) >= BEHIND_M:
			at = c
			break
	at.y = _ground_h(at.x, at.z) + 0.1
	sb.global_position = at
	sb.rotation = Vector3(0.0, pb.rotation.y, 0.0)
	sb.velocity = Vector3.ZERO
	sb.speed = clampf(pb.speed, 0.0, 7.0)
	sb.ai_reset()

# ------------------------------------------------------------------ Rhett's counter
func talk(who: String) -> void:
	if _ui != null:
		return
	if rented:
		main.call("_say", "%s: You are all set. The bikes out front are yours until you leave the Pit." % who, 6.0)
		return
	_open(who)

func _open(who: String) -> void:
	var have := int(main.inventory.get("gp2", 0))
	main.player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ui = CanvasLayer.new()
	_ui.layer = 12
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.make()
	_ui.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := CyberPanel.new(18)
	root.add_child(panel)
	UITheme.anchor(panel, Control.PRESET_CENTER, -330, -170, 330, 170)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var head := Label.new()
	head.text = "Vehicle rental: %s" % who
	head.add_theme_font_size_override("font_size", 24)
	head.add_theme_color_override("font_color", CyberDraw.ACCENT)
	v.add_child(head)
	var body := Label.new()
	body.text = "E-bike rental: %d GP2, paid once. The bikes out front are yours until you leave the Pit. Come back later and the rental starts over." % PRICE
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 18)
	v.add_child(body)
	var gp := Label.new()
	gp.text = "You have %d GP2." % have
	gp.add_theme_font_size_override("font_size", 18)
	gp.add_theme_color_override("font_color", CyberDraw.GOLD)
	v.add_child(gp)
	var rent := Button.new()
	rent.text = "Rent an e-bike (%d GP2)" % PRICE
	rent.focus_mode = Control.FOCUS_NONE
	rent.disabled = have < PRICE
	rent.pressed.connect(_rent.bind(who))
	v.add_child(rent)
	if have < PRICE:
		var need := Label.new()
		need.text = "You need %d GP2." % PRICE
		need.add_theme_color_override("font_color", CyberDraw.DIM)
		v.add_child(need)
	var no := Button.new()
	no.text = "Not now"
	no.focus_mode = Control.FOCUS_NONE
	no.pressed.connect(_close)
	v.add_child(no)

func _unhandled_input(event: InputEvent) -> void:
	if _ui != null and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	if _ui == null:
		return
	_ui.queue_free()
	_ui = null
	main.player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _rent(who: String) -> void:
	var have := int(main.inventory.get("gp2", 0))
	if have < PRICE:
		return
	main.inventory["gp2"] = have - PRICE
	rented = true
	_close()
	main.call("clear_dest_mark")
	main.call("_say", "%s: Rented. Take any bike out front. It is yours until you leave the Pit." % who, 6.0)
	if _state != "":
		var shela: Npc = main.crater.shela
		_state = ""
		if shela != null and is_instance_valid(shela):
			shela.route = []
			shela.route_speed = 0.0
			shela.follow_target = main.player
			main.hud.bark("Shela", "Good. Pick one out front.", 5.0)
