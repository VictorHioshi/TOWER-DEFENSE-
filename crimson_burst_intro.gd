extends Node2D
## Full-viewport portrait from Alise's reference; drawing only, no input or pause.
const PORTRAIT := preload("res://assets/crimson/burst_cutin.webp")
const EVOLUTION_PORTRAIT := preload("res://assets/alise/evolution/burst_cutin_hd.webp")
const CLARITY := preload("res://assets/crimson/burst_cutin_clarity.gdshader")
const DURATION := 1.18
const CEL := Vector2(640, 360)
const COLS := 4
const FRAME_COUNT := 12
const GOLD := Color("#ffe1a8")
const CARMINE := Color("#f64442")
const HOT_RIM := Color("#fff2c9")
# Matches the existing world-space ignition; does not control it.
const FLASH_BEAT := 0.22
const EMBER_COUNT := 12
var age := DURATION
var cutin_material: ShaderMaterial
var warning_overlay: ForecastForeground

class ForecastForeground extends Node2D:
	var source: Node2D
	var cutin: Node2D

	func warning_visible() -> bool:
		return is_instance_valid(source) and cutin.age < DURATION and source.forecast_progress() >= 0.0

	func boss_basis() -> Transform2D:
		# Both items wind up in the same viewport pixel space even if the boss is
		# zoomed/moving in the world while this child lives under a HUD CanvasLayer.
		return get_global_transform_with_canvas().affine_inverse() * source.get_global_transform_with_canvas()

	func _draw() -> void:
		if warning_visible():
			source.draw_forecast_on(self,boss_basis(),true)

@onready var golem: Node = get_node_or_null("../../Golem")
@onready var skills: Node = $"../../Alise/CrimsonSkills"

func _ready() -> void:
	# Same HUD CanvasLayer, strictly behind the skill row and the touch controls.
	z_index = -2
	cutin_material = ShaderMaterial.new()
	cutin_material.shader = CLARITY
	material = cutin_material
	warning_overlay = ForecastForeground.new()
	warning_overlay.name = "BossDangerForeground"
	warning_overlay.z_as_relative = false
	warning_overlay.z_index = -1
	warning_overlay.source = golem as Node2D
	warning_overlay.cutin = self
	add_child(warning_overlay)
	skills.ability_fx.connect(_cast)
	set_process(false)

func _cast(id: StringName, _origin: Vector2, _target: Vector2, _direction: float) -> void:
	if id != &"burst":
		return
	age = 0.0
	_veil_hud()
	_update_warning_mask()
	queue_redraw()
	set_process(true)

func _process(dt: float) -> void:
	age = minf(DURATION, age + dt)
	_veil_hud()
	_update_warning_mask()
	queue_redraw()
	if age >= DURATION:
		set_process(false)

## Clean portrait: every other HUD piece fades while it covers the screen.
func _veil_hud() -> void:
	var seen := smoothstep(0.62,0.95,age/DURATION)
	for item in get_parent().get_children():
		if item != self and item is CanvasItem:
			item.modulate.a = seen
	for item in get_tree().get_nodes_in_group(&"burst_veil"):
		item.modulate.a = seen

func _update_warning_mask() -> void:
	var cue: Node2D
	for foe in get_tree().get_nodes_in_group(&"training_boss"):
		if foe.forecast_progress()>=0.0:
			cue = foe
			break
	warning_overlay.source = cue
	cutin_material.set_shader_parameter("is_warning",1.0 if warning_overlay.warning_visible() else 0.0)
	warning_overlay.queue_redraw()

func portrait_alpha(at: float) -> float:
	if at < 0.0 or at >= DURATION:
		return 0.0
	# First beat is bright, then the 12-frame portrait naturally lets the
	# player read the fight before the hand rises. The warning and aftermath retain their full duration.
	var peak := lerpf(0.74, 0.48, smoothstep(0.16, 0.48, at))
	return smoothstep(0.0, 0.075, at) * (1.0-smoothstep(0.49, 0.82, at)) * peak

func cover_rect(frame: int, screen: Vector2) -> Rect2:
	var ratio := screen.x / maxf(screen.y, 1.0)
	var crop := CEL
	if ratio > CEL.x / CEL.y:
		crop.y = CEL.x / ratio
	else:
		crop.x = CEL.y * ratio
	var tile := Vector2(float(frame % COLS), floorf(float(frame) / COLS)) * CEL
	return Rect2(tile + (CEL-crop) * 0.5, crop)

