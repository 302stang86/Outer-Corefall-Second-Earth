class_name Npc
extends CharacterBody3D
const _StepUp = preload("res://scripts/step_up.gd")
const _FaceScript = preload("res://scripts/face_rig.gd")
# A person in the world. Uses your GLB if it is in assets/models/, otherwise a colored capsule.
# Rook can be made hostile: he chases and swings, flees at low health, and never dies.

signal talked(npc: Npc)
signal fled(npc: Npc)

var npc_name := "Stranger"
var shown_name := ""          # when set, shown above the head and in prompts instead of npc_name (e.g. "Unknown")
var role := ""
var model_file := ""
var color := Color(0.6, 0.6, 0.6)
var model: Node3D
var hostile := false
var attackable := false              # true for people the player may fight (Rook)
var invulnerable_to_death := false   # Rook does not die
var health := 40.0
var max_health := 40.0
var attack_damage := 10.0
var fleeing := false
var gone := false
var creature_dead := false          # killed by an animal or monster: the body stays a while, then the person is back home (respawn rule)
var _body_t := 0.0
var _respawn_t := 0.0
const BODY_SECONDS := 25.0
const RESPAWN_SECONDS := 600.0       # 10 real minutes (Mitchell, Dec 28)
var target: Player
var _attack_timer := 0.0
var _flee_timer := 0.0
var flee_speed := 5.0
var _swing_lock := 0.0
var _label: Label3D
var _wander_origin := Vector3.ZERO
var wander_points: Array = []        # world positions to stroll between (Shela inside her house)
var route: Array = []                # one-time walk: points visited in order, then she stays near the last ones
var after_route: Array = []          # wander points to use once the route is finished
var riding: Node3D = null            # Test World quad: she is seated on it, the quad places her
var ride_to: Node3D = null           # Test World quad: she is running over to get on
var _ride_for: Node3D = null
var _ride_path := PackedVector3Array()
var _ride_i := 0
var _ride_planned := false
var _ride_failed := false
var _ride_stuck := 0.0
var _ride_replans := 0
var _ride_bad: Array[Vector3] = []
var follow_target: Player             # companion mode: walks after this player
var route_speed := 0.0               # when above 0, a one-time route (walk_route) is walked at this speed (m/s) instead of the stroll
var in_talk := false                 # true during a conversation: stops walking
var face_rig: Node = null                # FaceRig, only when the character was exported from Character Studio with expressions
var _talk_t := 0.0                   # seconds of speech left for the line on screen
var _hit_face := 0.0
var _face_state := ""
# Test World daily life (see TwNpcLife): when life_on is set, this person walks to life_goal, faces life_face and plays life_clip there.
var life_on := false
var life_goal := Vector3.ZERO
var life_face := Vector3.ZERO
var life_clip := "Idle"
var life_speed := 1.3
var life_arrived := false
var _w_target := -1
var _w_wait := 1.5
var _w_stuck := 0.0
const WANDER_SPEED := 1.3
var _stuck_t := 0.0
var _avoid_t := 0.0
var _avoid_sign := 1.0
var _last_good := Vector3.ZERO
var _good_t := 0.0

func setup(n: String, r: String, file: String, c: Color) -> Npc:
	npc_name = n
	role = r
	model_file = file
	color = c
	return self

func _ready() -> void:
	add_to_group("npc")
	collision_layer = 4      # the player (layer 2) never collides with people or animals; they still stand on layer 1
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	if model_file != "":
		model = ModelUtil.spawn(model_file)
	if model == null:
		model = ModelUtil.placeholder(color)
	add_child(model)
	ModelUtil.play(model, "Idle")
	face_rig = _FaceScript.new()
	face_rig.name = "FaceRig"
	add_child(face_rig)
	if not face_rig.setup(model):
		face_rig.queue_free()
		face_rig = null
	_label = Label3D.new()
	_label.text = npc_name
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 2.2
	_label.pixel_size = 0.006
	_label.no_depth_test = true
	_label.outline_size = 8
	add_child(_label)
	_wander_origin = global_position

# A one-time walk along some points; afterward she wanders between the "then" points.
func walk_route(points: Array, then: Array) -> void:
	route = points.duplicate()
	after_route = then.duplicate()
	_w_target = -1
	_w_stuck = 0.0

