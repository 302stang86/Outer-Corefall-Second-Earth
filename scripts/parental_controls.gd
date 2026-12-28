class_name ParentalControls
extends RefCounted
# Parental controls: a four digit PIN, a security question for a forgotten PIN, and three switches
# (swearing, mature scenes, gore). Saved to user://parental.cfg. The PIN and the answer are stored only as salted hashes.
# A wrong PIN five times in a row locks the PIN pad for a while, and each new lockout is longer.

const PATH := "user://parental.cfg"
const SECRET := "outer-corefall-family-lock-v1"
const MAX_TRIES := 5
const QUESTIONS := [
	"What was the name of your first pet?",
	"What street did you grow up on?",
	"What is your mother's maiden name?",
	"What was your first car?",
	"What city were you born in?"
]

static var asked := false              # the first-launch question has been answered
static var enabled := false            # parental controls are on
static var filter_swearing := true
static var filter_mature := true
static var filter_gore := true
static var pin_hash := ""
static var pin_salt := ""
static var question := 0
static var answer_hash := ""
static var answer_salt := ""
static var fails := 0                  # wrong PINs since the last good one
static var lockouts := 0               # how many lockouts so far (each lasts longer)
static var locked_until := 0.0         # unix time
static var _loaded := false

# ------------------------------------------------------------------ saving
static func _tag() -> String:
	return _hash("%s|%s|%s|%s|%s|%s|%s" % [enabled, pin_hash, answer_hash, filter_swearing, filter_mature, filter_gore, question], SECRET)

static func load_cfg() -> void:
	_loaded = true
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	asked = cf.get_value("pc", "asked", false)
	enabled = cf.get_value("pc", "enabled", false)
	filter_swearing = cf.get_value("pc", "swearing", true)
	filter_mature = cf.get_value("pc", "mature", true)
	filter_gore = cf.get_value("pc", "gore", true)
	pin_hash = cf.get_value("pc", "pin_hash", "")
	pin_salt = cf.get_value("pc", "pin_salt", "")
	question = int(cf.get_value("pc", "question", 0))
	answer_hash = cf.get_value("pc", "answer_hash", "")
	answer_salt = cf.get_value("pc", "answer_salt", "")
	fails = int(cf.get_value("pc", "fails", 0))
	lockouts = int(cf.get_value("pc", "lockouts", 0))
	locked_until = float(cf.get_value("pc", "locked_until", 0.0))
	# A hand-edited file fails the check: parental controls stay on with every switch on.
	if enabled and String(cf.get_value("pc", "tag", "")) != _tag():
		enabled = true
		filter_swearing = true
		filter_mature = true
		filter_gore = true

static func save_cfg() -> void:
	var cf := ConfigFile.new()
	cf.set_value("pc", "asked", asked)
	cf.set_value("pc", "enabled", enabled)
	cf.set_value("pc", "swearing", filter_swearing)
	cf.set_value("pc", "mature", filter_mature)
	cf.set_value("pc", "gore", filter_gore)
	cf.set_value("pc", "pin_hash", pin_hash)
	cf.set_value("pc", "pin_salt", pin_salt)
	cf.set_value("pc", "question", question)
	cf.set_value("pc", "answer_hash", answer_hash)
	cf.set_value("pc", "answer_salt", answer_salt)
	cf.set_value("pc", "fails", fails)
	cf.set_value("pc", "lockouts", lockouts)
	cf.set_value("pc", "locked_until", locked_until)
	cf.set_value("pc", "tag", _tag())
	cf.save(PATH)

static func ensure_loaded() -> void:
	if not _loaded:
		load_cfg()

# ------------------------------------------------------------------ hashing
static func _hash(text: String, salt: String) -> String:
	var x := salt + text
	for i in 3000:
		x = (x + salt).sha256_text()
	return x

static func _new_salt() -> String:
	var c := Crypto.new()
	return c.generate_random_bytes(16).hex_encode()

static func _norm(a: String) -> String:
	return a.strip_edges().to_lower()

# ------------------------------------------------------------------ PIN and question
static func has_pin() -> bool:
	return pin_hash != ""

static func set_pin(pin: String) -> void:
	pin_salt = _new_salt()
	pin_hash = _hash(pin, pin_salt)
	fails = 0
	lockouts = 0
	locked_until = 0.0

