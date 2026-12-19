extends RefCounted
## UI authored on a 16:9 stage, anchored to the expanded Godot viewport.
const DESIGN := Vector2(1280, 720)

static func surplus(view: Vector2) -> Vector2:
	return (view - DESIGN).max(Vector2.ZERO)

static func dock(rect: Rect2, view: Vector2, right: bool, bottom: bool) -> Rect2:
	var extra := surplus(view)
	return Rect2(rect.position + Vector2(extra.x if right else 0.0, extra.y if bottom else 0.0), rect.size)
