extends Node2D
## One route, one actual enemy. Only confirmed hand-projectile hits participate.
const WINDOW := 2.8
const FINISH_BONUS := 1.32
const TEXT := ["", "ENLACE 1/3 · DISPARO AÉREO", "ENLACE 2/3 · MAGNUM", "3/3 · REMATE"]
var phase := 0
var left := 0.0
var target: WeakRef
var last_round := 0

func _ready() -> void:
	z_index = 24

func step(delta: float) -> void:
	if phase == 0:
		return
	left = maxf(0.0, left - delta)
	var actor = target.get_ref() if target != null else null
	if left <= 0.0 or (phase < 3 and (not is_instance_valid(actor) or actor.hp <= 0)):
		clear()
	else:
		queue_redraw()

func clear() -> void:
	phase = 0
	left = 0.0
	target = null
	queue_redraw()

func is_finisher(enemy: Node, weapon: int, serial: int) -> bool:
	return phase == 2 and left > 0.0 and weapon == 2 and serial > last_round and target.get_ref() == enemy

func finisher_damage(base_damage: int) -> int:
	return roundi(base_damage * FINISH_BONUS)

func accept(enemy: Node, weapon: int, airborne: bool, serial: int, finisher: bool) -> void:
	# A later projectile can arrive before an earlier one. Do not let the
	# earlier round act as the second step or restart the timer.
	if serial <= last_round:
		return
	if finisher:
		phase = 3
		left = 0.98
		last_round = serial
	elif phase == 1 and target.get_ref() == enemy and airborne and weapon < 2:
		phase = 2
		left = WINDOW
		last_round = serial
	elif not airborne and weapon == 0 and enemy.hp > 0 and (phase in [0,3] or target.get_ref() != enemy):
		target = weakref(enemy)
		phase = 1
		left = WINDOW
		last_round = serial
	else:
		return
	queue_redraw()

func _draw() -> void:
	if phase == 0:
		return
	var font := ThemeDB.fallback_font
	var message: String = TEXT[phase]
	var size_px := 14
	var w := font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x + 18.0
	# Clamp only the chip at screen borders; the character/camera never moves.
	var local_center := Vector2(0,74)
	var screen_x := get_global_transform_with_canvas() * local_center
	var view := get_viewport_rect().size
	var scale_x := get_global_transform_with_canvas().x.length()
	if scale_x > 0.001:
		var margin := minf(view.x*0.48, maxf(view.x*0.32, w*scale_x*0.5 + 12.0))
		local_center.x += (clampf(screen_x.x,margin,view.x-margin)-screen_x.x)/scale_x
	var opacity := smoothstep(0.0,0.24,left)
	var bg := Rect2(local_center - Vector2(w*0.5,8.0),Vector2(w,22.0))
	var tint := Color("#ffd598") if phase == 3 else Color("#f1c0ad")
	draw_rect(bg,Color("#281725",0.91*opacity))
	draw_rect(bg,Color(tint,opacity*0.6),false,1.0)
	draw_string(font,bg.position + Vector2(9.0,15.0),message,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,Color(tint,opacity))
	if phase < 3:
		draw_line(bg.end - Vector2(w,0),bg.end - Vector2(w*(1.0-left/WINDOW),0),Color("#f7756b",opacity),2.0,true)
