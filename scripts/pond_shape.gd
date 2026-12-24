class_name PondShape
extends RefCounted
# The farm pond outline: an odd kidney-bean shape, in feet around WorldData.POND_FT.
# n(p) is 1.0 on the shoreline, below 1.0 in the water and above 1.0 on the bank.

const BITE_ANGLE := -1.9          # direction of the notch in the bean
const LONG_X := 1.45
const SHORT_Z := 0.78
const DOCK_ANGLE := -0.35        # where the fishing dock leaves the shore
const WADE_DEPTH := 0.61         # metres (2 ft): the deepest anyone can wade
const SCALE := 80.0               # shoreline size; the water covers about 17,000 sq ft (four times the old pond)

static func shore_r(a: float) -> float:
	var e := 1.0 / sqrt(pow(cos(a) / LONG_X, 2.0) + pow(sin(a) / SHORT_Z, 2.0))
	var d := wrapf(a - BITE_ANGLE, -PI, PI)
	var bite := 1.0 - 0.34 * exp(-pow(d / 0.62, 2.0))
	var wob := 1.0 + 0.07 * sin(3.0 * a + 1.0) + 0.045 * sin(5.0 * a + 2.3) + 0.03 * sin(8.0 * a)
	return SCALE * e * bite * wob

# Normalized distance: 1.0 at the shore.
static func n(p_ft: Vector2) -> float:
	var q := p_ft - WorldData.POND_FT
	return q.length() / shore_r(q.angle())

# A point on the shoreline (feet) at angle a.
static func shore_point(a: float, out_ft := 0.0) -> Vector2:
	return WorldData.POND_FT + Vector2.from_angle(a) * (shore_r(a) + out_ft)
