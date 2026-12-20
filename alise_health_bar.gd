extends Node2D
## Lives on the actor, not on a skin or Burst sprite socket. The base stand
## capsule has its bottom at y50; crouch keeps the same foot plane.

@onready var alise := get_parent()
var hp_display := -1
const MAX_HP := 100
const BAR_WIDTH := 68.0

func _ready() -> void:
	z_index = 22
	position = Vector2(0.0,58.0)
	hp_display = int(alise.health)
	queue_redraw()

func _process(_dt: float) -> void:
	var hp := int(alise.health)
	if hp != hp_display:
		hp_display = hp
		queue_redraw()

func _draw() -> void:
	var ratio := clampf(float(hp_display)/MAX_HP,0.0,1.0)
	draw_rect(Rect2(-BAR_WIDTH*0.5-2.0,-3.0,BAR_WIDTH+4.0,8.0),Color("#1d1222"))
	draw_rect(Rect2(-BAR_WIDTH*0.5, -1.0, BAR_WIDTH,4.0),Color("#5b3741"))
	draw_rect(Rect2(-BAR_WIDTH*0.5,-1.0,BAR_WIDTH*ratio,4.0),Color("#f06778"))
	draw_line(Vector2(-BAR_WIDTH*0.5-1.0,-2.0),Vector2(BAR_WIDTH*0.5+1.0,-2.0),Color("#d7aa7e"),1.0)
