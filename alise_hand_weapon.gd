extends RefCounted
## Provisional silhouettes over the delivered pistol art. Grip pairs are
## measured in the same 176x168 cel frame used to present both atlases.
const TEXTURES := [null, preload("res://assets/characters/alise/hand_rifle.svg"), preload("res://assets/characters/alise/hand_magnum.svg")]
const BOXES := [Rect2(), Rect2(-13,-9,45,16), Rect2(-10,-9,35,16)]
const MUZZLES := [20.0, 30.0, 23.0]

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
const CROUCH_AIM := [
	Vector4(119,86,143,84), Vector4(107,68,131,54), Vector4(116,86,140,83)]

static func from_pair(pair: Vector4) -> Transform2D:
	var grip := Vector2(pair.x,pair.y)
	var toward := Vector2(pair.z,pair.w) - grip
	return Transform2D(toward.angle(), grip)

static func aimed(tip: Vector2, barrel_length: float, rise := 4.0) -> Vector4:
	return Vector4(tip.x-barrel_length, tip.y+rise, tip.x, tip.y)