# Walks off at a stroll for a while, then is gone (Rook after a trade).
func leave(seconds: float = 12.0) -> void:
	fleeing = true
	hostile = false
	flee_speed = 1.8
	_flee_timer = seconds
	remove_from_group("hostile")
	_label.text = tag_name()

# Called by the player when they walk into this person. Moves them aside but never through walls.
func shove(v: Vector3) -> void:
	move_and_collide(v)

func tag_name() -> String:
	return shown_name if shown_name != "" else npc_name

func set_shown_name(n: String) -> void:
	shown_name = n
	if _label != null:
		_label.text = tag_name()

func get_prompt() -> String:
	return "Talk to %s" % tag_name()

func face(point: Vector3) -> void:
	var d := point - global_position
	if d.length() > 0.01:
		model.rotation.y = atan2(d.x, d.z)

func make_hostile(p: Player) -> void:
	hostile = true
	target = p
	add_to_group("hostile")
	_label.text = tag_name() + " (hostile)"

func take_hit(amount: float, from: Vector3) -> void:
	if gone:
		return
	if not hostile:
		# Hitting a peaceful person makes them fight back (Rook) or ignore it for now.
		if invulnerable_to_death and target != null:
			make_hostile(target)
	health -= amount
	if invulnerable_to_death:
		health = max(health, 1.0)
	ModelUtil.play(model, "Hit")
	_hit_face = 0.9
	_swing_lock = 0.4
	if health <= max_health * 0.25 and not fleeing and invulnerable_to_death:
		fleeing = true
		_flee_timer = 9.0
		remove_from_group("hostile")
		_label.text = tag_name()
	if health <= 0.0 and not invulnerable_to_death:
		gone = true
		visible = false
		remove_from_group("hostile")
		remove_from_group("npc")

# A bite or claw from an animal or monster. People can die from it; they come back at home after RESPAWN_SECONDS.
func creature_hit(amount: float, _from: Vector3) -> void:
	if gone or creature_dead:
		return
	health -= amount
	ModelUtil.play(model, "Hit")
	_hit_face = 0.9
	_swing_lock = 0.4
	if health > 0.0:
		return
	creature_dead = true
	gone = true
	in_talk = false
	velocity = Vector3.ZERO
	remove_from_group("hostile")
	remove_from_group("npc")
	ModelUtil.play(model, "Defeated")
	_label.visible = false
	_body_t = BODY_SECONDS
	_respawn_t = RESPAWN_SECONDS

func _dead_tick(delta: float) -> void:
	if not creature_dead:
		return
	_body_t -= delta
	if _body_t <= 0.0 and visible:
		visible = false
	_respawn_t -= delta
	if _respawn_t > 0.0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null and cam.global_position.distance_to(_wander_origin) < 20.0:
		_respawn_t = 5.0                   # the player is standing at the spot: wait a little
		return
	creature_dead = false
	gone = false
	health = max_health
	global_position = _wander_origin
	velocity = Vector3.ZERO
	visible = true
	_label.visible = true
	add_to_group("npc")
	if life_on:
		life_goal = global_position
	ModelUtil.play(model, "Idle")

