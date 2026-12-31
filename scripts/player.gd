class_name Player
extends CharacterBody3D
const _StepUp = preload("res://scripts/step_up.gd")
# Third-person main character: walk, run, crouch, jump, climb (stamina limited), melee, oxygen.

const GRAVITY := 18.0
const JUMP_SPEED := 6.0
const CLIMB_SPEED := 2.0
const MODEL_FACING_OFFSET := 0.0   # change to PI if the model walks backward

signal attacked(damage: float, from: Vector3)
signal block_changed(on: bool)
signal died

var health := WorldData.BASE_HEALTH
var max_health := WorldData.BASE_HEALTH
var exhausted := false
var blocking := false
var _has_guard_clip := false
var _swing_t := 0.0
var _swing_hand := 1.0
var stamina := WorldData.BASE_STAMINA
var max_stamina := WorldData.BASE_STAMINA
var oxygen := 1.0                      # 1.0 full, 0.0 empty
var in_thin_air := false
# Where the crater's centre is and how big it is. Vespera: the world origin. The Orrery Pit sets these when the Patrol lands there.
var origin_m := Vector3.ZERO
var wall_r_ft: float = WorldData.WALL_RADIUS_FT
var floor_r_ft: float = WorldData.FLOOR_RADIUS_FT
var oxy_r_ft: float = WorldData.OXYGEN_LINE_FT
var pocket_on := true
var in_pocket := false                 # the wreck's local thin-air pocket (never deadly)
var crouching := false
var riding: Node3D = null              # the Test World quad while the player is on it
var gun = null                         # scripts/tw_guns.gd while it exists. Everything below that uses it is skipped when it is null.
var climbing := false
var look_scale := 1.0                  # slower view while aiming a gun
var frozen := false                    # true during dialogue and cutscenes
var dead := false
var weapon_name := "Fists"
var weapon_damage := 8.0
var attack_mult := 1.0                 # raised by levels (tw_levels.gd)
var defense := 0.0                     # fraction of damage ignored, raised by levels
var credit := false                    # true while the player's own hit is being delivered: a kill then gives experience
var attack_cooldown := 0.0

var yaw := 0.0
var _chase_pause := 0.0                # driving the quad: the camera follows the quad's heading, except for a moment after the mouse moves
var pitch := -0.25
var ceiling_y := INF   # set by the crater while inside a building: the camera stays under this height
var mouse_sensitivity := GameSettings.mouse_sensitivity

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
	# The player walks straight through people and animals so nothing can trap them. They still collide with the ground and buildings.
	collision_layer = 2
	collision_mask = 1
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
	arm.margin = 0.35
	arm.add_excluded_object(get_rid())
	cam_pivot.add_child(arm)
	camera = Camera3D.new()
	camera.fov = GameSettings.fov
	camera.far = 6000.0
	arm.add_child(camera)

# Swaps the body for the character chosen on the title screen ("male" or "female").
func set_gender(g: String) -> void:
	var fresh: Node3D = ModelUtil.spawn("main-" + g)
	if fresh == null:
		return
	model.queue_free()
	model = fresh
	model_holder.add_child(model)
	ModelUtil.play(model, "Idle")
	_attach_weapon()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not frozen:
		yaw -= event.relative.x * mouse_sensitivity * look_scale
		_chase_pause = 1.2
		pitch = clamp(pitch - event.relative.y * mouse_sensitivity * look_scale * (-1.0 if GameSettings.invert_y else 1.0), -1.2, 0.6)

# Plays a clip for a set time (scenes use this); normal animation resumes afterwards.
func pose(clip: String, seconds: float) -> void:
	ModelUtil.play(model, clip)
	_lock = seconds

func set_weapon(w_name: String, dmg: float) -> void:
	if gun != null:
		gun.put_away()
	weapon_name = w_name
	weapon_damage = dmg
	_attach_weapon()

