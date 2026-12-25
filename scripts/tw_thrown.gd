class_name TwThrown
extends Node
# Test World only: a person thrown off the quad (a severe crash or a rollover) or knocked down by it.
# The person keeps the speed they had at the moment of release and then just obeys gravity and friction: a short hop, a hard landing that
# loses some speed, then a slide until they stop. Distance is whatever that adds up to (about 30 ft from a full-speed crash into a wall
# when nothing is in the way). Walls and rocks stop or turn them; nothing is teleported. They lie there for a moment, then get back up
# (the "Defeated" clip played backwards) and the person's own controls or walking AI take over again where they ended up.
# The character files are not touched: this only moves the body and plays clips they already have.

const GRAV := 12.0
const LAND_KEEP := 0.6              # share of the horizontal speed kept on the first landing
const SLIDE_DECEL := 5.4            # m/s2 of ground friction while sliding and tumbling
const FALL_CLIP := "defeated"
const HIT_CLIP := "hit"

var body: CharacterBody3D
var holder: Node3D                  # the node that turns the character (yaw and a little lean)
var anim_root: Node
var quad: Node3D
var vel := Vector3.ZERO
var lie_time := 1.0
var on_done := Callable()
var distance_log := false
var _state := 0                     # 0 in the air, 1 sliding, 2 lying, 3 getting up
var _t := 0.0
var _lean := 0.0
var _air := 0.0
var _start := Vector3.ZERO
var _out := Vector3.ZERO             # the way away from the quad (sideways), used to keep people from ending up inside it
var _base_pos := Vector3.ZERO       # where the holder sits normally, so the tumble can turn about the hips and then put it back

const HIP := 0.9                    # height of the hips above the feet: the body tumbles about this point
const TUMBLE := 1.3                 # radians the body pitches forward in the air (nearly flat, like a dive)

func begin(b: CharacterBody3D, h: Node3D, a: Node, q: Node3D, v: Vector3, lift: float, lie: float, done: Callable, out: Vector3 = Vector3.ZERO) -> void:
	body = b
	holder = h
	_base_pos = h.position
	_out = Vector3(out.x, 0.0, out.z).normalized() if Vector2(out.x, out.z).length() > 0.01 else Vector3.ZERO
	anim_root = a
	quad = q
	vel = Vector3(v.x, lift, v.z)
	lie_time = lie
	on_done = done
	_start = b.global_position
	b.velocity = Vector3.ZERO
	if q != null:
		b.add_collision_exception_with(q)      # the person never snags on the quad they just left
	ModelUtil.play(a, "Hit")

func _clip(ap: AnimationPlayer, key: String) -> String:
	for c in ap.get_animation_list():
		if String(c).to_lower().replace("_", "").replace(" ", "") == key:
			return String(c)
	return ""

func _physics_process(delta: float) -> void:
	if body == null or not is_instance_valid(body):
		queue_free()
		return
	match _state:
		0:
			vel.y -= GRAV * delta
			_lean = move_toward(_lean, TUMBLE, 5.0 * delta)
			_set_tumble(_lean)
			_clear_of_quad(delta)
			_move(delta)
		1:
			_clear_of_quad(delta)
			var h := Vector3(vel.x, 0.0, vel.z).move_toward(Vector3.ZERO, SLIDE_DECEL * delta)
			vel = Vector3(h.x, -1.5, h.z)
			_move(delta)
			if h.length() < 0.3:
				vel = Vector3.ZERO
				_state = 2
				_t = 0.0
		2:
			_t += delta
			if _inside_quad():
				body.move_and_collide(_out * 1.5 * delta)       # lying where the quad is: slide clear, never lie under it
			# the fall clip takes 2.2 s; then they lie still for a moment
			if _t >= 2.2 + lie_time:
				_state = 3
				_t = 0.0
				var ap := ModelUtil.find_player(anim_root) as AnimationPlayer
				if ap != null:
					var c := _clip(ap, FALL_CLIP)
					if c != "":
						ap.play(c, 0.1, -2.0, true)
		3:
			_t += delta
			if _t >= 1.15:
				_finish()

# Pitches the body forward about the hips (not the feet), so the person goes over like a dive instead of standing in the air.
func _set_tumble(a: float) -> void:
	holder.rotation.x = a
	holder.position = _base_pos + Vector3(0.0, HIP * (1.0 - cos(a)), -HIP * sin(a))

func _inside_quad() -> bool:
	if quad == null or not is_instance_valid(quad) or _out == Vector3.ZERO:
		return false
	var l := quad.global_transform.affine_inverse() * body.global_position
	return absf(l.x) < 1.0 and absf(l.z) < 1.5 and l.y > -0.8 and l.y < 1.4

# While they are still inside the quad's shape (people ignore the quad so it can't snag them) they are pushed out sideways.
func _clear_of_quad(delta: float) -> void:
	if _inside_quad():
		vel += _out * 9.0 * delta

func _move(delta: float) -> void:
	var c := body.move_and_collide(vel * delta)
	if c == null:
		if _state == 1:
			_air += delta
			if _air > 0.18:
				_state = 0              # slid off an edge
				_air = 0.0
		return
	_air = 0.0
	var n := c.get_normal()
	if n.y > 0.6:
		if _state == 0 and vel.y <= 0.0:
			_state = 1
			vel.x *= LAND_KEEP
			vel.z *= LAND_KEEP
			_set_tumble(0.0)
			var ap := ModelUtil.find_player(anim_root) as AnimationPlayer
			if ap != null:
				var cl := _clip(ap, FALL_CLIP)
				if cl != "":
					ap.play(cl, 0.08, 1.4)
		vel.y = 0.0 if _state == 0 else -1.5
	else:
		# a wall, rock or building: the speed into it is lost and a little bounces back, the rest slides along it
		var vn := vel.dot(n)
		if vn < 0.0:
			vel -= n * vn * 1.25
		vel.x *= 0.75
		vel.z *= 0.75

func _finish() -> void:
	if body != null and is_instance_valid(body):
		if quad != null and is_instance_valid(quad):
			body.remove_collision_exception_with(quad)
		if OS.is_debug_build() and distance_log:
			var d := body.global_position - _start
			d.y = 0.0
			print("TwThrown: came to rest %.1f ft from where they were released" % (d.length() / 0.3048))
		if holder != null:
			_set_tumble(0.0)
		ModelUtil.play(anim_root, "Idle")
	if on_done.is_valid():
		on_done.call()
	queue_free()
