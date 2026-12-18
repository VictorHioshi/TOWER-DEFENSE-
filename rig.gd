extends Node2D
# Original geometric articulation prototype, not final anime artwork.
var phase := 0.0
var blend := 0.0
var spin := 0.0
var last_air_jump := true
var pose := PackedFloat32Array([0,0,0,0,0,0,0,0])
@onready var motor = get_parent()
func _process(dt: float) -> void:
	phase += dt * 11.0
	blend = move_toward(blend, clampf(absf(motor.velocity.x)/390.0,0.0,1.0),dt*8.0)
	if last_air_jump and not motor.air_jump:
		spin = TAU
	last_air_jump = motor.air_jump
	spin = move_toward(spin,0.0,dt*TAU/0.42)
	var target := PackedFloat32Array([sin(phase)*0.7*blend, maxf(0.0,cos(phase))*0.9*blend,-sin(phase)*0.7*blend,maxf(0.0,-cos(phase))*0.9*blend,-sin(phase)*0.65*blend,-0.35,sin(phase)*0.65*blend,-0.35])
	if not motor.is_on_floor():
		target = PackedFloat32Array([-0.7,1.1,0.5,0.8,-0.8,-0.6,0.8,-0.6])
	if motor.dash_left > 0.0:
		target = PackedFloat32Array([0.8,0.4,1.0,0.3,0.9,-0.3,1.0,-0.3])
	for i in range(8):
		pose[i] = lerpf(pose[i],target[i],1.0-exp(-dt*18.0))
	scale.x = motor.facing
	rotation = -spin * motor.facing
	queue_redraw()
func limb(origin: Vector2, a: float, b: float, l1: float, l2: float, width: float, color: Color) -> void:
	var joint := origin + Vector2.DOWN.rotated(a)*l1
	var tip := joint + Vector2.DOWN.rotated(a+b)*l2
	draw_line(origin,joint,color,width,true)
	draw_circle(joint,width*0.5,color)
	draw_line(joint,tip,color,width*0.8,true)
	draw_circle(tip,width*0.4,color)
func _draw() -> void:
	var cloth := Color("#423b69")
	var skin := Color("#eac2ae")
	var armor := Color("#b4a6df")
	limb(Vector2(-6,8),pose[2],pose[3],20,22,10,cloth.darkened(0.3))
	limb(Vector2(-8,-25),pose[6],pose[7],15,16,8,armor.darkened(0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(-13,-30),Vector2(13,-30),Vector2(10,10),Vector2(-10,10)]),cloth)
	draw_circle(Vector2(0,-42),13,skin)
	draw_arc(Vector2(0,-44),13,PI,TAU,24,Color("#e6e0f4"),8,true)
	draw_circle(Vector2(7,-42),2,Color("#6b448d"))
	limb(Vector2(6,8),pose[0],pose[1],20,22,10,cloth)
	limb(Vector2(8,-25),pose[4],pose[5],15,16,8,armor)
