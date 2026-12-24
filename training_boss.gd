extends Node2D

const DISPLAY := preload("res://drearia_display.gd")
const TORSO := preload("res://assets/drearia/golem_cuerpo.svg")
const MASK := preload("res://assets/drearia/golem_mascara.svg")
const ARM := preload("res://assets/drearia/golem_brazo.svg")
const LEG := preload("res://assets/drearia/golem_pierna.svg")
const MAX_HP := 600
const WINDUP_SECONDS := 0.8
const RECOVERY_SECONDS := 0.7
const SLAM_RANGE := 155.0
const CHARGE_WINDUP_SECONDS := 0.88
const CHARGE_SECONDS := 0.43
const CHARGE_RECOVERY_SECONDS := 0.92
const CHARGE_RADIUS := 45.0
const CHARGE_CLEARANCE := 80.0
const CHARGE_DAMAGE := 15
const CHARGE_COLOR := Color("#ff6b69")
const OPEN_COLOR := Color("#a4fae5")
enum { PURSUE, SLAM_READY, SLAM_RECOVER, CHARGE_READY, CHARGE, CHARGE_RECOVER }
var charge_cooldown := 1.6
var charge_origin := 0.0
var charge_finish := 0.0
var charge_contact := false
var hit_sign := 0.0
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
	for caption: Label in [hud,boss_label]:
		caption.add_theme_constant_override("outline_size",5)
		caption.add_theme_color_override("font_outline_color",Color("#151121"))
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
	if not _deduct_health(damage):
		return false
	hit_sign = -signf(player.global_position.x - global_position.x)
	flash = 0.12
	return true

# A status effect reduces HP, not a hit: no recoil, white flash or guard roll.
# World One inherits this directly so the directional plates never reduce burn.
func accept_burn_damage(damage: int) -> bool:
	return _deduct_health(damage)

func _deduct_health(damage: int) -> bool:
	if hp <= 0 or damage <= 0:
		return false
	hp = maxi(0,hp-damage)
	if hp == 0:
		clock = 0.0
	return true

func _physics_process(dt: float) -> void:
	if not is_instance_valid(combat_fx):
		combat_fx = get_tree().get_first_node_in_group(&"aod_combat_fx")
	if combat_fx != null and combat_fx.is_hitstopped():
		return
	clock += dt
	visual_time += dt
	charge_cooldown = maxf(charge_cooldown - dt, 0.0)
	moving = false
	flash = maxf(0.0,flash-dt)
	var dx: float = player.global_position.x-global_position.x
	if hp <= 0:
		if clock > 3.0:
			hp = MAX_HP
			mode = PURSUE
			clock = 0.0
			charge_cooldown = 1.6
	elif mode == PURSUE:
		facing = signf(dx) if absf(dx)>1.0 else facing
		if _can_prepare_charge(dx):
			_begin_charge(dx)
		elif absf(dx)>105.0:
			moving = true
			stride = fposmod(stride + dt * 1.42, 1.0)
			position.x = clampf(position.x+facing*85.0*dt,-420.0,1700.0)
		else:
			mode = SLAM_READY
			clock = 0.0
	elif mode == SLAM_READY and clock >= WINDUP_SECONDS:
		mode = SLAM_RECOVER
		clock = 0.0
		if absf(dx)<SLAM_RANGE and absf(player.global_position.y-global_position.y)<110.0:
			player.receive_hit(20, global_position + Vector2(0,-62.0))
	elif mode == SLAM_RECOVER and clock >= RECOVERY_SECONDS:
		mode = PURSUE
		clock = 0.0
	elif mode == CHARGE_READY and clock >= CHARGE_WINDUP_SECONDS:
		mode = CHARGE
		clock = 0.0
	elif mode == CHARGE:
		_charge_step()
	elif mode == CHARGE_RECOVER and clock >= CHARGE_RECOVERY_SECONDS:
		mode = PURSUE
		clock = 0.0
	_update_hud()
	queue_redraw()

func _can_prepare_charge(dx: float) -> bool:
	if hp > 450 or charge_cooldown > 0.0 or absf(dx) < 215.0 or absf(dx) > 465.0:
		return false
	var available := 1700.0 - position.x if dx > 0.0 else position.x + 420.0
	return available > 205.0

