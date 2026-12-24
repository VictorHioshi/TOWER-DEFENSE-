extends CharacterBody2D

signal motion_changed(state: StringName)
const SPEED := 390.0
const SPRINT_SPEED := 312.0
const SPRINT_KNEE := 0.66
const AIR_SPEED := 256.0
const AIR_TURN := 1560.0
const AIR_BRAKE := 2420.0
const GRAVITY := 1900.0
const DASH_TIME := 0.18
const FIRST_JUMP_SPEED := 760.0
const SECOND_JUMP_SPEED := 402.0
const CROUCH_HEIGHT := 60.0
const CROUCH_MUZZLE_DROP := 19.0
const STAND_GROUND_CLEARANCE := 0.5
const PLATFORM_DROP_MIN_FALL := 108.0
const PLATFORM_DROP_TIMEOUT := 0.60
const FORCED_CROUCH_SPEED := 158.0
const HIGH_SHOT_ANGLE := 0.63
var touch_axis := 0.0
var intent_axis := 0.0
var touch_jump := false
var touch_dash := false
var touch_attack := false # latched tap; consumed once
var touch_attack_held := false # persistent finger ownership, independent of FPS
var touch_crouch := false
var touch_aim_high := false
var shot_pitch := 0.0
var is_crouching := false
var weapon := 0
# Set by the campaign when an arena is opened, never by a combat input.
var mastery_enabled := false
var practice_loadout := false
var specialization_rank := 0
var equipped_skill_slots: Array[int] = [0,1,5]
var attack_duration := 0.32
var shot_count := 0
var health := 100
var max_hp := 100
var hurt_left := 0.0
var combat_fx: Node2D
var team_companion: Node2D
var combo_ui := preload("res://alise_combo.gd").new()
var magazine := preload("res://alise_magazine.gd").new()
var souls: Node2D
var power_fx: Node2D
var combat_sound := preload("res://alise_combat_sound.gd").new()
@onready var hd_visual: Node2D = get_node_or_null("HDVisual")
@onready var crimson_skills: Node = get_node_or_null("CrimsonSkills")
@onready var body_collider: CollisionShape2D = $Collision
var standing_capsule: CapsuleShape2D
var crouch_capsule: CapsuleShape2D
var standing_shape_transform: Transform2D
var crouching_shape_transform: Transform2D

func _ready() -> void:
	var profile := get_node_or_null("/root/Progression")
	if profile != null:
		max_hp = profile.max_health()
		health = max_hp
	add_child(combo_ui)
	add_child(combat_sound)
	add_child(magazine)
	souls = preload("res://alise_souls.gd").new()
	add_child(souls)
	power_fx = preload("res://alise_power_fx.gd").new()
	get_parent().add_child.call_deferred(power_fx)
	power_fx.bind(self)
	power_fx.banner = preload("res://alise_skill_banner.gd").new()
	add_child(power_fx.banner)
	if is_instance_valid(crimson_skills):
		crimson_skills.reticle_round.connect(_power_reticle)
		crimson_skills.shield_guarded.connect(_power_shield)
		crimson_skills.ability_fx.connect(_power_release)
		crimson_skills.ascuas_impact.connect(_power_ascuas)
	standing_capsule = body_collider.shape as CapsuleShape2D
	crouch_capsule = standing_capsule.duplicate() as CapsuleShape2D
	crouch_capsule.height = CROUCH_HEIGHT
	standing_shape_transform = body_collider.transform
	crouching_shape_transform = standing_shape_transform
	crouching_shape_transform.origin.y += (standing_capsule.height - crouch_capsule.height) * 0.5
	combat_fx = preload("res://combat_fx.gd").new()
	combat_fx.set_camera(get_node_or_null("Camera2D") as Camera2D)
	get_parent().add_child.call_deferred(combat_fx)
func _power_reticle(_launch: Vector2, _impact: Vector2, _direction: float, index: int, hit: bool) -> void:
	if index == 3 and hit:
		combat_sound.cue(4)

func _power_shield(_point: Vector2, _direction: float) -> void:
	combat_sound.cue(5)

