extends Node2D
var hp := 600
var clock := 0.0
var mode := 0
var flash := 0.0
var facing := -1.0
@onready var player = get_parent().get_node("Alise")
var hud: Label
func _ready() -> void:
	add_to_group("training_boss")
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	layer.add_child(hud)
	hud.position = Vector2(630,24)
	hud.add_theme_font_size_override("font_size",24)
func hit_segment(a: Vector2,b: Vector2,damage: int) -> bool:
	if hp <= 0:
		return false
	var rect := Rect2(global_position+Vector2(-52,-148),Vector2(104,148))
	if rect.has_point(a) or rect.has_point(b) or Geometry2D.segment_intersects_segment(a,b,rect.position,rect.position+Vector2(0,148)) != null or Geometry2D.segment_intersects_segment(a,b,rect.position+Vector2(104,0),rect.end) != null:
		hp = maxi(0,hp-damage)
		flash = 0.12
		clock = 0.0 if hp == 0 else clock
		return true
	return false
func _physics_process(dt: float) -> void:
	clock += dt
	flash = maxf(0.0,flash-dt)
	var dx: float = player.global_position.x-global_position.x
	if hp <= 0:
		if clock > 3.0:
			hp = 600
			mode = 0
			clock = 0.0
	elif mode == 0:
		facing = signf(dx) if absf(dx)>1.0 else facing
		if absf(dx)>105.0:
			position.x = clampf(position.x+facing*85.0*dt,-420.0,1700.0)
		else:
			mode = 1
			clock = 0.0
	elif mode == 1 and clock >= 0.8:
		mode = 2
		clock = 0.0
		if absf(dx)<155.0 and absf(player.global_position.y-global_position.y)<110.0:
			player.receive_hit(20)
	elif mode == 2 and clock >= 0.7:
		mode = 0
		clock = 0.0
	hud.text = "GOLEM CATEDRAL  %d/600   |   ALISE %d/100" % [hp,player.health]
	queue_redraw()
func _draw() -> void:
	if hp <= 0:
		draw_rect(Rect2(-50,-12,100,12),Color("#565263"))
		return
	var stone := Color("#d5c9ff") if flash>0.0 else Color("#665b83")
	var arm := -0.9 if mode==1 else (0.8 if mode==2 else 0.0)
	var bob := sin(clock*8.0)*3.0 if mode==0 else 0.0
	draw_rect(Rect2(-42,-45,30,45),stone.darkened(0.25))
	draw_rect(Rect2(12,-45,30,45),stone.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([Vector2(-45,-115+bob),Vector2(45,-115+bob),Vector2(35,-45),Vector2(-35,-45)]),stone)
	draw_rect(Rect2(-27,-150+bob,54,40),stone.lightened(0.15))
	draw_circle(Vector2(0,-87+bob),13,Color("#e2a5ff"))
	for side in [-1.0,1.0]:
		var shoulder := Vector2(side*42,-105+bob)
		var fist := shoulder+Vector2(side*18,55).rotated(arm*facing)
		draw_line(shoulder,fist,stone,25,true)
		draw_circle(fist,17,stone.darkened(0.15))
	if mode==1:
		draw_line(Vector2(-145,-3),Vector2(145,-3),Color(1.0,0.25,0.15,0.8),5,true)
	elif mode==2:
		draw_arc(Vector2.ZERO,145.0*clampf(clock/0.7,0.1,1.0),PI,TAU,32,Color(1.0,0.65,0.25,1.0-clock/0.7),5,true)
