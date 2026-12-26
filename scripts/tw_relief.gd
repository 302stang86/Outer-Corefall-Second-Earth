class_name TwRelief
extends RefCounted
# Test World only: gentle relief on the crater floor. Gravel and dirt roads and worn paths sit a little lower with a low bank on each side,
# and the open ground gets small dirt mounds, long low ridges, shallow mud hollows and a few extra winding natural paths.
# Everything is laid into the ground heights before the ground mesh, the collision and every object is built, so things placed later
# sit on it. Settled places (houses, yards, field, ponds, fence, ruins, crash site, landmarks) stay flat. The spots below were chosen
# once (fixed list, not random at runtime) so they are always in the same place. All sizes are in feet; heights are added in meters.

static var enabled := false

const FT := 0.3048
# [x, z, radius]: round places where the ground stays as it was
const _CemPlan = preload("res://scripts/tw_cemetery_plan.gd")
const ZONES := [[-200,1050,175],[500,900,215],[100,-1350,175],[-760,-260,95],[-350,960,150],[0,-150,115],[60,1050,150],[-140,1180,60],[-760,-230,60]]
const TRAIL := [-10.0, -820.0, 100.0, -1350.0, 55.0]      # crash trail: from x,z to x,z and its half width
const RECTS := [[-420,-550,530,-490],[220,110,580,350],[-30,980,170,1120]]   # x0, z0, x1, z1: fence line, ruins, field
const SPOTS := [[-150,880],[-68,560],[-104,470],[-62,120],[52,-330],[72,-500],[130,640],[-190,300],[110,-430],[-100,-380],[150,-800],[-80,-900],[170,-1100],[-60,-1200],[220,500],[-184,307],[176,-1104],[-380,-510],[504,996],[562,338],[264,260]]
# [x, z, radius, height]
const MOUNDS := [[-592, -626, 18.5, 2.88],[-387, -7, 16.6, 2.6],[22, 845, 15.8, 2.9],[-948, 171, 13.9, 2.67],[748, -415, 15.9, 2.59],[-288, 578, 18.0, 2.87],[268, 578, 18.5, 3.55],[-260, 796, 16.1, 2.89],[399, 506, 13.5, 2.1],[355, -103, 13.1, 2.0],[308, -138, 19.0, 3.03],[780, 3, 18.1, 2.58],[469, 59, 18.6, 2.97],[134, -209, 13.8, 2.53],[-365, 194, 18.3, 3.16],[248, -451, 15.5, 2.65],[586, 66, 13.2, 2.64],[306, -777, 13.9, 2.19]]
# [x1, z1, x2, z2, x3, z3, half width, height]
const RIDGES := [[[630, 113],[686, 166],[760, 148], 10.5, 3.01],[[-206, -68],[-201, -12],[-160, 27], 13.0, 3.21],[[798, -99],[865, -54],[942, -81], 10.0, 3.08],[[-490, -195],[-444, -183],[-406, -156], 10.5, 3.38],[[-657, 116],[-666, 171],[-704, 211], 12.8, 2.97],[[737, -354],[767, -296],[786, -233], 12.7, 2.55]]
# [x, z, radius x, radius z, turn, depth]
const MUDS := [[587, -195, 26.2, 22.5, 1.7, 0.54],[-559, 563, 24.1, 21.5, 0.56, 0.68],[269, -62, 19.0, 14.7, 0.32, 0.67],[-607, -134, 30.4, 21.9, 0.35, 0.64],[-753, 106, 29.0, 27.9, 0.16, 0.79],[18, 762, 18.3, 15.8, 2.4, 0.51],[-788, 217, 29.2, 19.8, 2.41, 0.69],[216, -386, 18.9, 15.1, 0.92, 0.75],[-394, 652, 19.6, 12.4, 1.99, 0.79],[-832, 526, 29.7, 24.2, 1.08, 0.62]]
# extra worn dirt paths (control points, smoothed into curves)
const PATHS := [[[-503, 772],[-444, 623],[-334, 504],[-418, 344],[-506, 152],[-599, -58]],[[526, 791],[587, 658],[512, 509],[598, 418]],[[163, 404],[109, 256],[163, -4],[225, -242],[334, -402]],[[-283, -95],[-205, -300],[-335, -393],[-378, -461]],[[355, -347],[527, -414],[596, -582],[486, -865],[309, -1016]],[[-346, -658],[-201, -926],[-311, -1112]]]

static var _n: FastNoiseLite

static func _noise() -> FastNoiseLite:
	if _n == null:
		_n = FastNoiseLite.new()
		_n.seed = 1203
		_n.frequency = 0.03
	return _n

static func path_lines() -> Array:
	var out: Array = []
	for ln in PATHS:
		var pts: Array = []
		for q in ln:
			pts.append(Vector2(float(q[0]), float(q[1])))
		out.append(WorldData.smooth(pts, 8.0))
	return out

