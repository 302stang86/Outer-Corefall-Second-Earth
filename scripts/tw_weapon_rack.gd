extends Node3D
# Test World weapon rack: five wall panels beside the gun bench that hold the weapons from Batches 3 to 7, one batch to a panel.
# Look at a weapon and press E to take it or hang it back up. Built and placed by scripts/tw_guns.gd; the real game never starts it.
# The LAYOUT table (place on the panel and where the two hooks touch) is written by tools/gun_paint/rack_layout.py from the models.

const WIDE := 1.74
const FRONT := -0.075                 # how far the weapons stand off the boards
# id: [panel, x, y, direction, [[along, underside] for each hook], middle along, middle up]
const LAYOUT := {
	"FireAxe": [0, 0.282, 1.895, -1, [[-0.080, -0.015], [0.595, -0.017]], 0.282, 0.015],
	"bolt_launcher": [0, 0.146, 1.428, -1, [[0.121, 0.052], [0.566, 0.072]], 0.146, 0.058],
	"rivet_gun": [0, 0.419, 1.021, -1, [[0.038, 0.000], [0.383, 0.079]], 0.119, 0.034],
	"Hatchet": [0, -0.248, 1.115, -1, [[0.001, -0.015], [0.226, -0.015]], 0.132, -0.025],
	"Machete": [0, 0.519, 0.819, -1, [[-0.009, -0.019], [0.451, -0.042]], 0.219, -0.019],
	"Dagger": [0, -0.297, 0.814, -1, [[-0.045, -0.014], [0.170, -0.016]], 0.103, 0.000],
	"ShockBaton": [0, 0.295, 0.517, -1, [[-0.036, -0.017], [0.439, -0.017]], 0.195, -0.016],
	"drum_shotgun": [1, 0.136, 1.754, -1, [[-0.063, 0.044], [0.597, 0.066]], 0.136, 0.029],
	"sawed_off": [1, 0.460, 1.367, -1, [[0.037, -0.012], [0.307, 0.053]], 0.100, 0.005],
	"machine_pistol": [1, -0.331, 1.389, -1, [[-0.031, -0.158], [0.174, 0.031]], 0.069, -0.044],
	"compact_smg": [1, 0.003, 0.915, -1, [[-0.216, 0.061], [0.224, 0.065]], 0.003, -0.012],
	"security_smg": [1, 0.022, 0.488, -1, [[-0.057, 0.032], [0.253, 0.062]], 0.022, 0.048],
	"tactical_carbine": [2, 0.147, 1.821, -1, [[-0.105, 0.076], [0.555, 0.079]], 0.147, 0.027],
	"battle_rifle": [2, 0.189, 1.503, -1, [[-0.070, 0.051], [0.700, 0.077]], 0.189, 0.047],
	"marksman_rifle": [2, 0.199, 1.196, -1, [[-0.085, 0.051], [0.735, 0.074]], 0.199, 0.063],
	"light_mg": [2, 0.234, 0.877, -1, [[-0.095, 0.051], [0.735, 0.083]], 0.234, 0.052],
	"heavy_gatling": [2, 0.304, 0.594, -1, [[-0.246, 0.006], [0.869, -0.028]], 0.304, 0.002],
	"scifi_sniper": [3, 0.290, 1.791, -1, [[-0.085, 0.053], [0.970, 0.069]], 0.290, 0.062],
	"scifi_rifle": [3, 0.093, 1.432, -1, [[-0.338, 0.002], [0.532, 0.068]], 0.093, 0.057],
	"arc_carbine": [3, 0.111, 1.072, -1, [[-0.060, 0.041], [0.420, 0.048]], 0.111, 0.051],
	"scifi_pistol": [3, 0.419, 0.687, -1, [[-0.040, -0.082], [0.145, 0.013]], 0.059, 0.002],
	"scifi_revolver": [3, -0.226, 0.685, -1, [[-0.041, -0.088], [0.199, 0.015]], 0.074, 0.016],
	"astral_judgment": [4, 0.260, 1.808, -1, [[-0.095, 0.052], [0.815, 0.050]], 0.260, 0.058],
	"titanbreaker": [4, 0.236, 1.467, -1, [[-0.108, 0.033], [0.842, -0.000]], 0.236, 0.045],
	"desperation": [4, 0.172, 1.007, -1, [[-0.100, 0.055], [0.675, 0.073]], 0.172, 0.052],
	"last_verdict": [4, 0.555, 0.683, -1, [[-0.030, -0.067], [0.140, 0.017]], 0.055, -0.000],
	"undertaker": [4, 0.081, 0.694, -1, [[-0.036, -0.080], [0.149, 0.006]], 0.061, 0.000],
	"paradox": [4, -0.393, 0.667, -1, [[-0.034, -0.073], [0.176, 0.033]], 0.067, 0.004],
}

