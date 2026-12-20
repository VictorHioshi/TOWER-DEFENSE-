extends Node2D
## World 1 artwork and collision added to an independent Training instance.
## The Cathedral scene/resources are never modified.

const FLOOR_Y := 610.0
const FLOOR_MIN_X := -300.0
const FLOOR_MAX_X := 2520.0
const EXIT_X := 2040.0
const PANORAMA_BLEED := 6.0
# Extend a narrow slice of the actual painting above/below the frame. The main
# 90% stays undistorted; soft edge detail avoids a matte or an empty strip.
const PANORAMA_SKY_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform vec2 edge_extension;
uniform float art_height;
uniform vec2 deck_span_uv;
uniform vec4 outside_paint;
uniform float painted_deck_y;
void vertex() {
	VERTEX.y -= art_height * mix(edge_extension.x, -edge_extension.y, UV.y);
}
void fragment() {
	vec2 art_uv = vec2(UV.x, UV.y * (1.0 + edge_extension.x + edge_extension.y) - edge_extension.x);
	float beyond = max(0.0, max(-art_uv.y, art_uv.y - 1.0));
	if (art_uv.y < 0.012) {
		// Extend the sampled sky palette, never mirror a turret or arch.
		vec3 left_sky = (texture(TEXTURE,vec2(0.18,0.01)).rgb
			+ texture(TEXTURE,vec2(0.31,0.01)).rgb) * 0.5;
		vec3 right_sky = (texture(TEXTURE,vec2(0.69,0.01)).rgb
			+ texture(TEXTURE,vec2(0.84,0.01)).rgb) * 0.5;
		vec3 sky = mix(left_sky,right_sky,smoothstep(0.0,1.0,art_uv.x));
		vec3 tex = texture(TEXTURE,vec2(art_uv.x,max(0.0,art_uv.y))).rgb;
		COLOR = vec4(mix(sky,tex,smoothstep(-0.020,0.012,art_uv.y)),1.0);
	} else if (beyond > 0.0) {
		float edge = 1.0;
		float reflected_y = edge - beyond * 0.75;
		float haze = smoothstep(0.001,0.075,beyond);
		float offset = haze * 0.048;
		vec3 soft = (texture(TEXTURE,vec2(art_uv.x,reflected_y)).rgb * 0.42
			+ texture(TEXTURE,vec2(clamp(art_uv.x-offset,0.0,1.0),reflected_y)).rgb * 0.29
			+ texture(TEXTURE,vec2(clamp(art_uv.x+offset,0.0,1.0),reflected_y)).rgb * 0.29);
		vec3 edge_color = texture(TEXTURE,vec2(art_uv.x,edge)).rgb;
		COLOR = vec4(mix(edge_color,soft,haze),1.0);
	} else {
		COLOR = texture(TEXTURE,art_uv);
	}
	// Past the visible end caps the background should read as a valley,
	// waterfall, or ruins, not a second playable continuation of the deck.
	float left_drop = deck_span_uv.x - art_uv.x;
	float right_drop = art_uv.x - deck_span_uv.y;
	float beyond_deck = max(left_drop,right_drop);
	float low_terrain = smoothstep(painted_deck_y-0.17,painted_deck_y-0.012,art_uv.y);
	float outside = smoothstep(0.0,0.028,beyond_deck) * low_terrain;
	if (outside > 0.001) {
		float away = clamp(beyond_deck/0.27,0.0,1.0);
		float sample_x = right_drop > left_drop ? away : 1.0-away;
		float sample_y = clamp((art_uv.y-(painted_deck_y-0.17))/(1.10-(painted_deck_y-0.17)),0.0,1.0);
		vec2 distant_uv = outside_paint.xy + vec2(sample_x,sample_y)*outside_paint.zw;
		vec3 distant = texture(TEXTURE,distant_uv).rgb;
		vec3 dusk = mix(distant*0.84,vec3(0.18,0.22,0.28),0.13);
		COLOR.rgb = mix(COLOR.rgb,dusk,outside);
	}
}
"""
const PLATFORM_CLEAR_GAP := 58.0
const LEFT_BARRIER := 185.0
const RIGHT_BARRIER := 2240.0
const GATEHOUSE_LEFT_BARRIER := 230.0
const GATEHOUSE_RIGHT_BARRIER := 1920.0
const PANORAMA_SCROLL_FROM := 178.0
const PANORAMA_SCROLL_TO := 1960.0
# Actual illustrated floor/bridge height within each source panorama.
const BACKDROP_TOP := [0.887, 0.682, 0.865, 0.892]
# Authored scenery crops below/away from each painted walkable horizon:
# gatehouse woods, falling water, ivy ruins, and solar-arch gardens.
const OUTSIDE_PAINT := [
	Vector4(0.125,0.45,0.29,0.38), Vector4(0.325,0.777,0.34,0.218),
	Vector4(0.07,0.32,0.22,0.39), Vector4(0.02,0.40,0.18,0.39),
]
const WALL_HALF := 9.0
const DECK_SPAN := 232.0
const LIGHT := [Color("#b49676"), Color("#a8a891"), Color("#9ca98a"), Color("#d0ae78")]
# Region starts at the top of the painted lip (not the emptier atlas extraction box).
const TILES := [
	[Rect2(310,121,145,166), Rect2(825,118,440,196), Rect2(63,410,648,294), Rect2(822,410,455,295)],
	[Rect2(284,151,135,142), Rect2(820,149,420,177), Rect2(70,493,616,174), Rect2(822,491,438,191)],
	[Rect2(280,119,200,182), Rect2(835,118,455,212), Rect2(51,440,711,262), Rect2(820,439,503,265)],
	[Rect2(291,114,188,194), Rect2(833,115,436,207), Rect2(77,412,620,268), Rect2(820,411,477,249)],
]
# x center, top y, width, sprite in atlas. Three clusters per level with a
# low first step and deliberately open ground between clusters for combat.
const LEDGES := [
	[Vector4(514,526,131,1), Vector4(681,465,133,2),
	 Vector4(1120,514,154,3), Vector4(1304,447,126,0),
	 Vector4(1692,523,142,1), Vector4(1874,459,143,3), Vector4(2059,508,115,0)],
	[Vector4(487,527,144,1), Vector4(652,463,134,3),
	 Vector4(1034,519,136,0), Vector4(1211,446,148,2), Vector4(1396,386,134,1),
	 Vector4(1778,527,140,3), Vector4(1970,470,140,2)],
	[Vector4(481,515,116,0), Vector4(647,461,142,2), Vector4(819,399,125,3),
	 Vector4(1235,511,146,3), Vector4(1411,439,134,2),
	 Vector4(1750,505,126,1), Vector4(1940,437,140,3)],
	[Vector4(519,525,142,2), Vector4(695,473,129,1),
	 Vector4(1043,510,122,0), Vector4(1225,442,139,3), Vector4(1409,379,142,2),
	 Vector4(1796,517,135,1), Vector4(1981,449,145,3)],
]
const CLUSTER_JUMP_MAX_X := 270.0

## Gatehouse uses the established compact layout; this wall span is ground truth
## for both its visual deck and the physical bounds across all four stages.
static func playable_bounds(index: int) -> Vector2:
	if index == 1:
		return Vector2(GATEHOUSE_LEFT_BARRIER,GATEHOUSE_RIGHT_BARRIER)
	return Vector2(LEFT_BARRIER,RIGHT_BARRIER)

static func fit_stage_x(index: int, authored_x: float) -> float:
	var bounds := playable_bounds(index)
	return lerpf(bounds.x,bounds.y,inverse_lerp(LEFT_BARRIER,RIGHT_BARRIER,authored_x))

func playable_span() -> Vector2:
	return playable_bounds(map_index)

func deck_visual_span() -> Vector2:
	var walls := playable_span()
	return Vector2(walls.x+WALL_HALF,walls.y-WALL_HALF)

func deck_sections() -> Array[Rect2]:
	var span := deck_visual_span()
	var result: Array[Rect2] = []
	for i in ceili((span.y-span.x)/DECK_SPAN):
		var x := span.x+DECK_SPAN*i
		var width := minf(DECK_SPAN,span.y-x)
		result.append(Rect2(x,FLOOR_Y,width,1.0))
	return result

## Position the unaltered panorama in world coordinates relative to the actual camera.
## The full image width can be explored left to right without scaling one axis differently.
static func panorama_rect(view: Rect2, native: Vector2, stage_index: int) -> Rect2:
	# Keep both axes uniform and size the art at around 90% of the viewport height,
	# to see more of the original illustration across a 16:9/20:9 screen.
	var height_ratio := 0.91 if stage_index == 2 else 0.90
	var scale_factor := maxf(view.size.y * height_ratio / native.y,
		(view.size.x + 2.0 * PANORAMA_BLEED) / native.x)
	var size := native * scale_factor
	var pan_from := fit_stage_x(stage_index,PANORAMA_SCROLL_FROM)
	var pan_to := fit_stage_x(stage_index,PANORAMA_SCROLL_TO)
	var progress := clampf(inverse_lerp(pan_from,pan_to,view.get_center().x),0.0,1.0)
	var panned_left := lerpf(view.position.x - PANORAMA_BLEED, view.end.x + PANORAMA_BLEED - size.x, pow(progress,0.83))
	var painted_floor := FLOOR_Y - size.y * float(BACKDROP_TOP[stage_index-1])
	var slack := view.size.y - size.y
	var safe_top := clampf(painted_floor,view.position.y + minf(slack,0.0),view.position.y + maxf(slack,0.0))
	if slack > 0.0:
		safe_top = clampf(painted_floor,view.position.y + slack*0.26,view.position.y + slack*0.64)
	return Rect2(Vector2(panned_left,safe_top),size)

static func panorama_extension(view: Rect2, art: Rect2) -> Vector2:
	return Vector2(maxf(0.0,art.position.y-view.position.y+PANORAMA_BLEED),
		maxf(0.0,view.end.y-art.end.y+PANORAMA_BLEED))/art.size.y

## Shrink each edge independently so a 44px standing capsule can fall straight
## through the throats; preserve equivalent gaps in the paint and the collision.
static func safe_ledges(index: int) -> Array[Vector4]:
	var source: Array[Vector4] = []
	for authored: Vector4 in LEDGES[index-1]:
		var p := authored
		if index == 1:
			p.x = fit_stage_x(index,p.x)
			p.z *= 0.90
		source.append(p)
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
	var shader := Shader.new()
	shader.code = PANORAMA_SKY_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("art_height",float(backdrop.get_height()))
	material.set_shader_parameter("painted_deck_y",BACKDROP_TOP[index-1])
	material.set_shader_parameter("outside_paint",OUTSIDE_PAINT[index-1])
	playfield.panorama.material = material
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

## The real landing deck remains the camera's lower visual anchor even after
## the last esbirro disappears. Stages can move without assuming global Y=610.
func landing_deck_world_y() -> float:
	return to_global(Vector2(0.0,FLOOR_Y)).y

func _process(_delta: float) -> void:
	if panorama == null:
		return
	var inverse := get_global_transform_with_canvas().affine_inverse()
	var viewport_world := inverse * get_viewport_rect()
	var native := panorama.texture.get_size()
	var framing := panorama_rect(viewport_world, native, map_index)
	panorama.position = framing.position
	panorama.scale = framing.size / native
	var material := panorama.material as ShaderMaterial
	material.set_shader_parameter("edge_extension",panorama_extension(viewport_world,framing))
	var span := deck_visual_span()
	material.set_shader_parameter("deck_span_uv",(span-Vector2.ONE*framing.position.x)/framing.size.x)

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
	var limits := playable_span()
	for x in [limits.x, limits.y]:
		var wall := StaticBody2D.new()
		wall.name = "BoundaryL" if x == limits.x else "BoundaryR"
		wall.position = Vector2(x, 350.0)
		var collision := CollisionShape2D.new()
		collision.name = "Collision"
		var shape := RectangleShape2D.new()
		shape.size = Vector2(WALL_HALF*2.0, 550.0)
		collision.shape = shape
		wall.add_child(collision)
		add_child(wall)

func _draw() -> void:
	if atlas == null:
		return
	var trim: Color = LIGHT[map_index-1]
	# Trim atlas UVs at the last tile rather than squeeze the artwork at the wall.
	var sections := deck_sections()
	for i in sections.size():
		var deck := sections[i]
		var variant := 2 if i % 3 != 1 else 3
		var rock: Rect2 = TILES[map_index-1][variant]
		rock.size.x *= deck.size.x/DECK_SPAN
		deck.position.y += 6.0
		deck.size.y = DECK_SPAN*rock.size.y/float(TILES[map_index-1][variant].size.x)
		draw_texture_rect_region(atlas,deck,rock,Color(0.83,0.83,0.84,1.0),false,true)
	var lip: Rect2 = TILES[map_index-1][2]
	lip.position.x += lip.size.x*0.14
	lip.position.y += 4.0
	lip.size.x *= 0.71
	lip.size.y = 43.0
	for piece: Rect2 in sections:
		var deck := piece
		var region := lip
		region.size.x *= deck.size.x/DECK_SPAN
		deck.size.y = DECK_SPAN*lip.size.y/lip.size.x
		draw_texture_rect_region(atlas,deck,region,Color.WHITE,false,true)
	var span := deck_visual_span()
	draw_line(Vector2(span.x,FLOOR_Y+1.0),Vector2(span.y,FLOOR_Y+1.0),Color(trim,0.72),1.5)
	_draw_endcap(span.x,-1.0,trim)
	_draw_endcap(span.y,1.0,trim)
	for spec: Vector4 in route:
		_tile(Rect2(spec.x-spec.z*0.5, spec.y, spec.z, 0), int(spec.w), Color.WHITE)
		draw_line(Vector2(spec.x-spec.z*0.5+3,spec.y+2), Vector2(spec.x+spec.z*0.5-3,spec.y+2), Color(trim,0.66), 1.0)

func _draw_endcap(edge: float,direction: float,tint: Color) -> void:
	# The visible pillar occupies the wall, with all bulk extending outwards.
	# Its uneven cap cannot be mistaken for another horizontal path.
	var x := edge + direction*12.0
	var y := FLOOR_Y
	var block := PackedVector2Array([
		Vector2(x-direction*11.0,y+94.0), Vector2(x-direction*10.0,y-99.0),
		Vector2(x-direction*6.0,y-119.0), Vector2(x+direction*3.0,y-126.0),
		Vector2(x+direction*13.0,y-113.0), Vector2(x+direction*17.0,y-97.0),
		Vector2(x+direction*15.0,y+63.0), Vector2(x+direction*8.0,y+91.0),
	])
	var stone := Color(tint.darkened(0.60),1.0)
	var rim := Color(tint.darkened(0.17),1.0)
	draw_colored_polygon(block,stone)
	draw_polyline(PackedVector2Array([block[0],block[1],block[2],block[3],block[4],block[5]]),rim,1.8,true)
	for step in 8:
		var at := y-87.0+float(step)*23.5
		draw_line(Vector2(x-direction*8.0,at),Vector2(x+direction*13.0,at+1.0),Color(tint.darkened(0.23),0.62),1.1,true)
	draw_line(Vector2(x+direction*4.0,y-105.0),Vector2(x+direction*4.0,y+62.0),Color(tint,0.40),1.3,true)
	var mark := Vector2(x+direction*2.0,y-83.0)
	draw_colored_polygon(PackedVector2Array([mark+Vector2(0,-8),mark+Vector2(6,0),mark+Vector2(0,8),mark+Vector2(-6,0)]),rim)
	draw_circle(mark,2.2,Color(tint.lightened(0.24),0.94),true)
	draw_line(Vector2(edge-direction*31.0,y+13.0),Vector2(x+direction*6.0,y+13.0),rim,3.0,true)

func _tile(destination: Rect2, variant: int, tint: Color) -> void:
	var region: Rect2 = TILES[map_index-1][variant]
	destination.size.y = destination.size.x * region.size.y / region.size.x
	draw_texture_rect_region(atlas, destination, region, tint, false, true)