# 1 on ordinary ground, falling to 0 at (and near) the places that must stay flat.
static func open_k(p: Vector2) -> float:
	var k := 1.0
	for z in ZONES:
		k = minf(k, smoothstep(float(z[2]), float(z[2]) + 40.0, p.distance_to(Vector2(float(z[0]), float(z[1])))))
	var a := Vector2(TRAIL[0], TRAIL[1])
	var b := Vector2(TRAIL[2], TRAIL[3])
	k = minf(k, smoothstep(float(TRAIL[4]), float(TRAIL[4]) + 40.0, _seg_dist(p, a, b)))
	var rects: Array = RECTS
	if GameState.test_world_active:
		rects = RECTS + [_CemPlan.flat_rect()]      # Test World: the cemetery stays level
	for r in rects:
		var dx := maxf(maxf(float(r[0]) - p.x, p.x - float(r[2])), 0.0)
		var dz := maxf(maxf(float(r[1]) - p.y, p.y - float(r[3])), 0.0)
		k = minf(k, smoothstep(0.0, 40.0, Vector2(dx, dz).length()))
	for s in SPOTS:
		k = minf(k, smoothstep(30.0, 60.0, p.distance_to(Vector2(float(s[0]), float(s[1])))))
	return k

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

static func _bump(s: float) -> float:
	var u := clampf(s, 0.0, 1.0)
	var w := 1.0 - u * u
	return w * w

static func _min_dist(t: Terrain, lines: Array, pad_ft: float) -> PackedFloat32Array:
	var g := Terrain.GRID
	var d := PackedFloat32Array()
	d.resize(g * g)
	d.fill(1e9)
	var cf := t.cell / FT                       # feet per grid square
	var half := (g - 1) * 0.5
	for ln in lines:
		var pts: Array = ln
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var gx0 := maxi(int(floor((minf(a.x, b.x) - pad_ft) / cf + half)), 0)
			var gx1 := mini(int(ceil((maxf(a.x, b.x) + pad_ft) / cf + half)), g - 1)
			var gz0 := maxi(int(floor((minf(a.y, b.y) - pad_ft) / cf + half)), 0)
			var gz1 := mini(int(ceil((maxf(a.y, b.y) + pad_ft) / cf + half)), g - 1)
			for gz in range(gz0, gz1 + 1):
				for gx in range(gx0, gx1 + 1):
					var p := Vector2((gx - half) * cf, (gz - half) * cf)
					var dd := _seg_dist(p, a, b)
					var idx := gz * g + gx
					if dd < d[idx]:
						d[idx] = dd
	return d

