extends Node2D
## Third, fixed-shape cannon. Existing two support models and their attacks
## remain owned by CrimsonSkills; this layer never generates a hit.
const MAGITECH := [
	preload("res://assets/crimson/magitech/idle.png"),
	preload("res://assets/crimson/magitech/charge.png"),
	preload("res://assets/crimson/magitech/unfold.png"),
	preload("res://assets/crimson/magitech/fire.png"),
]
const WIDTH := 163.0
const HEIGHT := WIDTH * 144.0 / 512.0
const BARREL := Vector2(WIDTH * 0.477, 0.0)
const FIRE := Color("#ff5338")
const GOLD := Color("#ffd481")
const CORE := Color("#fff6d7")
var kit: Node
var actor: Node2D
@onready var render_profile: Node = get_node_or_null("/root/VFXManager")

func setup(p: Node2D, k: Node) -> void:
	actor = p
	kit = k
	z_as_relative = false
	z_index = -1 # Behind Alise, not her hand. Arena scenery is farther back.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()

func _process(_dt: float) -> void:
	if not is_instance_valid(kit):
		return
	visible = kit.burst_left > 0.0
	if visible:
		queue_redraw()

static func magitech_weights(awake: float, shot_age: float, active: bool) -> Vector4:
	if active:
		var unfold := smoothstep(0.015,0.100,shot_age)
		var fire := smoothstep(0.073,0.160,shot_age)
		return Vector4(0.0,(1.0-unfold)*(1.0-fire),unfold*(1.0-fire),fire)
	var charge := smoothstep(0.09,0.22,awake)*(1.0-smoothstep(0.26,0.42,awake))
	var transformation := smoothstep(0.23,0.40,awake)*(1.0-smoothstep(0.45,0.76,awake))
	return Vector4((1.0-charge)*(1.0-transformation),charge*(1.0-transformation),transformation,0.0)

func _draw() -> void:
	if not is_instance_valid(kit) or kit.burst_left <= 0.0:
		return
	var elapsed: float = maxf(0.0, kit.BURST_DURATION - kit.burst_left)
	var reveal := smoothstep(0.045, 0.24, elapsed) * smoothstep(0.0,0.17,kit.burst_left)
	var age: float = kit.dorsal_gesture_age()
	var charge := smoothstep(0.0,0.026,age)*(1.0-smoothstep(0.031,0.071,age))
	var kick := smoothstep(0.02,0.056,age)*(1.0-smoothstep(0.060,0.14,age))
	var pose: Transform2D = kit.dorsal_cannon_pose(actor.facing)
	draw_set_transform_matrix(global_transform.affine_inverse() * pose)
	var warm := Color(1.0,0.68,0.51,reveal)
	# Draw scale/rear lift under the gem; the live barrel pivot is fixed.
	var stretch := 1.0-0.055*kick
	var left := BARREL.x-WIDTH*stretch*(476.0/480.0)
	var y := 0.0
	var span := WIDTH*stretch
	var mobile: bool = is_instance_valid(render_profile) and render_profile.mobile_render_level > 0
	for i in (1 if mobile else 2):
		var hoop := Vector2(-31.0+float(i)*47.0,-1.0+y)
		var start: float = kit.dorsal_clock*1.85+float(i)*2.5
		draw_arc(hoop,18.0+float(i)*2.0,start,start+2.0,15,Color(FIRE,reveal*0.48),2.0,true)
		draw_arc(hoop,22.0+float(i)*2.0,start+PI,start+PI+1.15,12,Color(GOLD,reveal*0.48),1.3,true)
	var weights := magitech_weights(elapsed,age,kit.dorsal_channel_active())
	var frame := 0
	for i in range(1,MAGITECH.size()):
		if weights[i] > weights[frame]:
			frame = i
	# Single registered silhouette. Light/charge fades, not a doubled
	# image of both the untransformed and unfolded weapon.
	var ratio := 184.0/480.0
	draw_texture_rect(MAGITECH[frame],Rect2(left,-span*ratio*0.5,span,span*ratio),false,
		Color(warm.lerp(Color.WHITE,0.85),reveal))

	draw_line(Vector2(-31.0,y),Vector2(BARREL.x,y),Color(FIRE,reveal*(0.20+charge*0.31)),2.4+4.0*charge,true)
	draw_circle(BARREL,7.0+7.0*charge,Color(FIRE,reveal*(0.26+charge*0.33)),true,-1,true)
	draw_circle(BARREL,2.6+3.0*charge,Color(CORE,reveal*(0.59+charge*0.38)),true,-1,true)
	var discharge := reveal*(1.0-smoothstep(0.032,0.12,age))
	if discharge > 0.03 and not mobile and not kit.dorsal_held:
		# A hot chamber and two short branching arcs; the reticle and boss
		# telegraphs are not tinted. Offsets end at the real nozzle.
		for side in [-1.0,1.0]:
			var curl: float = sin(age*110.0)*5.0*side
			var line := PackedVector2Array([BARREL+Vector2(-70.0,side*12.0),
				BARREL+Vector2(-48.0,side*20.0+curl),
				BARREL+Vector2(-37.0,side*8.0+curl),
				BARREL+Vector2(-22.0,side*17.0),BARREL])
			draw_polyline(line,Color(FIRE,discharge*0.38),5.1,true)
			draw_polyline(line,Color(CORE,discharge*0.85),1.45,true)
		draw_arc(BARREL,8.0+age*92.0,0.0,TAU,18,Color(GOLD,discharge*0.77),1.9,true)
	draw_set_transform(Vector2.ZERO)