# A gun is coming out: whatever was in the hand is put away.
func put_down_melee() -> void:
	weapon_name = "Fists"
	weapon_damage = 8.0
	_attach_weapon()

# Shows the weapon in the right hand. Weapon files are assets/models/weapon_<name>.glb, modeled along their own Y axis
# with the grip at the origin. In the body's rest pose the right hand points along -X with the thumb toward +Z,
# so the weapon is turned to lie across the fist with its business end past the thumb.
var _weapon_node: BoneAttachment3D
var _arms_away := false
const WEAPON_POS := Vector3(-0.05, 0.0, 0.0)
const WEAPON_ROT_DEG := Vector3(90.0, 0.0, 0.0)

func _attach_weapon() -> void:
	if _weapon_node != null and is_instance_valid(_weapon_node):
		_weapon_node.queue_free()
	_weapon_node = null
	if model == null or weapon_name == "Fists":
		return
	var skels := model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return
	var item: Node3D = ModelUtil.spawn("weapon_" + weapon_name.to_lower())
	if item == null:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = "Hand_R"
	skels[0].add_child(att)
	item.position = WEAPON_POS
	item.rotation_degrees = WEAPON_ROT_DEG
	att.add_child(item)
	_weapon_node = att
	att.visible = riding == null

func take_damage(amount: float, from: Vector3) -> void:
	if dead:
		return
	if blocking and stamina > 0.0:
		# A held block takes most of the hit and costs stamina; a guard break happens at zero.
		amount *= 0.2
		stamina = max(stamina - 6.0, 0.0)
		_lock = 0.15
	else:
		ModelUtil.play(model, "Hit")
		_lock = 0.35
	health = max(health - amount * (1.0 - defense), 0.0)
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

# Walking into a person or animal nudges them aside, so nobody can block the way. They slide off at about walking speed.
func _shove_people() -> void:
	for n in get_tree().get_nodes_in_group("npc"):
		if not (n is Npc) or n.gone or n.in_talk or n.hostile:
			continue
		var d: Vector3 = n.global_position - global_position
		d.y = 0.0
		var dist := d.length()
		var reach := 0.85
		if dist >= reach:
			continue
		var dir: Vector3 = d / dist if dist > 0.01 else Vector3(-sin(yaw), 0.0, -cos(yaw))
		n.shove(dir * min(reach - dist, 0.12))
	for a in get_tree().get_nodes_in_group("wildlife"):
		var d2: Vector3 = a.global_position - global_position
		d2.y = 0.0
		var dist2 := d2.length()
		if dist2 < 0.7:
			a.shove((d2 / dist2 if dist2 > 0.01 else Vector3(-sin(yaw), 0.0, -cos(yaw))) * min(0.7 - dist2, 0.1))

# True when the player is pressed against a wall they may climb (buildings and rock, not trees).
var _wall_normal := Vector3.ZERO
func _climbable_wall() -> bool:
	if not is_on_wall():
		return false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var n := c.get_normal()
		if abs(n.y) > 0.3:
			continue
		var col := c.get_collider()
		if col is Node and (col as Node).is_in_group("no_climb"):
			continue
		# The crater wall itself cannot be climbed (design decision 2026-12-24); buildings and ordinary rock still can.
		if col is Node and (col as Node).is_in_group("terrain"):
			var flat := Vector2(global_position.x - origin_m.x, global_position.z - origin_m.z) / WorldData.FT
			if flat.length() > floor_r_ft - 60.0:
				continue
		_wall_normal = n
		return true
	return false

