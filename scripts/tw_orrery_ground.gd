extends RefCounted
# Orrery Pit painted ground. Roads, sidewalks, gravel, yards, plazas, farm soil and the cemetery lawn are painted into two small mask
# images that the ground shader (shaders/orrery_ground.gdshader) blends with the painted tiles, so the ground is one surface with no
# strips laid on top of it. Painting is exclusive: each pixel holds one layer (or none, which is soil outside the city and lawn inside it).
# Feet, pit-local, X east, Z south. Mask A channels: asphalt, sidewalk, gravel, pad concrete. Mask B channels: dirt track, tilled, cemetery grass, lawn.

const SZ := 2048
const ASPHALT := 0
const SIDEWALK := 1
const GRAVEL := 2
const CONCRETE := 3
const DIRT := 4
const TILLED := 5
const CEMETERY := 6
const LAWN := 7

var half_ft := 2800.0
var _a := PackedByteArray()
var _b := PackedByteArray()
var clip_c := Vector2.ZERO       # sidewalks are only painted inside this ellipse (the city)
var clip_r := Vector2.ONE

func _init(half: float) -> void:
	half_ft = half
	_a.resize(SZ * SZ * 4)
	_b.resize(SZ * SZ * 4)

func _px(ft: float) -> float:
	return (ft + half_ft) / (2.0 * half_ft) * float(SZ)

func _put(ix: int, iy: int, layer: int) -> void:
	var i := (iy * SZ + ix) * 4
	_a[i] = 0
	_a[i + 1] = 0
	_a[i + 2] = 0
	_a[i + 3] = 0
	_b[i] = 0
	_b[i + 1] = 0
	_b[i + 2] = 0
	_b[i + 3] = 0
	if layer < 4:
		_a[i + layer] = 255
	else:
		_b[i + layer - 4] = 255

func _inside_clip(p: Vector2) -> bool:
	var d := (p - clip_c) / clip_r
	return d.length_squared() <= 0.94 * 0.94

func rect(x0: float, z0: float, w: float, d: float, layer: int) -> void:
	var ix0 := maxi(int(floor(_px(x0))), 0)
	var ix1 := mini(int(ceil(_px(x0 + w))), SZ - 1)
	var iy0 := maxi(int(floor(_px(z0))), 0)
	var iy1 := mini(int(ceil(_px(z0 + d))), SZ - 1)
	for iy in range(iy0, iy1 + 1):
		for ix in range(ix0, ix1 + 1):
			_put(ix, iy, layer)

func disc(c: Vector2, r: float, layer: int) -> void:
	var ix0 := maxi(int(floor(_px(c.x - r))), 0)
	var ix1 := mini(int(ceil(_px(c.x + r))), SZ - 1)
	var iy0 := maxi(int(floor(_px(c.y - r))), 0)
	var iy1 := mini(int(ceil(_px(c.y + r))), SZ - 1)
	var s := 2.0 * half_ft / float(SZ)
	for iy in range(iy0, iy1 + 1):
		for ix in range(ix0, ix1 + 1):
			var p := Vector2((float(ix) + 0.5) * s - half_ft, (float(iy) + 0.5) * s - half_ft)
			if p.distance_to(c) <= r:
				_put(ix, iy, layer)

# A line of points painted with a round-ended stroke; clip: only inside the city ellipse.
func capsule(pts: Array, width: float, layer: int, clip := false) -> void:
	var s := 2.0 * half_ft / float(SZ)
	var hw := width * 0.5
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ix0 := maxi(int(floor(_px(minf(a.x, b.x) - hw))), 0)
		var ix1 := mini(int(ceil(_px(maxf(a.x, b.x) + hw))), SZ - 1)
		var iy0 := maxi(int(floor(_px(minf(a.y, b.y) - hw))), 0)
		var iy1 := mini(int(ceil(_px(maxf(a.y, b.y) + hw))), SZ - 1)
		var ab := b - a
		var l2 := ab.length_squared()
		for iy in range(iy0, iy1 + 1):
			for ix in range(ix0, ix1 + 1):
				var p := Vector2((float(ix) + 0.5) * s - half_ft, (float(iy) + 0.5) * s - half_ft)
				var t := 0.0 if l2 == 0.0 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
				if p.distance_to(a + ab * t) <= hw:
					if clip and not _inside_clip(p):
						continue
					_put(ix, iy, layer)

func textures() -> Array:
	var ia := Image.create_from_data(SZ, SZ, false, Image.FORMAT_RGBA8, _a)
	var ib := Image.create_from_data(SZ, SZ, false, Image.FORMAT_RGBA8, _b)
	ia.generate_mipmaps()
	ib.generate_mipmaps()
	return [ImageTexture.create_from_image(ia), ImageTexture.create_from_image(ib)]
