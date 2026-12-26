class_name WorldData
extends RefCounted
# All Vespera Basin positions come from Map Vespera Basin v3. Units in the data are FEET.
# X is east, Z is south (negative Z is north). The crater center is 0, 0.

const FT := 0.3048
const _RuinPlan = preload("res://scripts/tw_ruin_plan.gd")
const _CemPlan = preload("res://scripts/tw_cemetery_plan.gd")

# Zone radii in feet (Game Mechanics / Map Vespera Basin v3)
const FLOOR_RADIUS_FT := 1400.0
const OXYGEN_LINE_FT := 1561.0
const WALL_RADIUS_FT := 1722.5

# Clock (Calendar and Weather v3): 18 game hours per day, 1 game hour = 2 real minutes.
const HOURS_PER_DAY := 18.0
const REAL_SECONDS_PER_GAME_HOUR := 120.0
const SUNRISE_HOUR := 4.0     # suggested, Fall has 10 hours of daylight
const SUNSET_HOUR := 14.0
const START_DAY := 3
const START_HOUR := 5.0       # the MC wakes on Day 3 at hour 5

# Player numbers (Game Mechanics v21)
const WALK_SPEED := 3.5
const RUN_SPEED := 5.0
const CROUCH_SPEED := 1.75
const BASE_HEALTH := 100.0
const BASE_STAMINA := 100.0
const OXYGEN_SECONDS := 60.0            # on the crater wall, above the oxygen line
const POCKET_OXYGEN_SECONDS := 180.0    # inside the wreck's pocket (gentler, never deadly)
const POCKET_OXYGEN_FLOOR := 0.25

const SHELA_HOUSE_FT := Vector2(-200, 1050)
const SURVIVORS_FT := Vector2(500, 900)
const WRECK_FT := Vector2(100, -1350)
const WRECK_POCKET_RADIUS_FT := 120.0
const POND_FT := Vector2(-350, 960)
const FIELD_FT := Vector2(60, 1050)       # 200 by 140 ft
const FIELD_SIZE_FT := Vector2(200, 140)
const DRY_POND_FT := Vector2(0, -150)
const FENCE_Z_FT := -520.0                # runs east to west, 900 ft long, gap at x 60

const MAIN_ROAD_FT := [Vector2(-200, 1050), Vector2(-120, 700), Vector2(-50, 300), Vector2(0, -150), Vector2(60, -520), Vector2(100, -1300)]
const SURVIVOR_ROAD_FT := [Vector2(-200, 1050), Vector2(100, 1000), Vector2(500, 900)]
const RUINS_ROAD_FT := [Vector2(-50, 300), Vector2(250, 250), Vector2(450, 150)]

# Road and path routes are hand-placed control points (feet) that are smoothed into gentle curves by smooth().
# Gravel: Shela's front door to the three survivor houses (through each yard gate to the door) and out to the repair shop's parking pad.
const GRAVEL_CTRL_FT := [
	[Vector2(-200, 1073), Vector2(-182, 1100), Vector2(-140, 1128), Vector2(-60, 1146), Vector2(40, 1138), Vector2(150, 1150), Vector2(250, 1128), Vector2(318, 1085), Vector2(368, 1040), Vector2(381, 1006), Vector2(390, 986), Vector2(394.4, 980)],
	[Vector2(340, 1068), Vector2(400, 1085), Vector2(460, 1074), Vector2(497, 1058), Vector2(500, 1049), Vector2(502, 1034)],
	[Vector2(470, 1078), Vector2(540, 1071), Vector2(590, 1052), Vector2(618, 1028), Vector2(620, 1006), Vector2(613.8, 986)],
	[Vector2(-200, 1073), Vector2(-172, 1070), Vector2(-152, 1050), Vector2(-158, 1000), Vector2(-168, 940), Vector2(-150, 860), Vector2(-132, 780), Vector2(-130, 700), Vector2(-170, 620), Vector2(-230, 545), Vector2(-310, 470), Vector2(-380, 395), Vector2(-450, 330), Vector2(-530, 230), Vector2(-590, 130), Vector2(-640, 40), Vector2(-690, -60), Vector2(-722, -150), Vector2(-734, -205), Vector2(-738, -228)],
	[Vector2(-738, -230), Vector2(-743, -238), Vector2(-745.7, -242)],
]
# Worn dirt paths (no grass): field spur (kept), goat pen gate, shed door, and on to the pond dock.
const WORN_CTRL_FT := [
	[Vector2(-182, 1074), Vector2(-140, 1062), Vector2(-90, 1054), Vector2(-45, 1050)],
	[Vector2(-200, 1073), Vector2(-206, 1105), Vector2(-209, 1126), Vector2(-210, 1141)],
	[Vector2(-209, 1128), Vector2(-190, 1106), Vector2(-165, 1090), Vector2(-142, 1083), Vector2(-125, 1086), Vector2(-125, 1089)],
	[Vector2(-142, 1083), Vector2(-150, 1068), Vector2(-152, 1050)],
	[Vector2(-163, 946), Vector2(-195, 934), Vector2(-222, 925), Vector2(-240, 921)],
]
# Repair shop parking pad: a rounded gravel area south of the shop front (centre, half-sizes in feet, turn in radians).
const PARK_CENTER_FT := Vector2(-738, -228)
const PARK_HALF_FT := Vector2(24, 15)
const PARK_TURN := 0.2

