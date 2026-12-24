extends RefCounted
## Authored cosmetic attachments registered to Alise’s source cels. Grip pairs are
## measured in the same 176x168 cel frame used to present both atlases.
const PISTOL_A := preload("res://assets/characters/alise/magitech/pistol_a.png")
const PISTOL_B := preload("res://assets/characters/alise/magitech/pistol_b.png")
const TEXTURES := [PISTOL_A, preload("res://assets/characters/alise/magitech/rifle.png"), preload("res://assets/characters/alise/magitech/magnum.png")]
# Drawn size around the closed fingers. The old 1:1 props vanished against the
# dress at phone size; boxes and barrel tips grow together from the same grip.
const PROP_SCALE := [1.42, 1.30, 1.36]
const BOXES := [Rect2(-9*1.42,-9*1.42,31*1.42,19*1.42), Rect2(-17*1.30,-12*1.62,55*1.30,25*1.62), Rect2(-13*1.36,-12*1.36,38*1.36,24*1.36)]
const MUZZLES := [20.0*1.42, 36.0*1.30, 23.0*1.36]
## Barrel length painted in the original pistol cels, used to find the grip.
const PAINTED_BARREL := 20.0
## Lifts ivory and gold away from the dark dress and night backgrounds.
const SHEEN := Color(1.34,1.28,1.22)

# (x,y) where fingers close, (z,w) the center of the old barrel tip or
# a short pose-dependent direction for a hand with no embedded weapon.
const WALK := [
	Vector4(109,86,125,94), Vector4(101,88,113,102), Vector4(103,91,117,101), Vector4(108,90,126,96),
	Vector4(107,89,122,103), Vector4(97,91,109,105), Vector4(102,93,115,109), Vector4(107,91,123,103)]
const RUN := [
	Vector4(120,87,140,81), Vector4(125,82,143,73), Vector4(126,78,143,67), Vector4(132,78,149,65),
	Vector4(130,80,148,66), Vector4(127,83,146,70), Vector4(123,87,143,80), Vector4(123,83,142,70),
	Vector4(123,77,141,62), Vector4(130,75,147,62), Vector4(128,77,146,64), Vector4(130,74,148,59)]
const HD_A := [
	Vector4(116,101,133,119), Vector4(125,31,150,12), Vector4(137,43,171,38), Vector4(138,37,171,34),
	Vector4(138,33,172,29), Vector4(139,30,168,16), Vector4(124,90,147,113), Vector4(131,94,148,117)]
const HD_B := [
	Vector4(127,74,145,58), Vector4(125,76,149,90), Vector4(139,82,166,64), Vector4(135,69,172,63),
	Vector4(129,49,149,20), Vector4(140,28,171,18), Vector4(141,61,171,54), Vector4(103,104,107,130)]
const HOVER_IDLE := [
	Vector4(101,83,113,98), Vector4(101,85,113,100), Vector4(101,86,114,101), Vector4(101,87,114,101)]
const CROUCH_READY := [
	Vector4(109,96,122,107), Vector4(112,126,124,135), Vector4(112,125,124,134)]
const CROUCH_AIM := [
	Vector4(119,86,143,84), Vector4(107,68,131,54), Vector4(116,86,140,83)]

# Distal painted barrel cuts only. The visible knuckles and wrists remain
# in front of the new art, so swapping skins cannot invent a second hand.
const HD_PISTOL_A_CUTS := {
	0: [Rect2(116,87,23,37)], 3: [Rect2(141,24,35,24)],
	4: [Rect2(141,22,35,24)], 6: [Rect2(126,83,32,35)]
}
const HD_PISTOL_B_CUTS := {
	1: [Rect2(130,73,25,24)], 5: [Rect2(144,10,32,27)], 7: [Rect2(94,104,14,39)]
}

## Sprite2D local position of a point given in drawn weapon units.
static func on_sprite(sprite: Sprite2D, weapon: int, point: Vector2) -> Vector2:
	var box: Rect2 = BOXES[weapon]
	return point / (box.size/sprite.texture.get_size())

static func pistol_cuts(alternate: bool, cell: int) -> Array:
	return (HD_PISTOL_B_CUTS if alternate else HD_PISTOL_A_CUTS).get(cell,[])