# True when something solid (not just rising ground) is in the way along dir.
func _blocked(from: Vector3, dir: Vector3, length: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * length, 1, [get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	var nrm: Vector3 = hit["normal"]
	return nrm.y < 0.65

# Simple path finding by feelers: head for the goal, swing round anything in the way, hop low things,
# and when jammed for a moment back off sideways before trying again.
func _steer(want: Vector3, delta: float) -> Vector3:
	var d := Vector3(want.x, 0.0, want.z)
	if d.length() < 0.01:
		return Vector3.ZERO
	d = d.normalized()
	if _avoid_t > 0.0:
		_avoid_t -= delta
		return d.rotated(Vector3.UP, _avoid_sign * 1.3)
	var low := global_position + Vector3(0, 0.5, 0)
	var high := global_position + Vector3(0, 1.5, 0)
	if _blocked(low, d, 1.3) and not _blocked(high, d, 1.3) and is_on_floor():
		velocity.y = 6.0
		return d
	for ang in [0.0, 0.45, -0.45, 0.9, -0.9, 1.4, -1.4]:
		var dd: Vector3 = d.rotated(Vector3.UP, float(ang))
		if not _blocked(low, dd, 1.6):
			return dd
	return -d

func _check_stuck_and_fall(delta: float, speed: float) -> void:
	if speed > 1.0 and get_real_velocity().length() < 0.35 and is_on_floor():
		_stuck_t += delta
		if _stuck_t > 0.7:
			_stuck_t = 0.0
			_avoid_t = 1.0
			_avoid_sign = 1.0 if randf() < 0.5 else -1.0
	else:
		_stuck_t = maxf(_stuck_t - delta, 0.0)
	_good_t -= delta
	if is_on_floor() and _good_t <= 0.0:
		_good_t = 0.5
		_last_good = global_position
	elif global_position.y < _last_good.y - 4.0 and _last_good != Vector3.ZERO:
		global_position = _last_good + Vector3(0, 0.3, 0)
		velocity = Vector3.ZERO

# Test World quad: run to the pillion spot by a route that goes round walls, fences and rocks (see TwPath).
func _ride_step(delta: float) -> void:
	if _ride_for != ride_to:
		_ride_for = ride_to
		_ride_path = PackedVector3Array()
		_ride_i = 0
		_ride_planned = false
		_ride_failed = false
		_ride_stuck = 0.0
		_ride_replans = 0
		_ride_bad.clear()
	if not _ride_planned:
		_ride_planned = true
		_ride_path = ride_to.call("route_from", self, _ride_bad)
		_ride_i = 0
		_ride_failed = _ride_path.is_empty()
	var goal: Vector3 = ride_to.call("pillion_approach")
	var to_goal := goal - global_position
	to_goal.y = 0.0
	if to_goal.length() < 0.9:
		ride_to.call("mount_passenger", self)
		return
	var want := to_goal
	if not _ride_failed:
		while _ride_i < _ride_path.size() - 1:
			var d := _ride_path[_ride_i] - global_position
			d.y = 0.0
			if d.length() > 0.55:
				break
			_ride_i += 1
		want = _ride_path[mini(_ride_i, _ride_path.size() - 1)] - global_position
		want.y = 0.0
	var mv := Vector3.ZERO
	if _ride_failed:
		mv = _steer(to_goal, delta)
	elif want.length() > 0.01:
		mv = want.normalized()
	velocity.x = mv.x * 5.4
	velocity.z = mv.z * 5.4
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	_StepUp.try_step(self, velocity, delta, 0.5)
	move_and_slide()
	if mv.length() > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(mv.x, mv.z), 10.0 * delta)
	ModelUtil.play(model, "Run")
	# jammed against something the search thought was clear: mark the spot and plan again
	if not _ride_failed:
		if is_on_floor() and get_real_velocity().length() < 0.5:
			_ride_stuck += delta
			if _ride_stuck > 0.9:
				_ride_stuck = 0.0
				_ride_replans += 1
				_ride_bad.append(global_position + mv * 0.7)
				_ride_planned = _ride_replans > 6
				_ride_failed = _ride_replans > 6
		else:
			_ride_stuck = maxf(_ride_stuck - delta, 0.0)

# Called by the dialogue box for each line on screen. The mouth moves for about as long as the line takes to read.
func say_line(text: String, by_npc: bool) -> void:
	_talk_t = (0.6 + 0.05 * text.length()) if by_npc else 0.0

func _process(delta: float) -> void:
	if face_rig == null:
		return
	if not in_talk:
		_talk_t = 0.0
	_talk_t = maxf(_talk_t - delta, 0.0)
	_hit_face = maxf(_hit_face - delta, 0.0)
	var lvl := 0.0
	if _talk_t > 0.0:
		var t := Time.get_ticks_msec() * 0.001
		lvl = clampf(0.35 + 0.35 * sin(t * 17.0) * sin(t * 6.3 + 1.0) + 0.3 * sin(t * 9.0), 0.0, 1.0)
	face_rig.speak(lvl)
	var st := "Neutral"
	if _hit_face > 0.0:
		st = "Surprised"
	elif fleeing:
		st = "Panic"
	elif hostile:
		st = "Angry"
	elif _talk_t > 0.0:
		st = "Talking"
	if st != _face_state:
		_face_state = st
		face_rig.set_look(st, 12.0 if st != "Neutral" else 5.0)

func _physics_process(delta: float) -> void:
	if gone:
		_dead_tick(delta)
		return
	if riding != null:
		return
	if ride_to == null:
		_ride_for = null
	elif not in_talk:
		_ride_step(delta)
		return
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0
	var move := Vector3.ZERO
	var speed := 0.0
	if target != null and not target.dead:
		var to := target.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		if fleeing:
			move = _steer(-to, delta)
			speed = flee_speed
			_flee_timer -= delta
			if _flee_timer <= 0.0 or dist > 60.0:
				gone = true
				visible = false
				remove_from_group("npc")
				fled.emit(self)
		elif hostile:
			if dist > 1.7:
				move = _steer(to, delta)
				speed = 4.0
			else:
				_attack_timer -= delta
				if _attack_timer <= 0.0:
					_attack_timer = 1.4
					ModelUtil.play(model, "MeleeSwing")
					_swing_lock = 0.6
					target.take_damage(attack_damage, global_position)
			face(target.global_position)
	if follow_target != null and not hostile and not in_talk and not follow_target.dead:
		var tf := follow_target.global_position - global_position
		tf.y = 0.0
		if tf.length() > 30.0:
			global_position = follow_target.global_position + Vector3(-2.0, 0.3, 0.0)
		elif tf.length() > 3.4:
			move = _steer(tf, delta)
			speed = (5.8 if tf.length() > 14.0 else 4.6) if tf.length() > 9.0 else 3.4      # faster than the player's run when she has fallen behind
	elif life_on and target == null and not hostile and not in_talk and ride_to == null:
		var tl := life_goal - global_position
		tl.y = 0.0
		if tl.length() > 0.7 or (life_arrived and tl.length() > 1.6):
			move = _steer(tl, delta)
			speed = life_speed
			life_arrived = false
		else:
			life_arrived = true
	elif target == null and (not wander_points.is_empty() or not route.is_empty()) and not hostile:
		move = _wander_step(delta)
		speed = route_speed if (route_speed > 0.0 and not route.is_empty()) else WANDER_SPEED
	velocity.x = move.x * speed
	velocity.z = move.z * speed
	if speed > 0.1:
		_StepUp.try_step(self, velocity, delta, 0.5)
	move_and_slide()
	_check_stuck_and_fall(delta, speed)
	if move.length() > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(move.x, move.z), 10.0 * delta)
		ModelUtil.play(model, "Run" if speed > 4.5 else "Walk")
	else:
		_swing_lock = max(_swing_lock - delta, 0.0)
		if _swing_lock <= 0.0:
			if life_on and life_arrived and not in_talk and target == null and not hostile:
				var lf := life_face - global_position
				lf.y = 0.0
				if lf.length() > 0.1:
					model.rotation.y = lerp_angle(model.rotation.y, atan2(lf.x, lf.z), 4.0 * delta)
				ModelUtil.play(model, life_clip)
			else:
				ModelUtil.play(model, "Idle")

