extends Node2D
## World 1 artwork and collision added to an independent Training instance.
## The Cathedral scene/resources are never modified.

const FLOOR_Y := 610.0
const FLOOR_MIN_X := -300.0
const FLOOR_MAX_X := 2520.0
const EXIT_X := 2040.0
const PANORAMA_BASE_SCALE := 1.16
const PANORAMA_BLEED := 18.0
const PANORAMA_SCROLL_FROM := -180.0
const PANORAMA_SCROLL_TO := 2215.0
const BACKDROP_TOP := [0.887, 0.682, 0.865, 0.892]
const DECK := [Color("#564c4a"), Color("#49555e"), Color("#485249"), Color("#68584f")]
const LIGHT := [Color("#b49676"), Color("#a8a891"), Color("#9ca98a"), Color("#d0ae78")]
# Region starts at the top of the painted lip (not the emptier atlas extraction box).
const TILES := [
	[Rect2(310,121,145,166), Rect2(825,118,440,196), Rect2(63,410,648,294), Rect2(822,410,455,295)],
	[Rect2(284,151,135,142), Rect2(820,149,420,177), Rect2(70,493,616,174), Rect2(822,491,438,191)],
	[Rect2(280,119,200,182), Rect2(835,118,455,212), Rect2(51,440,711,262), Rect2(820,439,503,265)],
	[Rect2(291,114,188,194), Rect2(833,115,436,207), Rect2(77,412,620,268), Rect2(820,411,477,249)],
]
# x center, top y, width, sprite in atlas. Routes step upward in different rhythms.
# The air paths are optional: the original continuous combat floor and exits remain clear.
const LEDGES := [
	[Vector4(489,531,125,1), Vector4(652,487,138,2), Vector4(817,446,120,0),
	 Vector4(980,479,154,3), Vector4(1154,440,126,1), Vector4(1325,392,120,0),
	 Vector4(1488,437,156,2), Vector4(1658,482,119,1), Vector4(1824,452,149,3),
	 Vector4(1978,503,111,0)],
	[Vector4(490,521,144,1), Vector4(659,455,138,3), Vector4(833,402,123,0),
	 Vector4(1009,358,143,2), Vector4(1185,393,138,1), Vector4(1358,447,131,3),
	 Vector4(1525,419,118,0), Vector4(1699,460,146,2), Vector4(1871,516,132,1),
	 Vector4(2050,496,124,3)],
	[Vector4(484,525,114,0), Vector4(637,468,146,2), Vector4(800,413,121,3),
	 Vector4(963,377,141,1), Vector4(1129,414,125,0), Vector4(1296,477,149,3),
	 Vector4(1461,422,130,2), Vector4(1624,364,123,1), Vector4(1782,400,133,3),
	 Vector4(1939,457,124,0), Vector4(2097,512,139,1)],
	[Vector4(479,528,148,2), Vector4(642,478,128,1), Vector4(802,414,114,0),
	 Vector4(963,364,139,3), Vector4(1127,387,142,2), Vector4(1292,339,122,1),
	 Vector4(1454,387,138,3), Vector4(1619,449,123,0), Vector4(1781,409,147,2),
	 Vector4(1943,472,128,1), Vector4(2104,518,140,3)],
]

## Position the unaltered panorama in world coordinates relative to the actual camera.
## The full image width can be explored left to right without scaling one axis differently.
static func panorama_rect(view: Rect2, native: Vector2, stage_index: int) -> Rect2:
	var bleed := Vector2.ONE * PANORAMA_BLEED
	var needed := (view.size + 2.0 * bleed) / native
	var scale_factor := maxf(PANORAMA_BASE_SCALE, maxf(needed.x, needed.y))
	var size := native * scale_factor
	var progress := clampf(inverse_lerp(PANORAMA_SCROLL_FROM, PANORAMA_SCROLL_TO, view.get_center().x),0.0,1.0)
	var panned_left := lerpf(view.position.x - bleed.x, view.end.x + bleed.x - size.x, progress)
	var painted_floor := FLOOR_Y - size.y * float(BACKDROP_TOP[stage_index-1])
	var safe_top := clampf(painted_floor, view.end.y + bleed.y - size.y, view.position.y - bleed.y)
	return Rect2(Vector2(panned_left, safe_top), size)

