extends Node2D
## World 1 artwork and collision added to an independent Training instance.
## The Cathedral scene/resources are never modified.

const FLOOR_Y := 610.0
const FLOOR_MIN_X := -300.0
const FLOOR_MAX_X := 2520.0
const EXIT_X := 2040.0
const PANORAMA_BLEED := 6.0
const PLATFORM_CLEAR_GAP := 58.0
const LEFT_BARRIER := 185.0
const RIGHT_BARRIER := 2240.0
const PANORAMA_SCROLL_FROM := 178.0
const PANORAMA_SCROLL_TO := 1960.0
# Actual illustrated floor/bridge height within each source panorama.
const BACKDROP_TOP := [0.887, 0.682, 0.865, 0.892]
const FLOOR_VISUAL_LEFT := FLOOR_MIN_X - 1000.0
const FLOOR_VISUAL_RIGHT := FLOOR_MAX_X + 1000.0
const DECK_SPAN := 232.0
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
	# A restrained cover crop uses the actual art all the way to the edges.
	# The viaduct's bridge sits higher in its source painting, so give it a little
	# extra vertical room to line it up with the playable floor during ground play.
	var height_ratio := 1.13 if stage_index == 2 else 1.03
	var scale_factor := maxf((view.size.y * height_ratio + 2.0 * PANORAMA_BLEED) / native.y,
		(view.size.x + 2.0 * PANORAMA_BLEED) / native.x)
	var size := native * scale_factor
	var progress := clampf(inverse_lerp(PANORAMA_SCROLL_FROM, PANORAMA_SCROLL_TO, view.get_center().x),0.0,1.0)
	var panned_left := lerpf(view.position.x - PANORAMA_BLEED, view.end.x + PANORAMA_BLEED - size.x, pow(progress,0.83))
	var painted_floor := FLOOR_Y - size.y * float(BACKDROP_TOP[stage_index-1])
	var lowest_top := view.end.y + PANORAMA_BLEED - size.y
	var highest_top := view.position.y - PANORAMA_BLEED
	return Rect2(Vector2(panned_left,clampf(painted_floor,lowest_top,highest_top)),size)

## Shrink each edge independently so a 44px standing capsule can fall straight
## through the throats; preserve equivalent gaps in the paint and the collision.
static func safe_ledges(index: int) -> Array[Vector4]:
	var source: Array = LEDGES[index-1]
	var route: Array[Vector4] = []
	for i in range(source.size()):
		var spec: Vector4 = source[i]
		var left := spec.x - spec.z*0.5
		var right := spec.x + spec.z*0.5
		if i > 0:
			var prior: Vector4 = source[i-1]
			left += maxf(0.0,PLATFORM_CLEAR_GAP - (left - prior.x - prior.z*0.5))*0.5
		if i + 1 < source.size():
			var next: Vector4 = source[i+1]
			right -= maxf(0.0,PLATFORM_CLEAR_GAP - (next.x - next.z*0.5 - right))*0.5
		route.append(Vector4((left+right)*0.5,spec.y,right-left,spec.w))
	return route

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
	for node_name in ["DreariaSky", "Cathedral", "Floor/Ground"]:
		var item := stage.get_node_or_null(node_name) as CanvasItem
		if item != null:
			item.hide()
	# Hiding the Cathedral detail driver does not disable its deferred installer:
	# it adds a purple paving layer as a sibling under Floor, even when hidden.
	# Remove only the clone's driver and its existing relief if installing live.
	for node_name in ["ArenaDetail","Floor/PavingRelief"]:
		var inherited_detail := stage.get_node_or_null(node_name)
		if inherited_detail != null:
			inherited_detail.free()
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
	playfield.route = safe_ledges(index)
	playfield._install_geometry()

var map_index := 1
var atlas: Texture2D
var panorama: Sprite2D
var route: Array[Vector4]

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
	for i in route.size():
		var spec := route[i]
		var body := StaticBody2D.new()
		body.name = "Ledge%d" % (i+1)
		body.position = Vector2(spec.x, spec.y)
		var collision := CollisionShape2D.new()
		collision.name = "Collision"
		var shape := RectangleShape2D.new()
		# The ledge is a thin top cap, not the hanging masonry artwork.
		shape.size = Vector2(spec.z-4.0, 4.0)
		collision.position.y = 2.0
		collision.shape = shape
		collision.one_way_collision = true
		collision.one_way_collision_margin = 1.0
		body.add_child(collision)
		add_child(body)
	for x in [LEFT_BARRIER, RIGHT_BARRIER]:
		var wall := StaticBody2D.new()
		wall.name = "BoundaryL" if x == LEFT_BARRIER else "BoundaryR"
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
	var trim: Color = LIGHT[map_index-1]
	# The continuous lip and decorative underside both come from this map's
	# authored terrain atlas. There is no opaque apron: open arch gaps show
	# the actual landscape instead of covering it with a flat black rectangle.
	var sections := ceili((FLOOR_VISUAL_RIGHT-FLOOR_VISUAL_LEFT)/DECK_SPAN)
	for i in sections:
		var x := FLOOR_VISUAL_LEFT + DECK_SPAN*i
		_tile(Rect2(x-2.0, FLOOR_Y+5.0, DECK_SPAN+4.0, 0.0), 2 if i%3 != 1 else 3,
			Color(0.83,0.83,0.84,1.0))
	var lip: Rect2 = TILES[map_index-1][2]
	# Use the central slab so neighboring painted courses join without alpha gaps.
	lip.position.x += lip.size.x*0.14
	lip.position.y += 4.0
	lip.size.x *= 0.71
	lip.size.y = 43.0
	for i in sections:
		var x := FLOOR_VISUAL_LEFT + DECK_SPAN*i
		draw_texture_rect_region(atlas,Rect2(x,FLOOR_Y,DECK_SPAN+0.7,
			DECK_SPAN*lip.size.y/lip.size.x),lip,Color.WHITE,false,true)
	draw_line(Vector2(FLOOR_VISUAL_LEFT,FLOOR_Y+1.0),Vector2(FLOOR_VISUAL_RIGHT,FLOOR_Y+1.0),Color(trim,0.72),1.5)
	for spec: Vector4 in route:
		_tile(Rect2(spec.x-spec.z*0.5, spec.y, spec.z, 0), int(spec.w), Color.WHITE)
		draw_line(Vector2(spec.x-spec.z*0.5+3,spec.y+2), Vector2(spec.x+spec.z*0.5-3,spec.y+2), Color(trim,0.66), 1.0)

func _tile(destination: Rect2, variant: int, tint: Color) -> void:
	var region: Rect2 = TILES[map_index-1][variant]
	destination.size.y = destination.size.x * region.size.y / region.size.x
	draw_texture_rect_region(atlas, destination, region, tint, false, true)
