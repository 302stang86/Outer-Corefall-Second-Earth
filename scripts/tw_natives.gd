class_name TwNatives
extends Node3D
# Real game and Test World: one Dromak, one Vaelith, three Alegsa (Youngling 5 ft, Adult 7 ft, Alpha 9 ft) and one winged Minsect
# (3 ft) near the start, for looking at. They wander a small patch, turn, and work
# through all of their motions in order. No attacks, damage, stats, drops or saves: Mitchell has not decided any behaviour yet.
# Models: assets/models/<key>.glb, made in Creature Studio (CB-monster creatures/<Name>_v1).
# The Alegsa and Minsect use the upright motion set: no turning or getting-up clips, so they step while they turn.

const FT := 0.3048
const MASK := 1
# speed = metres a second that match each walk clip, so the feet do not slide. show = motions played one after another at each stop.
const KINDS := {
	"dromak": {"speed": 0.34, "turn": 0.42 / 1.33, "size": Vector3(1.0, 1.2, 1.9), "show": ["Threat", "Feed", "Bite lunge", "Stalk", "Hit", "Stumble", "Collapse", "Run"],
		"face": {"Threat": "Face · Full roar", "Bite lunge": "Face · Attack sequence", "Hit": "Face · Injured", "Collapse": "Face · Asleep", "Stalk": "Face · Suspicious"}},
	"vaelith": {"speed": 0.48, "turn": 0.46 / 0.84, "size": Vector3(1.1, 2.0, 1.8), "show": ["Alert", "Threat", "Claw left", "Claw right", "Bite", "Walk back", "Hit", "Collapse", "Run"],
		"face": {"Alert": "Face · Curious", "Threat": "Face · Full roar", "Claw left": "Face · Attack snarl", "Claw right": "Face · Attack snarl", "Bite": "Face · Attack sequence", "Collapse": "Face · Asleep"}},
	"youngling_alegsa": {"speed": 0.79, "turn": 0.9, "size": Vector3(0.6, 1.5, 0.6), "reach": 75.0, "show": ["Talking", "Fists up", "Cross punch", "Kneel and fix", "Hit_ chest", "Fall down", "Dance"],
		"face": {"Talking": "Face · Curious", "Fists up": "Face · Warning growl", "Cross punch": "Face · Attack snarl", "Kneel and fix": "Face · Suspicious", "Hit_ chest": "Face · Injured", "Fall down": "Face · Asleep", "Dance": "Face · Full roar"}},
	"adult_alegsa": {"speed": 1.08, "turn": 0.9, "size": Vector3(0.8, 2.1, 0.8), "reach": 75.0, "show": ["Talking", "Fists up", "Cross punch", "Kneel and fix", "Hit_ chest", "Fall down", "Dance"],
		"face": {"Talking": "Face · Curious", "Fists up": "Face · Warning growl", "Cross punch": "Face · Attack snarl", "Kneel and fix": "Face · Suspicious", "Hit_ chest": "Face · Injured", "Fall down": "Face · Asleep", "Dance": "Face · Full roar"}},
	"alpha_alegsa": {"speed": 1.4, "turn": 0.9, "size": Vector3(1.0, 2.7, 1.0), "reach": 75.0, "show": ["Talking", "Fists up", "Cross punch", "Kneel and fix", "Hit_ chest", "Fall down", "Dance"],
		"face": {"Talking": "Face · Curious", "Fists up": "Face · Warning growl", "Cross punch": "Face · Attack snarl", "Kneel and fix": "Face · Suspicious", "Hit_ chest": "Face · Injured", "Fall down": "Face · Asleep", "Dance": "Face · Full roar"}},
	"minsect": {"speed": 0.49, "turn": 1.4, "size": Vector3(0.45, 0.9, 0.45), "reach": 60.0, "rest": "Wings · Fold", "show": ["Fists up", "Crouch_ still", "Jab", "Hit_ head", "Fall down", "Interact"],
		"face": {"Fists up": "Wings · Open", "Crouch_ still": "Wings · Flutter", "Jab": "Wings · Flutter", "Hit_ head": "Wings · Flutter", "Fall down": "Wings · Fold", "Interact": "Wings · Open"}},
}
const LIFT := {"dromak": Color(1.42, 1.50, 1.52), "vaelith": Color(1.44, 1.40, 1.36),
	"youngling_alegsa": Color(1.40, 1.34, 1.28), "adult_alegsa": Color(1.75, 1.60, 1.42), "alpha_alegsa": Color(2.30, 2.05, 1.80), "minsect": Color(1.75, 1.95, 2.10)}
