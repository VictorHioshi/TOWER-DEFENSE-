extends Node2D
# Articulated visual prototype; locomotion remains authoritative.
const ART_TORSO = preload("res://assets/characters/alise/torso.svg")
const ART_HEAD = preload("res://assets/characters/alise/head.svg")
const ART_HAIR = preload("res://assets/characters/alise/hair.svg")
const ART_CAPE = preload("res://assets/characters/alise/cape.svg")
const ART_UPPER_ARM = preload("res://assets/characters/alise/upper_arm.svg")
const ART_FOREARM = preload("res://assets/characters/alise/forearm.svg")
const ART_THIGH = preload("res://assets/characters/alise/thigh.svg")
const ART_SHIN = preload("res://assets/characters/alise/shin.svg")
const ART_BOOT = preload("res://assets/characters/alise/boot.svg")
const ART_GUN = preload("res://assets/characters/alise/gun.svg")
const ANIME = {
	"idle": preload("res://assets/characters/alise/sprites/alise_idle_strip.png"),
	"caminata": preload("res://assets/characters/alise/sprites/alise_caminata_strip.png"),
	"carrera": preload("res://assets/characters/alise/sprites/alise_carrera_strip.png"),
	"ataque": preload("res://assets/characters/alise/sprites/alise_ataque_strip.png"),
	"salto": preload("res://assets/characters/alise/sprites/alise_salto_strip.png"),
	"doble_salto": preload("res://assets/characters/alise/sprites/alise_doble_salto_strip.png"),
	"dash": preload("res://assets/characters/alise/sprites/alise_dash_strip.png")
}
const COUNTS = {"idle": 4, "caminata": 8, "carrera": 12, "ataque": 12, "salto": 6, "doble_salto": 6, "dash": 6}
# Foot contacts measured from the run atlas, in source pixels.
const RUN_CONTACT_X := [126.5, 99.0, 71.0, 47.0, 0.0, 0.0, 126.5, 103.25, 75.0, 49.0, 0.0, 0.0]
const RUN_ART_SCALE := 0.78
const RUN_STEP_REACH := 28.0
const RUN_STANCE_PHASE := 1.0 / 3.0
const RUN_HALF_CELS := 6
const RUN_SUPPORT_CELS := 4
var sprite_state := "idle"
var sprite_clock := 0.0
var sprite_frame := 0
var cloth_time := 0.0
func part(tex: Texture2D, start: Vector2, finish: Vector2, width: float, shade: Color = Color.WHITE) -> void:
	var v := finish-start
	var side := v.normalized().orthogonal()*width*0.5
	var pts := PackedVector2Array([start-side,start+side,finish+side,finish-side])
	var uv := PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
	draw_polygon(pts,PackedColorArray([shade]),uv,tex)

var phase := 0.0
var gait = preload("res://gait.gd").new()
var ground_mix := 0.0
var visual_facing := 1.0
@export var stride_px: float = 80.0
@export var max_walk_speed: float = 390.0
@export var facing_deadzone_vx: float = 15.0
var base_transform: Transform2D
var was_grounded_moving := false
var was_dashing := false
var walk_active := false
var run_pitch := 0.0
var run_bob := 0.0
@export var show_motion_debug := false
var debug_label: Label
func _ready() -> void:
	base_transform = transform
	gait.stride_px = maxf(stride_px, 1.0)
	if not show_motion_debug:
		return
	var layer := CanvasLayer.new()
	add_child(layer)
	debug_label = Label.new()
	layer.add_child(debug_label)
	debug_label.position = Vector2(16, 110)
	debug_label.add_theme_font_size_override("font_size", 18)
