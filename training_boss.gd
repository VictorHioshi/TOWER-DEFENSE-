extends Node2D

const DISPLAY := preload("res://drearia_display.gd")
const TORSO := preload("res://assets/drearia/golem_cuerpo.svg")
const MASK := preload("res://assets/drearia/golem_mascara.svg")
const ARM := preload("res://assets/drearia/golem_brazo.svg")
const LEG := preload("res://assets/drearia/golem_pierna.svg")
const MAX_HP := 600
const WINDUP_SECONDS := 0.8
const RECOVERY_SECONDS := 0.7
var visual_time := 0.0
var stride := 0.0
var moving := false
var health_bar: ProgressBar
var boss_label: Label
var combat_fx: Node
var hp := MAX_HP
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
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_theme_font_size_override("font_size",19)
	hud.add_theme_color_override("font_color", Color("#f9eef8"))
	hud.add_theme_color_override("font_shadow_color", Color("#151121"))
	hud.add_theme_constant_override("shadow_offset_x", 1)
	hud.add_theme_constant_override("shadow_offset_y", 2)
	health_bar = ProgressBar.new()
	health_bar.max_value = MAX_HP
	health_bar.show_percentage = false
	health_bar.size = Vector2(338,8)
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#be6290")
	fill.set_corner_radius_all(4)
	health_bar.add_theme_stylebox_override("fill", fill)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#282036")
	track.border_color = Color("#997885")
	track.set_border_width_all(1)
	track.set_corner_radius_all(4)
	health_bar.add_theme_stylebox_override("background", track)
	layer.add_child(health_bar)
	boss_label = Label.new()
	boss_label.add_theme_font_size_override("font_size",14)
	boss_label.add_theme_color_override("font_color",Color("#ffd8a9"))
	boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(boss_label)
	get_viewport().size_changed.connect(_place_hud)
	_place_hud()
	_update_hud()

func _place_hud() -> void:
	var dx := DISPLAY.surplus(get_viewport_rect().size).x * 0.61
	hud.position = Vector2(660 + dx, 19)
	health_bar.position = Vector2(658 + dx, 47)
	boss_label.position = Vector2(660 + dx, 59)
func hit_segment(a: Vector2,b: Vector2,damage: int) -> bool:
	if hp <= 0:
		return false
	var rect := Rect2(global_position+Vector2(-52,-148),Vector2(104,148))
	if rect.has_point(a) or rect.has_point(b) or Geometry2D.segment_intersects_segment(a,b,rect.position,rect.position+Vector2(0,148)) != null or Geometry2D.segment_intersects_segment(a,b,rect.position+Vector2(104,0),rect.end) != null:
		return accept_damage(damage)
	return false

func accept_damage(damage: int) -> bool:
	if hp <= 0 or damage <= 0:
		return false
	hp = maxi(0, hp - damage)
	flash = 0.12
	clock = 0.0 if hp == 0 else clock
	return true
func _physics_process(dt: float) -> void:
	if not is_instance_valid(combat_fx):
		combat_fx = get_tree().get_first_node_in_group(&"aod_combat_fx")
	if combat_fx != null and combat_fx.is_hitstopped():
		return
	clock += dt
	visual_time += dt
	moving = false
	flash = maxf(0.0,flash-dt)
	var dx: float = player.global_position.x-global_position.x
	if hp <= 0:
		if clock > 3.0:
			hp = MAX_HP
			mode = 0
			clock = 0.0
	elif mode == 0:
		facing = signf(dx) if absf(dx)>1.0 else facing
		if absf(dx)>105.0:
			moving = true
			stride = fposmod(stride + dt * 1.42, 1.0)
			position.x = clampf(position.x+facing*85.0*dt,-420.0,1700.0)
		else:
			mode = 1
			clock = 0.0
	elif mode == 1 and clock >= WINDUP_SECONDS:
		mode = 2
		clock = 0.0
		if absf(dx)<155.0 and absf(player.global_position.y-global_position.y)<110.0:
			player.receive_hit(20, global_position + Vector2(0,-62.0))
	elif mode == 2 and clock >= RECOVERY_SECONDS:
		mode = 0
		clock = 0.0
	_update_hud()
	queue_redraw()

func _update_hud() -> void:
	hud.text = "GÓLEM CATEDRAL  %d/%d   |   ALISE %d/100" % [hp, MAX_HP, player.health]
	health_bar.value = hp
	boss_label.text = "GOLPE DE CATEDRAL" if mode == 1 and hp > 0 else ""

func _plate(texture: Texture2D, center: Vector2, size: Vector2, angle: float, tint: Color) -> void:
	draw_set_transform(center, angle)
	draw_texture_rect(texture, Rect2(Vector2(-size.x * 0.5, -size.y * 0.5), size), false, tint)
	draw_set_transform(Vector2.ZERO)