func _power_ascuas() -> void:
	combat_sound.cue(6)

func _power_release(id: StringName, _origin: Vector2, _target: Vector2, _direction: float) -> void:
	if id == &"burst":
		combat_sound.cue(7)
	elif id == &"rafaga" or id == &"embestida":
		combat_sound.cue(8)

func receive_hit(amount: int, source: Vector2 = Vector2.INF) -> void:
	if hurt_left > 0.0 or dash_left > 0.0:
		return
	if amount > 0 and is_instance_valid(crimson_skills) and crimson_skills.absorb_hit(source):
		return
	var progression := get_node_or_null("/root/Progression")
	if amount > 0 and progression != null:
		var in_burst: bool = is_instance_valid(crimson_skills) and crimson_skills.burst_left > 0.0
		amount = progression.incoming_damage(amount, in_burst)
	if amount > 0:
		combo_ui.clear()
	health = maxi(0, health - amount)
	hurt_left = 0.8
	if is_instance_valid(combat_fx) and combat_fx.is_inside_tree():
		combat_fx.impact(global_position + Vector2(0,-26), -facing, 2, true)
	if is_instance_valid(hd_visual):
		hd_visual.notify_hurt(health == 0, source)
	if health == 0:
		health = max_hp
		position = Vector2(400,500)
		velocity = Vector2.ZERO
		reset_physics_interpolation()
		var respawn_camera := get_node_or_null("Camera2D") as Camera2D
		if is_instance_valid(respawn_camera):
			respawn_camera.snap_after_respawn()

const WEAPON_NAMES := ["DOBLE PISTOLA","RIFLE","MAGNUM"]
const WEAPON_INTERVALS := [0.24,0.12,0.48]
func fixed_weapon_loadout() -> bool:
	return mastery_enabled and not practice_loadout

func switch_weapon() -> void:
	if fixed_weapon_loadout():
		return
	if mastery_enabled:
		combo_ui.clear()
	weapon = (weapon + 1) % 3
	attack_left = 0.0
func fire() -> void:
	attack_combo = (attack_combo + 1) % 2
	attack_duration = WEAPON_INTERVALS[weapon]
	if is_instance_valid(crimson_skills):
		attack_duration = crimson_skills.attack_interval(attack_duration)
		crimson_skills.base_shot_started(attack_duration)
	attack_left = attack_duration
	shot_count += 1
	shot_pitch = HIGH_SHOT_ANGLE if not is_crouching and (touch_aim_high or Input.is_physical_key_pressed(KEY_SHIFT)) else 0.0
	var bullet := preload("res://training_shot.gd").new()
	bullet.direction = facing
	bullet.dorsal_beam = is_instance_valid(crimson_skills) and crimson_skills.burst_left > 0.0
	bullet.shot_pitch = shot_pitch
	bullet.kind = weapon
	bullet.infernal_round = is_instance_valid(crimson_skills) and crimson_skills.reload_left > 0.0
	bullet.skill_source = crimson_skills
	bullet.combo_source = combo_ui
	bullet.combo_serial = shot_count
	bullet.combo_airborne = not is_on_floor()
	bullet.magazine_power = magazine.spend()
	bullet.weapon_specialized = mastery_enabled
	bullet.weapon_mastered = mastery_enabled and specialization_rank > 0
	if not bullet.dorsal_beam:
		combat_sound.cue(weapon)
	get_parent().add_child(bullet)
	var muzzle := global_position + Vector2(facing * (48.0 if weapon == 1 else 40.0), -25.0 + (CROUCH_MUZZLE_DROP if is_crouching else 0.0))
	var visual_muzzle := muzzle
	if is_instance_valid(hd_visual):
		visual_muzzle = hd_visual.begin_shot(attack_combo, weapon, attack_duration, facing, muzzle)
	if shot_pitch > 0.0:
		# Only deliberate high shots launch from the drawn muzzle; flat
		# standing, moving and crouched collision lanes stay unchanged.
		bullet.global_position = visual_muzzle
	else:
		bullet.global_position = muzzle
		bullet.visual_launch_offset = visual_muzzle - muzzle
	if bullet.dorsal_beam:
		var opening: bool = not crimson_skills.dorsal_channel_active()
		# Its visible beam starts at the floating cannon. Collision keeps
		# the original shot lane, damage, weapon mastery and travel time.
		bullet.dorsal_origin = crimson_skills.trigger_dorsal_shot(facing,shot_pitch)
		if opening:
			combat_sound.cue(9)
	bullet.reset_physics_interpolation()
	if not bullet.dorsal_beam:
		power_fx.muzzle(visual_muzzle,facing,weapon,shot_pitch)
	if not bullet.dorsal_beam and weapon != 2:
		power_fx.add(&"casquillo",muzzle+Vector2(-facing*16.0,-4.0),global_position+Vector2(0,48.0),facing)
	if is_instance_valid(crimson_skills):
		crimson_skills.normal_shot_fired(visual_muzzle if shot_pitch > 0.0 else muzzle, facing, shot_pitch)
		if bullet.infernal_round:
			crimson_skills.infernal_shot.emit(bullet.dorsal_origin if bullet.dorsal_beam else visual_muzzle, facing, weapon)
