extends SceneTree
func _initialize() -> void:
	var gait = preload("res://gait.gd").new()
	var start: Vector2 = gait.foot(0.0)
	gait.advance(10.0)
	var next: Vector2 = gait.foot(0.0)
	if not is_equal_approx(start.x-next.x,10.0) or not is_equal_approx(start.y,next.y):
		push_error("Stance foot slides")
		quit(1)
		return
	gait.advance(70.0)
	if not is_equal_approx(gait.phase,0.0):
		quit(1)
		return
	print("PASS: stance cancels travel and cycle wraps")
	quit(0)
