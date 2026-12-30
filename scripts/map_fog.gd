extends Node
# Mini map fog of war. Each crater keeps a grid of cells; walking reveals a circle around the player and it stays revealed.
# Dots on the map (buildings with people, key items) show only once their cell is seen or the story has told the player about them
# (tell("Name")). Streets and buildings are hidden by the fog texture until the ground around them has been seen.
# Saved with the game (compressed text). Feet everywhere.

const N := 160
const SEE_FT := 350.0
const _PIT_X := 1000.0

var main: Node
var player: Player
var grids := {}          # crater key -> PackedByteArray (N*N, 1 = seen)
var told := {}           # crater key -> {name: true}
var _t := 0.0
var _tex := {}           # crater key -> ImageTexture
var _dirty := {}

func key() -> String:
	return "orrery" if player.origin_m.x > _PIT_X else "vespera"

func _extent() -> float:
	return player.wall_r_ft + 80.0

func _grid(k: String) -> PackedByteArray:
	if not grids.has(k):
		var g := PackedByteArray()
		g.resize(N * N)
		grids[k] = g
	return grids[k]

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or player == null:
		return
	_t = 0.4
	var k := key()
	var g := _grid(k)
	var ext := _extent()
	var p := Vector2(player.global_position.x - player.origin_m.x, player.global_position.z - player.origin_m.z) / 0.3048
	var cell := 2.0 * ext / float(N)
	var r := int(ceil(SEE_FT / cell))
	var cx := int((p.x + ext) / cell)
	var cz := int((p.y + ext) / cell)
	var changed := false
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := cx + dx
			var z := cz + dz
			if x < 0 or z < 0 or x >= N or z >= N:
				continue
			var cc := Vector2((float(x) + 0.5) * cell - ext, (float(z) + 0.5) * cell - ext)
			if cc.distance_to(p) <= SEE_FT and g[z * N + x] == 0:
				g[z * N + x] = 1
				changed = true
	if changed:
		grids[k] = g
		_dirty[k] = true

func is_seen(ft: Vector2) -> bool:
	var k := key()
	var ext := _extent()
	var cell := 2.0 * ext / float(N)
	var x := int((ft.x + ext) / cell)
	var z := int((ft.y + ext) / cell)
	if x < 0 or z < 0 or x >= N or z >= N:
		return false
	return _grid(k)[z * N + x] == 1

func tell(spot_name: String) -> void:
	var k := key()
	if not told.has(k):
		told[k] = {}
	told[k][spot_name] = true

func spot_known(spot_name: String, ft: Vector2) -> bool:
	var k := key()
	return (told.has(k) and told[k].has(spot_name)) or is_seen(ft)

# Fog picture for the current crater: dark where unseen, clear where seen (soft edges from linear filtering).
func fog_texture() -> ImageTexture:
	var k := key()
	var g := _grid(k)
	if _tex.has(k) and not _dirty.get(k, false):
		return _tex[k]
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var dark := Color(0.01, 0.04, 0.07, 0.97)
	for z in N:
		for x in N:
			img.set_pixel(x, z, Color(0, 0, 0, 0) if g[z * N + x] == 1 else dark)
	var t := ImageTexture.create_from_image(img)
	_tex[k] = t
	_dirty[k] = false
	return t

func save() -> Dictionary:
	var out := {"grids": {}, "told": told}
	for k in grids:
		var b: PackedByteArray = grids[k]
		out["grids"][k] = Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE))
	return out

func restore(d: Dictionary) -> void:
	grids.clear()
	_tex.clear()
	_dirty.clear()
	told = d.get("told", {})
	var gd: Dictionary = d.get("grids", {})
	for k in gd:
		var raw := Marshalls.base64_to_raw(String(gd[k]))
		var b := raw.decompress(N * N, FileAccess.COMPRESSION_DEFLATE)
		if b.size() == N * N:
			grids[k] = b
