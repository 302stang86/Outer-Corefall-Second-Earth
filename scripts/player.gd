class_name Player
extends CharacterBody3D
# Third-person main character: walk, run, crouch, jump, climb (stamina limited), melee, oxygen.

const GRAVITY := 18.0
const JUMP_SPEED := 6.0
const CLIMB_SPEED := 2.0
const MODEL_FACING_OFFSET := 0.0   # change to PI if the model walks backward

signal attacked(damage: float, from: Vector3)
signal died

var health := WorldData.BASE_HEALTH
var max_health := WorldData.BASE_HEALTH
var exhausted := false
var stamina := WorldData.BASE_STAMINA
var max_stamina := WorldData.BASE_STAMINA
var oxygen := 1.0                      # 1.0 full, 0.0 empty
var in_thin_air := false
var in_pocket := false                 # the wreck's local thin-air pocket (never deadly)
var crouching := false
var frozen := false                    # true during dialogue and cutscenes
var dead := false
var weapon_name := "Fists"
var weapon_damage := 8.0
var attack_cooldown := 0.0
var attack_flash := 0.0

var yaw := 0.0
var pitch := -0.25
var mouse_sensitivity := 0.003

var model: Node3D
var model_holder: Node3D
var cam_pivot: Node3D
var arm: SpringArm3D
var camera: Camera3D
var terrain: Terrain
var _jump_playing := 0.0
var _lock := 0.0                       # keeps a hit or swing animation visible for a moment

func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.4

	model_holder = Node3D.new()
	add_child(model_holder)
	model = ModelUtil.spawn("main-male")
	if model == null:
		model = ModelUtil.placeholder(Color(0.25, 0.55, 0.85))
	model_holder.add_child(model)
	ModelUtil.play(model, "Idle")

	cam_pivot = Node3D.new()
	cam_pivot.position.y = 1.55
	add_child(cam_pivot)
	arm = SpringArm3D.new()
	arm.spring_length = 3.4
	arm.margin = 0.2
	arm.add_excluded_object(get_rid())
	cam_pivot.add_child(arm)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.far = 6000.0
	arm.add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not frozen:
		yaw -= event.relative.x * mouse_sensitivity
		pitch = clamp(pitch - event.relative.y * mouse_sensitivity, -1.2, 0.6)

func set_weapon(w_name: String, dmg: float) -> void:
	weapon_name = w_name
	weapon_damage = dmg

func take_damage(amount: float, from: Vector3) -> void:
	if dead:
		return
	health = max(health - amount, 0.0)
	ModelUtil.play(model, "Hit")
	_lock = 0.35
	attacked.emit(amount, from)
	if health <= 0.0:
		dead = true
		ModelUtil.play(model, "Defeated")
		died.emit()

func heal(amount: float) -> void:
	health = min(health + amount, max_health)

