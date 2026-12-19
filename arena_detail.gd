extends Node2D
## Static, imported 2× detail textures. They never alter the arena's physics shapes.
const ARCH_RELIEF := preload("res://assets/drearia/catedral_relieve.svg")
const FLOOR_RELIEF := preload("res://assets/drearia/piedra_relieve.svg")
const WORLD_TEXEL_SCALE := 0.5
const ARCH_REPEAT_WIDTH := 2744.0
const ARCH_TILE_WIDTH := 1029.0
const FLOOR_TILE_WIDTH := 600.0

func _ready() -> void:
	_install.call_deferred()

func _install() -> void:
	var cathedral := get_node("../Cathedral") as Parallax2D
	var arches := cathedral.get_node("Arches") as Sprite2D
	var architecture := Node2D.new()
	architecture.name = "ArchitectureRelief"
	cathedral.add_child(architecture)

	# The existing arches repeat every eight bays. Extend their west boundary
	# behind the original texture for the extra vision at the widescreen edge.
	var west := _tile(architecture, arches.texture, arches.position - Vector2(ARCH_REPEAT_WIDTH, 0), 1.0, 0)
	west.name = "WestArches"
	west.region_enabled = true
	west.region_rect = Rect2(0, 0, ARCH_REPEAT_WIDTH, arches.texture.get_height())
	for i in range(-1, 3):
		var at := arches.position + Vector2(float(i) * ARCH_TILE_WIDTH - 44.0, 0.0)
		_tile(architecture, ARCH_RELIEF, at, WORLD_TEXEL_SCALE, 1)

	var ground := get_node("../Floor/Ground") as Sprite2D
	var paving := Node2D.new()
	paving.name = "PavingRelief"
	ground.get_parent().add_child(paving)
	paving.position = ground.position
	paving.z_index = ground.z_index + 1
	for i in 4:
		_tile(paving, FLOOR_RELIEF, Vector2(float(i) * FLOOR_TILE_WIDTH, 0), WORLD_TEXEL_SCALE, 0)

func _tile(parent: Node2D, image_texture: Texture2D, at: Vector2, art_scale: float, depth: int) -> Sprite2D:
	var tile := Sprite2D.new()
	tile.texture = image_texture
	tile.centered = false
	tile.position = at
	tile.scale = Vector2.ONE * art_scale
	tile.z_index = depth
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(tile)
	return tile
