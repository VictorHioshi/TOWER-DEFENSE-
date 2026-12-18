extends Node2D
# Original geometric articulation prototype, not final anime artwork.
var phase := 0.0
var gait = preload("res://gait.gd").new()
var ground_mix := 0.0
var visual_facing := 1.0
var debug_label: Label
func _ready() -> void:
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
	var anim_speed_scale := absf(real_vx) / 390.0
	if motor.is_on_floor() and not dashing:
		gait.advance(absf(real_vx) * dt)
		phase = gait.phase * TAU
	if absf(real_vx) > 1.0:
		visual_facing = signf(real_vx)
	phase = fmod(phase,TAU)
	var grounded: bool = motor.is_on_floor() and not dashing and absf(real_vx) > 1.0
	ground_mix = 1.0 if grounded else move_toward(ground_mix, 0.0, dt * 12.0)
	blend = move_toward(blend, clampf(anim_speed_scale,0.0,1.0),dt*8.0)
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
		pose[i] = lerpf(pose[i],target[i],1.0-exp(-dt*(32.0 if dashing else 18.0)))
	transform = Transform2D(Vector2(visual_facing,0),Vector2(0,1),position)
	torso_lean = lerpf(torso_lean,dash_lean,1.0-exp(-dt*28.0))
	crouch = lerpf(crouch,10.0*dash_blend,1.0-exp(-dt*24.0))
	debug_label.text = "vx %.1f | real_vx %.1f | anim_speed_scale %.2f | frame %d/8 | %s | %s" % [motor.velocity.x, real_vx, anim_speed_scale if grounded else 0.0, int(gait.phase * 8.0), motor.state, motor.WEAPON_NAMES[motor.weapon]]
	queue_redraw()
func limb(origin: Vector2, a: float, b: float, l1: float, l2: float, width: float, color: Color) -> void:
	var joint := origin + Vector2.DOWN.rotated(a)*l1
	var tip := joint + Vector2.DOWN.rotated(a+b)*l2
	draw_line(origin,joint,color,width,true)
	draw_circle(joint,width*0.5,color)
	draw_line(joint,tip,color,width*0.8,true)
	draw_circle(tip,width*0.4,color)
func _draw() -> void:
	if dash_blend > 0.02:
		for i in range(3):
			var y := -25.0 + i*23.0
			draw_line(Vector2(-18,y),Vector2(-65-i*15,y),Color(0.65,0.8,1.0,dash_blend*0.35),3.0,true)
	var cloth := Color("#423b69")
	var skin := Color("#eac2ae")
	var armor := Color("#b4a6df")
	draw_set_transform(Vector2(0,crouch))
	leg(Vector2(-6,8),pose[2],pose[3],phase+PI,cloth.darkened(0.3))
	leg(Vector2(6,8),pose[0],pose[1],phase,cloth)
	# Upper body pivots at the pelvis, not the whole character.
	draw_set_transform(Vector2(0,8+crouch)-Vector2(0,8).rotated(torso_lean),torso_lean)
	limb(Vector2(-8,-25),pose[6],pose[7],15,16,8,armor.darkened(0.3))
	pistol(Vector2(-8,-25),pose[6],pose[7],true)
	draw_colored_polygon(PackedVector2Array([Vector2(-13,-30),Vector2(13,-30),Vector2(10,10),Vector2(-10,10)]),cloth)
	var neck := Vector2(0,-31)
	var head_angle := -torso_lean*0.65
	draw_set_transform(Vector2(0,8+crouch)-Vector2(0,8).rotated(torso_lean)+neck.rotated(torso_lean)-neck.rotated(torso_lean+head_angle),torso_lean+head_angle)
	draw_circle(Vector2(0,-42),13,skin)
	draw_arc(Vector2(0,-44),13,PI,TAU,24,Color("#e6e0f4"),8,true)
	draw_circle(Vector2(7,-42),2,Color("#6b448d"))
	draw_set_transform(Vector2(0,8+crouch)-Vector2(0,8).rotated(torso_lean),torso_lean)
	limb(Vector2(8,-25),pose[4],pose[5],15,16,8,armor)


	pistol(Vector2(8,-25),pose[4],pose[5],false)
	draw_set_transform(Vector2.ZERO)

func pistol(shoulder: Vector2, upper: float, lower: float, rear: bool) -> void:
	if rear and motor.weapon != 0:
		return
	var elbow := shoulder + Vector2.DOWN.rotated(upper)*15.0
	var hand := elbow + Vector2.DOWN.rotated(upper+lower)*16.0
	var aim := Vector2.DOWN.rotated(upper+lower)
	var side := aim.orthogonal()
	var barrel := 32.0 if motor.weapon == 1 else (19.0 if motor.weapon == 2 else 13.0)
	draw_line(hand,hand+aim*barrel,Color("#171c2b") if rear else Color("#353d54"),7,true)
	draw_line(hand,hand+side*7.0,Color("#272d40"),5,true)
	if motor.attack_left > motor.attack_duration - 0.055 and (motor.weapon != 0 or rear == (motor.attack_combo == 1)):
		hand += aim * (barrel-13.0)
		draw_circle(hand+aim*17.0,6.0,Color("#ffcf78"))
		draw_line(hand+aim*12.0,hand+aim*29.0,Color("#fff4d0"),4,true)
		draw_line(hand+aim*18.0,hand+aim*28.0,Color("#ffe5ac"),2,true)

func leg(hip: Vector2, upper: float, lower: float, cycle: float, color: Color) -> void:
	var animated_offset := Vector2.DOWN.rotated(upper)*23.0 + Vector2.DOWN.rotated(upper+lower)*24.0
	var walking_offset: Vector2 = gait.foot((cycle-phase)/TAU)
	walking_offset.y -= crouch
	var foot := hip + animated_offset.lerp(walking_offset,ground_mix)
	var offset := (foot-hip).limit_length(46.5)
	foot = hip+offset
	var distance := maxf(offset.length(),2.0)
	var along := (529.0-576.0+distance*distance)/(2.0*distance)
	var knee := hip+offset.normalized()*along+Vector2(offset.y,-offset.x).normalized()*sqrt(maxf(0.0,529.0-along*along))
	draw_line(hip,knee,color,10,true)
	draw_circle(knee,5,color)
	draw_line(knee,foot,color,8,true)
	draw_line(foot,foot+Vector2(9,0),color,6,true)