func start_crimson_dash() -> bool:
	if is_crouching or dash_left > 0.0 or dash_cooldown > 0.0 or (not is_on_floor() and air_dashes <= 0):
		return false
	if not is_on_floor():
		air_dashes -= 1
	touch_dash = false
	dash_buffer = 0.0
	attack_left = 0.0
	dash_left = DASH_TIME
	dash_cooldown = 0.23
	return true

static func move_speed_for_axis(axis: float) -> float:
	var amount := clampf(absf(axis), 0.0, 1.0)
	# Keep the old proportional walk range exactly. Only taper the upper
	# part of the stick to the calmer sprint; never flatten the response.
	var taper := smoothstep(SPRINT_KNEE, 1.0, amount)
	return signf(axis) * (amount * SPEED - taper * (SPEED - SPRINT_SPEED))

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed(&"switch_weapon_pc", false, true):
		switch_weapon()
		get_viewport().set_input_as_handled()

var attack_left := 0.0
var attack_combo := 0
var facing := 1.0
var air_jump := true
var air_dashes := 2
var dash_buffer := 0.0
var dash_left := 0.0
var dash_cooldown := 0.0
var coyote := 0.0
var jump_buffer := 0.0
var state: StringName = &"idle"
var _drop_floor: PhysicsBody2D
var _drop_restore_y := 0.0
var _drop_timeout := 0.0
var _drop_key_latched := false

func drop_through_floor() -> PhysicsBody2D:
	if not is_on_floor():
		return null
	for i in get_slide_collision_count():
		var contact := get_slide_collision(i)
		if contact.get_normal().dot(up_direction) < cos(floor_max_angle):
			continue
		var floor_body := contact.get_collider() as PhysicsBody2D
		if not is_instance_valid(floor_body) or floor_body.get_shape_owners().size() != 1:
			return null
		var owner := floor_body.shape_find_owner(contact.get_collider_shape_index())
		# The exception must not skip any other collision shape on this body.
		if floor_body.shape_owner_get_shape_count(owner) != 1 or not floor_body.is_shape_owner_one_way_collision_enabled(owner):
			return null
		return floor_body
	return null

func _restore_drop_floor() -> void:
	if is_instance_valid(_drop_floor):
		remove_collision_exception_with(_drop_floor)
	_drop_floor = null
	_drop_timeout = 0.0

func _start_platform_drop() -> bool:
	if dash_left > 0.0:
		return false
	var floor_body := drop_through_floor()
	if not is_instance_valid(floor_body):
		return false
	_restore_drop_floor()
	_drop_floor = floor_body
	# Keep this exact thin cap disabled until the full standing capsule has
	# cleared its underside. The safety timeout handles reversals in midair.
	_drop_restore_y = global_position.y + standing_capsule.height + 12.0
	_drop_timeout = PLATFORM_DROP_TIMEOUT
	add_collision_exception_with(floor_body)
	velocity.y = maxf(velocity.y,PLATFORM_DROP_MIN_FALL)
	jump_buffer = 0.0
	coyote = 0.0
	air_jump = true
	air_dashes = 2
	return true