static var _gravel_cache: Array = []
static var _worn_cache: Array = []

static func gravel_lines() -> Array:
	if _gravel_cache.is_empty():
		for ln in GRAVEL_CTRL_FT:
			_gravel_cache.append(smooth(ln, 10.0))
	if GameState.test_world_active:
		# Test World: a gravel lane from each ruined home's door through its yard gate to the ruins road (same gravel as the survivors' houses)
		var all: Array = _gravel_cache.duplicate()
		for ln in _RuinPlan.lanes():
			all.append(smooth(ln, 10.0))
		for ln in _CemPlan.path_lines():        # the cemetery's gravel path from its gate to the mausoleum
			all.append(smooth(ln, 10.0))
		return all
	return _gravel_cache

static func worn_lines() -> Array:
	if _worn_cache.is_empty():
		for ln in WORN_CTRL_FT:
			_worn_cache.append(smooth(ln, 8.0))
	if GameState.test_world_active:
		var all: Array = _worn_cache.duplicate()
		for ln in _CemPlan.spur_lines():         # worn dirt spur from the cemetery gate to the existing worn path
			all.append(smooth(ln, 8.0))
		return all
	return _worn_cache

# Centripetal Catmull-Rom curve through the control points, sampled about every step feet.
static func smooth(pts: Array, step: float) -> Array:
	var out: Array = []
	var n := pts.size()
	if n < 3:
		return pts.duplicate()
	for i in n - 1:
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p0: Vector2 = pts[i - 1] if i > 0 else p1 * 2.0 - p2
		var p3: Vector2 = pts[i + 2] if i + 2 < n else p2 * 2.0 - p1
		var t0 := 0.0
		var t1 := t0 + sqrt(maxf(p0.distance_to(p1), 0.001))
		var t2 := t1 + sqrt(maxf(p1.distance_to(p2), 0.001))
		var t3 := t2 + sqrt(maxf(p2.distance_to(p3), 0.001))
		var segs := maxi(1, int(ceil(p1.distance_to(p2) / step)))
		for k in segs:
			var t := t1 + (t2 - t1) * float(k) / float(segs)
			var a1 := p0 * ((t1 - t) / (t1 - t0)) + p1 * ((t - t0) / (t1 - t0))
			var a2 := p1 * ((t2 - t) / (t2 - t1)) + p2 * ((t - t1) / (t2 - t1))
			var a3 := p2 * ((t3 - t) / (t3 - t2)) + p3 * ((t - t2) / (t3 - t2))
			var b1 := a1 * ((t2 - t) / (t2 - t0)) + a2 * ((t - t0) / (t2 - t0))
			var b2 := a2 * ((t3 - t) / (t3 - t1)) + a3 * ((t - t1) / (t3 - t1))
			out.append(b1 * ((t2 - t) / (t2 - t1)) + b2 * ((t - t1) / (t2 - t1)))
	out.append(pts[n - 1])
	return out

static func ft_to_m(p: Vector2) -> Vector2:
	return p * FT
