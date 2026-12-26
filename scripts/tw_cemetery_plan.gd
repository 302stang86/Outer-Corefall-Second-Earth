extends RefCounted
# Test World community cemetery: the layout as plain numbers (feet, X east, Z south). No game-script dependencies, so the ground, the
# tree planter, the wildlife and the builder (tw_cemetery.gd) can all read it. Layout is ChatGPT's Graveyard Layout and Design v1,
# moved 25 ft east so the fence clears the ridge that ends near (-406, -156).

const CX := -285.0                      # centre line of the path and the mausoleum
const X0 := -375.0
const X1 := -195.0
const Z0 := -360.0                      # north (back) fence
const Z1 := -140.0                      # south fence with the gate
const GATE_HALF := 5.0                  # 10 ft clear opening
const MAUS := Vector2(-285.0, -337.0)   # mausoleum centre (door faces south)
const BENCHES := [Vector2(-300.0, -322.0), Vector2(-270.0, -322.0)]
const PATH_END := Vector2(-285.0, -324.0)

# Row z, then [x, fresh?] per grave. 32 older and 8 fresh, grouped as the design describes.
const ROWS := [
	[-291.0, [[-360.5 + 25.0, 0], [-353.5 + 25.0, 0], [-339.0 + 25.0, 0], [-327.0 + 25.0, 1], [-290.5 + 25.0, 0], [-283.5 + 25.0, 0], [-269.0 + 25.0, 0], [-257.0 + 25.0, 0]]],
	[-275.0, [[-363.0 + 25.0, 0], [-351.0 + 25.0, 0], [-336.5 + 25.0, 1], [-329.5 + 25.0, 0], [-288.0 + 25.0, 0], [-281.0 + 25.0, 1], [-274.0 + 25.0, 0], [-257.0 + 25.0, 0]]],
	[-259.0, [[-358.0 + 25.0, 0], [-351.0 + 25.0, 0], [-344.0 + 25.0, 0], [-327.0 + 25.0, 0], [-293.0 + 25.0, 0], [-281.0 + 25.0, 0], [-269.0 + 25.0, 0], [-257.0 + 25.0, 1]]],
	[-243.0, [[-360.5 + 25.0, 1], [-353.5 + 25.0, 0], [-339.0 + 25.0, 0], [-327.0 + 25.0, 0], [-293.0 + 25.0, 0], [-281.0 + 25.0, 0], [-266.5 + 25.0, 1], [-259.5 + 25.0, 0]]],
	[-227.0, [[-363.0 + 25.0, 0], [-351.0 + 25.0, 1], [-339.0 + 25.0, 0], [-327.0 + 25.0, 0], [-293.0 + 25.0, 0], [-281.0 + 25.0, 0], [-266.5 + 25.0, 0], [-259.5 + 25.0, 1]]],
]

const OLD_KINDS := ["old_slab", "old_arch", "old_cross", "old_low", "old_cracked", "old_fallen"]
const OLD_COUNTS := [8, 8, 4, 5, 4, 3]
const FRESH_KINDS := ["fresh_arch", "fresh_slab"]
const FRESH_COUNTS := [5, 3]

static var _graves: Array = []

# [{p: Vector2 feet (headstone centre), fresh: bool, kind: String, yaw: float}], fixed order and fixed shapes every time.
static func graves() -> Array:
	if not _graves.is_empty():
		return _graves
	var rng := RandomNumberGenerator.new()
	rng.seed = 5551225
	var old_pool: Array = []
	for i in OLD_KINDS.size():
		for n in OLD_COUNTS[i]:
			old_pool.append(OLD_KINDS[i])
	var fresh_pool: Array = []
	for i in FRESH_KINDS.size():
		for n in FRESH_COUNTS[i]:
			fresh_pool.append(FRESH_KINDS[i])
	for pool in [old_pool, fresh_pool]:
		for i in range(pool.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = pool[i]
			pool[i] = pool[j]
			pool[j] = t
	for row in ROWS:
		for g in row[1]:
			var fresh: bool = int(g[1]) == 1
			var kind: String = fresh_pool.pop_back() if fresh else old_pool.pop_back()
			var yaw := 0.0 if fresh else rng.randf_range(-0.04, 0.04)
			var x := float(g[0]) + (0.0 if fresh else rng.randf_range(-0.4, 0.4))
			_graves.append({"p": Vector2(x, float(row[0])), "fresh": fresh, "kind": kind, "yaw": yaw})
	return _graves

# The ground that stays flat (a little bigger than the fence) for TwRelief: x0, z0, x1, z1.
static func flat_rect() -> Array:
	return [X0 - 3.0, Z0 - 3.0, X1 + 3.0, Z1 + 3.0]

static func centre() -> Vector2:
	return Vector2((X0 + X1) * 0.5, (Z0 + Z1) * 0.5)

static func inside(p: Vector2, margin := 0.0) -> bool:
	return p.x > X0 - margin and p.x < X1 + margin and p.y > Z0 - margin and p.y < Z1 + margin

# Gravel path inside the fence (the ground paints it as gravel) and a worn dirt spur from the gate to the existing worn path.
static func path_lines() -> Array:
	return [[Vector2(CX, Z1 + 8.0), Vector2(CX, -230.0), PATH_END]]

static func spur_lines() -> Array:
	return [[Vector2(CX, Z1 + 4.0), Vector2(CX, -122.0), Vector2(-284.0, -105.0), Vector2(-283.0, -95.0)]]