static func install(stage: Node2D, index: int) -> void:
	if index < 1 or index > 4 or stage.get_node_or_null("WorldOneTerrain") != null:
		return
	var playfield = load("res://world_one_stage.gd").new()
	playfield.name = "WorldOneTerrain"
	playfield.map_index = index
	var backdrop := load("res://assets/world1/map_1%d.jpg" % index) as Texture2D
	playfield.atlas = load("res://assets/world1/terrain_1%d.png" % index) as Texture2D
	if backdrop == null or playfield.atlas == null:
		push_error("World 1 stage %d has no imported artwork" % index)
		playfield.free()
		return
	for node_name in ["DreariaSky", "Cathedral", "ArenaDetail", "Floor/Ground"]:
		var item := stage.get_node_or_null(node_name) as CanvasItem
		if item != null:
			item.hide()
	var floor_body := stage.get_node("Floor") as StaticBody2D
	floor_body.position.x = (FLOOR_MIN_X+FLOOR_MAX_X)*0.5
	var floor_collision := floor_body.get_node("Collision") as CollisionShape2D
	var world_floor := RectangleShape2D.new()
	world_floor.size = Vector2(FLOOR_MAX_X-FLOOR_MIN_X, 80.0)
	floor_collision.shape = world_floor
	stage.add_child(playfield)
	playfield.panorama = Sprite2D.new()
	playfield.panorama.name = "Panorama"
	playfield.panorama.texture = backdrop
	playfield.panorama.centered = false
	playfield.panorama.z_index = -12
	playfield.add_child(playfield.panorama)
	playfield._install_geometry()

var map_index := 1
var atlas: Texture2D
var panorama: Sprite2D

func _ready() -> void:
	# Run after camera updates but do not mutate the camera/interpolation or game state.
	process_priority = 90

func _process(_delta: float) -> void:
	if panorama == null:
		return
	var inverse := get_global_transform_with_canvas().affine_inverse()
	var viewport_world := inverse * get_viewport_rect()
	var native := panorama.texture.get_size()
	var framing := panorama_rect(viewport_world, native, map_index)
	panorama.position = framing.position
	panorama.scale = framing.size / native

func _install_geometry() -> void:
	z_index = -3
	for spec: Vector4 in LEDGES[map_index-1]:
		var body := StaticBody2D.new()
		body.name = "Ledge%d" % (get_child_count())
		body.position = Vector2(spec.x, spec.y)
		var collision := CollisionShape2D.new()
		collision.name = "Collision"
		var shape := RectangleShape2D.new()
		shape.size = Vector2(spec.z-4.0, 12.0)
		collision.position.y = 6.0
		collision.shape = shape
		collision.one_way_collision = true
		collision.one_way_collision_margin = 4.0
		body.add_child(collision)
		add_child(body)
	for x in [-260.0, 2390.0]:
		var wall := StaticBody2D.new()
		wall.name = "BoundaryL" if x < 0.0 else "BoundaryR"
		wall.position = Vector2(x, 350.0)
		var collision := CollisionShape2D.new()
		collision.name = "Collision"
		var shape := RectangleShape2D.new()
		shape.size = Vector2(18.0, 550.0)
		collision.shape = shape
		wall.add_child(collision)
		add_child(wall)

func _draw() -> void:
	if atlas == null:
		return
	var deck: Color = DECK[map_index-1]
	var trim: Color = LIGHT[map_index-1]
	# Ground silhouette has an exact top line at FLOOR_Y. Low-contrast stone joints
	# stay beneath the fighters; visually quiet compared with the supplied art.
	draw_rect(Rect2(FLOOR_MIN_X-700, FLOOR_Y, FLOOR_MAX_X-FLOOR_MIN_X+1400, 360), deck.darkened(0.66))
	draw_rect(Rect2(FLOOR_MIN_X, FLOOR_Y+3, FLOOR_MAX_X-FLOOR_MIN_X, 32), deck)
	draw_line(Vector2(FLOOR_MIN_X,FLOOR_Y+1), Vector2(FLOOR_MAX_X,FLOOR_Y+1), trim, 3.0)
	draw_line(Vector2(FLOOR_MIN_X,FLOOR_Y+11), Vector2(FLOOR_MAX_X,FLOOR_Y+11), deck.lightened(0.2), 2.0)
	for i in range(13):
		var x := FLOOR_MIN_X+230.0*i
		_tile(Rect2(x, FLOOR_Y+13, 232.0, 0), 2 if i % 2 == 0 else 3, Color(0.79,0.78,0.77,1))
	for spec: Vector4 in LEDGES[map_index-1]:
		_tile(Rect2(spec.x-spec.z*0.5, spec.y, spec.z, 0), int(spec.w), Color.WHITE)
		draw_line(Vector2(spec.x-spec.z*0.5+3,spec.y+2), Vector2(spec.x+spec.z*0.5-3,spec.y+2), Color(trim,0.66), 1.0)

func _tile(destination: Rect2, variant: int, tint: Color) -> void:
	var region: Rect2 = TILES[map_index-1][variant]
	destination.size.y = destination.size.x * region.size.y / region.size.x
	draw_texture_rect_region(atlas, destination, region, tint, false, true)
