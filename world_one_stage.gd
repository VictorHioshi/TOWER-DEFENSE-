extends Node2D
## World 1 artwork and collision added to an independent Training instance.
## The Cathedral scene/resources are never modified.

const FLOOR_Y := 610.0
const FLOOR_MIN_X := -300.0
const FLOOR_MAX_X := 2520.0
const EXIT_X := 2040.0
const PANORAMA_HEIGHT_RATIO := 0.78
const PANORAMA_VERTICAL_MARGIN := 5.0
const PANORAMA_BLEED := 12.0
const PLATFORM_CLEAR_GAP := 58.0
const ATMOSPHERE_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D artwork : source_color, filter_linear, repeat_disable;
uniform vec4 visible_uv;
void fragment() {
	vec2 q = visible_uv.xy + UV * visible_uv.zw;
	if (q.y >= 0.067 && q.y <= 0.990) {
		discard;
	}
	float edge = q.y < 0.5 ? 0.002 : 0.998;
	float distance_to_image = max(0.0,max(-q.y,q.y - 1.0));
	// Sample broad colors from the source, never its texture or architecture
	// outside the image. Only the narrow seam uses the exact edge-pixel color.
	vec3 left_sky = (texture(artwork, vec2(0.17, edge)).rgb +
		texture(artwork, vec2(0.25, edge)).rgb +
		texture(artwork, vec2(0.33, edge)).rgb) / 3.0;
	vec3 right_sky = (texture(artwork, vec2(0.67, edge)).rgb +
		texture(artwork, vec2(0.75, edge)).rgb +
		texture(artwork, vec2(0.83, edge)).rgb) / 3.0;
	vec3 sky = mix(left_sky, right_sky, smoothstep(0.08,0.92,q.x));
	vec3 core = texture(artwork, vec2(q.x, edge)).rgb;
	float beyond_seam = smoothstep(0.0,0.022,distance_to_image);
	float distance_gradient = smoothstep(0.025,0.27,distance_to_image);
	vec3 horizon = mix(sky, mix(sky,vec3(0.31,0.37,0.47),0.28), distance_gradient);
	vec3 mist = q.y < 0.5 ? horizon : mix(core,horizon,beyond_seam);
	COLOR = vec4(mist, 1.0);
}
"""
const PANORAMA_EDGE_SHADER := """
shader_type canvas_item;
render_mode unshaded;
void fragment() {
	COLOR.a *= smoothstep(0.0,0.060,UV.y);
}
"""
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
	# A 4:1 panorama cannot cover a 16:9 screen without hiding much of the art.
	# Keep the entire height of the real image, and extend just its outer colors.
	# Scale one uniform amount; do not stretch architecture or clip landmarks.
	var scale_factor := maxf(view.size.y * PANORAMA_HEIGHT_RATIO / native.y,
		(view.size.x + 2.0 * PANORAMA_BLEED) / native.x)
	var size := native * scale_factor
	var progress := clampf(inverse_lerp(PANORAMA_SCROLL_FROM, PANORAMA_SCROLL_TO, view.get_center().x),0.0,1.0)
	var panned_left := lerpf(view.position.x - PANORAMA_BLEED, view.end.x + PANORAMA_BLEED - size.x, pow(progress,0.78))
	var painted_floor := FLOOR_Y - size.y * float(BACKDROP_TOP[stage_index-1])
	var top_limit := view.position.y + PANORAMA_VERTICAL_MARGIN
	var max_top := view.position.y + view.size.y * 0.175
	var bottom_limit := maxf(top_limit, minf(max_top,view.end.y - PANORAMA_VERTICAL_MARGIN - size.y))
	return Rect2(Vector2(panned_left, clampf(painted_floor,top_limit,bottom_limit)), size)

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
	var edge_shader := Shader.new()
	edge_shader.code = PANORAMA_EDGE_SHADER
	var edge_material := ShaderMaterial.new()
	edge_material.shader = edge_shader
	playfield.panorama.material = edge_material
	playfield.add_child(playfield.panorama)
	playfield.atmosphere = ColorRect.new()
	playfield.atmosphere.name = "Atmosphere"
	playfield.atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	playfield.atmosphere.z_index = -13
	var shader := Shader.new()
	shader.code = ATMOSPHERE_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("artwork",backdrop)
	playfield.atmosphere.material = material
	playfield.add_child(playfield.atmosphere)
	playfield.route = safe_ledges(index)
	playfield._install_geometry()

var map_index := 1
var atlas: Texture2D
var panorama: Sprite2D
var atmosphere: ColorRect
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
	# Fill only above/below the image with an atmospheric edge color; main art
	# stays original, avoiding a duplicated or stretched wall/landmark.
	var atmospheric_rect := viewport_world.grow(PANORAMA_BLEED)
	atmosphere.position = atmospheric_rect.position
	atmosphere.size = atmospheric_rect.size
	var uv := (atmospheric_rect.position-framing.position)/framing.size
	var uv_size := atmospheric_rect.size/framing.size
	(atmosphere.material as ShaderMaterial).set_shader_parameter("visible_uv",Vector4(uv.x,uv.y,uv_size.x,uv_size.y))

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
	for spec: Vector4 in route:
		_tile(Rect2(spec.x-spec.z*0.5, spec.y, spec.z, 0), int(spec.w), Color.WHITE)
		draw_line(Vector2(spec.x-spec.z*0.5+3,spec.y+2), Vector2(spec.x+spec.z*0.5-3,spec.y+2), Color(trim,0.66), 1.0)

func _tile(destination: Rect2, variant: int, tint: Color) -> void:
	var region: Rect2 = TILES[map_index-1][variant]
	destination.size.y = destination.size.x * region.size.y / region.size.x
	draw_texture_rect_region(atlas, destination, region, tint, false, true)