const _Pose = preload("res://scripts/tw_pose.gd")
const LOOPS := ["Talking", "Fists up", "Crouch_ still", "Dance", "Kneel and fix", "Idle", "Walk", "Run", "Stalk", "Walk back", "Turn left", "Turn right"]

var crater: Crater
var player: Player
var missing: Array = []

# Test World: near the start, to look at. Real game: out in the wild (WILD, feet on the map), away from the story places, so they are found by
# exploring and can never stand in anyone's way.
const WILD := {"dromak": Vector2(-640, 120), "vaelith": Vector2(690, -330), "youngling_alegsa": Vector2(-560, -420), "adult_alegsa": Vector2(-590, -450), "alpha_alegsa": Vector2(-520, -470), "minsect": Vector2(520, 420)}
var wild := false

static func spawn(m: Node, c: Crater, p: Player, out_there := false) -> Node3D:
	var n = new()
	n.wild = out_there
	n.crater = c
	n.player = p
	m.add_child(n)
	return n

func _ready() -> void:
	await get_tree().create_timer(1.8).timeout      # the ground and buildings must be in the physics world first
	var from := crater.house_center.lerp(crater.shed_center, 0.5)      # between Shela's house and the shed, in sight of the test chests
	for key in KINDS:
		var body := ModelUtil.spawn(key)
		if body == null:
			missing.append(key)
			push_warning("TwNatives: assets/models/%s.glb is missing" % key)
			continue
		var v := Visitor.new()
		v.key = key
		v.spec = KINDS[key]
		v.host = self
		v.model = body
		if wild:
			from = crater.ground(WILD[key])
		var home := open_spot(from, 0.0 if wild else 11.0, 34.0, v)
		if home == Vector3.INF:
			home = from + Vector3(12, 0, 0)
			home.y = crater.terrain.height_at(home.x, home.z)
		v.home = home
		v.position = home
		add_child(v)
		var to := player.global_position - home
		v.rotation.y = atan2(to.x, to.z)

# Open ground between two distances of a point: on the terrain, no building or prop within a few feet, and not on top of another visitor.
func open_spot(at: Vector3, near: float, far: float, who: Visitor) -> Vector3:
	var space := get_world_3d().direct_space_state
	for _t in 60:
		var a := randf() * TAU
		var p := at + Vector3(cos(a), 0, sin(a)) * randf_range(near, far)
		if not TwWildlife.walkable(Vector2(p.x, p.z) / FT):
			continue
		p.y = crater.terrain.height_at(p.x, p.z)
		var ok := true
		for o in get_children():
			if o != who and o is Visitor and (o as Visitor).home.distance_to(p) < 7.0:
				ok = false
		var sphere := SphereShape3D.new()
		sphere.radius = 1.7
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = sphere
		q.transform = Transform3D(Basis(), p + Vector3(0, 1.2, 0))
		q.collision_mask = 0xFFFFFFFF
		if who.is_inside_tree():
			q.exclude = [who.get_rid()]
		for hit in space.intersect_shape(q, 12):
			var col = hit["collider"]
			if not (col is Node and (col as Node).is_in_group("terrain")):
				ok = false
		if ok:
			return p
	return Vector3.INF