static func pistol_texture(alternate: bool) -> Texture2D:
	return PISTOL_B if alternate else PISTOL_A

static func from_pair(pair: Vector4) -> Transform2D:
	var grip := Vector2(pair.x,pair.y)
	var toward := Vector2(pair.z,pair.w) - grip
	return Transform2D(toward.angle(), grip)

static func aimed(tip: Vector2, barrel_length: float, rise := 4.0) -> Vector4:
	return Vector4(tip.x-barrel_length, tip.y+rise, tip.x, tip.y)

# The rifle is a fantasy skin; this foreground silhouette is sampled from
# the same drawn arm and mirror as the weapon, never from motor collision.
const RIFLE_FOREGRIP := Vector2(20.0*1.30, 2.8*1.62)
const RIFLE_REARGRIP := Vector2(2.4*1.30, 5.8*1.62)

static func rifle_support(shoulder: Vector2, hand: Vector2, pixel: float, facing: float) -> PackedVector2Array:
	var delta := hand - shoulder
	# A short hanging elbow gives the second arm a separate contour below
	# the original extended arm without crossing the face or knees.
	var elbow := shoulder + Vector2(delta.x * 0.43 + 2.0 * facing * pixel, delta.y * 0.46 + 10.0 * pixel)
	return PackedVector2Array([shoulder, elbow, hand])

static func draw_rifle_support(canvas: Node2D, points: PackedVector2Array, pixel: float) -> void:
	var shoulder := points[0]
	var elbow := points[1]
	var hand := points[2]
	var upper := shoulder.direction_to(elbow)
	var lower := elbow.direction_to(hand)
	var upper_normal := upper.orthogonal() * pixel
	var lower_normal := lower.orthogonal() * pixel
	# Tapered armor shapes and lit edge rather than a thick geometric stick.
	var outline := PackedVector2Array([
		shoulder - upper * (1.5 * pixel) + upper_normal * 4.4,
		shoulder - upper * (1.5 * pixel) - upper_normal * 4.4,
		elbow - lower_normal * 3.9, hand - lower_normal * 2.5,
		hand + lower_normal * 2.5, elbow + lower_normal * 3.9])
	canvas.draw_colored_polygon(outline, Color("#1c111e"))
	var panel := PackedVector2Array([
		shoulder + upper_normal * 2.9,
		shoulder - upper_normal * 3.1,
		elbow - lower_normal * 2.8, hand - lower_normal * 1.5,
		hand + lower_normal * 1.6, elbow + lower_normal * 2.5])
	canvas.draw_colored_polygon(panel, Color("#592d40"))
	canvas.draw_polyline(PackedVector2Array([
		shoulder - upper_normal * 2.6, elbow - lower_normal * 2.5, hand - lower_normal * 1.2]),
		Color("#e0a47a"), maxf(0.8 * pixel, 0.85), true)
	canvas.draw_line(elbow + lower * (3.8 * pixel) - lower_normal * 2.4,
		elbow + lower * (3.8 * pixel) + lower_normal * 2.4, Color("#d08d6c"), pixel, true)
	# The hand crosses the foreground receiver, so the rifle reads as held,
	# not as a free-floating prop. Crimson cuff matches Alise's gauntlet.
	canvas.draw_colored_polygon(PackedVector2Array([
		hand - lower * (3.1 * pixel) - lower_normal * 2.8,
		hand + lower * (2.7 * pixel) - lower_normal * 3.3,
		hand + lower * (3.9 * pixel) + lower_normal * 0.3,
		hand + lower * (1.2 * pixel) + lower_normal * 2.9,
		hand - lower * (3.0 * pixel) + lower_normal * 2.6]), Color("#9c644f"))
	canvas.draw_line(hand - lower * (1.9 * pixel) - lower_normal * 1.6,
		hand + lower * (2.4 * pixel) - lower_normal * 2.5, Color("#f0c18e"), maxf(pixel * 0.72, 0.85), true)

# Rifle-specific edits occupy only the region of the source art containing
# the extended pistol arm; the raster sheets themselves stay unchanged.
const HD_RIFLE_AIM := Vector4(119,39,155,36)
const HD_RIFLE_MASK: Array[Rect2] = [Rect2(116,0,60,53)]
const RUN_RIFLE_MASK: Array[Rect2] = [Rect2(125,61,51,27), Rect2(111,71,14,17)]