var guns                              # scripts/tw_guns.gd
var items := {}                       # id -> {"node", "panel", "at"}
var panels: Array = []
var _spot: Interactable
var _label: Label3D
var looked := ""

static func spawn(g) -> Node3D:
	var r = new()
	r.guns = g
	g.add_child(r)
	return r

func _ready() -> void:
	var place := _find_place()
	var at: Vector3 = place[0]
	var turn := Basis(Vector3.UP, float(place[1]))
	for i in 5:
		var p := StaticBody3D.new()
		var c := at + turn * Vector3((2 - i) * WIDE, 0, 0)       # first batch at the left end, seen from the front
		c.y = _ground(c, turn)
		p.transform = Transform3D(turn, c)
		add_child(p)
		p.add_to_group("no_climb")
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.72, 2.2, 0.20)
		cs.shape = bs
		cs.position = Vector3(0, 1.1, 0.02)
		p.add_child(cs)
		var m := ModelUtil.spawn("tw_rack_panel")
		if m != null:
			p.add_child(m)
			if guns.main._painted != null:
				guns.main._painted.apply(m)
		panels.append(p)
	for id in LAYOUT:
		var l: Array = LAYOUT[id]
		var melee: bool = guns.MELEE.has(id)
		var m := ModelUtil.spawn("weapon_" + String(id).to_lower() if melee else guns.GUNS[id]["model"])
		if m == null:
			push_warning("TwWeaponRack: the model for %s is missing" % id)
			continue
		guns._tidy(m)
		var d := float(l[3])                                       # +1 or -1: which way it points along the panel
		var b := Basis(Vector3(0, 0, -d), Vector3.UP, Vector3(d, 0, 0))
		if melee:
			b = Basis(Vector3(0, 0, -d), Vector3(d, 0, 0), Vector3.DOWN)
		m.transform = Transform3D(b, Vector3(l[1], l[2], FRONT))
		var panel: Node3D = panels[int(l[0])]
		panel.add_child(m)
		for h in l[4]:
			var hook := ModelUtil.spawn("tw_rack_hook")
			if hook != null:
				hook.position = Vector3(float(l[1]) + d * float(h[0]), float(l[2]) + float(h[1]), FRONT)
				panel.add_child(hook)
				_range(hook)
				if guns.main._painted != null:
					guns.main._painted.apply(hook)
		_range(m)
		items[id] = {"node": m, "at": panel.global_transform * Vector3(float(l[1]) + d * float(l[5]), float(l[2]) + float(l[6]), FRONT)}
	var box := ModelUtil.spawn("tw_ammo_box")
	if box != null:
		box.position = Vector3(-0.62, 0.225, -0.10)
		box.scale = Vector3.ONE * 0.55
		panels[2].add_child(box)
		items["ammo"] = {"node": box, "at": panels[2].global_transform * Vector3(-0.62, 0.30, -0.1)}
	_spot = Interactable.new()
	_spot.prompt = "Take the weapon"
	_spot.one_shot = false
	_spot.on_interact = func(_p: Player) -> void: use(looked)
	add_child(_spot)
	_spot.position = Vector3(0, -500, 0)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.shaded = false
	_label.render_priority = 11
	_label.font_size = 48
	_label.pixel_size = 0.0014
	_label.outline_size = 12
	_label.outline_modulate = Color(0, 0.05, 0.08, 1)
	_label.visible = false
	add_child(_label)

func _range(n: Node) -> void:
	for mi in n.find_children("*", "GeometryInstance3D", true, false):
		mi.visibility_range_end = 60.0

func title(id: String) -> String:
	if id == "ammo":
		return "Ammunition"
	return guns.MELEE[id][0] if guns.MELEE.has(id) else guns.GUNS[id]["name"]

func taken(id: String) -> bool:
	return id == guns.melee or id in guns.carried.values()

func refresh() -> void:
	for id in items:
		items[id]["node"].visible = not taken(id)

func use(id: String) -> void:
	if id == "ammo":
		guns._take_ammo(guns.player)
	elif guns.MELEE.has(id):
		guns.take_melee(id)
	elif items.has(id):
		guns._bench_use(id)
	refresh()