class Visitor extends AnimatableBody3D:
	var key := ""
	var spec: Dictionary
	var host: Node3D
	var model: Node3D
	var home := Vector3.ZERO
	var _body: AnimationPlayer
	var _face: AnimationPlayer
	var _goal := Vector3.INF
	var _wait := 3.0
	var _show := 0
	var _blink := 2.0
	var _state := "stand"           # stand, turn, walk, show
	var _lean := Basis()

	func _ready() -> void:
		sync_to_physics = false
		collision_layer = 1
		collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = spec["size"]
		shape.shape = box
		shape.position.y = box.size.y * 0.5 + 0.1
		add_child(shape)
		add_child(model)
		# The crater's light is much more contrasty than Creature Studio's, so the painted colours are lifted to match the approved art.
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).begins_with("Fur"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for s in mi.mesh.get_surface_count():
				var lift: Color = LIFT[key]
				var mat = mi.get_active_material(s)
				if mat is BaseMaterial3D:
					mat = mat.duplicate()
					mat.albedo_color = Color(lift.r, lift.g, lift.b, mat.albedo_color.a)
					mi.set_surface_override_material(s, mat)
		_body = ModelUtil.find_player(model)
		if _body == null:
			return
		for clip in _body.get_animation_list():
			_body.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if String(clip) in LOOPS else Animation.LOOP_NONE
		_Pose.strip_body_tracks(_body)
		if key.ends_with("alegsa") or key == "minsect":
			_Pose.relax_idle(_body, 1.1)
		# Expressions run on a second player, on top of whatever the body does.
		_face = AnimationPlayer.new()
		_body.get_parent().add_child(_face)
		_face.root_node = _face.get_path_to(_body.get_node(_body.root_node))
		for lib in _body.get_animation_library_list():
			_face.add_animation_library(lib, _body.get_animation_library(lib))
		_play("Idle")

	func _play(clip: String, fade := 0.35) -> void:
		if _body.has_animation(clip) and _body.current_animation != clip:
			_body.play(clip, fade)

	func _look(clip: String) -> void:
		if _face.has_animation(clip):
			_face.play(clip, 0.2)

	func _process(delta: float) -> void:
		if _body == null:
			return
		var far := host.player != null and global_position.distance_to(host.player.global_position) > float(spec.get("reach", 120.0))
		visible = not far
		if far:
			return
		_blink -= delta
		if _blink <= 0.0 and _state != "show":
			_look("Face · Blink")
			_blink = randf_range(2.5, 6.0)
		match _state:
			"stand":
				_wait -= delta
				if _wait <= 0.0:
					_next()
			"turn":
				var to := _goal - global_position
				var want := atan2(to.x, to.z)
				var gap := wrapf(want - rotation.y, -PI, PI)
				_play(("Turn left" if gap > 0.0 else "Turn right") if _body.has_animation("Turn left") else "Walk")
				var step: float = spec["turn"] * delta
				rotation.y += clampf(gap, -step, step)
				if absf(gap) < 0.03:
					_state = "walk"
			"walk":
				var to := _goal - global_position
				to.y = 0.0
				if to.length() < 0.4:
					_state = "stand"
					_wait = 1.6
					_play("Idle", 0.5)
				else:
					_play("Walk")
					rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), delta * 0.8)
					global_position += global_transform.basis.z.normalized() * float(spec["speed"]) * delta
			"show":
				_wait -= delta
				if _wait <= 0.0:
					if _body.current_animation == "" and _body.assigned_animation == "Collapse":
						_wait = _body.get_animation("Get up").length
						_look(spec.get("rest", "Face · Neutral"))
						_play("Get up", 0.1)
					else:
						_state = "stand"
						_wait = 2.0
						_look(spec.get("rest", "Face · Neutral"))
						_play("Idle", 0.5)
		_ground(delta)

	# A bullet makes them flinch. No damage, and they never attack: Mitchell has not decided any behaviour yet.
	func take_hit(_amount: float, _from: Vector3) -> void:
		if _body == null:
			return
		for c in ["Hit", "Hit_ chest", "Hit_ head"]:
			if _body.has_animation(c):
				_state = "show"
				_body.stop(true)
				_play(c, 0.08)
				_look("Face · Injured")
				_wait = _body.get_animation(c).length
				return

	# Every second stop shows the next motion; the others are short walks.
	func _next() -> void:
		var list: Array = (spec["show"] as Array).filter(func(c): return _body.has_animation(c))
		if list.is_empty():
			return
		if _show % 2 == 0:
			var clip: String = list[(_show / 2) % list.size()]
			_state = "show"
			_play(clip, 0.25)
			_wait = _body.get_animation(clip).length * (3.0 if clip in LOOPS else 1.0) + (2.5 if clip == "Collapse" else 0.0)
			if (spec["face"] as Dictionary).has(clip):
				_look(spec["face"][clip])
		else:
			_goal = host.open_spot(home, 0.5, 5.0, self)
			_state = "turn" if _goal != Vector3.INF and _goal.distance_to(global_position) > 1.0 else "stand"
			_wait = 1.0
		_show += 1

	# Stands on the ground and leans with the slope.
	func _ground(delta: float) -> void:
		var t = host.crater.terrain
		var p := global_position
		var y0: float = t.height_at(p.x, p.z)
		global_position.y = y0
		var f := global_transform.basis.z.normalized()
		var r := global_transform.basis.x.normalized()
		var d := 0.75
		var fy: float = t.height_at(p.x + f.x * d, p.z + f.z * d) - t.height_at(p.x - f.x * d, p.z - f.z * d)
		var ry: float = t.height_at(p.x + r.x * d, p.z + r.z * d) - t.height_at(p.x - r.x * d, p.z - r.z * d)
		var want := Basis.from_euler(Vector3(-atan2(fy, d * 2.0), 0.0, atan2(ry, d * 2.0)))
		_lean = _lean.slerp(want, clampf(delta * 3.0, 0.0, 1.0)).orthonormalized()
		model.transform.basis = _lean.scaled(model.transform.basis.get_scale())