func respawn(at: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO
	dead = false
	health = max_health * 0.5
	stamina = max_stamina
	oxygen = 1.0

func _physics_process(delta: float) -> void:
	cam_pivot.rotation = Vector3(pitch, yaw, 0.0)
	attack_cooldown = max(attack_cooldown - delta, 0.0)
	attack_flash = max(attack_flash - delta, 0.0)
	_update_oxygen(delta)

	var dir := Vector3.ZERO
	var forward_held := false
	if not frozen and not dead:
		var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		forward_held = iv.y < -0.1
		var basis_yaw := Basis(Vector3.UP, yaw)
		dir = (basis_yaw * Vector3(iv.x, 0.0, iv.y)).normalized() * iv.length()
		crouching = Input.is_action_pressed("crouch")
	# Out of stamina: walk until it has recovered to 25 percent, so running does not flicker on and off.
	if stamina <= 0.0:
		exhausted = true
	elif stamina >= 25.0:
		exhausted = false
	var running := Input.is_action_pressed("run") and not crouching and dir.length() > 0.1 and not exhausted and not frozen
	var speed := WorldData.WALK_SPEED
	if crouching:
		speed = WorldData.CROUCH_SPEED
	elif running:
		speed = WorldData.RUN_SPEED
	if running:
		stamina = max(stamina - 3.5 * delta, 0.0)
	elif not (is_on_wall() and forward_held and not is_on_floor()):
		stamina = min(stamina + 18.0 * delta, max_stamina)

	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	var climbing := false
	if not is_on_floor():
		if is_on_wall() and forward_held and stamina > 0.0 and not frozen and not dead:
			climbing = true
			velocity.y = CLIMB_SPEED
			stamina = max(stamina - 3.0 * delta, 0.0)
		else:
			velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump") and not frozen and not dead and stamina >= 5.0:
		velocity.y = JUMP_SPEED
		stamina -= 5.0
		_jump_playing = 0.6
	move_and_slide()

	# Rim limit: the top of the wall cannot be crossed.
	var flat := Vector2(global_position.x, global_position.z) / WorldData.FT
	if flat.length() > WorldData.WALL_RADIUS_FT - 4.0:
		var back := flat.normalized() * (WorldData.WALL_RADIUS_FT - 4.0) * WorldData.FT
		global_position.x = back.x
		global_position.z = back.y

	# Face the way we move.
	if dir.length() > 0.1:
		var target := atan2(dir.x, dir.z) + MODEL_FACING_OFFSET
		model_holder.rotation.y = lerp_angle(model_holder.rotation.y, target, 12.0 * delta)
	_jump_playing = max(_jump_playing - delta, 0.0)
	_lock = max(_lock - delta, 0.0)
	if not dead and _lock <= 0.0:
		if climbing:
			ModelUtil.play(model, "Climb")
		elif _jump_playing > 0.0 or not is_on_floor():
			ModelUtil.play(model, "Jump")
		elif crouching:
			ModelUtil.play(model, "CrouchWalk" if dir.length() > 0.1 else "Crouch")
		elif dir.length() > 0.1:
			ModelUtil.play(model, "Run" if running else "Walk")
		else:
			ModelUtil.play(model, "Idle")

func _update_oxygen(delta: float) -> void:
	var flat := Vector2(global_position.x, global_position.z) / WorldData.FT
	var rim_thin := flat.length() > WorldData.OXYGEN_LINE_FT
	in_pocket = flat.distance_to(WorldData.WRECK_FT) < WorldData.WRECK_POCKET_RADIUS_FT
	in_thin_air = rim_thin or in_pocket
	if rim_thin:
		oxygen = max(oxygen - delta / WorldData.OXYGEN_SECONDS, 0.0)
		if oxygen <= 0.0 and not dead:
			take_damage(6.0 * delta, global_position)
	elif in_pocket:
		# Teaches the warning without punishing a search: slow drain, never below 25 percent, no damage.
		oxygen = max(oxygen - delta / WorldData.POCKET_OXYGEN_SECONDS, WorldData.POCKET_OXYGEN_FLOOR)
	else:
		oxygen = min(oxygen + delta / 8.0, 1.0)

# Called by main when the attack button is pressed. Returns the list of things in reach.
func try_attack(targets: Array) -> void:
	if frozen or dead or attack_cooldown > 0.0:
		return
	attack_cooldown = 0.6
	attack_flash = 0.2
	stamina = max(stamina - 4.0, 0.0)
	# Aim at the closest target within reach (swinging works even when standing still), else along the camera.
	var best = null
	var best_d := 3.6
	for t in targets:
		var d: float = (t.global_position - global_position).length()
		if d < best_d:
			best_d = d
			best = t
	var fwd := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
	if best != null:
		fwd = best.global_position - global_position
		fwd.y = 0.0
		fwd = fwd.normalized()
	model_holder.rotation.y = atan2(fwd.x, fwd.z)
	ModelUtil.play(model, "MeleeSwing")
	_lock = 0.5
	for t in targets:
		var to: Vector3 = t.global_position - global_position
		to.y = 0.0
		if to.length() < 3.4 and to.normalized().dot(fwd) > 0.2:
			t.take_hit(weapon_damage, global_position)