func _begin_charge(dx: float) -> void:
	# Lock the route when the arrows appear. No homing after the warning.
	charge_origin = position.x
	charge_finish = clampf(position.x + facing * clampf(absf(dx) + 85.0, 315.0, 500.0), -420.0, 1700.0)
	charge_contact = false
	charge_cooldown = 5.6
	mode = CHARGE_READY
	clock = 0.0

func _charge_step() -> void:
	var last_x := global_position.x
	var p := clampf(clock / CHARGE_SECONDS, 0.0, 1.0)
	position.x = lerpf(charge_origin, charge_finish, smoothstep(0.0, 1.0, p))
	stride = fposmod(stride + absf(global_position.x - last_x) / 122.0, 1.0)
	moving = true
	var px: float = player.global_position.x
	var lift: float = global_position.y - player.global_position.y
	var lock_x := global_position.x - position.x + charge_origin
	if (px-lock_x)*facing >= 0.0 and not charge_contact and lift >= -8.0 and lift < CHARGE_CLEARANCE \
		and px >= minf(last_x, global_position.x) - CHARGE_RADIUS \
		and px <= maxf(last_x, global_position.x) + CHARGE_RADIUS:
		charge_contact = true
		player.receive_hit(CHARGE_DAMAGE, Vector2(global_position.x - facing * 14.0,global_position.y - 53.0))
	if p >= 1.0:
		mode = CHARGE_RECOVER
		clock = 0.0

func _update_hud() -> void:
	hud.text = "GÓLEM CATEDRAL  %d/%d   |   ALISE %d/%d" % [hp, MAX_HP, player.health, player.max_hp]
	health_bar.value = hp
	var cue := ""
	var color := Color("#ffd8a9")
	if hp <= 0:
		cue = "GÓLEM DERRIBADO"
		color = OPEN_COLOR
	elif mode == SLAM_READY:
		cue = "GOLPE DE CATEDRAL  ·  SAL DEL CÍRCULO"
	elif mode == CHARGE_READY:
		cue = "EMBESTIDA  ·  SALTA O ESQUIVA"
		color = Color("#ffaaa5")
	elif (mode == SLAM_RECOVER and clock > 0.18) or mode == CHARGE_RECOVER:
		cue = "ABERTURA  ·  ATACA"
		color = OPEN_COLOR
	if cue != boss_label.text:
		boss_label.text = cue
		boss_label.add_theme_color_override("font_color", color)

func _plate(texture: Texture2D, center: Vector2, size: Vector2, angle: float, tint: Color) -> void:
	draw_set_transform(center, angle)
	draw_texture_rect(texture, Rect2(Vector2(-size.x * 0.5, -size.y * 0.5), size), false, tint)
	draw_set_transform(Vector2.ZERO)

func _tethered_arm(shoulder: Vector2, angle: float, size: Vector2, tint: Color) -> void:
	draw_set_transform(shoulder, angle)
	draw_texture_rect(ARM, Rect2(-size.x / 2.0, -size.y * 0.18, size.x, size.y), false, tint)
	draw_set_transform(Vector2.ZERO)

## Share the same forecast geometry/progress with the HUD foreground during the cut-in.
## Negative means there is no live forecast. No cue survives defeat or the hit.
func forecast_progress() -> float:
	if hp <= 0:
		return -1.0
	match mode:
		SLAM_READY: return clampf(clock / WINDUP_SECONDS,0.0,1.0)
		CHARGE_READY: return clampf(clock / CHARGE_WINDUP_SECONDS,0.0,1.0)
	return -1.0

func draw_forecast_on(on: CanvasItem, basis: Transform2D, foreground := false) -> void:
	var current := forecast_progress()
	if current < 0.0:
		return
	on.draw_set_transform_matrix(basis)
	if mode == SLAM_READY:
		_telegraph(on,basis,current,foreground)
	else:
		_charge_markers(on,current,foreground)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)

