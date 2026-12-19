extends Node2D
## Full-viewport portrait from Alise's reference; drawing only, no input or pause.
const PORTRAIT := preload("res://assets/crimson/burst_cutin.webp")
const CLARITY := preload("res://assets/crimson/burst_cutin_clarity.gdshader")
const DURATION := 1.18
const CEL := Vector2(640, 360)
const COLS := 4
const FRAME_COUNT := 12
const GOLD := Color("#ffe1a8")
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
	_update_warning_mask()
	queue_redraw()
	set_process(true)

func _process(dt: float) -> void:
	age = minf(DURATION, age + dt)
	_update_warning_mask()
	queue_redraw()
	if age >= DURATION:
		set_process(false)

func _update_warning_mask() -> void:
	cutin_material.set_shader_parameter("is_warning",1.0 if warning_overlay.warning_visible() else 0.0)
	warning_overlay.queue_redraw()

func portrait_alpha(at: float) -> float:
	if at < 0.0 or at >= DURATION:
		return 0.0
	# First beat is bright, then the 12-frame portrait naturally lets the
	# player read the fight before the final dissolve. Same total duration.
	var peak := lerpf(0.74, 0.48, smoothstep(0.16, 0.48, at))
	return smoothstep(0.0, 0.075, at) * (1.0-smoothstep(0.51, DURATION, at)) * peak

func cover_rect(frame: int, screen: Vector2) -> Rect2:
	var ratio := screen.x / maxf(screen.y, 1.0)
	var crop := CEL
	if ratio > CEL.x / CEL.y:
		crop.y = CEL.x / ratio
	else:
		crop.x = CEL.y * ratio
	var tile := Vector2(float(frame % COLS), floorf(float(frame) / COLS)) * CEL
	return Rect2(tile + (CEL-crop) * 0.5, crop)

func _draw() -> void:
	if age >= DURATION:
		return
	var alpha := portrait_alpha(age)
	var screen := get_viewport_rect().size
	if screen.x < 1.0 or screen.y < 1.0:
		return
	var frame := clampi(int(age / 0.78 * FRAME_COUNT),0,FRAME_COUNT-1)
	draw_texture_rect_region(PORTRAIT,Rect2(Vector2.ZERO,screen),cover_rect(frame,screen),Color(1,1,1,alpha))
	var title_alpha := smoothstep(0.19,0.27,age) * (1.0-smoothstep(0.59,1.10,age))
	var font := ThemeDB.fallback_font
	var title := "ENCARNACIÓN CARMESÍ"
	var text_size := 29
	var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size).x
	var at := Vector2((screen.x-width)*0.5,screen.y*0.66)
	draw_string_outline(font,at,title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,6,Color("#24121e",title_alpha*0.74))
	draw_string(font,at,title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,Color(GOLD,title_alpha))
