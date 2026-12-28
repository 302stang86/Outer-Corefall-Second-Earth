extends SkeletonModifier3D
# Holds a gun in both hands. Runs after the walk, run, crouch and idle clips, turns the upper body toward the aim, rests the
# gun against the shoulder (or out in front, for a handgun) and bends both arms to reach it, so the hands stay on the gun in every clip and
# on both bodies. The arm solution and hand shapes are the ones used in Equipment Studio (CB-equipment js/firearms.js).
# All positions are in the character's own space: +Z forward, +Y up, +X the character's left.

var gun: Node3D                       # child of the skeleton; this script places it
var mag: Node3D                       # the part of the gun the left hand can carry (magazine or shell)
var spec: Dictionary = {}
var raise := 0.0                      # 0 = carried low, 1 = aiming
var aim_world := Vector3.FORWARD      # where the gun should point, world direction
var kick := 0.0                       # recoil, 0 to 1
var tilt := 0.0                       # muzzle up and rolled for reloading, 0 to 1
var left := ["fore", "fore", 0.0]     # left hand goes from one place to another: fore, mag, belt
var right := 0.0                      # right hand: 0 on the grip, 1 on the bolt handle
var pull := 0.0                       # pump or bolt travel, 0 to 1
var mag_in_hand := false
var gun_xf := Transform3D()           # result, in skeleton space

var _sk: Skeleton3D
var _b := {}
var _H := 1.8
const NEED := ["Hips", "Spine", "Chest", "Neck", "Head", "UpperArm_L", "ForeArm_L", "Hand_L", "UpperArm_R", "ForeArm_R", "Hand_R", "Middle_1_L", "Middle_1_R"]
const CURL := {"R": {"Thumb": [18, 30, 34], "Index": [16, 22, 12], "": [58, 82, 50]},
	"L": {"Thumb": [20, 22, 20], "Index": [46, 58, 34], "": [52, 62, 36]},
	"P": {"Thumb": [8, 12, 12], "Index": [44, 70, 40], "": [50, 74, 44]}}

func setup() -> bool:
	_sk = get_skeleton()
	if _sk == null:
		return false
	for n in NEED:
		_b[n] = _sk.find_bone(n)
		if _b[n] < 0:
			return false
	_H = _sk.get_bone_global_rest(_b["UpperArm_R"]).origin.y / 0.815
	return true

func _rest(n: String) -> Transform3D:
	return _sk.get_bone_global_rest(_b[n]).orthonormalized()

func _pose(n: String) -> Transform3D:
	return _sk.get_bone_global_pose(_b[n]).orthonormalized()

# How far a bone has turned from the T-pose.
func _turn(n: String) -> Basis:
	return _pose(n).basis * _rest(n).basis.inverse()

func _set_turn(n: String, turn: Basis) -> void:
	var i: int = _b[n]
	var pi := _sk.get_bone_parent(i)
	var pb := _sk.get_bone_global_pose(pi).basis.orthonormalized() if pi >= 0 else Basis()
	_sk.set_bone_pose_rotation(i, (pb.inverse() * turn * _rest(n).basis).orthonormalized().get_rotation_quaternion())

# fingers, palm and thumb directions of a hand in the T-pose
func _hand(side: String) -> Dictionary:
	var w := _rest("Hand_" + side).origin
	var k := _rest("Middle_1_" + side).origin
	var d := (k - w).normalized()
	var t := (Vector3.BACK - d * d.z).normalized()
	var n := d.cross(t) if side == "L" else t.cross(d)
	if n.y > 0.0:
		n = -n
	return {"d": d, "n": n, "t": t, "reach": k.distance_to(w)}