func _telegraph(on: CanvasItem, basis: Transform2D, t: float, foreground: bool) -> void:
	var warn := Color("#f47c66")
	on.draw_set_transform_matrix(basis * Transform2D(0.0, Vector2(1.0,0.16), 0.0, Vector2(0,-3)))
	if foreground:
		on.draw_arc(Vector2.ZERO,154.0,0.0,TAU,56,Color("#210b20"),10.0,true)
	on.draw_circle(Vector2.ZERO, 155.0, Color(warn, 0.10 + t * 0.15))
	on.draw_arc(Vector2.ZERO, 154.0, 0.0, TAU, 56, Color(warn, 0.8), 4.0, true)
	on.draw_set_transform_matrix(basis)
	on.draw_line(Vector2(-154, -3), Vector2(154, -3), Color(warn, 0.42), 2.0, true)
	var sweep := 154.0 * t
	on.draw_line(Vector2(-sweep, -3), Vector2(sweep, -3), Color("#ffd2a0"), 4.0, true)
	for edge in [-154.0, 154.0]:
		if foreground:
			on.draw_line(Vector2(edge,-16),Vector2(edge,5),Color("#210b20"),7.0,true)
		on.draw_line(Vector2(edge, -16), Vector2(edge, 5), Color(warn, 0.9), 3.0, true)

func _charge_markers(on: CanvasItem, t: float, foreground: bool) -> void:
	var endpoint := charge_finish - charge_origin
	var lead := 0.0
	var tail := endpoint + facing * CHARGE_RADIUS
	var normal := Color(CHARGE_COLOR, lerpf(0.15, 0.25, t))
	if foreground:
		on.draw_line(Vector2(lead,-12),Vector2(tail,-12),Color("#210b20"),7.0,true)
		on.draw_line(Vector2(lead,4),Vector2(tail,4),Color("#210b20"),6.0,true)
	# Narrow striped lane and arrows deliberately differ from the wide slam ring.
	on.draw_colored_polygon(PackedVector2Array([Vector2(lead, -12), Vector2(tail, -12),
		Vector2(tail, 4), Vector2(lead, 4)]), normal)
	on.draw_line(Vector2(lead, -12), Vector2(tail, -12), Color(CHARGE_COLOR, 0.73), 1.6, true)
	on.draw_line(Vector2(lead, 4), Vector2(tail, 4), Color(CHARGE_COLOR, 0.5), 1.4, true)
	var sweep := lerpf(lead, tail, t)
	on.draw_line(Vector2(lead, -4), Vector2(sweep, -4), Color("#ffd09c"), 2.4, true)
	for i in range(5):
		var p := lerpf(lead + facing*22.0, tail - facing*22.0, float(i)/4.0)
		var bright := smoothstep(float(i)/5.0, float(i)/5.0+0.21, t)
		var ink := Color(CHARGE_COLOR.lerp(Color("#fff0bb"), bright * 0.86), 0.65+0.33*bright)
		var arrow := PackedVector2Array([Vector2(p-facing*12.0,-20),Vector2(p,-4),Vector2(p-facing*12.0,10)])
		if foreground:
			on.draw_polyline(arrow,Color("#210b20"),6.0,true)
		on.draw_polyline(arrow,ink,2.5,true)
	on.draw_line(Vector2(tail,-20.0),Vector2(tail,11.0),Color("#ffd6a5"),2.7,true)

func _charge_trail() -> void:
	var t := clampf(clock / CHARGE_SECONDS, 0.0, 1.0)
	var power := sin(PI * t)
	for i in range(4):
		var y := -8.0 - float(i)*12.0
		var reach := 34.0 + float(i)*9.0
		draw_line(Vector2(-facing*26.0,y),Vector2(-facing*(reach + power*76.0),y-7.0),
			Color(CHARGE_COLOR, power*(0.52-float(i)*0.07)), 2.4 + power*1.6, true)
	for i in range(5):
		var k := float(i) / 4.0
		var at := Vector2(-facing*(16.0 + 105.0*k),-6.0-25.0*sin(k*2.0)*power)
		draw_circle(at, 2.0+k*2.0, Color(0.95,0.58,0.45,power*(0.49-0.32*k)),true,-1.0,true)