func _tethered_arm(shoulder: Vector2, angle: float, size: Vector2, tint: Color) -> void:
	draw_set_transform(shoulder, angle)
	draw_texture_rect(ARM, Rect2(-size.x / 2.0, -size.y * 0.18, size.x, size.y), false, tint)
	draw_set_transform(Vector2.ZERO)

func _telegraph(t: float) -> void:
	var warn := Color("#f47c66")
	draw_set_transform(Vector2(0, -3), 0.0, Vector2(1, 0.16))
	draw_circle(Vector2.ZERO, 155.0, Color(warn, 0.10 + t * 0.15))
	draw_arc(Vector2.ZERO, 154.0, 0.0, TAU, 56, Color(warn, 0.8), 4.0, true)
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(-154, -3), Vector2(154, -3), Color(warn, 0.42), 2.0, true)
	var sweep := 154.0 * t
	draw_line(Vector2(-sweep, -3), Vector2(sweep, -3), Color("#ffd2a0"), 4.0, true)
	for edge in [-154.0, 154.0]:
		draw_line(Vector2(edge, -16), Vector2(edge, 5), Color(warn, 0.9), 3.0, true)

func _draw() -> void:
	if hp <= 0:
		var shade := Color(0.67, 0.5, 0.7, maxf(0.25, 1.0 - clock * 0.15))
		_plate(TORSO, Vector2(-4, -17), Vector2(76, 52), PI * 0.31, shade)
		_plate(MASK, Vector2(39, -12), Vector2(39, 36), -0.65, shade)
		return
	if mode == 1:
		_telegraph(clampf(clock / WINDUP_SECONDS, 0.0, 1.0))
	elif mode == 2 and clock < 0.48:
		var wave := clock / 0.48
		var radius := lerpf(20.0, 155.0, ease(wave, 0.45))
		draw_set_transform(Vector2(0, -4), 0.0, Vector2(1, 0.31))
		draw_arc(Vector2.ZERO, radius, PI, TAU, 42, Color(1.0, 0.67, 0.49, 1.0 - wave), 11, true)
		draw_set_transform(Vector2.ZERO)
		for i in range(10):
			var side := -1.0 if i % 2 else 1.0
			var reach := (26.0 + 10.0 * i) * wave
			var high := sin(wave * PI) * (18.0 + 5.0 * (i % 4))
			draw_circle(Vector2(side * reach, -high), 2.7 * (1.0 - wave), Color(1.0, 0.67, 0.52, 1.0 - wave), true)
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1, 0.16))
	draw_circle(Vector2.ZERO, 59, Color(0.03, 0.027, 0.07, 0.52))
	draw_set_transform(Vector2.ZERO)
	var charge := smoothstep(0.0, WINDUP_SECONDS, clock) if mode == 1 else 0.0
	var recoil := 1.0 - smoothstep(0.0, 0.42, clock) if mode == 2 else 0.0
	var step := sin(stride * TAU) if moving else 0.0
	var bounce := absf(step) * 3.0 - charge * 7.0 + recoil * 10.0
	var direction := facing
	var tint := Color.WHITE.lerp(Color("#ffcbf4"), flash / 0.12)
	var dark := tint.darkened(0.35)
	var chest := Vector2(direction * (recoil * 5.5 - charge * 3.0), -89.0 + bounce)
	_plate(LEG, Vector2(-18 * direction, -27.0 - maxf(0.0, step) * 7.0), Vector2(38, 55), direction * step * -0.20, dark)
	_tethered_arm(chest + Vector2(-40 * direction, -24), direction * (-step * 0.15 + charge * 1.93 - recoil * 0.22), Vector2(46, 74), dark)
	_plate(LEG, Vector2(18 * direction, -27.0 - maxf(0.0, -step) * 7.0), Vector2(39, 55), direction * step * 0.23, tint.darkened(0.14))
	_plate(TORSO, chest, Vector2(111, 86), direction * (-charge * 0.09 + recoil * 0.09), tint)
	_plate(MASK, chest + Vector2(4 * direction, -42), Vector2(50, 45), direction * recoil * 0.09, tint)
	_tethered_arm(chest + Vector2(38 * direction, -25), direction * (step * 0.19 - charge * 2.24 - recoil * 0.55), Vector2(52, 87), tint)
	var pulse := 0.65 + 0.35 * sin(visual_time * 7.0)
	draw_circle(chest + Vector2(0, 5), 17.0 + charge * 9.0, Color(0.94, 0.43, 0.77, 0.06 + charge * 0.23 + flash), true)
	draw_circle(chest + Vector2(0, 5), 2.8 + charge * 2.0, Color(1.0, 0.85, 0.98, pulse), true)