static func run_rifle_aim(old_muzzle: Vector2) -> Vector4:
	var root := old_muzzle - Vector2(30, -1)
	return Vector4(root.x,root.y,root.x+36,root.y-3)

static func cut_axis(axis: PackedFloat32Array, masks: Array[Rect2], component: int, normalizer: float = 1.0) -> PackedFloat32Array:
	var result := axis.duplicate()
	for mask in masks:
		for edge: float in [mask.position[component],mask.end[component]]:
			var position := edge / normalizer
			var unique := true
			for anchor in result:
				if is_equal_approx(anchor,position):
					unique = false
					break
			if unique:
				result.append(position)
	result.sort()
	return result

static func is_masked(center: Vector2, masks: Array[Rect2]) -> bool:
	for mask in masks:
		if mask.has_point(center):
			return true
	return false

static func draw_rifle_sleeve(canvas: Node2D, shoulder: Vector2, elbow: Vector2, glove: Vector2, pixel: float, highlight: Color) -> void:
	# Independent tapered sleeves, drawn joint-to-joint. Reusing the same mesh
	# points for the muzzle, receiver and hand makes the animated brace rigid.
	var along := shoulder.direction_to(elbow)
	var wrist := elbow.direction_to(glove)
	var upper := along.orthogonal() * pixel
	var lower := wrist.orthogonal() * pixel
	canvas.draw_colored_polygon(PackedVector2Array([
		shoulder + upper*4.4, shoulder - upper*4.4, elbow - upper*3.0, elbow + upper*3.0
	]), Color("#3a1c2b"))
	canvas.draw_colored_polygon(PackedVector2Array([
		elbow + lower*3.9, elbow - lower*3.9, glove - lower*2.8, glove + lower*2.8
	]), Color("#4a2434"))
	canvas.draw_line(shoulder+upper*1.8,elbow+upper*1.2,Color(highlight,0.62),pixel*0.8,true)
	canvas.draw_line(elbow-lower*1.9,glove-lower*1.35,Color(highlight,0.55),pixel*0.6,true)
	canvas.draw_line(glove-wrist*(2.2*pixel)-lower*2.8,glove-wrist*(2.2*pixel)+lower*2.8,
		Color("#bc8769"),pixel*1.25,true)
	canvas.draw_colored_polygon(PackedVector2Array([
		glove - wrist*(2.0*pixel) - lower*2.8, glove + wrist*(2.0*pixel) - lower*3.1,
		glove + wrist*(3.4*pixel) - lower*1.8, glove + wrist*(3.2*pixel) + lower*0.6,
		glove + wrist*(1.5*pixel) + lower*2.2, glove - wrist*(1.8*pixel) + lower*2.2
	]), Color("#8d584d"))
	canvas.draw_polyline(PackedVector2Array([
		glove-wrist*pixel-lower*1.9,glove+wrist*pixel*2.0-lower*2.4,glove+wrist*pixel*2.9-lower*1.5
	]),Color("#ebbf90"),maxf(0.72*pixel,0.8),true)

static func draw_compact_brace(canvas: Node2D, to_canvas: Callable, compact_pose: Transform2D, pixel: float, is_hd: bool) -> void:
	var receiver := compact_pose.origin
	var grip := compact_pose * RIFLE_REARGRIP
	var front := compact_pose * RIFLE_FOREGRIP
	if is_hd:
		draw_rifle_sleeve(canvas, to_canvas.call(Vector2(104,40)), to_canvas.call(Vector2(108,48)),
			grip,pixel,Color("#8c5264"))
		draw_rifle_sleeve(canvas, to_canvas.call(Vector2(111,44)), to_canvas.call(Vector2(131,54)),
			front,pixel,Color("#d6a486"))
	else:
		var side := compact_pose.x.normalized()
		draw_rifle_sleeve(canvas,receiver-side*pixel*17.0+Vector2(0,1.5*pixel),
			receiver-side*pixel*13.0+Vector2(0,9.5*pixel),grip,pixel,Color("#8c5264"))
		draw_rifle_sleeve(canvas,receiver-side*pixel*11.0+Vector2(0,3.0*pixel),
			receiver+side*pixel*7.0+Vector2(0,13.0*pixel),front,pixel,Color("#d6a486"))