var dash_blend := 0.0
var dash_lean := 0.0
var torso_lean := 0.0
var crouch := 0.0
var blend := 0.0
var spin := 0.0
var last_air_jump := true
var pose := PackedFloat32Array([0,0,0,0,0,0,0,0])
@onready var motor = get_parent()
func update_motion(dt: float, real_vx: float, dashing: bool) -> void:
	cloth_time += dt
	var abs_vx := absf(real_vx)
	var anim_speed_scale := abs_vx / maxf(max_walk_speed, 1.0)
	var grounded: bool = motor.is_on_floor() and not dashing and abs_vx > 1.0
	walk_active = grounded
	var entered_dash := dashing and not was_dashing
	var stopped: bool = was_grounded_moving and motor.is_on_floor() and abs_vx <= 1.0
	gait.configure_for_speed(anim_speed_scale, maxf(stride_px, 1.0))
	if dashing or motor.attack_left > 0.0:
		visual_facing = motor.facing
	elif visual_facing > 0.0 and real_vx < -facing_deadzone_vx:
		visual_facing = -1.0
	elif visual_facing < 0.0 and real_vx > facing_deadzone_vx:
		visual_facing = 1.0
	if entered_dash or stopped:
		gait.reset()
		ground_mix = 0.0
	elif grounded:
		var world_scale_x := maxf(global_transform.x.length(), 0.001)
		gait.advance(abs_vx * dt / world_scale_x)
	phase = gait.phase * TAU
	ground_mix = 1.0 if grounded else move_toward(ground_mix, 0.0, dt * 12.0)
	blend = move_toward(blend, clampf(anim_speed_scale,0.0,1.0),dt*8.0)
	was_grounded_moving = grounded
	was_dashing = dashing
	if last_air_jump and not motor.air_jump:
		spin = 0.30
	last_air_jump = motor.air_jump
	spin = move_toward(spin,0.0,dt)
	var target := PackedFloat32Array([sin(phase)*0.7*blend, maxf(0.0,cos(phase))*0.9*blend,-sin(phase)*0.7*blend,maxf(0.0,-cos(phase))*0.9*blend,-sin(phase)*0.65*blend,-0.35,sin(phase)*0.65*blend,-0.35])
	if not motor.is_on_floor():
		target = PackedFloat32Array([-0.30,0.55,-0.12,0.42,-0.42,-0.65,0.28,-0.55])
	if spin > 0.0 and not motor.is_on_floor():
		var tuck := sin(PI * clampf(spin / 0.30,0.0,1.0))
		target = PackedFloat32Array([-0.18-tuck*0.25,0.25+tuck*0.5,-0.12,0.35+tuck*0.25,-0.5-tuck*0.4,-0.6,0.2,-0.5])
	dash_blend = move_toward(dash_blend,1.0 if dashing else 0.0,dt*18.0)
	if dashing:
		var d: float = 1.0 - motor.dash_left / motor.DASH_TIME
		var push := smoothstep(0.0,0.35,d)
		var recover := smoothstep(0.65,1.0,d)
		target = PackedFloat32Array([lerpf(-1.05,-0.75,push),lerpf(1.65,1.45,push),lerpf(0.15,1.05,push),lerpf(0.55,0.05,push),-0.85,-0.65,0.35,-1.25])
		if motor.weapon != 0:
			target[6] = -0.65
			target[7] = -0.8
		dash_lean = lerpf(0.38,0.75,push)*(1.0-recover*0.75)
	else:
		dash_lean = move_toward(dash_lean,0.0,dt*3.5)
	if motor.attack_left > 0.0 and not dashing:
		var progress: float = 1.0 - motor.attack_left / motor.attack_duration
		target[4] = -1.57 - (0.32 if motor.attack_combo != 1 else 0.04) * exp(-progress*12.0)
		target[5] = -0.12
		target[6] = -1.57 - (0.32 if motor.attack_combo == 1 else 0.04) * exp(-progress*12.0)
		target[7] = -0.10
		if motor.weapon != 0:
			target[4] = -1.57 - (0.45 if motor.weapon == 2 else 0.12)*exp(-progress*12.0)
			target[6] = -1.25
			target[7] = -0.45
	for i in range(8):
		var response := 32.0 if dashing else (48.0 if i >= 4 and motor.attack_left > 0.0 else 18.0)
		pose[i] = lerpf(pose[i],target[i],1.0-exp(-dt*response))
	transform = Transform2D(base_transform.x * visual_facing, base_transform.y, position)
	var gait_pitch := lerpf(0.025, 0.17, smoothstep(0.28, 0.94, anim_speed_scale)) if grounded else 0.0
	run_pitch = lerpf(run_pitch, gait_pitch, 1.0 - exp(-dt * 16.0))
	run_bob = lerpf(run_bob, (0.5 + 0.5 * cos(phase * 2.0)) * 2.0 * blend if grounded else 0.0, 1.0 - exp(-dt * 30.0))
	torso_lean = lerpf(torso_lean,dash_lean,1.0-exp(-dt*28.0))
	crouch = lerpf(crouch,10.0*dash_blend,1.0-exp(-dt*24.0))
	if debug_label:
		debug_label.text = "vx %.1f | real_vx %.1f | speed_scale %.2f | phase %.3f | frame %d/8 | %s | %s" % [motor.velocity.x, real_vx, anim_speed_scale if grounded else 0.0, gait.phase, int(gait.phase * 8.0), motor.state, motor.WEAPON_NAMES[motor.weapon]]
	var next := "idle"
	if dashing:
		next = "dash"
	elif motor.attack_left > 0.0:
		next = "ataque"
	elif not motor.is_on_floor():
		next = "doble_salto" if not motor.air_jump else "salto"
	elif grounded:
		next = "carrera" if anim_speed_scale > 0.65 else "caminata"
	if next != sprite_state:
		sprite_state = next
		sprite_clock = 0.0
	else:
		sprite_clock += dt
	var count: int = COUNTS[sprite_state]
	match sprite_state:
		"caminata", "carrera":
			sprite_frame = mini(count-1, int(gait.phase * count))
		"dash":
			sprite_frame = clampi(int((1.0-motor.dash_left/motor.DASH_TIME)*count),0,count-1)
		"ataque":
			# Bullet timing remains authoritative; start on the firing cel, then recoil.
			var shot_phase: float = clampf(1.0 - motor.attack_left / motor.attack_duration, 0.0, 0.9999)
			sprite_frame = (4 + int(shot_phase * count)) % count
		"idle":
			sprite_frame = int(sprite_clock * 5.0) % count
		_:
			sprite_frame = mini(count-1,int(sprite_clock*10.0))
	queue_redraw()