func _process_modification_with_delta(_delta: float) -> void:
	if _sk == null or gun == null or spec.is_empty():
		return
	var pistol: bool = spec["pistol"]
	var w := smoothstep(0.0, 1.0, raise)
	var aim := (_sk.global_transform.basis.inverse() * aim_world).normalized()
	var flat := Vector3(aim.x, 0.0, aim.z).normalized()
	var pitch := asin(clampf(aim.y, -1.0, 1.0))
	# ---- upper body: turned to the aim, right shoulder a little back for a long gun, leaning into looking up or down
	if w > 0.001:
		var f := _turn("Chest") * Vector3.BACK
		var gap := wrapf(atan2(flat.x, flat.z) - (0.05 if pistol else float(spec.get("blade", 0.30))) - atan2(f.x, f.z), -PI, PI)
		gap = clampf(gap, -1.5, 1.5) * w
		var side := Vector3.UP.cross(flat).normalized()
		for part in [["Spine", 0.45], ["Chest", 1.0]]:
			var now := _turn("Chest") * Vector3.BACK
			var left_over := gap * float(part[1]) if part[0] == "Spine" else wrapf(atan2(f.x, f.z) + gap - atan2(now.x, now.z), -PI, PI)
			var lean := -pitch * w * (0.18 if part[0] == "Spine" else 0.27)
			_set_turn(part[0], Basis(side, lean) * Basis(Vector3.UP, left_over) * _turn(part[0]))
	# ---- the head looks where the gun points, tipped toward the stock
	if w > 0.001:
		var hf := _turn("Head") * Vector3.BACK
		var hy := wrapf(atan2(flat.x, flat.z) - atan2(hf.x, hf.z), -PI, PI) * w
		var hp := (-pitch - (-asin(clampf(hf.y, -1.0, 1.0)))) * w
		var s2 := Vector3.UP.cross(flat).normalized()
		_set_turn("Neck", Basis(s2, hp * 0.4) * Basis(Vector3.UP, hy * 0.4) * _turn("Neck"))
		var tip := 0.0 if pistol else 0.16 * w
		hf = _turn("Head") * Vector3.BACK
		hy = wrapf(atan2(flat.x, flat.z) - atan2(hf.x, hf.z), -PI, PI) * w
		_set_turn("Head", Basis(flat, tip) * Basis(s2, hp * 0.6) * Basis(Vector3.UP, hy) * _turn("Head"))
	# ---- where the gun goes
	var D := _turn("Chest")
	var C := _pose("Chest").origin
	var rc := _rest("Chest").origin
	var rs := _rest("UpperArm_R").origin
	var sx := absf(rs.x)
	var front := 0.078 * _H
	var low := _look(D * _dir(deg_to_rad(10.0 if pistol else 26.0), deg_to_rad(42.0 if pistol else 34.0)), D * Vector3.UP)
	var high := _look(aim, Vector3.UP)
	var at_low: Vector3
	var at_high: Vector3
	if pistol:
		at_low = C + D * Vector3(-0.018 * _H, rs.y - rc.y - 0.125 * _H, front + 0.125 * _H)
		var mid := C + D * Vector3(0.0, rs.y - rc.y, 0.0)
		at_high = mid + high * Vector3(-0.012 * _H, 0.030 * _H, front + 0.235 * _H - float(spec.get("near", 0.0)))
	else:
		at_low = C + D * Vector3(-sx * 0.66, rs.y - rc.y - 0.052 * _H, front + 0.004) - low * Vector3(0, 0.060, spec["butt"])
		at_high = C + D * Vector3(-sx * 0.60, rs.y - rc.y + 0.020 * _H, front + 0.004) - high * Vector3(0, 0.072, spec["butt"])
	if spec.get("heavy", false):                                  # carried at the hip by a rear handle and one on top
		low = _look(D * _dir(deg_to_rad(8.0), deg_to_rad(16.0)), D * Vector3.UP)
		var hip := C + D * Vector3(-0.115 * _H, rs.y - rc.y - 0.205 * _H, 0.030 * _H)
		at_low = hip - low * Vector3(0, 0.0265, spec["butt"])
		at_high = hip + D * Vector3(0, 0.020 * _H, 0.020 * _H) - high * Vector3(0, 0.0265, spec["butt"])
	var q := Quaternion(low.orthonormalized()).slerp(Quaternion(high.orthonormalized()), w)
	var basis := Basis(q)
	var at := at_low.lerp(at_high, w)
	at += basis * Vector3(0, 0.004, -0.028) * kick
	basis = basis * Basis(Vector3.RIGHT, -deg_to_rad(5.0 if pistol else 2.6) * kick)
	if tilt > 0.0:
		basis = basis * Basis(Vector3.RIGHT, -deg_to_rad(34.0 if pistol else 22.0) * tilt) * Basis(Vector3.BACK, deg_to_rad(-26.0) * tilt)
		at += D * (Vector3(-0.02, 0.10, 0.11) if pistol else Vector3(0.03, 0.03, 0.05)) * tilt
	gun_xf = Transform3D(basis, at)
	# ---- right hand on the grip, or on the bolt handle
	var h := _hand("R")
	var hold := Basis(h["n"], h["t"], h["d"])                      # gun directions (left, up, forward) seen from the resting hand
	var g_at: Vector3 = h["d"] * (float(h["reach"]) * 0.80) + h["n"] * 0.0235 - h["t"] * 0.004
	var ht := basis * hold.inverse()
	var wrist := at - ht * g_at
	if spec.get("heavy", false):                                  # fist round a handle that points along the gun, thumb forward, palm down and in
		var gn := (Vector3(0.75, -0.66, 0.0)).normalized()
		var gt := Vector3.BACK
		ht = basis * Basis(gn, gt, gn.cross(gt)) * Basis(h["n"], h["t"], (h["n"] as Vector3).cross(h["t"])).inverse()
		wrist = gun_xf * Vector3(0, 0.0265, spec["butt"]) - ht * ((h["d"] as Vector3) * (float(h["reach"]) * 0.80) + (h["n"] as Vector3) * 0.0235)
	if right > 0.0:
		var bolt: Vector3 = spec.get("bolt", Vector3.ZERO)
		var reach := gun_xf * (bolt + Vector3(-0.02, -0.035, -0.09 - 0.075 * pull))
		wrist = wrist.lerp(reach, smoothstep(0.0, 1.0, right))
	if pull > 0.0 and spec.get("lever", false):                    # the hand goes down with the lever and back
		var pin: Vector3 = spec["hinge"]
		var turn := Transform3D(gun_xf.basis, gun_xf * pin) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(spec["swing"])) * pull * 0.8), Vector3.ZERO) * Transform3D(gun_xf.basis, gun_xf * pin).affine_inverse()
		wrist = turn * wrist
		ht = (turn.basis * ht).orthonormalized()
	_arm("R", wrist, ht, D * Vector3(-0.62 - (0.0 if pistol else 0.28 * w), -1.0, -0.30))
	_fingers("R", CURL["R"], 1.0)
	# ---- left hand
	var a := _left_at(left[0], D)
	var b := _left_at(left[1], D)
	var k := smoothstep(0.0, 1.0, float(left[2]))
	var lx := Transform3D(Basis(Quaternion(a.basis.orthonormalized()).slerp(Quaternion(b.basis.orthonormalized()), k)), a.origin.lerp(b.origin, k) + D * Vector3(0.05, 0, 0.03) * sin(k * PI) * (0.0 if left[0] == left[1] else 1.0))
	_arm("L", lx.origin, lx.basis, D * Vector3(0.50, -1.0, 0.05))
	_fingers("L", CURL["P"] if pistol else CURL["L"], 1.0)
	gun.transform = gun_xf
	if mag != null:
		if mag_in_hand:
			# keeps the place in the hand it had when it was gripped
			var grab := gun_xf.affine_inverse() * _left_at("mag", D)
			mag.transform = gun_xf.affine_inverse() * lx * grab.affine_inverse() * _home()
		else:
			mag.transform = _home()

