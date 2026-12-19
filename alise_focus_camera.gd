extends Camera2D
## Framing only. CombatFX is still the only writer of Camera2D.offset.
const CLOSE_ZOOM := 1.56
const WIDE_ZOOM := 1.45
const WORLD_EDGE := 76.0
const Y_ANCHOR := -80.0
const MAX_PAN := 142.0
@onready var alise = get_parent()
@onready var golem = get_node_or_null("../../Golem")

func _ready() -> void:
	process_physics_priority = 18
	zoom = Vector2.ONE * CLOSE_ZOOM

static func framing(view_width: float, vx: float, intent: float, dash: bool,
		boss_delta: float = INF, lane_delta: float = INF) -> Vector2:
	var magnitude := clampf(absf(vx)/390.0,0.0,1.0)
	var direction := signf(intent) if absf(intent) > 0.15 else signf(vx)
	var lead := direction * (lerpf(0.0, 59.0,magnitude) + (15.0 if absf(intent) > 0.15 else 0.0))
	if dash:
		lead = clampf(lead,-63.0,63.0)
	var near := is_finite(boss_delta) and absf(boss_delta) <= 580.0
	var left := 0.0
	var right := 0.0
	if near:
		left = minf(left,boss_delta)
		right = maxf(right,boss_delta)
		var duel := lerpf(0.78,0.71,smoothstep(220.0,520.0,absf(boss_delta)))
		lead = lerpf(lead,clampf(boss_delta*0.32,-MAX_PAN,MAX_PAN),duel)
	if near and is_finite(lane_delta):
		left = minf(left,lane_delta)
		right = maxf(right,lane_delta)
	var span := right-left
	var target_zoom := CLOSE_ZOOM
	if near:
		var span_fit := view_width / maxf(span + 2.0*WORLD_EDGE, 1.0)
		var farthest := maxf(absf(left),absf(right))
		var edge_fit := view_width / maxf(2.0*(farthest - MAX_PAN + WORLD_EDGE), 1.0)
		target_zoom = clampf(minf(span_fit,edge_fit), WIDE_ZOOM, CLOSE_ZOOM)
		var half := view_width / (2.0*target_zoom) - WORLD_EDGE
		var until_left := left + half
		var past_right := right - half
		lead = clampf(lead,past_right,until_left) if until_left >= past_right else (left+right)*0.5
	return Vector2(clampf(lead,-MAX_PAN,MAX_PAN),target_zoom)

func _physics_process(dt: float) -> void:
	var view := get_viewport().get_visible_rect().size
	if view.x < 10.0:
		return
	var dx := INF
	var lane := INF
	var active_warning := false
	if is_instance_valid(golem) and golem.hp > 0:
		dx = golem.global_position.x - alise.global_position.x
		if golem.mode == golem.CHARGE_READY:
			var mark_delta: float = golem.charge_finish - golem.charge_origin + golem.facing*golem.CHARGE_RADIUS
			lane = dx + mark_delta
			active_warning = true
		elif golem.mode == golem.SLAM_READY:
			lane = dx + signf(dx)*float(golem.SLAM_RANGE)
			active_warning = true
	var plan := framing(view.x, alise.get_real_velocity().x, alise.intent_axis, alise.state == &"dash", dx, lane)
	# Widen faster than we tighten: a new warning should not be clipped
	# just to maintain a previously settled close-up.
	var speed := 9.5 if plan.y < zoom.x else 4.5
	var next_zoom := lerpf(zoom.x,plan.y,1.0-exp(-dt*speed))
	zoom = Vector2.ONE * next_zoom
	var y := Y_ANCHOR
	if active_warning and absf(dx) <= 580.0:
		# When the player jumps, keep the danger on the floor in view.
		var up_lead := clampf(minf(0.0, alise.get_real_velocity().y)*0.12,-52.0,0.0)
		var keep_floor: float = golem.global_position.y - (alise.global_position.y+up_lead) + 54.0 - view.y / (2.0*next_zoom)
		y = clampf(maxf(y,keep_floor),Y_ANCHOR,44.0)
	position.x = lerpf(position.x,plan.x,1.0-exp(-dt*(11.0 if active_warning else 8.0)))
	position.y = lerpf(position.y,y,1.0-exp(-dt*(17.0 if active_warning else 8.0)))
