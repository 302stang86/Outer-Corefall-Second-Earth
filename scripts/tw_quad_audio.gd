extends Node3D
# Test World only (not yet approved by Mitchell): layered quad sound. Child of TwQuad; the quad calls tick() every physics frame and impact() on a wall hit.
# Sources: seven CC0 Freesound recordings (MP3 previews, so NOT lossless) cut and looped by handoff/quad_audio/build_quad_audio.py into
# assets/audio/vehicles/quad/*.wav (mono 48 kHz). Nothing here changes the quad's physics: it only reads them.
#   Engine: four loops (idle, low, mid, high) crossfaded by an audio-only RPM proxy (throttle, speed, wheelspin), start and stop one-shots.
#   Tires: gravel, dirt and grass rolling loops by the ground under it and how rough the ride is, plus a skid loop (slip, wheelspin, hard braking).
#   Suspension bumps, heavy landings, bottom-out, and a four-voice impact pool for hits: minor, moderate, severe (4 variants each).

const DIR := "res://assets/audio/vehicles/quad/"
const BANDS := [["engine_idle", 0.0], ["engine_low_rpm", 0.3], ["engine_mid_rpm", 0.6], ["engine_high_rpm", 0.92]]
const BAND_W := 0.32
const MAX_FWD := 16.2                   # same as TwQuad.MAX_FWD
const ENGINE_DB := -3.0
const TIRE_DB := -7.0
const SKID_DB := -9.0
const MINOR_MAX := 3.0                  # closing speed (m/s) into a wall: under 3 minor, under 7 moderate, above that severe (audio only; the quad's own ejection rules are untouched)
const MODERATE_MAX := 7.0
const DEBOUNCE := 0.22

var _eng := {}
var _tires := {}
var _skid: AudioStreamPlayer3D
var _one: AudioStreamPlayer3D           # start and stop
var _pool: Array[AudioStreamPlayer3D] = []
var _pool_i := 0
var _on := false
var _starting := 0.0
var _master := 0.0
var _rpm := 0.0
var _surf := {"gravel": 0.0, "dirt": 0.5, "grass": 0.0}
var _rough := 0.0
var _grass := false
var _grass_t := 0.0
var _air_t := 0.0
var _vy_air := 0.0
var _last_bump := -9.0
var _last_hit := {}
var _last_var := {}
var _cache := {}
var _t := 0.0
var quad: RigidBody3D

func setup(q: RigidBody3D) -> void:
	quad = q
	for b in BANDS:
		_eng[b[0]] = _make(String(b[0]), true, 12.0, 110.0)
	for n in ["gravel", "dirt", "grass"]:
		_tires[n] = _make("tire_%s_loop" % n, true, 8.0, 70.0)
	_skid = _make("skid_loop", true, 8.0, 70.0)
	_one = _make("", false, 12.0, 120.0)
	for i in 6:
		_pool.append(_make("", false, 10.0, 130.0))

func _load(name: String, looped: bool) -> AudioStream:
	var key := name + ("#l" if looped else "")
	if _cache.has(key):
		return _cache[key]
	var path := DIR + name + ".wav"
	var st: AudioStream = null
	if ResourceLoader.exists(path):
		var base := load(path) as AudioStreamWAV
		if base != null:
			if looped:
				var d := base.duplicate() as AudioStreamWAV
				d.loop_mode = AudioStreamWAV.LOOP_FORWARD
				d.loop_begin = 0
				d.loop_end = int(base.get_length() * float(base.mix_rate))
				st = d
			else:
				st = base
	_cache[key] = st
	return st