func _home() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(spec.get("mag_turn", 0.0)))), spec.get("mag_home", Vector3.ZERO))

func _dir(yaw: float, down: float) -> Vector3:
	return Vector3(sin(yaw) * cos(down), -sin(down), cos(yaw) * cos(down))

func _look(dir: Vector3, up: Vector3) -> Basis:
	var x := up.cross(dir).normalized()
	return Basis(x, dir.cross(x).normalized(), dir.normalized())

# Wrist place and hand turn for the left hand.
func _left_at(what: String, D: Basis) -> Transform3D:
	var h := _hand("L")
	var pistol: bool = spec["pistol"]
	var d: Vector3
	var n: Vector3
	var touch: Vector3
	var frame := gun_xf
	match what:
		"belt":
			d = Vector3(-0.15, -0.9, 0.35).normalized()
			n = Vector3(-1.0, 0.1, -0.1)
			var hip := _pose("Hips")
			frame = Transform3D(_turn("Hips"), hip.origin)
			touch = Vector3(0.115 * _H, -0.005 * _H, 0.045 * _H)
		"mag":
			d = (Vector3(-0.50, 0.30, 0.80) if not pistol else Vector3(-0.45, 0.45, 0.75)).normalized()
			n = Vector3(-0.35, 1.0, 0.0)
			touch = spec["mag"]
			if spec.get("over", false):                    # put in from above, palm down
				d = Vector3(-0.62, -0.20, 0.55).normalized()
				n = Vector3(-0.25, -1.0, -0.15)
		_:
			var upright: bool = pistol or spec.get("vfront", false)      # a second hand on the grip, or an upright front handle
			d = (Vector3(-0.30, -0.16, 0.94) if upright else Vector3(-0.66, 0.16, 0.73)).normalized()
			n = Vector3(-1.0, 0.05, 0.0) if upright else Vector3(-0.20, 1.0, 0.0)
			if spec.get("heavy", false):
				d = Vector3(-1.0, -0.12, 0.10).normalized()
				n = Vector3(0.0, -1.0, 0.0)
			touch = spec["front"]
			if spec.get("pump", false):
				touch += Vector3(0, 0, -0.085 * pull)
	n = (n - d * n.dot(d)).normalized()
	var turn: Basis = Basis(d, n, d.cross(n)) * Basis(h["d"], h["n"], (h["d"] as Vector3).cross(h["n"])).inverse()
	touch += n * -0.017 - d * (float(h["reach"]) * 0.80)
	return Transform3D(frame.basis * turn, frame * touch)

