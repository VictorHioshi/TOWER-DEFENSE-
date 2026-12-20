extends RefCounted
## Shared emblem for the Salón and the journey card. No texture allocation.
static func paint(canvas: CanvasItem, center: Vector2, radius: float, ink: Color, angle := 0.0) -> void:
	canvas.draw_arc(center,radius,0.0,TAU,72,Color(ink,ink.a*0.65),1.4,true)
	canvas.draw_arc(center,radius*0.84,0.0,TAU,64,Color(ink,ink.a*0.40),1.2,true)
	canvas.draw_arc(center,radius*0.51,0.0,TAU,48,ink,1.6,true)
	var rays := PackedVector2Array()
	for i in 12:
		var dir := Vector2.from_angle(angle+TAU*float(i)/12.0)
		var side := dir.orthogonal()*radius*0.035
		var inner := center+dir*radius*0.59
		var point := center+dir*radius*(0.82 if i%3==0 else 0.74)
		rays.append_array(PackedVector2Array([inner-side,point,point,inner+side]))
	canvas.draw_multiline(rays,ink,1.5,true)
	var diamond := PackedVector2Array()
	for i in 5:
		diamond.append(center+Vector2.from_angle(angle+TAU*float(i)/4.0)*radius*0.33)
	canvas.draw_polyline(diamond,ink,1.5,true)
	canvas.draw_circle(center,maxf(2.0,radius*0.05),ink)
