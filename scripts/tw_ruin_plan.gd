extends RefCounted
# Test World only. The layout of the five ruined homes in the east ruins, as pure maths (no nodes, no terrain), so the ground code can
# paint the gravel lanes, the tree code can keep trees off the lots and the house builder can place the houses, all from the same plan.
# Lots are placed inside the flat ruins rectangle, clear of the ruins road and its own and other lots' lanes, and the hidden cache.
# Each furnished story scene (bed, dinner table, kicked door) gets a front yard where one fits. Feet; X east, Z south.
#
# This file has no dependencies on other game scripts, so WorldData, Crater and Landmarks can all preload it without a loop.

const HW := 35.0                 # lot half width
const BACK := 22.0               # lot depth behind the house centre
const FRONT := 46.0              # lot depth in front of the house centre (the yard side)
const ZONE := Rect2(228.0, 118.0, 344.0, 224.0)      # x, z, width, depth: inside the flat rectangle the relief keeps level
const CACHE := Vector2(562, 338)
const ROAD := [Vector2(-50, 300), Vector2(250, 250), Vector2(450, 150)]      # same points as WorldData.RUINS_ROAD_FT
const KIND_ORDER := ["c", "a", "b", "a", "c"]
const DOOR_M := {"a": 4.40, "b": 0.60, "c": -1.90}   # front door position along the front wall, metres from the house centre
const WALL_Z_M := {"a": 4.75, "b": 5.36, "c": 5.06}   # front wall face, metres from the house centre
const FT := 0.3048

static var _lots: Array = []
static var _picks: Array = []

# Where the three furnished ruin scenes stand (unchanged logic from the original Landmarks code; same seed and call order as Crater._build_ruins).
static func picks() -> Array:
	if not _picks.is_empty():
		return _picks
	var rng := RandomNumberGenerator.new()
	rng.seed = 1203
	var walls: Array = []
	for i in 7:
		var p := Vector2(230.0 + rng.randf() * 320.0, 120.0 + rng.randf() * 200.0)
		rng.randf()
		rng.randf()
		rng.randf()
		walls.append(p)
	var out: Array = []
	for cand in [Vector2(300, 150), Vector2(360, 280), Vector2(430, 200), Vector2(500, 300), Vector2(270, 300), Vector2(540, 150), Vector2(330, 220), Vector2(470, 250)]:
		var ok := true
		for w in walls:
			if cand.distance_to(w) < 22.0:
				ok = false
		for q in out:
			if cand.distance_to(q) < 40.0:
				ok = false
		if ok and out.size() < 3:
			out.append(cand)
	_picks = out
	return out

# The planned lots: [{c: Vector2 centre, yaw: float, kind: "a"/"b"/"c", lane: Array of Vector2 control points door -> gate -> road}]
static func lots() -> Array:
	if _lots.is_empty():
		_lots = _plan(picks())
		print("Ruin homes plan: %d lots" % _lots.size())
	return _lots

# Gravel lanes (control points in feet) for WorldData.gravel_lines(): from each front door through its yard gate to the ruins road.
static func lanes() -> Array:
	var out: Array = []
	for lot in lots():
		out.append(lot["lane"])
	return out

# ------------------------------------------------------------------ geometry helpers
static func to_local(c: Vector2, yaw: float, p: Vector2) -> Vector2:
	var d := p - c
	return Vector2(d.x * cos(yaw) - d.y * sin(yaw), d.x * sin(yaw) + d.y * cos(yaw))

static func to_world(c: Vector2, yaw: float, l: Vector2) -> Vector2:
	return Vector2(c.x + l.x * cos(yaw) + l.y * sin(yaw), c.y - l.x * sin(yaw) + l.y * cos(yaw))

static func inside(c: Vector2, yaw: float, p: Vector2, m: float) -> bool:
	var l := to_local(c, yaw, p)
	return l.x >= -HW - m and l.x <= HW + m and l.y >= -BACK - m and l.y <= FRONT + m

static func _outline(c: Vector2, yaw: float, step: float) -> Array:
	var pts: Array = []
	var nx := int(2.0 * HW / step)
	for i in nx + 1:
		var x := -HW + float(i) * step
		pts.append(to_world(c, yaw, Vector2(x, -BACK)))
		pts.append(to_world(c, yaw, Vector2(x, FRONT)))
	var nz := int((FRONT + BACK) / step)
	for j in nz + 1:
		var z := -BACK + float(j) * step
		pts.append(to_world(c, yaw, Vector2(-HW, z)))
		pts.append(to_world(c, yaw, Vector2(HW, z)))
	return pts

static func _road_points() -> Array:
	var pts: Array = []
	for i in ROAD.size() - 1:
		var a: Vector2 = ROAD[i]
		var b: Vector2 = ROAD[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 4.0))
		for k in n + 1:
			pts.append(a.lerp(b, float(k) / float(n)))
	return pts

static func _facing(c: Vector2, yaw: float, road: Array) -> float:
	var f := Vector2(sin(yaw), cos(yaw))
	var best: Vector2 = road[0]
	var bd := INF
	for r in road:
		var dd := c.distance_squared_to(r)
		if dd < bd:
			bd = dd
			best = r
	return f.dot(best - c)