static func set_question(q_index: int, answer: String) -> void:
	question = q_index
	answer_salt = _new_salt()
	answer_hash = _hash(_norm(answer), answer_salt)

static func seconds_locked() -> int:
	var left := locked_until - Time.get_unix_time_from_system()
	return maxi(0, int(ceil(left)))

# Lockout length: 5 minutes, then 10, 20, 40... up to 8 hours.
static func _lock_length() -> float:
	return minf(300.0 * pow(2.0, float(lockouts)), 28800.0)

static func _fail() -> void:
	fails += 1
	if fails >= MAX_TRIES:
		locked_until = Time.get_unix_time_from_system() + _lock_length()
		lockouts += 1
		fails = 0
	save_cfg()

static func _ok() -> void:
	fails = 0
	lockouts = 0
	locked_until = 0.0
	save_cfg()

static func check_pin(pin: String) -> bool:
	if seconds_locked() > 0 or not has_pin():
		return false
	if _hash(pin, pin_salt) == pin_hash:
		_ok()
		return true
	_fail()
	return false

static func tries_left() -> int:
	return MAX_TRIES - fails

# The security answer is also protected by the lockout, so it can't be guessed over and over.
static func check_answer(answer: String) -> bool:
	if seconds_locked() > 0 or answer_hash == "":
		return false
	if _hash(_norm(answer), answer_salt) == answer_hash:
		_ok()
		return true
	_fail()
	return false

static func turn_on(pin: String, q_index: int, answer: String) -> void:
	set_pin(pin)
	set_question(q_index, answer)
	enabled = true
	asked = true
	save_cfg()

static func turn_off() -> void:
	enabled = false
	pin_hash = ""
	answer_hash = ""
	save_cfg()

static func decline() -> void:
	asked = true
	enabled = false
	save_cfg()

# ------------------------------------------------------------------ what the game checks
static func swearing_blocked() -> bool:
	ensure_loaded()
	return enabled and filter_swearing

# Dialogue text with a family-safe version: d[key] is the normal line, d[key + "_f"] the family one (used while the swearing filter is on).
# A line with no "_f" version is the same for everyone (clean() below still catches stray swear words).
static func pick(d: Dictionary, key: String, fallback := "") -> String:
	var v = d.get(key, fallback)
	if swearing_blocked() and d.has(key + "_f"):
		v = d[key + "_f"]
	return String(v)

# For a line written in code: the normal text, and the family-safe text.
static func fam(normal: String, family: String) -> String:
	return family if (swearing_blocked() and family != "") else normal

static func mature_blocked() -> bool:
	ensure_loaded()
	return enabled and filter_mature

static func gore_blocked() -> bool:
	ensure_loaded()
	return enabled and filter_gore

const SWEARS := [
	["bullshit", "nonsense"], ["badass", "great"], ["bad ass", "great"], ["goddamn", "darned"], ["goddamned", "darned"],
	["motherfucker", "jerk"], ["fucking", "freaking"], ["fucked", "ruined"], ["fuck", "heck"],
	["shit", "darn"], ["damned", "darned"], ["damn", "darn"], ["bastards", "jerks"], ["bastard", "jerk"],
	["bitch", "jerk"], ["asshole", "jerk"], ["crap", "crud"], ["piss", "tick"], ["hell", "heck"], ["ass", "butt"]
]
static var _swear_re: Array = []

# Replaces swear words when the swearing switch is on. Keeps capital letters.
static func clean(text: String) -> String:
	if text == "" or not swearing_blocked():
		return text
	if _swear_re.is_empty():
		for pair in SWEARS:
			var re := RegEx.new()
			re.compile("(?i)\\b" + String(pair[0]) + "\\b")
			_swear_re.append([re, String(pair[1])])
	var out := text
	for pair in _swear_re:
		var re: RegEx = pair[0]
		var rep: String = pair[1]
		var ms := re.search_all(out)
		for i in range(ms.size() - 1, -1, -1):
			var m: RegExMatch = ms[i]
			var w := m.get_string()
			var r := rep
			if w == w.to_upper() and w.length() > 1:
				r = rep.to_upper()
			elif w.substr(0, 1) == w.substr(0, 1).to_upper():
				r = rep.substr(0, 1).to_upper() + rep.substr(1)
			out = out.substr(0, m.get_start()) + r + out.substr(m.get_end())
	return out