func _has_standing_clearance() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = standing_capsule
	query.transform = global_transform * standing_shape_transform
	# Floor contact should not be mistaken for a low ceiling.
	query.transform.origin.y -= STAND_GROUND_CLEARANCE
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query,24):
		# Shape overlap queries also report pass-through platforms. Only a
		# solid obstruction can stop an upward expansion under its top cap.
		var collider := hit.get("collider") as CollisionObject2D
		if is_instance_valid(collider):
			var owner := collider.shape_find_owner(hit["shape"])
			if collider.is_shape_owner_one_way_collision_enabled(owner):
				continue
		return false
	return true

func _update_crouch(wants_crouch: bool, cancel_for_move: bool) -> void:
	var grounded_crouch := wants_crouch and not cancel_for_move and dash_left <= 0.0 and is_on_floor()
	if grounded_crouch == is_crouching:
		return
	if not grounded_crouch and not _has_standing_clearance():
		return
	is_crouching = grounded_crouch
	body_collider.shape = crouch_capsule if is_crouching else standing_capsule
	body_collider.transform = crouching_shape_transform if is_crouching else standing_shape_transform

func _physics_process(delta: float) -> void:
	if not Input.is_action_pressed(&"jump_pc"):
		_drop_key_latched = false
	if is_instance_valid(combat_fx) and combat_fx.is_hitstopped():
		touch_jump = touch_jump or (not _drop_key_latched and Input.is_action_just_pressed(&"jump_pc"))
		touch_dash = touch_dash or Input.is_action_just_pressed(&"dash_pc")
		return
	if is_instance_valid(_drop_floor):
		_drop_timeout -= delta
		if global_position.y >= _drop_restore_y or _drop_timeout <= 0.0:
			_restore_drop_floor()
	hurt_left = maxf(0.0, hurt_left - delta)
	combo_ui.step(delta)
	magazine.step(delta,weapon)
	var axis := Input.get_axis("ui_left", "ui_right")
	if absf(touch_axis) > 0.15:
		axis = signf(touch_axis) * clampf((absf(touch_axis)-0.15)/0.85,0.0,1.0)
	intent_axis = axis
	var fresh_touch_jump := touch_jump
	var jump_pressed := fresh_touch_jump or (not _drop_key_latched and Input.is_action_just_pressed(&"jump_pc"))
	var dash_pressed := touch_dash or Input.is_action_just_pressed(&"dash_pc")
	var attack_pressed := touch_attack or touch_attack_held or Input.is_action_pressed(&"attack_pc")
	if (touch_attack or Input.is_action_just_pressed(&"attack_pc")) and magazine.tap():
		attack_pressed = touch_attack_held or Input.is_action_pressed(&"attack_pc")
	touch_jump = false
	touch_dash = false
	var wants_crouch := touch_crouch or Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down")
	var started_drop := wants_crouch and jump_pressed and _start_platform_drop()
	if started_drop:
		_drop_key_latched = Input.is_action_pressed(&"jump_pc")
		jump_pressed = false
	var cancels_crouch := started_drop or jump_pressed or dash_pressed or jump_buffer > 0.0 or dash_buffer > 0.0
	_update_crouch(wants_crouch, cancels_crouch)
	if dash_left <= 0.0:
		if attack_pressed or attack_left > 0.0:
			# Keep the last commanded aim while braking or releasing movement.
			if absf(axis) > 0.15:
				facing = signf(axis)
		elif absf(velocity.x) > 10.0:
			facing = signf(velocity.x)
		elif axis != 0.0:
			facing = signf(axis)
	attack_left = maxf(0.0, attack_left - delta)
	var kit_allows_fire: bool = not is_instance_valid(crimson_skills) or crimson_skills.allows_base_fire()
	if is_instance_valid(crimson_skills):
		var live_pitch := HIGH_SHOT_ANGLE if not is_crouching and (touch_aim_high or Input.is_physical_key_pressed(KEY_SHIFT)) else 0.0
		crimson_skills.sync_dorsal_intent(attack_pressed and dash_left <= 0.0,facing,live_pitch)
	if attack_pressed and attack_left <= 0.0 and dash_left <= 0.0 and kit_allows_fire and magazine.can_fire():
		fire()
	touch_attack = false
	if jump_pressed:
		jump_buffer = 0.14
	else:
		jump_buffer = maxf(0.0, jump_buffer - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if is_on_floor() and not started_drop:
		coyote = 0.10
		air_jump = true
		air_dashes = 2
	else:
		coyote = maxf(0.0, coyote - delta)
	if dash_pressed:
		dash_buffer = 0.24
	else:
		dash_buffer = maxf(0.0,dash_buffer-delta)
	if dash_buffer > 0.0 and not is_crouching and dash_left <= 0.0 and dash_cooldown <= 0.0 and (is_on_floor() or air_dashes > 0):
		dash_buffer = 0.0
		if axis != 0.0:
			facing = signf(axis)
		if not is_on_floor():
			air_dashes -= 1
		attack_left = 0.0
		dash_left = DASH_TIME
		dash_cooldown = 0.23
	if dash_left > 0.0:
		dash_left = maxf(0.0, dash_left - delta)
		var progress := 1.0 - dash_left / DASH_TIME
		velocity = Vector2(facing * lerpf(1120.0, 450.0, smoothstep(0.30,1.0,progress)), 0.0)
		_set_motion(&"dash")
	else:
		var grounded := is_on_floor() and not started_drop
		var target_speed := move_speed_for_axis(axis) if grounded else axis * AIR_SPEED
		# Remove residual dash or run velocity on return to normal air steering.
		# Dash itself, coyote timing and the vertical jump arc are unchanged.
		if not grounded:
			velocity.x = clampf(velocity.x, -AIR_SPEED, AIR_SPEED)
		if is_crouching:
			# An intentional crouch stays planted. If there's real low
			# headroom after releasing Down, steer out in the short capsule
			# instead of getting trapped in a pose that cannot stand or move.
			target_speed = clampf(target_speed,-FORCED_CROUCH_SPEED,FORCED_CROUCH_SPEED) if not wants_crouch else 0.0
		var acceleration := 2600.0 if grounded else (AIR_BRAKE if absf(axis) < 0.01 else AIR_TURN)
		velocity.x = move_toward(velocity.x,target_speed,delta * acceleration)
		velocity.y = minf(velocity.y + GRAVITY * delta, 1000.0)
		if jump_buffer > 0.0 and not is_crouching:
			if coyote > 0.0:
				velocity.y = -FIRST_JUMP_SPEED
				velocity.x = clampf(velocity.x, -AIR_SPEED, AIR_SPEED)
				coyote = 0.0
				jump_buffer = 0.0
			elif air_jump and not is_on_floor():
				air_jump = false
				velocity.y = -SECOND_JUMP_SPEED
				jump_buffer = 0.0
		if is_crouching:
			_set_motion(&"crouch")
		elif grounded:
			_set_motion(&"run" if absf(velocity.x) > 20.0 else &"idle")
		else:
			_set_motion(&"rise" if velocity.y < 0.0 else &"fall")
	move_and_slide()
	if is_instance_valid(combat_fx) and combat_fx.is_inside_tree():
		combat_fx.dash_sample(global_position, facing, state == &"dash" and (not is_instance_valid(hd_visual) or hd_visual.frames == null) and crimson_skills.burst_left <= 0.0)
	$Rig.update_motion(delta, get_real_velocity().x, state == &"dash")
	if is_instance_valid(hd_visual):
		hd_visual.step(delta, get_real_velocity().x, velocity.y, is_on_floor(), state == &"dash", air_jump)

func _set_motion(next: StringName) -> void:
	if next != state:
		state = next
		motion_changed.emit(state)