## Build-up, release rim, dissipating pressure arc. Presentation only.
func activation_beats(at: float) -> Vector3:
	if at <= 0.0 or at >= DURATION:
		return Vector3.ZERO
	var gather := smoothstep(0.012,0.081,at)*(1.0-smoothstep(0.166,FLASH_BEAT,at))
	var strike := smoothstep(FLASH_BEAT-0.026,FLASH_BEAT,at)*(1.0-smoothstep(FLASH_BEAT+0.022,0.345,at))
	var wave := smoothstep(FLASH_BEAT,0.267,at)*(1.0-smoothstep(0.30,0.74,at))
	return Vector3(gather,strike,wave)

func _draw_activation(screen: Vector2) -> void:
	var beats := activation_beats(age)
	var unit := minf(screen.x,screen.y)
	var center := screen*Vector2(0.50,0.415)
	if beats.x > 0.01:
		var pull := smoothstep(0.02,FLASH_BEAT,age)
		var shape := Vector2(1.28,0.63)
		for i in range(EMBER_COUNT):
			var theta := TAU*float(i)/EMBER_COUNT+0.16*sin(float(i)*1.87)+pull*0.29
			var axis := Vector2.from_angle(theta)*shape
			var span := unit*lerpf(0.42+float(i%3)*0.08,0.22,pull)
			var spark := center+axis*span
			var tail := spark+axis*(9.0+unit*0.037*pull)
			draw_line(tail,spark,Color(CARMINE,beats.x*0.84),2.2,true)
			if i%2 == 0:
				draw_circle(spark,2.1+1.6*pull,Color(GOLD,beats.x*0.88),true,-1.0,true)
	if beats.y > 0.01 or beats.z > 0.01:
		# Broken arcs preserve facial detail and the ground; no opaque flash card.
		draw_set_transform(center,0.0,Vector2(1.24,0.63))
		var travel := smoothstep(FLASH_BEAT,0.77,age)
		var front := unit * lerpf(0.25,1.06,travel)
		for side in [-1.0,1.0]:
			var theta := 0.0 if side > 0.0 else PI
			if beats.z > 0.01:
				draw_arc(Vector2.ZERO,front,theta-0.76,theta+0.66,28,
					Color(CARMINE,beats.z*0.54),7.0,true)
				draw_arc(Vector2.ZERO,front+unit*0.018,theta-0.61,theta+0.62,23,
					Color(GOLD,beats.z*0.57),1.65,true)
			if beats.y > 0.01:
				draw_arc(Vector2.ZERO,unit*0.248,theta-0.60,theta+0.51,21,
					Color(HOT_RIM,beats.y*0.89),3.0,true)
		draw_set_transform(Vector2.ZERO)
		if beats.y > 0.01:
			for side in [-1.0,1.0]:
				var root := center+Vector2(side*unit*0.30,unit*0.14)
				var reach := unit*(0.09+travel*0.17)
				var hooked := PackedVector2Array([root,root+Vector2(side*reach*0.47,-reach*0.21),
					root+Vector2(side*reach*0.73,-reach*0.40),root+Vector2(side*reach,-reach*0.82)])
				draw_polyline(hooked,Color(CARMINE,beats.y*0.68),5.2,true)
				draw_polyline(hooked,Color(HOT_RIM,beats.y*0.86),1.35,true)

func _draw() -> void:
	if age >= DURATION:
		return
	var alpha := portrait_alpha(age)
	var screen := get_viewport_rect().size
	if screen.x < 1.0 or screen.y < 1.0:
		return
	var frame := clampi(int(age / 0.78 * FRAME_COUNT),0,FRAME_COUNT-1)
	draw_texture_rect_region(PORTRAIT,Rect2(Vector2.ZERO,screen),cover_rect(frame,screen),Color(1,1,1,alpha))
	# Keep only the new cut-in illustration at its original default strength.
	var size_hd := Vector2(EVOLUTION_PORTRAIT.get_size())
	var cover := maxf(screen.x/size_hd.x,screen.y/size_hd.y)
	var expanded := size_hd*cover*(1.0+0.035*smoothstep(0.0,0.7,age))
	var reveal := smoothstep(0.045,0.19,age)*(1.0-smoothstep(0.38,0.68,age))
	draw_texture_rect(EVOLUTION_PORTRAIT,Rect2((screen-expanded)*0.5,expanded),false,Color(1,1,1,reveal*0.55))
	_draw_activation(screen)
	var title_alpha := smoothstep(0.19,0.27,age) * (1.0-smoothstep(0.52,0.84,age))
	var font := ThemeDB.fallback_font
	var title := "ENCARNACIÓN CARMESÍ"
	var text_size := 29
	var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size).x
	var at := Vector2((screen.x-width)*0.5,screen.y*0.61-14.0*smoothstep(0.52,0.84,age))
	draw_string_outline(font,at,title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,6,Color("#24121e",title_alpha*0.74))
	draw_string(font,at,title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,Color(GOLD,title_alpha))
