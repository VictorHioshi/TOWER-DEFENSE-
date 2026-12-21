extends Camera2D
## Framing only. CombatFX is still the only writer of Camera2D.offset.
const CLOSE_ZOOM := 1.56
const WIDE_ZOOM := 1.45
const WORLD_EDGE := 76.0
const Y_ANCHOR := -80.0
const MAX_PAN := 142.0
# The air envelope fits the visible sprite/HUD clearance above Alise
# and the telegraph/landing floor below, not only the two actor centers.
const AIR_MIN_ZOOM := 1.30
const AIR_COMFORT_ZOOM := 1.44
# Open playground framing is only for traversal between fights and cleared
# gates: no foe needs to be held large, so the camera can show the full deck.
const ROUTE_AIR_MIN_ZOOM := 1.12
const ROUTE_FLOOR_ROOM := 80.0
const AIR_ACTOR_HEAD := 66.0
const AIR_FLOOR_ROOM := 52.0
const AIR_X_EDGE := 60.0
const BOOTS_Y := 50.0
@onready var alise = get_parent()
@onready var golem = get_node_or_null("../../Golem")
@onready var world_terrain = get_node_or_null("../../WorldOneTerrain")

func _ready() -> void:
	process_physics_priority = 18
	zoom = Vector2.ONE * CLOSE_ZOOM
	if is_instance_valid(world_terrain):
		var span: Vector2 = world_terrain.deck_visual_span()
		limit_left = ceili(world_terrain.to_global(Vector2(span.x,0.0)).x)
		limit_right = floori(world_terrain.to_global(Vector2(span.y,0.0)).x)
		limit_smoothed = false

func snap_after_respawn() -> void:
	# Rebase both the smoothed target and the interpolated viewport samples.
	# Ordinary camera lead and smoothing resume immediately after this cut.
	position = Vector2(0.0,Y_ANCHOR)
	var keep_smoothing := position_smoothing_enabled
	position_smoothing_enabled = false
	align()
	reset_smoothing()
	reset_physics_interpolation()
	force_update_scroll()
	position_smoothing_enabled = keep_smoothing

func fit_shake(requested: Vector2) -> Vector2:
	if not is_instance_valid(world_terrain):
		return requested
	# Native camera offsets bypass Camera2D limits. Keep vertical feedback,
	# but never swing outside the playable area at either edge.
	var half := get_viewport().get_visible_rect().size.x / (2.0*zoom.x)
	var center_without_shake := get_screen_center_position().x-offset.x
	var room := maxf(24.0,absf(requested.x)+4.0)
	if center_without_shake-half < float(limit_left)+room or center_without_shake+half > float(limit_right)-room:
		return Vector2(0.0,requested.y)
	return requested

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

static func aerial_framing(view_height: float, ground_zoom: float, floor_delta: float, vertical_speed: float,
		current_zoom: float = INF, minimum_zoom: float = AIR_MIN_ZOOM,
		floor_room: float = AIR_FLOOR_ROOM) -> Vector2:
	var rising_hint := clampf(minf(0.0, vertical_speed) * 0.10, -44.0, 0.0)
	var head := -AIR_ACTOR_HEAD + rising_hint
	var floor_line := floor_delta + floor_room
	var fit := view_height / maxf(1.0, floor_line - head + 24.0)
	var progress := smoothstep(28.0, 108.0, floor_delta - BOOTS_Y)
	var comfort := lerpf(ground_zoom, AIR_COMFORT_ZOOM, progress)
	var zoom_target := clampf(minf(comfort, fit), minimum_zoom, ground_zoom)
	var half := view_height / (2.0 * (current_zoom if is_finite(current_zoom) else zoom_target))
	var lowest_center := floor_line - half
	var highest_center := head + half
	var center := clampf(Y_ANCHOR, lowest_center, highest_center) if lowest_center <= highest_center else (head + floor_line) * 0.5
	return Vector2(center, zoom_target)

static func _aerial_look_ahead(view_width: float, selected_zoom: float, plan_x: float, dx: float, lane: float) -> float:
	var left := minf(0.0, dx)
	var right := maxf(0.0, dx)
	if is_finite(lane):
		left = minf(left, lane)
		right = maxf(right, lane)
	var half := view_width / (2.0 * selected_zoom) - AIR_X_EDGE
	var min_center := right - half
	var max_center := left + half
	var center := clampf(plan_x, min_center, max_center) if min_center <= max_center else (left + right) * 0.5
	return clampf(center, -MAX_PAN, MAX_PAN)