func _make(name: String, looped: bool, unit: float, maxd: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.unit_size = unit
	p.max_distance = maxd
	p.volume_db = -80.0
	if name != "":
		p.stream = _load(name, looped)
	add_child(p)
	return p

func _shot(name: String, db: float, pitch := 1.0, cutoff := 20500.0) -> void:
	var st := _load(name, false)
	if st == null:
		return
	var p: AudioStreamPlayer3D = _pool[_pool_i]
	for k in _pool.size():
		var c: AudioStreamPlayer3D = _pool[(_pool_i + k) % _pool.size()]
		if not c.playing:
			p = c
			_pool_i = (_pool_i + k + 1) % _pool.size()
			break
	p.stream = st
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.attenuation_filter_cutoff_hz = cutoff
	p.play()

func _pick(prefix: String, n: int) -> String:
	var i := randi() % n
	if n > 1 and i == int(_last_var.get(prefix, -1)):
		i = (i + 1) % n
	_last_var[prefix] = i
	return "%s_%02d" % [prefix, i + 1]

# ---- engine on / off
func _start() -> void:
	_on = true
	_starting = 1.5
	_one.stream = _load("engine_start", false)
	_one.volume_db = ENGINE_DB
	_one.play()
	for k in _eng:
		var p: AudioStreamPlayer3D = _eng[k]
		if not p.playing and p.stream != null:
			p.play(randf() * 2.0)
	for k in _tires:
		var p: AudioStreamPlayer3D = _tires[k]
		if not p.playing and p.stream != null:
			p.play(randf() * 2.0)
	if _skid.stream != null and not _skid.playing:
		_skid.play(randf())

func _stop() -> void:
	_on = false
	_one.stream = _load("engine_stop", false)
	_one.volume_db = ENGINE_DB
	_one.play()

# ---- every physics frame (reads only; never writes to the quad)
func tick(delta: float, on: bool, throttle: float, lng: float, gspeed: float, grounded: int, slip: float, braking: bool, spin: bool, crate: float, vy: float, fwd_y: float) -> void:
	_t += delta
	if on and not _on:
		_start()
	elif not on and _on:
		_stop()
	if _starting > 0.0:
		_starting -= delta
	var live := _on and _starting <= 0.0
	_master = move_toward(_master, 1.0 if live else 0.0, delta * (2.0 if live else 1.1))
	if not _on and _master <= 0.001:
		_silence()
		_air_events(delta, grounded, crate, vy, gspeed)
		return
	var spd_k := clampf(absf(lng) / MAX_FWD, 0.0, 1.0)
	var thr := clampf(absf(throttle), 0.0, 1.0)
	# audio-only RPM proxy (nothing in the physics has an RPM)
	var target := clampf(thr * 0.55 + spd_k * 0.5, 0.0, 1.0)
	if spin:
		target = minf(target + 0.35, 1.0)
	if grounded <= 1 and thr > 0.1:
		target = lerpf(target, 1.0, 0.6)          # unloaded wheels under throttle: the engine flares
	if not _on:
		target = 0.0
	_rpm = move_toward(_rpm, target, delta * (1.3 if target > _rpm else 0.7))
	var load_k := clampf(thr - spd_k * 0.6 + fwd_y * 2.5, 0.0, 1.0)      # throttle against a climb or a heavy pull
	# engine bands: constant-power crossfade of the two nearest loops
	var ws := {}
	var sq := 0.0
	for b in BANDS:
		var w := clampf(1.0 - absf(_rpm - float(b[1])) / BAND_W, 0.0, 1.0)
		ws[b[0]] = w
		sq += w * w
	sq = maxf(sqrt(sq), 0.001)
	for b in BANDS:
		var p: AudioStreamPlayer3D = _eng[b[0]]
		var w: float = float(ws[b[0]]) / sq
		var db := -80.0
		if w > 0.001:
			db = ENGINE_DB + linear_to_db(w) + 4.0 * _rpm + 2.5 * load_k + linear_to_db(maxf(_master, 0.0001))
		p.volume_db = db
		var c := float(b[1])
		p.pitch_scale = (0.9 + 0.2 * clampf((_rpm - (c - 0.3)) / 0.6, 0.0, 1.0)) * (1.0 - 0.04 * load_k)
	# tires
	var gk := float(grounded) / 4.0
	var ride := clampf(gspeed / 7.0, 0.0, 1.0)
	var tire_k := pow(ride, 0.8) * gk * _master
	_rough = lerpf(_rough, clampf(crate / 3.0, 0.0, 1.0), minf(delta * 1.5, 1.0))
	_grass_t -= delta
	if _grass_t <= 0.0 and quad != null:
		_grass_t = 0.3
		var gp := quad.global_position
		var cr = quad.get("crater")
		if cr != null and cr.terrain != null and cr.terrain.has_method("grass_ok"):
			_grass = bool(cr.terrain.grass_ok(gp.x, gp.z))
	var want := {"grass": 1.0 if _grass else 0.0, "gravel": 0.0 if _grass else (0.25 + 0.75 * _rough), "dirt": 0.0 if _grass else (1.0 - 0.25 - 0.75 * _rough + 0.25)}
	for n in _tires:
		_surf[n] = move_toward(float(_surf[n]), float(want[n]), delta * 2.5)
		var p: AudioStreamPlayer3D = _tires[n]
		var w := float(_surf[n]) * tire_k
		p.volume_db = TIRE_DB + linear_to_db(maxf(w, 0.0001)) if w > 0.002 else -80.0
		p.pitch_scale = 0.85 + 0.3 * spd_k
	var sk := 0.0
	if gspeed > 2.0:
		sk = maxf(sk, clampf((slip - 0.22) / 0.5, 0.0, 1.0))
		if braking and gspeed > 3.5:
			sk = maxf(sk, 0.45 * clampf(gspeed / 9.0, 0.0, 1.0))
	if spin:
		sk = maxf(sk, 0.7)
	sk *= gk * _master
	_skid.volume_db = SKID_DB + linear_to_db(sk) if sk > 0.01 else -80.0
	_skid.pitch_scale = 0.9 + 0.2 * spd_k
	_air_events(delta, grounded, crate, vy, gspeed)

func _silence() -> void:
	for k in _eng:
		var p: AudioStreamPlayer3D = _eng[k]
		if p.playing:
			p.stop()
	for k in _tires:
		var p: AudioStreamPlayer3D = _tires[k]
		if p.playing:
			p.stop()
	if _skid.playing:
		_skid.stop()

# bumps, heavy landings and bottom-out (only when the quad is rolling or has just landed)
func _air_events(delta: float, grounded: int, crate: float, vy: float, gspeed: float) -> void:
	if grounded <= 1:
		_air_t += delta
		_vy_air = minf(_vy_air, vy) if _air_t > 0.05 else vy
		return
	if _air_t > 0.25 and -_vy_air > 2.0:
		var hard := clampf((-_vy_air - 2.0) / 6.0, 0.0, 1.0)
		_shot("landing_heavy", -9.0 + 9.0 * hard, 1.0 - 0.1 * hard)
		if hard > 0.6:
			_shot("suspension_bottom_out", -8.0, 1.0)
		_last_bump = _t
	_air_t = 0.0
	_vy_air = 0.0
	if gspeed > 1.0 and _t - _last_bump > 0.25:
		if crate > 5.0:
			_last_bump = _t
			_shot("suspension_bottom_out", -9.0 + minf(crate - 5.0, 3.0) * 2.0)
		elif crate > 2.2:
			_last_bump = _t
			_shot("suspension_bump_a" if randf() < 0.5 else "suspension_bump_b", -9.0 + (crate - 2.2) * 2.5)

# a solid hit: closing speed (m/s) into a wall, and what it was (the collider name)
func impact(closing: float, what: String, rollover := false) -> void:
	var cls := "minor"
	if closing >= MODERATE_MAX:
		cls = "severe"
	elif closing >= MINOR_MAX:
		cls = "moderate"
	if rollover:
		cls = "moderate"
	if _t - float(_last_hit.get(cls, -9.0)) < DEBOUNCE:
		return
	_last_hit[cls] = _t
	var low := what.to_lower()
	var cutoff := 20500.0
	for k in ["tree", "trunk", "log", "wood", "fence"]:
		if low.contains(k):
			cutoff = 4500.0       # wood is duller than metal or rock
	var db: float = -5.0 + minf(closing, 3.0)
	if cls == "moderate":
		db = -1.0
	elif cls == "severe":
		db = 2.0
	_shot(_pick("impact_" + cls, 4), db, 1.0, cutoff)
	if cls == "severe":
		_shot("landing_heavy", -4.0, 0.8, cutoff)      # extra low-end weight under a head-on hit
