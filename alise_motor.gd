extends CharacterBody2D

signal motion_changed(state: StringName)
const SPEED := 390.0
const GRAVITY := 1900.0
const DASH_TIME := 0.18
var touch_axis := 0.0
var touch_jump := false
var touch_dash := false
var touch_attack := false
var weapon := 0
var attack_duration := 0.32
var shot_count := 0
var health := 100
var hurt_left := 0.0
var combat_fx: Node2D
func _ready() -> void:
	combat_fx = preload("res://combat_fx.gd").new()
	combat_fx.set_camera(get_node_or_null("Camera2D") as Camera2D)
	get_parent().add_child.call_deferred(combat_fx)
func receive_hit(amount: int) -> void:
	if hurt_left > 0.0 or dash_left > 0.0:
		return
	health = maxi(0, health - amount)
	hurt_left = 0.8
	if is_instance_valid(combat_fx) and combat_fx.is_inside_tree():
		combat_fx.impact(global_position + Vector2(0,-26), -facing, 2, true)
	if health == 0:
		health = 100
		position = Vector2(400,500)
		velocity = Vector2.ZERO
		reset_physics_interpolation()
const WEAPON_NAMES := ["DOBLE PISTOLA","RIFLE","MAGNUM"]
const WEAPON_INTERVALS := [0.24,0.12,0.48]
func switch_weapon() -> void:
	weapon = (weapon + 1) % 3
	attack_left = 0.0
func fire() -> void:
	attack_combo = (attack_combo + 1) % 2
	attack_duration = WEAPON_INTERVALS[weapon]
	attack_left = attack_duration
	shot_count += 1
	var bullet := preload("res://training_shot.gd").new()
	bullet.direction = facing
	bullet.kind = weapon
	get_parent().add_child(bullet)
	bullet.global_position = global_position + Vector2(facing * (48.0 if weapon == 1 else 40.0),-25.0)
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_Q:
		switch_weapon()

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

func _physics_process(delta: float) -> void:
	if is_instance_valid(combat_fx) and combat_fx.is_hitstopped():
		touch_jump = touch_jump or Input.is_action_just_pressed("ui_accept")
		touch_dash = touch_dash or Input.is_action_just_pressed("dash_pc")
		return
	hurt_left = maxf(0.0, hurt_left - delta)
	var axis := Input.get_axis("ui_left", "ui_right")
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_D):
		axis = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	if absf(touch_axis) > 0.15:
		axis = signf(touch_axis) * clampf((absf(touch_axis)-0.15)/0.85,0.0,1.0)
	var jump_pressed := touch_jump or Input.is_action_just_pressed("ui_accept")
	var dash_pressed := touch_dash or Input.is_action_just_pressed("dash_pc")
	touch_jump = false
	touch_dash = false
	if dash_left <= 0.0:
		if touch_attack or Input.is_physical_key_pressed(KEY_J) or attack_left > 0.0:
			# Keep the last commanded aim while braking or releasing movement.
			if absf(axis) > 0.15:
				facing = signf(axis)
		elif absf(velocity.x) > 10.0:
			facing = signf(velocity.x)
		elif axis != 0.0:
			facing = signf(axis)
	attack_left = maxf(0.0, attack_left - delta)
	if (touch_attack or Input.is_physical_key_pressed(KEY_J)) and attack_left <= 0.0 and dash_left <= 0.0:
		fire()
	touch_attack = false
	if jump_pressed:
		jump_buffer = 0.14
	else:
		jump_buffer = maxf(0.0, jump_buffer - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if is_on_floor():
		coyote = 0.10
		air_jump = true
		air_dashes = 2
	else:
		coyote = maxf(0.0, coyote - delta)
	if dash_pressed:
		dash_buffer = 0.24
	else:
		dash_buffer = maxf(0.0,dash_buffer-delta)
	if dash_buffer > 0.0 and dash_left <= 0.0 and dash_cooldown <= 0.0 and (is_on_floor() or air_dashes > 0):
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
		velocity.x = move_toward(velocity.x, axis * SPEED, delta * (2600.0 if is_on_floor() else 1500.0))
		velocity.y = minf(velocity.y + GRAVITY * delta, 1000.0)
		if jump_buffer > 0.0:
			if coyote > 0.0:
				velocity.y = -760.0
				coyote = 0.0
				jump_buffer = 0.0
			elif air_jump and not is_on_floor():
				air_jump = false
				velocity.y = -680.0
				jump_buffer = 0.0
		_set_motion(&"run" if is_on_floor() and absf(velocity.x) > 20.0 else (&"idle" if is_on_floor() else (&"rise" if velocity.y < 0.0 else &"fall")))
	move_and_slide()
	if is_instance_valid(combat_fx) and combat_fx.is_inside_tree():
		combat_fx.dash_sample(global_position, facing, state == &"dash")
	$Rig.update_motion(delta, get_real_velocity().x, state == &"dash")

func _set_motion(next: StringName) -> void:
	if next != state:
		state = next
		motion_changed.emit(state)