func _draw_opening(chest: Vector2, t: float) -> void:
	var a := smoothstep(0.0, 0.18, t) * (1.0-smoothstep(0.65,1.0,t))
	var hub := chest + Vector2(0, 5)
	for side in [-1.0,1.0]:
		var x: float = hub.x + 20.0*side
		draw_polyline(PackedVector2Array([Vector2(x-side*6.0,hub.y-16.0), Vector2(x,hub.y-10.0),
			Vector2(x,hub.y+10.0),Vector2(x-side*6.0,hub.y+16.0)]),Color(OPEN_COLOR,a*0.94),1.9,true)
	draw_circle(hub, 12.0, Color(OPEN_COLOR,a*0.14),true,-1.0,true)

func _draw() -> void:
	if hp <= 0:
		var shade := Color(0.67, 0.5, 0.7, maxf(0.25, 1.0 - clock * 0.15))
		_plate(TORSO, Vector2(-4, -17), Vector2(76, 52), PI * 0.31, shade)
		_plate(MASK, Vector2(39, -12), Vector2(39, 36), -0.65, shade)
		return
	if mode == CHARGE_READY or mode == SLAM_READY:
		draw_forecast_on(self,Transform2D.IDENTITY)
	elif mode == CHARGE:
		_charge_trail()
	elif mode == SLAM_RECOVER and clock < 0.48:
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
	var charge := smoothstep(0.0, WINDUP_SECONDS, clock) if mode == SLAM_READY else 0.0
	var ready_to_run := smoothstep(0.0, CHARGE_WINDUP_SECONDS, clock) if mode == CHARGE_READY else 0.0
	var rushing := 1.0 if mode == CHARGE else 0.0
	var recoil := 1.0 - smoothstep(0.0, 0.42, clock) if mode == SLAM_RECOVER or mode == CHARGE_RECOVER else 0.0
	var step := sin(stride * TAU) if moving else 0.0
	var bounce := absf(step) * 3.0 - charge * 7.0 + recoil * 10.0 + ready_to_run*13.0 + rushing*6.0
	var direction := facing
	var tint := Color.WHITE.lerp(Color("#ffcbf4"), flash / 0.12)
	var dark := tint.darkened(0.35)
	var chest := Vector2(direction * (recoil * 5.5 - charge * 3.0 - ready_to_run*9.0 + rushing*15.0) + hit_sign*4.5*flash/0.12, -89.0 + bounce)
	_plate(LEG, Vector2(-18 * direction, -27.0 - maxf(0.0, step) * 7.0), Vector2(38, 55), direction * step * -0.20, dark)
	_tethered_arm(chest + Vector2(-40 * direction, -24), direction * (-step * 0.15 + charge * 1.93 - recoil * 0.22 + ready_to_run*0.62 - rushing*0.45), Vector2(46, 74), dark)
	_plate(LEG, Vector2(18 * direction, -27.0 - maxf(0.0, -step) * 7.0), Vector2(39, 55), direction * step * 0.23, tint.darkened(0.14))
	_plate(TORSO, chest, Vector2(111, 86), direction * (-charge * 0.09 + recoil * 0.09 + ready_to_run*0.13 + rushing*0.22), tint)
	_plate(MASK, chest + Vector2(4 * direction, -42), Vector2(50, 45), direction * recoil * 0.09, tint)
	_tethered_arm(chest + Vector2(38 * direction, -25), direction * (step * 0.19 - charge * 2.24 - recoil * 0.55 - ready_to_run*0.49 - rushing*1.03), Vector2(52, 87), tint)
	var pulse := 0.65 + 0.35 * sin(visual_time * 7.0)
	var impulse_glow := maxf(ready_to_run, rushing)
	var core_glow := Color("#ef6dc5").lerp(CHARGE_COLOR, impulse_glow)
	draw_circle(chest + Vector2(0, 5), 17.0 + charge*9.0 + impulse_glow*9.0,
		Color(core_glow,0.06 + charge*0.23 + impulse_glow*0.24 + flash),true)
	if mode == CHARGE_RECOVER or (mode == SLAM_RECOVER and clock > 0.18):
		_draw_opening(chest, clock / (CHARGE_RECOVERY_SECONDS if mode == CHARGE_RECOVER else RECOVERY_SECONDS))
	draw_circle(chest + Vector2(0, 5), 2.8 + charge * 2.0, Color(1.0, 0.85, 0.98, pulse), true)