func _wander_step(delta: float) -> Vector3:
	if in_talk:
		return Vector3.ZERO
	if not route.is_empty():
		var rt: Vector3 = route[0] - global_position
		rt.y = 0.0
		_w_stuck = _w_stuck + delta if get_real_velocity().length() < 0.15 else 0.0
		if rt.length() < 0.35 or _w_stuck > 3.0:
			route.remove_at(0)
			_w_stuck = 0.0
			if route.is_empty():
				wander_points = after_route
				_w_target = -1
				_w_wait = 1.0
			return Vector3.ZERO
		return rt.normalized()
	if _w_target < 0:
		_w_wait -= delta
		if _w_wait > 0.0:
			return Vector3.ZERO
		if wander_points.is_empty():
			return Vector3.ZERO
		_w_target = randi() % wander_points.size()
		_w_stuck = 0.0
	if _w_target >= wander_points.size():
		_w_target = -1
		_w_wait = 0.5
		return Vector3.ZERO
	var to: Vector3 = wander_points[_w_target] - global_position
	to.y = 0.0
	_w_stuck = _w_stuck + delta if get_real_velocity().length() < 0.15 else 0.0
	if to.length() < 0.3 or _w_stuck > 2.5:
		_w_target = -1
		_w_wait = randf_range(2.5, 6.0)
		return Vector3.ZERO
	return to.normalized()
