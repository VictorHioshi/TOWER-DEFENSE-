extends RefCounted
## Presentation only. Logical heights are normalized before the shared 5% lift.

const SIZE := 1.05
const FOOT_Y := 50.0

# Sheet-space hip x, lowest intended foot y, and uniform source-pixel scale.
# Anchor offsets are hand fitted across the supplied frames; the jump's rise
# comes from the body, never from white space in the original illustration.
const JUMP := [
	Vector3(141,348,0.317), Vector3(146,330,0.312),
	Vector3(151,315,0.311), Vector3(145,253,0.319),
	Vector3(135,307,0.314), Vector3(134,313,0.313),
	Vector3(143,334,0.312), Vector3(143,334,0.312),
]
const DOUBLE := [
	Vector3(157,329,0.307), Vector3(161,325,0.306),
	Vector3(160,306,0.308), Vector3(171,283,0.304),
	Vector3(155,328,0.305), Vector3(163,312,0.307),
	Vector3(161,312,0.305), Vector3(182,342,0.305),
]
# Six poses from the supplied normal dash. Passes through the same 0.18 s
# motor timeline; body and recorded echoes share the exact same crop.
const DASH_ATLAS := preload("res://assets/alise/dash_reference/atlas.png")
const DASH_COUNT := 6
const DASH_SIZE := Vector2(280,240)
const DASH_BOOT_Y := 232.0
const DASH_CENTER_X := 150.0
const DASH_SCALE := [0.415,0.438,0.435,0.402,0.415,0.397]

static func dash_frame(progress: float) -> int:
	return clampi(int(progress * DASH_COUNT), 0, DASH_COUNT-1)

static func dash_recipe(cell: int) -> Dictionary:
	cell = clampi(cell,0,DASH_COUNT-1)
	var step := DASH_SIZE + Vector2(16,16)
	var origin := Vector2(8,8) + Vector2(cell % 3, 0 if cell < 3 else 1) * step
	var px: float = DASH_SCALE[cell] * SIZE
	return {
		"texture": DASH_ATLAS,
		"source": Rect2(origin, DASH_SIZE),
		"dest": Rect2(Vector2(-DASH_CENTER_X * px, FOOT_Y - DASH_BOOT_Y * px), DASH_SIZE * px),
	}
