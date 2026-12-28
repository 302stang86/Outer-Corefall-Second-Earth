class_name OpeningAudio
extends Node
# Sound for the opening cutscene (ChatGPT Stage 2 Batch D). Test World "play the opening" preview only.
# One tidy player per sound. Loops fade in and out, one-shots play once, everything stops at once on skip or scene end.
# Only the Master bus exists, so every gain here is relative to it (dB).

const DIR := "res://assets/audio/opening/"
const LOOPS := ["engine_idle", "engine_descent", "engine_unstable", "ventilation_cabin", "cockpit_electronics", "hull_transmitted",
	"alarm_emergency", "pressure_hiss", "damaged_vent", "heartbeat_soft"]
const BEDS := ["engine_idle", "engine_descent", "ventilation_cabin", "hull_transmitted", "music_descent"]   # ducked under subtitles

var _live := {}          # id -> {p, base, fade, target, rate, kill}
var _duck := 0.0         # dB
var _duck_want := 0.0
var _cache := {}
var _stopped := false
var _glitch_a := false
var _glitch_b := false
var _last_speaker := ""
var _voice_id := ""

# Batch E: one spoken line at a time. A new line replaces the old one with a very short fade.
func voice(name: String, gain_db: float = -4.0) -> void:
	if _stopped:
		return
	stop_voice()
	_voice_id = "vo_" + name
	play(_voice_id, gain_db)

# How loud the line being spoken is right now, 0 to 1, for moving a mouth. 0 when nobody is talking.
const ENV_WIN := 0.025
const _FaceScript = preload("res://scripts/face_rig.gd")
var _envs := {}
func voice_level() -> float:
	if _voice_id == "" or not _live.has(_voice_id):
		return 0.0
	var p: AudioStreamPlayer = _live[_voice_id]["p"]
	if not is_instance_valid(p) or not p.playing:
		return 0.0
	if not _envs.has(_voice_id):
		_envs[_voice_id] = _FaceScript.envelope(p.stream, ENV_WIN)
	var env: PackedFloat32Array = _envs[_voice_id]
	var t := p.get_playback_position()
	if env.is_empty():
		return 0.5 + 0.5 * sin(t * 24.0) * 0.6      # the clip could not be read: flap the jaw instead
	var i := int(t / ENV_WIN)
	return env[i] if i >= 0 and i < env.size() else 0.0

func stop_voice() -> void:
	if _voice_id != "":
		stop(_voice_id, 0.03)
		_voice_id = ""

func _stream(id: String) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	var prefix := "oc_open_music_" if id.begins_with("music_") else "oc_open_sfx_"
	var name := id.trim_prefix("music_")
	var path := "%s%s%s_v1.wav" % [DIR, prefix, name]
	if id.begins_with("vo_"):
		path = "%svoice/family_safe/oc_open_%s_v1.wav" % [DIR, id]      # Batch E: family-safe voice clips
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
		if s is AudioStreamWAV and (name in LOOPS) and not id.begins_with("music_"):
			var w := s as AudioStreamWAV
			var bytes_per := (2 if w.stereo else 1) * (2 if w.format == AudioStreamWAV.FORMAT_16_BITS else 1)
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = w.data.size() / bytes_per
	_cache[id] = s
	return s

# Start a sound. Loops (by name) repeat until stop() is called.
func play(id: String, gain_db: float, fade_in: float = 0.0) -> void:
	if _stopped:
		return
	if _live.has(id):
		if not _live[id]["kill"]:
			return      # already playing: never restart a running bed
		_drop(id)
	var s := _stream(id)
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -80.0 if fade_in > 0.0 else gain_db
	add_child(p)
	p.play()
	_live[id] = {"p": p, "base": gain_db, "fade": 0.0 if fade_in > 0.0 else 1.0, "target": 1.0, "rate": 1.0 / maxf(fade_in, 0.001), "kill": false}

# Pick one of two variants and play it once.
func play_ab(a: String, b: String, gain_db: float) -> void:
	play(a if randf() < 0.5 else b, gain_db)

func stop(id: String, fade: float = 0.1) -> void:
	if not _live.has(id):
		return
	var e: Dictionary = _live[id]
	e["target"] = 0.0
	e["rate"] = 1.0 / maxf(fade, 0.001)
	e["kill"] = true

func stop_many(ids: Array, fade: float = 0.1) -> void:
	for i in ids:
		stop(i, fade)

# Immediate silence (skip, scene end, replay).
func stop_all() -> void:
	_stopped = true
	for id in _live.keys():
		_drop(id)

func _drop(id: String) -> void:
	var e: Dictionary = _live[id]
	if is_instance_valid(e["p"]):
		e["p"].stop()
		e["p"].queue_free()
	_live.erase(id)