# The weapon nearest the middle of the screen is the one E takes.
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var p: Vector3 = guns.player.global_position
	var near := false
	for q in panels:
		var l: Vector3 = q.global_transform.affine_inverse() * p
		if absf(l.x) < WIDE * 0.62 and l.z < 0.0 and l.z > -2.1:
			near = true
	if not near or cam == null or guns.raised():
		if items.has(looked) and looked != "ammo":
			items[looked]["node"].position.z = FRONT
		looked = ""
		_spot.global_position = p + Vector3(0, -500, 0)
		_label.visible = false
		return
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var best := ""
	var least := INF
	for id in items:
		var at: Vector3 = items[id]["at"]
		if Vector2(at.x - p.x, at.z - p.z).length() > 1.75:
			continue
		var off := (at - from) - dir * (at - from).dot(dir)
		var miss := off.length() * (0.9 if id == looked else 1.0)        # does not flicker between two
		if miss < least:
			least = miss
			best = id
	if best != looked:                                               # the chosen one comes forward off its hooks
		for pair in [[looked, 0.0], [best, -0.055]]:
			if items.has(pair[0]) and pair[0] != "ammo":
				create_tween().tween_property(items[pair[0]]["node"], "position:z", FRONT + float(pair[1]), 0.12)
	looked = best
	_label.visible = best != ""
	if best == "":
		_spot.global_position = p + Vector3(0, -500, 0)
		return
	var spot: Vector3 = items[best]["at"]
	var out: Vector3 = (panels[0] as Node3D).global_transform.basis * Vector3(0, 0, -0.14)
	_label.pixel_size = 0.00066 * clampf(from.distance_to(spot), 1.5, 6.0)
	_label.text = ("Hang up: " if taken(best) else "") + title(best)
	_label.global_position = spot + out + Vector3(0, 0.075, 0)
	_spot.global_position = Vector3(spot.x, p.y, spot.z).lerp(p, 0.15)
	_spot.global_position.y = p.y - 0.2

func _ground(c: Vector3, turn: Basis) -> float:
	var y := INF
	for x in [-0.8, 0.0, 0.8]:
		var q := c + turn * Vector3(x, 0, 0)
		y = minf(y, guns.crater.terrain.height_at(q.x, q.z) + (0.05 if x != 0.0 else 0.0))
	return y - 0.02

# Clear, level ground near the bench and never in front of it: the whole row, plus room to stand and to turn the camera.
func _find_place() -> Array:
	var space := get_world_3d().direct_space_state
	var b: Vector3 = guns.bench.global_position
	var way: Vector3 = guns.bench.global_transform.basis.z
	var best: Array = [b - way * 7.0, atan2(way.x, way.z) + PI]
	var top := -INF
	var alive: Array[RID] = []
	for q in get_tree().root.find_children("*", "CharacterBody3D", true, false):
		alive.append(q.get_rid())
	for r in [5.0, 6.5, 8.0, 10.0, 12.0, 15.0, 18.0]:
		for k in 24:
			var side := Vector3(sin(TAU * k / 24.0), 0, cos(TAU * k / 24.0))
			if side.dot(way) > 0.25:
				continue
			for t in 12:
				var ang := TAU * t / 12.0
				var turn := Basis(Vector3.UP, ang)
				var c: Vector3 = b + side * float(r)
				var face := turn * Vector3(0, 0, -1)
				var score := -float(r) * 1.2 + face.dot((b - c).normalized()) * 4.0 + face.z * 7.0        # toward the bench, and lit by the sun
				var low := INF
				var high := -INF
				for x in [-4.4, -2.2, 0.0, 2.2, 4.4]:
					for z in [0.5, -1.2, -3.0]:
						var q: Vector3 = c + turn * Vector3(x, 0, z)
						var y: float = guns.crater.terrain.height_at(q.x, q.z)
						low = minf(low, y)
						high = maxf(high, y)
				score -= (high - low) * 14.0
				if score < top or high - low > 1.6:
					continue
				var box := BoxShape3D.new()
				box.size = Vector3(9.4, 1.5, 4.4)
				var sq := PhysicsShapeQueryParameters3D.new()
				sq.shape = box
				sq.transform = Transform3D(turn, Vector3(c.x, (low + high) * 0.5 + 1.75, c.z) + turn * Vector3(0, 0, -1.5))
				sq.collision_mask = 1
				sq.exclude = alive
				if not space.intersect_shape(sq, 8).all(func(h): return h["collider"] is Node and (h["collider"] as Node).is_in_group("terrain")):
					continue
				top = score
				best = [c, ang]
	print("TwWeaponRack: placed, score %.1f" % top)
	return best
