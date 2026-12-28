extends Node
# Moves the face of a character exported from Character Studio (CB-human). The studio writes blend shapes
# named JawOpen, MouthSmile, MouthFrown, MouthWide, MouthPucker, BrowUp, BrowDown, BrowAngry, BlinkLeft,
# BlinkRight and EyesWide on the Skin, Brows, Teeth and Tongue meshes. Add this node as a child of the model:
#
#   var rig = preload("res://scripts/face_rig.gd").new()
#   model.add_child(rig)
#   rig.setup(model)                 # false when the character was exported before expressions existed
#   rig.set_look("Panic")            # Neutral, Talking, Laughing, Panic, Angry, Sad, Surprised, Worried, Asleep
#   rig.speak(level)                 # every frame while this character talks: 0 (silent) to 1 (loud)
#
# Characters without blend shapes are skipped quietly, so this is safe to add everywhere.

const LOOKS := {
	"Neutral": {},
	"Talking": {"JawOpen": 0.2, "MouthWide": 0.1, "BrowUp": 0.1},
	"Laughing": {"JawOpen": 0.55, "MouthSmile": 1.0, "MouthWide": 0.35, "BrowUp": 0.25, "BlinkLeft": 0.5, "BlinkRight": 0.5},
	"Panic": {"JawOpen": 0.5, "MouthWide": 0.45, "MouthFrown": 0.25, "BrowUp": 1.0, "EyesWide": 1.0},
	"Angry": {"JawOpen": 0.1, "MouthFrown": 0.6, "BrowAngry": 1.0, "BrowDown": 0.3},
	"Sad": {"MouthFrown": 0.8, "BrowUp": 0.35, "BrowAngry": 0.45},
	"Surprised": {"JawOpen": 0.45, "BrowUp": 1.0, "EyesWide": 0.8, "MouthPucker": 0.2},
	"Worried": {"MouthFrown": 0.35, "BrowUp": 0.55, "BrowAngry": 0.35, "EyesWide": 0.35},
	"Asleep": {"BlinkLeft": 1.0, "BlinkRight": 1.0, "JawOpen": 0.08},
}
const SHAPES := ["JawOpen", "MouthSmile", "MouthFrown", "MouthWide", "MouthPucker", "BrowUp", "BrowDown", "BrowAngry", "BlinkLeft", "BlinkRight", "EyesWide"]

var auto_blink := true
var _targets: Array = []      # [{mesh, idx: {name: blend shape index}}]
var _want := {}               # look weights
var _cur := {}                # what is applied now
var _speech := 0.0
var _speech_cur := 0.0
var _blink_t := 2.0
var _blink_k := 0.0
var _t := 0.0
var _speed := 9.0

func setup(root: Node) -> bool:
	_targets.clear()
	for item in root.find_children("*", "MeshInstance3D", true, false):
		var m := item as MeshInstance3D
		if m.mesh == null or m.mesh.get_blend_shape_count() == 0:
			continue
		var idx := {}
		for n in SHAPES:
			var i := m.find_blend_shape_by_name(n)
			if i >= 0:
				idx[n] = i
		if not idx.is_empty():
			_targets.append({"mesh": m, "idx": idx})
	for n in SHAPES:
		_want[n] = 0.0
		_cur[n] = 0.0
	_blink_t = randf_range(1.5, 4.0)
	set_process(not _targets.is_empty())
	return not _targets.is_empty()

func has_face() -> bool:
	return not _targets.is_empty()

# A named look, or your own dictionary of shape weights. `speed` is how fast the face moves there.
func set_look(look, speed: float = 9.0) -> void:
	var d: Dictionary = LOOKS.get(look, {}) if look is String else look
	for n in SHAPES:
		_want[n] = float(d.get(n, 0.0))
	_speed = speed

func speak(level: float) -> void:
	_speech = clampf(level, 0.0, 1.0)

func _process(delta: float) -> void:
	_t += delta
	var k := 1.0 - exp(-_speed * delta)
	_speech_cur = lerpf(_speech_cur, _speech, 1.0 - exp(-22.0 * delta))
	# blinking
	if auto_blink:
		_blink_t -= delta
		if _blink_t <= 0.0:
			_blink_k = 1.0
			_blink_t = randf_range(2.2, 5.0)
	_blink_k = maxf(0.0, _blink_k - delta * 7.0)
	var blink := sin(clampf(_blink_k, 0.0, 1.0) * PI)
	for n in SHAPES:
		var w: float = _want[n]
		if n == "JawOpen":
			w = maxf(w, _speech_cur * 0.62)
		elif n == "MouthWide":
			w = clampf(w + _speech_cur * 0.12 * (0.5 + 0.5 * sin(_t * 11.0)), 0.0, 1.0)
		elif n == "MouthPucker":
			w = clampf(w + _speech_cur * 0.12 * (0.5 + 0.5 * sin(_t * 7.0 + 1.0)), 0.0, 1.0)
		elif n == "BrowUp":
			w = clampf(w + _speech_cur * 0.12, 0.0, 1.0)
		elif n == "BlinkLeft" or n == "BlinkRight":
			w = maxf(w, blink)
		_cur[n] = lerpf(_cur[n], w, k)
	for t in _targets:
		var m: MeshInstance3D = t["mesh"]
		if not is_instance_valid(m):
			continue
		var idx: Dictionary = t["idx"]
		for n in idx:
			m.set_blend_shape_value(idx[n], _cur[n])

# Loudness over time of a voice clip, for speak(). Reads 16-bit WAV clips; anything else returns an empty array
# and the caller can fall back to a flapping jaw.
static func envelope(stream: AudioStream, window: float = 0.025) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var wav := stream as AudioStreamWAV
	if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS:
		return out
	var d: PackedByteArray = wav.data
	var step := 4 if wav.stereo else 2
	var n := maxi(1, int(wav.mix_rate * window))
	var frames := d.size() / step
	var peak := 0.0001
	var pos := 0
	while pos < frames:
		var end := mini(frames, pos + n)
		var acc := 0.0
		var cnt := 0
		var i := pos
		while i < end:
			var s := float(d.decode_s16(i * step)) / 32768.0
			acc += s * s
			cnt += 1
			i += 3
		var rms := sqrt(acc / maxf(cnt, 1))
		out.append(rms)
		peak = maxf(peak, rms)
		pos = end
	for j in out.size():
		out[j] = clampf(sqrt(out[j] / peak), 0.0, 1.0)
	return out
