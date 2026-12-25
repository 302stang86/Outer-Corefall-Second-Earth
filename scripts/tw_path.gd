class_name TwPath
extends RefCounted
# Test World only: finds a walkable route around buildings, fences, rocks and other solid things.
# It lays a grid over the ground, asks the physics world whether a person-sized capsule fits in each square
# (only the squares the search touches), and runs a straight-ahead-biased A* search, then pulls the route tight.

const CELL := 0.5
const MAX_EXPAND := 5000
const WEIGHT := 1.35                # above 1 makes the search favour going straight at the goal (fewer squares to test)
const MAX_STEP := 0.5               # the ground may not rise more than this between the terrain and a solid top

var space: PhysicsDirectSpaceState3D
var terrain: Object
var exclude: Array[RID] = []
var mask := 1
var bad: Array[Vector3] = []        # spots where someone already got stuck: kept clear of the route
var _shape := CapsuleShape3D.new()
var _shape_q := PhysicsShapeQueryParameters3D.new()
var _ray_q := PhysicsRayQueryParameters3D.new()
var _free := {}

func _init(sp: PhysicsDirectSpaceState3D, t: Object, ex: Array[RID], m: int = 1, bad_spots: Array[Vector3] = []) -> void:
	space = sp
	terrain = t
	exclude = ex
	mask = m
	bad = bad_spots
	_shape.radius = 0.28
	_shape.height = 1.5
	_shape_q.shape = _shape
	_shape_q.collision_mask = m
	_shape_q.exclude = ex
	_ray_q.collision_mask = m
	_ray_q.exclude = ex

func _cell_of(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / CELL), roundi(p.z / CELL))

func _center(c: Vector2i) -> Vector3:
	var x := c.x * CELL
	var z := c.y * CELL
	var th: float = terrain.height_at(x, z)
	return Vector3(x, th, z)

func is_free(c: Vector2i) -> bool:
	if _free.has(c):
		return _free[c]
	var ok := _test(c)
	_free[c] = ok
	return ok

func _test(c: Vector2i) -> bool:
	var p := _center(c)
	for b in bad:
		if Vector2(b.x - p.x, b.z - p.z).length() < 0.9:
			return false
	# real ground height: the terrain, or a floor/slab just above it (shed floor, doorsteps)
	_ray_q.from = p + Vector3(0, 1.3, 0)
	_ray_q.to = p + Vector3(0, -1.0, 0)
	var ground := p.y
	var hit := space.intersect_ray(_ray_q)
	if not hit.is_empty():
		var hp: Vector3 = hit["position"]
		ground = hp.y
		if ground > p.y + MAX_STEP:
			return false
	_shape_q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, ground + 0.45 + 0.75, p.z))
	return space.intersect_shape(_shape_q, 1).is_empty()

# Route from "from" to "to" as world points (the last one is "to" itself). Empty when there is no way through.
func find(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var s := _cell_of(from)
	var g := _cell_of(to)
	_free[s] = true                  # she is standing there, so it is walkable by definition
	if not is_free(g):
		return out
	var open: Array = []
	var came := {}
	var cost := {s: 0.0}
	var closed := {}
	_push(open, 0.0, s)
	var n := 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
			Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
	while not open.is_empty():
		var cur := _pop(open)
		if closed.has(cur):
			continue
		closed[cur] = true
		if cur == g:
			return _build(came, cur, to)
		n += 1
		if n > MAX_EXPAND:
			break
		for d in dirs:
			var nb: Vector2i = cur + d
			if closed.has(nb) or not is_free(nb):
				continue
			var diag := d.x != 0 and d.y != 0
			if diag and not (is_free(cur + Vector2i(d.x, 0)) and is_free(cur + Vector2i(0, d.y))):
				continue             # no cutting corners
			var ng: float = float(cost[cur]) + (1.414 if diag else 1.0)
			if not cost.has(nb) or ng < float(cost[nb]):
				cost[nb] = ng
				came[nb] = cur
				_push(open, ng + WEIGHT * Vector2(nb - g).length(), nb)
	return out

func _build(came: Dictionary, last: Vector2i, to: Vector3) -> PackedVector3Array:
	var cells: Array[Vector2i] = [last]
	var cur := last
	while came.has(cur):
		cur = came[cur]
		cells.append(cur)
	cells.reverse()
	# pull the route tight: skip ahead to the furthest square that can be reached in a clear straight line
	var keep: Array[Vector2i] = []
	var i := 0
	while i < cells.size() - 1:
		var j := cells.size() - 1
		while j > i + 1 and not _line_free(cells[i], cells[j]):
			j -= 1
		keep.append(cells[j])
		i = j
	var out := PackedVector3Array()
	for k in range(0, keep.size() - 1):
		out.append(_center(keep[k]))
	out.append(to)
	return out

# Every square the straight line touches (and its neighbours across the line) must be free.
func _line_free(a: Vector2i, b: Vector2i) -> bool:
	var fa := Vector2(a)
	var fb := Vector2(b)
	var steps := int(ceil(fa.distance_to(fb) * 2.0))
	for k in range(1, steps):
		var p := fa.lerp(fb, float(k) / float(steps))
		var x0 := int(floor(p.x))
		var y0 := int(floor(p.y))
		for dx in 2:
			for dy in 2:
				if not is_free(Vector2i(x0 + dx, y0 + dy)):
					return false
	return true

func _push(h: Array, f: float, c: Vector2i) -> void:
	h.append([f, c])
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		var hp: Array = h[p]
		var hi: Array = h[i]
		if float(hp[0]) <= float(hi[0]):
			break
		h[p] = hi
		h[i] = hp
		i = p

func _pop(h: Array) -> Vector2i:
	var top: Array = h[0]
	var last: Array = h.pop_back()
	if not h.is_empty():
		h[0] = last
		var i := 0
		var n := h.size()
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < n and float((h[l] as Array)[0]) < float((h[m] as Array)[0]):
				m = l
			if r < n and float((h[r] as Array)[0]) < float((h[m] as Array)[0]):
				m = r
			if m == i:
				break
			var t: Array = h[m]
			h[m] = h[i]
			h[i] = t
			i = m
	var c: Vector2i = top[1]
	return c