func _physics_process(dt: float) -> void:
	var view := get_viewport().get_visible_rect().size
	if view.x < 10.0:
		return
	var dx := INF
	var lane := INF
	var active_warning := false
	var target: Node2D
	var closest := INF
	for foe in get_tree().get_nodes_in_group(&"training_boss"):
		if foe.hp<=0:
			continue
		var distance: float = absf(foe.global_position.x-alise.global_position.x)
		# Only favor a warning that is part of the local fight, not an unseen patrol.
		if foe.forecast_progress()>=0.0 and distance<=570.0:
			distance -= 190.0
		if distance < closest:
			closest = distance
			target = foe
	if is_instance_valid(target):
		dx = target.global_position.x - alise.global_position.x
		if target.has_method(&"forecast_span") and target.forecast_progress()>=0.0:
			var span: Vector2 = target.forecast_span()
			lane = dx+span.y
			active_warning = true
		elif target.mode == target.CHARGE_READY:
			var mark_delta: float = target.charge_finish - target.charge_origin + target.facing*target.CHARGE_RADIUS
			lane = dx + mark_delta
			active_warning = true
		elif target.mode == target.SLAM_READY:
			lane = dx + signf(dx)*float(target.SLAM_RANGE)
			active_warning = true
	var plan := framing(view.x, alise.get_real_velocity().x, alise.intent_axis, alise.state == &"dash", dx, lane)
	var near := is_finite(dx) and absf(dx) <= 580.0
	var floor_delta: float = (target.global_position.y - alise.global_position.y) if is_instance_valid(target) and near else 0.0
	var world_stage := is_instance_valid(world_terrain)
	var route_only := not near and world_stage
	if world_stage:
		floor_delta = world_terrain.landing_deck_world_y() - alise.global_position.y
	var on_floor: bool = alise.is_on_floor()
	# A hero already standing on one of World 1's raised ledges still needs the
	# deck below as context. At deck level or in ordinary combat, retain parity.
	var elevated_route: bool = world_stage and floor_delta > BOOTS_Y + 72.0
	var combat_air: bool = near and (not on_floor or elevated_route) and floor_delta > BOOTS_Y + 12.0
	var route_air: bool = route_only and floor_delta > BOOTS_Y + 12.0 and (not on_floor or floor_delta > BOOTS_Y + 72.0)
	var is_aerial := combat_air or route_air
	# High platforms in World 1 can add a full ledge's height to the double
	# jump during an active fight. Widen progressively only in that case:
	# ground duels, ordinary jumps, and Cathedral keep their authored size.
	var route_fit := 1.0 if route_air else 0.0
	if combat_air and world_stage:
		route_fit = smoothstep(185.0,345.0,floor_delta)
	var air_minimum := lerpf(AIR_MIN_ZOOM,ROUTE_AIR_MIN_ZOOM,route_fit)
	var lower_room := lerpf(AIR_FLOOR_ROOM,ROUTE_FLOOR_ROOM,route_fit)
	var vertical_speed: float = alise.get_real_velocity().y
	var zoom_target := plan.y
	if is_aerial:
		zoom_target = aerial_framing(view.y, plan.y, floor_delta, vertical_speed, INF, air_minimum, lower_room).y
	# Open briskly for ascending Alise, but return gradually to the normal
	# duel view. No writer of `offset` other than existing CombatFX.
	var speed := (14.0 if is_aerial else 9.5) if zoom_target < zoom.x else 4.5
	var next_zoom := lerpf(zoom.x, zoom_target, 1.0 - exp(-dt * speed))
	if world_stage:
		# Very wide windows still cannot expose more than the traversable deck.
		next_zoom = maxf(next_zoom,(view.x+0.01)/float(limit_right-limit_left))
	zoom = Vector2.ONE * next_zoom
	var x := plan.x
	var y := Y_ANCHOR
	if is_aerial:
		y = aerial_framing(view.y, plan.y, floor_delta, vertical_speed, next_zoom, air_minimum, lower_room).x
		if combat_air:
			x = _aerial_look_ahead(view.x, next_zoom, plan.x, dx, lane)
	elif active_warning and near:
		# Retain the published warning composition on the ground.
		var up_lead := clampf(minf(0.0, vertical_speed) * 0.12, -52.0, 0.0)
		var keep_floor := floor_delta - up_lead + 54.0 - view.y / (2.0 * next_zoom)
		y = clampf(maxf(y, keep_floor), Y_ANCHOR, 44.0)
	position.x = lerpf(position.x, x, 1.0 - exp(-dt * (11.0 if active_warning or is_aerial else 8.0)))
	position.y = lerpf(position.y, y, 1.0 - exp(-dt * (23.0 if is_aerial else (17.0 if active_warning else 8.0))))
