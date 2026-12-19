extends Node2D
## Full-viewport portrait from Alise's reference; drawing only, no input or pause.
const PORTRAIT := preload("res://assets/crimson/burst_cutin.webp")
const DURATION := 1.18
const CEL := Vector2(640, 360)
const COLS := 4
const FRAME_COUNT := 12
const GOLD := Color("#ffe1a8")
var age := DURATION
@onready var skills: Node = $"../../Alise/CrimsonSkills"

func _ready() -> void:
	# Same HUD CanvasLayer, strictly behind the skill row and the touch controls.
	z_index = -2
	skills.ability_fx.connect(_cast)
	set_process(false)

func _cast(id: StringName, _origin: Vector2, _target: Vector2, _direction: float) -> void:
	if id != &"burst":
		return
	age = 0.0
	queue_redraw()
	set_process(true)

func _process(dt: float) -> void:
	age = minf(DURATION, age + dt)
	queue_redraw()
	if age >= DURATION:
		set_process(false)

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
	var attack := smoothstep(0.0, 0.085, age)
	var release := 1.0-smoothstep(0.46, DURATION, age)
	# Cap opacity so the fight and its telegraphs remain visible throughout.
	var alpha := attack * release * 0.71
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
	var at := Vector2((screen.x-width)*0.5,screen.y*0.80)
	draw_string_outline(font,at,title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,6,Color("#24121e",title_alpha*0.74))
	draw_string(font,at,title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,Color(GOLD,title_alpha))
