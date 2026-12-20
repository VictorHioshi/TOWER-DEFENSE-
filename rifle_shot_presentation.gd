extends RefCounted
## The ordinary rifle shot is a short impulse, not an energy beam.
## Shared drawing for the standing and traveling rifle. No gameplay state.
const FLASH_TIME := 0.040
const WISP_TIME := 0.105
const TRACE_LENGTH := 7.0

static func envelope(age: float) -> Vector2:
	if not is_finite(age) or age < 0.0 or age >= WISP_TIME:
		return Vector2.ZERO
	var flash := pow(1.0 - clampf(age / FLASH_TIME,0.0,1.0),1.1)
	var wisp := smoothstep(0.012,0.040,age) * (1.0-smoothstep(0.042,WISP_TIME,age))
	return Vector2(flash,wisp)

static func draw_muzzle(canvas: CanvasItem, at: Vector2, facing: float, age: float, boosted := false) -> void:
	var e := envelope(age)
	var look := Vector2(facing,0)
	var boost := 1.17 if boosted else 1.0
	if e.y > 0.005:
		var rise := smoothstep(0.0,WISP_TIME,age)
		# Three fading puffs. They leave the point briefly and are never pooled
		# objects or an opaque sprite in front of the weapon.
		for i in 3:
			var offset := Vector2(facing*(3.0+float(i)*2.4 + rise*5.0),-1.4-float(i)*1.6 - rise*3.2)
			canvas.draw_circle(at+offset,1.6+float(i)*0.42+rise,Color(0.59,0.50,0.44,e.y*0.16),true,-1,true)
	if e.x <= 0.005:
		return
	var extent := (8.0+4.2*e.x)*boost
	var height := (2.7+1.6*e.x)*boost
	var a := e.x
	# Warm asymmetrical petals, a compact white center, no long glowing line.
	canvas.draw_colored_polygon(PackedVector2Array([
		at-look*2.0, at+look*3.0-Vector2(0,height),at+look*6.0-Vector2(0,height*0.49),
		at+look*extent-Vector2(0,0.35),at+look*5.1+Vector2(0,height*0.86),at+look*2.7+Vector2(0,height*0.40)
	]),Color(1.0,0.46,0.16,a*0.87))
	canvas.draw_colored_polygon(PackedVector2Array([
		at-look*0.8,at+look*2.5-Vector2(0,height*0.37),at+look*extent*0.65,
		at+look*2.4+Vector2(0,height*0.32)
	]),Color(1.0,0.89,0.68,a))
	if age < 0.026:
		var spread := age*36.0
		for side: float in [-1.0,1.0]:
			var spark := at+look*(6.1+age*72.0) + Vector2(0,side*(3.1+spread))
			canvas.draw_line(spark,spark+look*2.7+Vector2(0,side*1.1),Color(1,0.72,0.37,a*0.60),1.0,true)

static func draw_projectile(canvas: CanvasItem, facing: float) -> void:
	var look := Vector2(facing,0)
	canvas.draw_colored_polygon(PackedVector2Array([
		-look*TRACE_LENGTH, -look*2.0+Vector2(0,-0.90), look*1.6, -look*2.0+Vector2(0,0.90)
	]),Color(1.0,0.69,0.33,0.67))
	canvas.draw_circle(Vector2.ZERO,1.45,Color(1.0,0.91,0.71),true,-1,true)