func limb(origin: Vector2, a: float, b: float, l1: float, l2: float, width: float, color: Color) -> void:
	var joint := origin + Vector2.DOWN.rotated(a)*l1
	var tip := joint + Vector2.DOWN.rotated(a+b)*l2
	part(ART_UPPER_ARM,origin,joint,12.0)
	part(ART_FOREARM,joint,tip,10.0)
func run_foot_offset() -> float:
	var half_cycle := fposmod(gait.phase, 0.5)
	var half_cel := sprite_frame % RUN_HALF_CELS
	if half_cel < RUN_SUPPORT_CELS:
		# Track distance rather than time. The planted toe/heel stays put
		# between cel changes while the body advances.
		return RUN_STEP_REACH - gait.stride_px * half_cycle - (RUN_CONTACT_X[sprite_frame] - 88.0) * RUN_ART_SCALE
	var previous: int = sprite_frame - half_cel + RUN_SUPPORT_CELS - 1
	var next: int = (sprite_frame - half_cel + RUN_HALF_CELS) % COUNTS.carrera
	var release: float = RUN_STEP_REACH - gait.stride_px * RUN_STANCE_PHASE - (RUN_CONTACT_X[previous] - 88.0) * RUN_ART_SCALE
	var land: float = RUN_STEP_REACH - (RUN_CONTACT_X[next] - 88.0) * RUN_ART_SCALE
	return lerpf(release, land, smoothstep(RUN_STANCE_PHASE, 0.5, half_cycle))

func _draw() -> void:
	var tex: Texture2D = ANIME[sprite_state]
	var cell_w := float(tex.get_width()) / float(COUNTS[sprite_state])
	var cell_h := float(tex.get_height())
	var source := Rect2(sprite_frame * cell_w, 0, cell_w, cell_h)
	# Shared cell origin: center of legs, eight source pixels below feet.
	var art_scale := RUN_ART_SCALE
	var shift_x := run_foot_offset() if sprite_state == "carrera" else 0.0
	var dest := Rect2(-88.0*art_scale + shift_x,50.0-160.0*art_scale,176.0*art_scale,168.0*art_scale)
	draw_texture_rect_region(tex,dest,source)

func _draw_vector_reference() -> void:
	if dash_blend > 0.02:
		for i in range(3):
			var y := -25.0 + i*23.0
			draw_line(Vector2(-18,y),Vector2(-65-i*15,y),Color(0.65,0.8,1.0,dash_blend*0.35),3.0,true)
	var cloth := Color("#423b69")
	var skin := Color("#eac2ae")
	var armor := Color("#b4a6df")
	var body_y := crouch + run_bob
	var body_pitch := torso_lean + run_pitch
	draw_set_transform(Vector2(0,body_y))
	draw_texture_rect(ART_CAPE,Rect2(-29-blend*9.0,-3,40,49),false)
	leg(Vector2(-6,8),pose[2],pose[3],phase+PI,cloth.darkened(0.3))
	leg(Vector2(6,8),pose[0],pose[1],phase,cloth)
	# Upper body pivots at the pelvis, not the whole character.
	draw_set_transform(Vector2(0,8+body_y)-Vector2(0,8).rotated(body_pitch),body_pitch)
	var aim_compensation := run_pitch if motor.attack_left > 0.0 else 0.0
	limb(Vector2(-8,-25),pose[6]-aim_compensation,pose[7],15,16,8,armor.darkened(0.3))
	pistol(Vector2(-8,-25),pose[6]-aim_compensation,pose[7],true)
	draw_texture_rect(ART_TORSO,Rect2(-16,-32,32,44),false)
	var neck := Vector2(0,-31)
	var head_angle := -body_pitch*0.85
	draw_set_transform(Vector2(0,8+body_y)-Vector2(0,8).rotated(body_pitch)+neck.rotated(body_pitch)-neck.rotated(body_pitch+head_angle),body_pitch+head_angle)
	draw_texture_rect(ART_HAIR,Rect2(-34-blend*10.0,-55,37+blend*10.0,57+sin(cloth_time*5.0)*1.5),false)
	draw_texture_rect(ART_HEAD,Rect2(-16,-58,32,32),false)
	draw_set_transform(Vector2(0,8+body_y)-Vector2(0,8).rotated(body_pitch),body_pitch)
	limb(Vector2(8,-25),pose[4]-aim_compensation,pose[5],15,16,8,armor)


	pistol(Vector2(8,-25),pose[4]-aim_compensation,pose[5],false)
	draw_set_transform(Vector2.ZERO)