# Pulls the player up and over a ledge or roof edge when the top is within reach and there is room to stand.
var _mantling := false
func _try_mantle() -> void:
	if _mantling:
		return
	var fwd := Vector3(-_wall_normal.x, 0.0, -_wall_normal.z).normalized()
	if fwd.length() < 0.5:
		return
	var space := get_world_3d().direct_space_state
	for d in [0.45, 0.8, 1.15, 1.5]:       # looks past a small overhang (eaves) for the top surface
		var top: Vector3 = global_position + fwd * d + Vector3.UP * 2.6
		var q := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 2.9)
		q.exclude = [get_rid()]
		q.collision_mask = 1
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var col = hit["collider"]
		if col is Node and ((col as Node).is_in_group("terrain") or (col as Node).is_in_group("no_climb")):
			continue
		var p: Vector3 = hit["position"]
		var rise := p.y - global_position.y
		if hit["normal"].y < 0.8 or rise < 0.7 or rise > 2.3:
			continue
		var head := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.1, p + Vector3.UP * 1.9)
		head.exclude = [get_rid()]
		head.collision_mask = 1
		if not space.intersect_ray(head).is_empty():
			continue
		_mantling = true
		_lock = 0.5
		velocity = Vector3.ZERO
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "global_position", p + Vector3.UP * 0.06 + fwd * 0.1, 0.45)
		tw.finished.connect(func(): _mantling = false)
		return