func _process(delta: float) -> void:
	_duck = move_toward(_duck, _duck_want, delta * (4.0 / 0.12 if _duck_want < _duck else 4.0 / 0.2))
	for id in _live.keys():
		var e: Dictionary = _live[id]
		var p: AudioStreamPlayer = e["p"]
		if not is_instance_valid(p):
			_live.erase(id)
			continue
		e["fade"] = move_toward(e["fade"], e["target"], delta * e["rate"])
		if e["kill"] and e["fade"] <= 0.0:
			_drop(id)
			continue
		if not p.playing and not (id in LOOPS) and not get_tree().paused:
			_drop(id)      # a finished one-shot
			continue
		var db: float = float(e["base"]) + (_duck if id in BEDS else 0.0)
		p.volume_db = db + linear_to_db(maxf(e["fade"], 0.0001))

# ------------------------------------------------------------------ the scene's events
func on_speaking(who: String) -> void:
	if who != "":
		_duck_want = -4.0
		if who.begins_with("Pilot"):
			play("intercom_open", -20.0)
		if who == "Unknown voice":
			# the world goes quiet under the voice
			for id in ["damaged_vent", "stunned_ring", "heartbeat_soft"]:
				if _live.has(id):
					_live[id]["base"] = float(_live[id]["base"]) - 6.0
	else:
		_duck_want = 0.0
		stop_voice()      # the line was advanced or has ended
		if _last_speaker.begins_with("Pilot"):
			play("intercom_close", -21.0)
	_last_speaker = who

func on_glitch(a: float) -> void:
	if a >= 0.35 and not _glitch_a:
		_glitch_a = true
		play("cctv_glitch_a", -18.0)
	if a >= 0.8 and not _glitch_b:
		_glitch_b = true
		play("cctv_glitch_b", -17.0)

func cut_cabin_first() -> void:
	play("engine_idle", -15.0, 0.3)
	play("ventilation_cabin", -19.0, 0.3)
	play_ab("hull_creak_a", "hull_creak_b", -21.0)

func cut_cockpit_first() -> void:
	play("cockpit_electronics", -22.0, 0.2)
	play_ab("console_tick_a", "console_tick_b", -24.0)

func cut_hull() -> void:
	stop_many(["engine_idle", "ventilation_cabin", "cockpit_electronics"], 0.3)
	play("hull_transmitted", -18.0, 0.3)
	play("engine_descent", -15.0, 0.3)
	play("music_descent", -19.0)

func cut_cargo() -> void:
	stop_many(["hull_transmitted", "engine_descent"], 0.3)
	stop("music_descent", 0.5)
	play("engine_idle", -15.0, 0.3)
	play("ventilation_cabin", -19.0, 0.3)
	play("cargo_case_vibration", -18.0)
	play_ab("strap_rattle_a", "strap_rattle_b", -21.0)

func cut_cabin_talk() -> void:
	play_ab("seat_shift_a", "seat_shift_b", -23.0)

func cut_cockpit_warning() -> void:
	play("cockpit_switch", -22.0)
	play("cockpit_electronics", -22.0, 0.2)

func smoke_at_pilot() -> void:
	stop("engine_idle", 0.2)
	stop("ventilation_cabin", 0.2)
	play("engine_unstable", -13.0, 0.1)
	play("warning_chime", -14.0)
	play("pressure_hiss", -20.0, 0.2)
	play_ab("electrical_short_a", "electrical_short_b", -19.0)

func alarm_on() -> void:
	stop("cockpit_electronics", 0.2)
	play("alarm_emergency", -13.0)
	play("power_flicker", -18.0)
	play("hull_stress_groan", -13.0)

func first_shake() -> void:
	play("initial_hull_strike", -10.0)

func crash_flash() -> void:
	stop("engine_unstable", 0.1)
	play("crash_primary", -7.0)
	play("glass_break", -17.0)
	play("debris_scatter", -19.0)

func later_shake() -> void:
	play("crash_scrape", -13.0)

func black_cut() -> void:
	stop_many(["alarm_emergency", "pressure_hiss", "engine_unstable", "cockpit_electronics"], 0.1)
	play("cctv_signal_dead", -15.0)
	play("engine_cutoff", -13.0)

func wreck_start() -> void:
	play_ab("debris_settle_a", "debris_settle_b", -22.0)
	play("damaged_vent", -22.0, 0.5)
	play_ab("wreck_spark_a", "wreck_spark_b", -24.0)
	play("stunned_ring", -27.0, 0.5)
	play("heartbeat_soft", -28.0, 1.0)

func before_title() -> void:
	stop_many(["damaged_vent", "stunned_ring", "heartbeat_soft"], 1.0)

func title_start() -> void:
	play("title_hit", -15.0)
	play("music_title", -16.0)