static func apply(t: Terrain) -> void:
	var g := Terrain.GRID
	var cf := t.cell / FT
	var half := (g - 1) * 0.5
	var nz := _noise()
	t.relief_dirt.resize(g * g)
	t.relief_mud.resize(g * g)
	t.relief_dirt.fill(0.0)
	t.relief_mud.fill(0.0)
	# ---- roads and paths: a shallow trough with a low bank either side
	var gravel: Array = WorldData.gravel_lines()
	var worn: Array = WorldData.worn_lines().duplicate()
	worn.append(WorldData.MAIN_ROAD_FT)
	worn.append(WorldData.RUINS_ROAD_FT)
	worn.append_array(path_lines())
	var dg := _min_dist(t, gravel, 30.0)
	var dw := _min_dist(t, worn, 24.0)
	for gz in g:
		for gx in g:
			var i := gz * g + gx
			if dg[i] > 30.0 and dw[i] > 24.0:
				continue
			var p := Vector2((gx - half) * cf, (gz - half) * cf)
			var k := open_k(p)
			if k <= 0.0:
				continue
			var mod := 0.75 + 0.5 * (nz.get_noise_2d(p.x * 0.4, p.y * 0.4) * 0.5 + 0.5)
			var trough := 0.0
			var bank := 0.0
			if dg[i] <= 30.0:
				trough = maxf(trough, 0.65 * exp(-pow(dg[i] / 6.0, 2.0)))
				bank = maxf(bank, 0.8 * exp(-pow((dg[i] - 14.0) / 6.0, 2.0)))
			if dw[i] <= 24.0:
				trough = maxf(trough, 0.45 * exp(-pow(dw[i] / 4.5, 2.0)))
				bank = maxf(bank, 0.55 * exp(-pow((dw[i] - 10.0) / 4.5, 2.0)))
			t.heights[i] += (bank - trough) * FT * mod * k
	# ---- dirt mounds
	for m in MOUNDS:
		var c := Vector2(float(m[0]), float(m[1]))
		var r := float(m[2])
		var h := float(m[3])
		var reach := r * 1.3
		for gz in range(maxi(int(floor((c.y - reach) / cf + half)), 0), mini(int(ceil((c.y + reach) / cf + half)), g - 1) + 1):
			for gx in range(maxi(int(floor((c.x - reach) / cf + half)), 0), mini(int(ceil((c.x + reach) / cf + half)), g - 1) + 1):
				var p := Vector2((gx - half) * cf, (gz - half) * cf)
				var rr := p.distance_to(c) * (1.0 + 0.18 * nz.get_noise_2d(p.x, p.y))
				var w := _bump(rr / r)
				if w > 0.0:
					var i := gz * g + gx
					var k := open_k(p)
					t.heights[i] += h * FT * w * k
					t.relief_dirt[i] = maxf(t.relief_dirt[i], clampf(w * 1.6, 0.0, 1.0) * k)
	# ---- long low ridges
	for rd in RIDGES:
		var a := Vector2(float(rd[0][0]), float(rd[0][1]))
		var b := Vector2(float(rd[1][0]), float(rd[1][1]))
		var c2 := Vector2(float(rd[2][0]), float(rd[2][1]))
		var hw := float(rd[3])
		var h2 := float(rd[4])
		var lo := Vector2(minf(a.x, minf(b.x, c2.x)), minf(a.y, minf(b.y, c2.y))) - Vector2(hw * 1.4, hw * 1.4)
		var hi := Vector2(maxf(a.x, maxf(b.x, c2.x)), maxf(a.y, maxf(b.y, c2.y))) + Vector2(hw * 1.4, hw * 1.4)
		for gz in range(maxi(int(floor(lo.y / cf + half)), 0), mini(int(ceil(hi.y / cf + half)), g - 1) + 1):
			for gx in range(maxi(int(floor(lo.x / cf + half)), 0), mini(int(ceil(hi.x / cf + half)), g - 1) + 1):
				var p := Vector2((gx - half) * cf, (gz - half) * cf)
				var dd := minf(_seg_dist(p, a, b), _seg_dist(p, b, c2))
				var w := _bump(dd / hw)
				if w > 0.0:
					var i := gz * g + gx
					var k := open_k(p)
					var along := 0.8 + 0.3 * (nz.get_noise_2d(p.x * 0.7, p.y * 0.7) * 0.5 + 0.5)
					t.heights[i] += h2 * FT * w * along * k
					t.relief_dirt[i] = maxf(t.relief_dirt[i], clampf(w * 1.6, 0.0, 1.0) * k)
	# ---- shallow mud hollows
	for md in MUDS:
		var c3 := Vector2(float(md[0]), float(md[1]))
		var rx := float(md[2])
		var rz := float(md[3])
		var turn := float(md[4])
		var dep := float(md[5])
		var reach2 := maxf(rx, rz) * 1.3
		for gz in range(maxi(int(floor((c3.y - reach2) / cf + half)), 0), mini(int(ceil((c3.y + reach2) / cf + half)), g - 1) + 1):
			for gx in range(maxi(int(floor((c3.x - reach2) / cf + half)), 0), mini(int(ceil((c3.x + reach2) / cf + half)), g - 1) + 1):
				var p := Vector2((gx - half) * cf, (gz - half) * cf)
				var q := (p - c3).rotated(-turn)
				var s := Vector2(q.x / rx, q.y / rz).length() * (1.0 + 0.15 * nz.get_noise_2d(p.x * 1.3, p.y * 1.3))
				if s < 1.0:
					var i := gz * g + gx
					var k := open_k(p)
					var tt := clampf((s - 0.35) / 0.65, 0.0, 1.0)
					t.heights[i] -= dep * FT * (1.0 - tt * tt * (3.0 - 2.0 * tt)) * k
					t.relief_mud[i] = maxf(t.relief_mud[i], (1.0 - smoothstep(0.55, 1.0, s)) * k)
	if GameState.test_world_active:
		_level_cemetery(t)

# The cemetery ground is made level: one height across everything inside (and just outside) the fence, the average of what was there,
# easing back into the natural ground over 70 ft so no step shows. The natural ground under the site varies by nearly six feet.
# Everything built later (fence, graves, mausoleum, gate, benches) reads this ground, so it all sits level.
static func _level_cemetery(t: Terrain) -> void:
	var g := Terrain.GRID
	var cf := t.cell / FT
	var half := (g - 1) * 0.5
	var r: Array = _CemPlan.flat_rect()
	var sum := 0.0
	var cnt := 0
	var lo_x := int(floor(float(r[0]) / cf + half))
	var hi_x := int(ceil(float(r[2]) / cf + half))
	var lo_z := int(floor(float(r[1]) / cf + half))
	var hi_z := int(ceil(float(r[3]) / cf + half))
	for gz in range(lo_z, hi_z + 1):
		for gx in range(lo_x, hi_x + 1):
			sum += t.heights[gz * g + gx]
			cnt += 1
	if cnt == 0:
		return
	var level: float = sum / float(cnt)
	var blend := 70.0
	var reach := int(ceil(blend / cf)) + 1
	for gz in range(maxi(lo_z - reach, 0), mini(hi_z + reach, g - 1) + 1):
		for gx in range(maxi(lo_x - reach, 0), mini(hi_x + reach, g - 1) + 1):
			var p := Vector2((gx - half) * cf, (gz - half) * cf)
			var dx := maxf(maxf(float(r[0]) - p.x, p.x - float(r[2])), 0.0)
			var dz := maxf(maxf(float(r[1]) - p.y, p.y - float(r[3])), 0.0)
			var w := 1.0 - smoothstep(0.0, blend, Vector2(dx, dz).length())
			if w > 0.0:
				var i := gz * g + gx
				t.heights[i] = lerpf(t.heights[i], level, w)
				t.relief_dirt[i] *= (1.0 - w)
				t.relief_mud[i] *= (1.0 - w)