# Gate x (feet, lot frame) for a kind: under the front door, kept clear of the corners.
static func gate_x(kind: String) -> float:
	return clampf(float(DOOR_M[kind]) / FT, -HW + 12.0, HW - 12.0)

# Control points of a lot's lane (feet): just in front of the porch, the gate, 12 ft out, then the nearest point of the ruins road.
static func lane_for(c: Vector2, yaw: float, kind: String, road: Array) -> Array:
	var gx := gate_x(kind)
	var door := to_world(c, yaw, Vector2(float(DOOR_M[kind]) / FT, float(WALL_Z_M[kind]) / FT + 6.0))
	var gate := to_world(c, yaw, Vector2(gx, FRONT))
	var out := to_world(c, yaw, Vector2(gx, FRONT + 12.0))
	var best: Vector2 = road[0]
	var bd := INF
	for r in road:
		var dd := out.distance_squared_to(r)
		if dd < bd:
			bd = dd
			best = r
	return [door, gate, out, best]

static func _lane_samples(lane: Array) -> Array:
	var pts: Array = []
	for i in range(1, lane.size() - 1):
		var a: Vector2 = lane[i]
		var b: Vector2 = lane[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 4.0))
		for k in range(1, n + 1):
			pts.append(a.lerp(b, float(k) / float(n)))
	return pts

static func _valid(c: Vector2, yaw: float, kind: String, lots_: Array, road: Array) -> bool:
	for p in _outline(c, yaw, 12.0):
		if not ZONE.has_point(p):
			return false
	for r in road:
		if inside(c, yaw, r, 8.0):
			return false
	if inside(c, yaw, CACHE, 16.0):
		return false
	var mine: Array = lane_for(c, yaw, kind, road)
	var my_samples: Array = _lane_samples(mine)
	for lot in lots_:
		var c2: Vector2 = lot["c"]
		var y2: float = lot["yaw"]
		for p in _outline(c2, y2, 6.0):
			if inside(c, yaw, p, 6.0):
				return false
		for p in _outline(c, yaw, 6.0):
			if inside(c2, y2, p, 6.0):
				return false
		if inside(c2, y2, c, 0.0) or inside(c, yaw, c2, 0.0):
			return false
		for p in _lane_samples(lot["lane"]):
			if inside(c, yaw, p, 3.0):
				return false
		for p in my_samples:
			if inside(c2, y2, p, 3.0):
				return false
	# my own lane must not run back through my own fence after the gate
	for i in range(2, my_samples.size()):
		if inside(c, yaw, my_samples[i], 2.0):
			return false
	return true

static func _plan(scenes: Array) -> Array:
	var road: Array = _road_points()
	var out: Array = []
	for s in scenes:
		var sv: Vector2 = s
		var already := false
		for lot in out:
			if inside(lot["c"], lot["yaw"], sv, -6.0):
				already = true
		if already:
			continue
		var kind: String = KIND_ORDER[out.size() % KIND_ORDER.size()]
		var opts: Array = []
		for yaw in [0.0, PI, PI * 0.5, -PI * 0.5]:
			for lx in [0.0, -22.0, 22.0, -30.0, 30.0]:
				for lz in [34.0, 28.0, 38.0]:
					var off := to_world(Vector2.ZERO, float(yaw), Vector2(-float(lx), -float(lz)))
					var c := sv + off
					var key: float = absf(float(lx)) * 0.01 + absf(float(lz) - 34.0) * 0.01
					if _facing(c, float(yaw), road) <= 0.0:
						key += 100.0
					opts.append({"k": key, "c": c, "yaw": float(yaw)})
		opts.sort_custom(func(a, b): return float(a["k"]) < float(b["k"]))
		for o in opts:
			if _valid(o["c"], o["yaw"], kind, out, road):
				out.append({"c": o["c"], "yaw": o["yaw"], "kind": kind, "lane": lane_for(o["c"], o["yaw"], kind, road)})
				break
	var cand: Array = []
	var x := 250.0
	while x <= 545.0:
		var z := 130.0
		while z <= 330.0:
			for yaw in [0.0, PI]:
				var c2 := Vector2(x, z)
				var dist := INF
				for r in road:
					dist = minf(dist, c2.distance_to(r))
				var k2: float = dist - (8.0 if _facing(c2, float(yaw), road) > 0.0 else 0.0)
				cand.append({"k": k2, "c": c2, "yaw": float(yaw)})
			z += 10.0
		x += 10.0
	cand.sort_custom(func(a, b): return float(a["k"]) < float(b["k"]))
	while out.size() < 5:
		var kind2: String = KIND_ORDER[out.size() % KIND_ORDER.size()]
		var placed := false
		for k in cand:
			if _valid(k["c"], k["yaw"], kind2, out, road):
				out.append({"c": k["c"], "yaw": k["yaw"], "kind": kind2, "lane": lane_for(k["c"], k["yaw"], kind2, road)})
				placed = true
				break
		if not placed:
			break
	return out