func pistol(shoulder: Vector2, upper: float, lower: float, rear: bool) -> void:
	if rear and motor.weapon != 0:
		return
	var elbow := shoulder + Vector2.DOWN.rotated(upper)*15.0
	var hand := elbow + Vector2.DOWN.rotated(upper+lower)*16.0
	var aim := Vector2.DOWN.rotated(upper+lower)
	var side := aim.orthogonal()
	var barrel := 32.0 if motor.weapon == 1 else (19.0 if motor.weapon == 2 else 13.0)
	var gun_start := hand-aim*3.0
	var gun_end := hand+aim*barrel
	var edge := side*5.0
	draw_polygon(PackedVector2Array([gun_start-edge,gun_end-edge,gun_end+edge,gun_start+edge]),PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]),ART_GUN)
	if motor.attack_left > motor.attack_duration - 0.055 and (motor.weapon != 0 or rear == (motor.attack_combo == 1)):
		hand += aim * (barrel-13.0)
		draw_circle(hand+aim*17.0,6.0,Color("#ffcf78"))
		draw_line(hand+aim*12.0,hand+aim*29.0,Color("#fff4d0"),4,true)
		draw_line(hand+aim*18.0,hand+aim*28.0,Color("#ffe5ac"),2,true)

func foot_at(hip: Vector2, upper: float, lower: float, cycle: float) -> Vector2:
	var animated_offset := Vector2.DOWN.rotated(upper)*23.0 + Vector2.DOWN.rotated(upper+lower)*24.0
	var walking_offset: Vector2 = gait.foot((cycle-phase)/TAU)
	# The foot trajectory is authoritative during locomotion.
	walking_offset.y -= crouch + run_bob
	if walk_active:
		walking_offset.y += 3.0
	var foot := hip + animated_offset.lerp(walking_offset,ground_mix)
	var offset := foot-hip
	if not walk_active:
		offset = offset.limit_length(46.5)
	return hip + offset

func leg(hip: Vector2, upper: float, lower: float, cycle: float, color: Color) -> void:
	var foot := foot_at(hip, upper, lower, cycle)
	var offset := foot - hip
	var distance := maxf(offset.length(),2.0)
	var along := (529.0-576.0+distance*distance)/(2.0*distance)
	var knee := hip+offset.normalized()*along+Vector2(offset.y,-offset.x).normalized()*sqrt(maxf(0.0,529.0-along*along))
	part(ART_THIGH,hip,knee,14.0)
	part(ART_SHIN,knee,foot,12.0)
	if not walk_active:
		draw_texture_rect(ART_BOOT,Rect2(foot-Vector2(4,5),Vector2(16,9)),false)
		return
	# Rotate the shoe around its planted contact, never the gait anchor.
	var t := fposmod(gait.phase + (cycle-phase)/TAU, 1.0)
	var shoe_angle := 0.0
	var pivot := 0.0
	if t < gait.stance_ratio:
		var u := t / float(gait.stance_ratio)
		if u < 0.25:
			shoe_angle = -0.22 * (1.0-smoothstep(0.0,0.25,u))
		elif u > 0.70:
			shoe_angle = 0.28 * smoothstep(0.70,1.0,u)
			pivot = 9.0 * smoothstep(0.70,1.0,u)
	else:
		var u: float = (t-float(gait.stance_ratio))/(1.0-float(gait.stance_ratio))
		shoe_angle = lerpf(0.28,-0.22,smoothstep(0.0,1.0,u))
		pivot = 9.0 * (1.0-smoothstep(0.0,1.0,u))
	var heel := foot + Vector2(-pivot,0).rotated(shoe_angle)
	var toe := foot + Vector2(9.0-pivot,0).rotated(shoe_angle)
	var shoe_side := (toe-heel).normalized().orthogonal()
	var shoe_dir := (toe-heel).normalized()
	var back := heel-shoe_dir*4.0
	var front := toe+shoe_dir*3.0
	draw_polygon(PackedVector2Array([back-shoe_side*5.0,front-shoe_side*5.0,front+shoe_side*4.0,back+shoe_side*4.0]),PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]),ART_BOOT)