func _physics_process(delta: float) -> void:
	if GameSettings.pad_mode and not frozen and not dead:
		var lv := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		lv *= lv.length()                      # gentle near the center, full speed at the edge
		yaw -= lv.x * GameSettings.pad_look * look_scale * delta
		pitch = clamp(pitch - lv.y * GameSettings.pad_look * look_scale * 0.7 * delta * (-1.0 if GameSettings.invert_y else 1.0), -1.2, 0.6)
	if riding != null and not frozen and not dead and riding.get("driver") == self:
		# Chase camera: swing round behind the quad as it turns, so the steering keys are all that is needed. Moving the mouse looks around
		# for a moment, then the camera settles back behind.
		_chase_pause = maxf(_chase_pause - delta, 0.0)
		if _chase_pause <= 0.0:
			var qf: Vector3 = riding.global_transform.basis.z
			qf.y = 0.0
			if qf.length() > 0.1:
				yaw = lerp_angle(yaw, atan2(-qf.x, -qf.z), 1.0 - exp(-3.5 * delta))
				pitch = lerpf(pitch, -0.22, 1.0 - exp(-2.0 * delta))
	cam_pivot.rotation = Vector3(pitch, yaw, 0.0)
	var arm_len := 3.4
	if ceiling_y < INF and pitch < 0.0:
		var room := ceiling_y - (global_position.y + cam_pivot.position.y)
		arm_len = clampf(room / sin(-pitch), 0.4, 3.4)
	arm.spring_length = arm_len
	# On a quad or e-bike nothing is held in view: the bat, knife or gun disappears while riding and is back in hand on getting off.
	var arms_away: bool = riding != null
	if arms_away != _arms_away:
		_arms_away = arms_away
		if _weapon_node != null and is_instance_valid(_weapon_node):
			_weapon_node.visible = not arms_away
		if gun != null:
			gun.set_stowed(arms_away)
	if gun != null:
		gun.step(delta)
	if riding != null:
		velocity = Vector3.ZERO           # the quad carries the player; it sets our position every frame
		return
	if _mantling:
		return
	attack_cooldown = max(attack_cooldown - delta, 0.0)
	_update_oxygen(delta)
	var want_block: bool = Input.is_action_pressed("block") and not frozen and not dead and not exhausted and not (gun != null and gun.out)
	if want_block != blocking:
		blocking = want_block
		block_changed.emit(blocking)
	if blocking:
		stamina = max(stamina - 2.0 * delta, 0.0)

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
	if blocking:
		speed = WorldData.CROUCH_SPEED
		running = false
	if gun != null and gun.slow():
		speed = minf(speed, WorldData.WALK_SPEED * 0.8)
		running = false
	if running:
		stamina = max(stamina - 3.5 * delta, 0.0)
	elif not (is_on_wall() and forward_held and not is_on_floor()):
		stamina = min(stamina + 18.0 * delta, max_stamina)

	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	climbing = false
	if not is_on_floor():
		if _climbable_wall() and forward_held and stamina > 0.0 and not frozen and not dead:
			climbing = true
			velocity.y = CLIMB_SPEED
			stamina = max(stamina - 3.0 * delta, 0.0)
			_try_mantle()
		else:
			velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump") and not frozen and not dead and stamina >= 5.0:
		velocity.y = JUMP_SPEED
		stamina -= 5.0
		_jump_playing = 0.6
	if not climbing and velocity.y < 0.5:
		_StepUp.try_step(self, velocity, delta)
	move_and_slide()
	_shove_people()

	# Rim limit: the top of the wall cannot be crossed.
	var flat := Vector2(global_position.x - origin_m.x, global_position.z - origin_m.z) / WorldData.FT
	if flat.length() > wall_r_ft - 4.0:
		var back := flat.normalized() * (wall_r_ft - 4.0) * WorldData.FT
		global_position.x = origin_m.x + back.x
		global_position.z = origin_m.z + back.y

	# Face the way we move, or the aim while a gun is up.
	if gun != null and gun.raised():
		model_holder.rotation.y = lerp_angle(model_holder.rotation.y, yaw + PI + gun.leg_turn(dir), 14.0 * delta)
	elif dir.length() > 0.1:
		var target := atan2(dir.x, dir.z) + MODEL_FACING_OFFSET
		model_holder.rotation.y = lerp_angle(model_holder.rotation.y, target, 12.0 * delta)
	_jump_playing = max(_jump_playing - delta, 0.0)
	_swing_t = max(_swing_t - delta, 0.0)
	# Body motion that always shows an attack or a block, even when the model has no punch clip.
	var k := sin((1.0 - _swing_t / 0.4) * PI) if _swing_t > 0.0 else 0.0
	model.position.z = lerp(model.position.z, k * 0.7, 20.0 * delta)
	var lean := k * 0.45
	if blocking and not _has_guard_clip:
		lean = 0.12
	model.rotation.x = lerp(model.rotation.x, lean, 20.0 * delta)
	model.rotation.z = lerp(model.rotation.z, k * 0.25 * _swing_hand, 20.0 * delta)
	_lock = max(_lock - delta, 0.0)
	if not dead and _lock <= 0.0:
		if climbing:
			ModelUtil.play(model, "Climb")
		elif _jump_playing > 0.0 or not is_on_floor():
			ModelUtil.play(model, "Jump")
		elif blocking:
			_has_guard_clip = ModelUtil.play(model, "FistsUp")
			if not _has_guard_clip:
				ModelUtil.play(model, "Walk" if dir.length() > 0.1 else "Idle")
		elif crouching:
			ModelUtil.play(model, "CrouchWalk" if dir.length() > 0.1 else "Crouch")
		elif dir.length() > 0.1:
			ModelUtil.play(model, "Run" if running else "Walk")
		else:
			ModelUtil.play(model, "Idle")
	if gun != null:
		gun.after_clips()

func _update_oxygen(delta: float) -> void:
	var flat := Vector2(global_position.x - origin_m.x, global_position.z - origin_m.z) / WorldData.FT
	var rim_thin := flat.length() > oxy_r_ft
	in_pocket = pocket_on and flat.distance_to(WorldData.WRECK_FT) < WorldData.WRECK_POCKET_RADIUS_FT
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
	_swing_hand = -_swing_hand
	var wanted := ("Jab" if _swing_hand > 0.0 else "Cross") if weapon_name == "Fists" else "MeleeSwing"
	var has_clip := ModelUtil.play(model, wanted)
	_lock = 0.5
	if not has_clip:
		_swing_t = 0.4
	credit = true
	for t in targets:
		var to: Vector3 = t.global_position - global_position
		to.y = 0.0
		if to.length() < 3.4 and to.normalized().dot(fwd) > 0.2:
			t.take_hit(weapon_damage * attack_mult, global_position)
	credit = false

