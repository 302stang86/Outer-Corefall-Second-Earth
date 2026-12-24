class_name WorldData
extends RefCounted
# All Vespera Basin positions come from Map Vespera Basin v3. Units in the data are FEET.
# X is east, Z is south (negative Z is north). The crater center is 0, 0.

const FT := 0.3048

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

# Gravel roads: Shela's house to the three survivor houses, house to house, and out to the repair shop.
const GRAVEL_ROADS_FT := [
	[Vector2(-200, 1068), Vector2(-175, 1110), Vector2(-120, 1138), Vector2(0, 1142), Vector2(160, 1142), Vector2(300, 1110), Vector2(380, 1060), Vector2(380, 1003)],
	[Vector2(380, 1040), Vector2(440, 1062), Vector2(500, 1062), Vector2(500, 1049)],
	[Vector2(500, 1062), Vector2(570, 1045), Vector2(620, 1030), Vector2(620, 1004)],
	[Vector2(-200, 1068), Vector2(-150, 1058), Vector2(-150, 900), Vector2(-120, 700), Vector2(-250, 520), Vector2(-420, 330), Vector2(-600, 60), Vector2(-715, -170), Vector2(-746, -238)],
]
# Worn dirt paths (no grass): from Shela's door to the field, the goat pen and the shed.
const WORN_PATHS_FT := [
	[Vector2(-190, 1062), Vector2(-100, 1055), Vector2(-45, 1050)],
	[Vector2(-200, 1066), Vector2(-205, 1100), Vector2(-210, 1140)],
	[Vector2(-200, 1066), Vector2(-160, 1075), Vector2(-125, 1086)],
]

static func ft_to_m(p: Vector2) -> Vector2:
	return p * FT