# Bends shoulder and elbow so the wrist lands on a point; the forearm takes half of the wrist's twist.
func _arm(side: String, wrist: Vector3, hand_turn: Basis, pole: Vector3) -> void:
	var up := "UpperArm_" + side
	var fo := "ForeArm_" + side
	var ha := "Hand_" + side
	var s := _pose(up).origin
	var r0 := _rest(up).origin
	var r1 := _rest(fo).origin
	var r2 := _rest(ha).origin
	var l1 := r0.distance_to(r1)
	var l2 := r1.distance_to(r2)
	var to := wrist - s
	var dist := clampf(to.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.992)
	to = to.normalized()
	var t := s + to * dist
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var out := (pole - to * pole.dot(to)).normalized()
	var e := s + to * a + out * sqrt(maxf(0.0, l1 * l1 - a * a))
	var h0 := (r1 - r0).cross(Vector3.BACK)
	var h1 := (e - s).cross(t - e)
	if h1.length() < 0.0001:
		return
	var qu := _hinge(e - s, h1) * _hinge(r1 - r0, h0).inverse()
	var qf := _hinge(t - e, h1) * _hinge(r2 - r1, h0).inverse()
	var rel := Quaternion((qf.inverse() * hand_turn).orthonormalized())
	var ax := (r2 - r1).normalized()
	var dot := rel.x * ax.x + rel.y * ax.y + rel.z * ax.z
	var tw := Quaternion(ax.x * dot, ax.y * dot, ax.z * dot, rel.w)
	if tw.length() > 0.001:
		tw = tw.normalized()
		if tw.w < 0.0:
			tw = -tw
		qf = qf * Basis(Quaternion().slerp(tw, 0.5))
	_set_turn(up, qu)
	_set_turn(fo, qf)
	_set_turn(ha, hand_turn)

func _hinge(x: Vector3, hinge: Vector3) -> Basis:
	var X := x.normalized()
	var Y := (hinge - X * hinge.dot(X)).normalized()
	return Basis(X, Y, X.cross(Y))

func _fingers(side: String, curl: Dictionary, amount: float) -> void:
	var axis := Vector3.BACK if side == "R" else Vector3.FORWARD
	for f in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
		var c: Array = curl.get(f, curl[""])
		for k in 3:
			var i := _sk.find_bone("%s_%d_%s" % [f, k + 1, side])
			if i < 0:
				continue
			var gr := _sk.get_bone_global_rest(i).basis.orthonormalized()
			var turn := Basis(Vector3.RIGHT if f == "Thumb" else axis, deg_to_rad(float(c[k])) * amount)
			_sk.set_bone_pose_rotation(i, (_sk.get_bone_rest(i).basis.orthonormalized() * gr.inverse() * turn * gr).orthonormalized().get_rotation_quaternion())
