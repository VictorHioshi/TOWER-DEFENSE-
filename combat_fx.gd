extends Node2D
## The fight gets a short local freeze. Camera, input, HUD and FX keep updating.
const FX_GROUP := &"aod_combat_fx"
const TRAIL_LIFE := 0.14
const TRAIL_SAMPLE_DISTANCE := 10.0
const MAX_TRAIL := 12
const MAX_IMPACTS := 5
const SPARK_COUNT := 10
const SHAKE_TIME := 0.19

var hitstop_left := 0.0
var confirmed_hits := 0
var shake_left := 0.0
var shake_strength := 0.0
var shake_direction := 1.0
var shake_amount := 1.0
var camera: Camera2D
var home_offset := Vector2.ZERO
var trail: Array[Dictionary] = []
var impacts: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var previous_dash_at := Vector2.INF
var hit_counter: CanvasLayer
@onready var render_profile: Node = get_node_or_null("/root/VFXManager")

func _ready() -> void:
	add_to_group(FX_GROUP)
	process_physics_priority = -25
	z_index = 3
	rng.randomize()
	hit_counter = preload("res://hit_counter.gd").new()
	add_child(hit_counter)

func set_camera(value: Camera2D) -> void:
	camera = value
	if is_instance_valid(camera):
		home_offset = camera.offset

func is_hitstopped() -> bool:
	return hitstop_left > 0.0

func shot_shake(direction: float, amount: float) -> void:
	if shake_left > 0.08:
		return # Don't replace stronger hit shake with base-fire recoil.
	shake_left = maxf(shake_left, 0.075)
	shake_strength = maxf(shake_strength, amount * 3.4)
	shake_direction = direction

func impact(world_at: Vector2, direction: float, kind: int, damage_to_player: bool = false, steady_ray: bool = false) -> void:
	confirmed_hits += 1
	if damage_to_player:
		hit_counter.clear()
	else:
		hit_counter.register()
	var heavy := kind == 2
	hitstop_left = maxf(hitstop_left, 0.059 if heavy else (0.038 if kind == 0 else 0.025))
	if steady_ray:
		# Keep hitstop and impacts intact. Repeated ray ticks should not
		# knock the entire screen sideways like individual Magnum shots.
		shake_left = maxf(shake_left,0.065)
		if shake_strength < 1.50:
			shake_strength = 1.50
			shake_direction = direction
	else:
		shake_left = SHAKE_TIME if heavy else 0.13
		shake_strength = maxf(shake_strength, 7.0 if heavy else (3.4 if kind == 0 else 2.2))
		shake_direction = direction
	var painter := get_tree().get_first_node_in_group(&"alise_power_fx") if is_inside_tree() else null
	if is_instance_valid(painter):
		painter.strike(world_at,direction,kind)
	var color := Color("#ffa6ab") if damage_to_player else (Color("#ffb561") if heavy else Color("#e8c2ff"))
	var velocities := PackedVector2Array()
	var budget: int = 4 if is_instance_valid(render_profile) and render_profile.mobile_render_level >= 2 else SPARK_COUNT
	var limit: int = 2 if budget < SPARK_COUNT else MAX_IMPACTS
	var local_at := to_local(world_at)
	if steady_ray and budget < SPARK_COUNT and not impacts.is_empty():
		var old: Dictionary = impacts.back()
		if old.get("steady",false) and local_at.distance_squared_to(old.at) < 32.0*32.0:
			old.at = local_at
			old.life = maxf(float(old.life),0.15)
			queue_redraw()
			return
	for i in budget:
		var angle := -PI + TAU * float(i) / float(budget) + rng.randf_range(-0.23, 0.23)
		var velocity := Vector2.from_angle(angle) * rng.randf_range(75.0, 215.0)
		velocities.append(velocity + Vector2(direction * 95.0, -30.0))
	while impacts.size() >= limit:
		impacts.pop_front()
	impacts.append({"at": local_at, "life": 0.27, "color": color, "rays": velocities, "radius": 42.0 if heavy else 30.0, "steady":steady_ray,
		"star": 0.0 if steady_ray else (66.0 if heavy else 44.0), "tilt": rng.randf_range(-0.42,0.42)})
	queue_redraw()

## Confirmed third link of the route: longer freeze, a big star and a camera
## punch. The camera's own smoothing eases the zoom back; offset is untouched.
func finisher(world_at: Vector2, direction: float) -> void:
	hitstop_left = maxf(hitstop_left,0.11)
	shake_left = SHAKE_TIME
	shake_strength = maxf(shake_strength,11.0)
	shake_direction = direction
	if is_instance_valid(camera):
		camera.zoom *= 1.07
	var painter := get_tree().get_first_node_in_group(&"alise_power_fx")
	if is_instance_valid(painter):
		painter.strike(world_at,direction,2,true)
	if not impacts.is_empty():
		var last: Dictionary = impacts.back()
		if last.at.distance_squared_to(to_local(world_at)) < 64.0*64.0:
			last.star = 118.0
			last.radius = 74.0
			last.color = Color("#ff5a55")
	queue_redraw()

func _spike(at: Vector2, angle: float, reach: float, girth: float, tint: Color) -> void:
	if girth < 0.35 or reach < 1.0:
		return # Too thin to triangulate, and invisible anyway.
	var f := Vector2.from_angle(angle)
	var n := f.orthogonal()*girth
	draw_colored_polygon(PackedVector2Array([at-f*reach,at-n,at+f*reach,at+n]),tint)

func precision_contact(enemy: CanvasItem, at: Vector2, direction: float, amount: int, index: int, final: bool, critical: bool = false) -> void:
	if amount <= 0:
		return
	confirmed_hits += 1
	hit_counter.register()
	var presenter := get_node_or_null("/root/VFXManager")
	if is_instance_valid(presenter):
		presenter.flash_enemy(enemy, 1.0 if final else 0.42)
		presenter.reticle_damage_number(at, amount, index, direction, final, critical)
	# Only the confirmed final shot halts the fight. The three light rounds keep their rhythm.
	if final:
		hitstop_left = maxf(hitstop_left, 0.10)
		shake_left = SHAKE_TIME
		shake_strength = maxf(shake_strength, 10.2)
		shake_direction = direction

func dash_sample(world_at: Vector2, direction: float, dashing: bool) -> void:
	if not dashing:
		previous_dash_at = Vector2.INF
		return
	if previous_dash_at != Vector2.INF and previous_dash_at.distance_to(world_at) < TRAIL_SAMPLE_DISTANCE:
		return
	previous_dash_at = world_at
	if trail.size() >= MAX_TRAIL:
		trail.pop_front()
	trail.append({"at": to_local(world_at), "direction": direction, "life": TRAIL_LIFE})
	queue_redraw()

func _physics_process(delta: float) -> void:
	hitstop_left = maxf(0.0, hitstop_left - delta)
	if impacts.is_empty() and trail.is_empty():
		return
	for i in range(impacts.size() - 1, -1, -1):
		impacts[i].life -= delta
		if impacts[i].life <= 0.0:
			impacts.remove_at(i)
	for i in range(trail.size() - 1, -1, -1):
		trail[i].life -= delta
		if trail[i].life <= 0.0:
			trail.remove_at(i)
	queue_redraw()

func _process(delta: float) -> void:
	if shake_left <= 0.0:
		return
	shake_left = maxf(0.0, shake_left - delta)
	if not is_instance_valid(camera):
		if shake_left <= 0.0:
			shake_strength = 0.0
		return
	if shake_left <= 0.0:
		camera.offset = home_offset
		shake_strength = 0.0
		return
	var amplitude := shake_strength * pow(shake_left / SHAKE_TIME, 1.3) * shake_amount
	var elapsed := SHAKE_TIME - shake_left
	var requested := home_offset + Vector2(cos(elapsed * 115.0) * shake_direction, sin(elapsed * 173.0) * 0.55) * amplitude
	camera.offset = camera.fit_shake(requested) if camera.has_method(&"fit_shake") else requested

func _draw() -> void:
	for mark in trail:
		var t: float = mark.life / TRAIL_LIFE
		var at: Vector2 = mark.at + Vector2(0, -10)
		var direction: float = mark.direction
		draw_line(at, at + Vector2(-80.0 * direction, 7.0), Color(0.52, 0.12, 0.44, t * 0.27), 6.5 * t, true)
		draw_line(at + Vector2(0,-5), at + Vector2(-60.0 * direction, -2), Color(0.96, 0.42, 0.69, t * 0.52), 2.5 * t, true)
		draw_line(at + Vector2(0,12), at + Vector2(-44.0 * direction, 14), Color(0.65, 0.53, 1.0, t * 0.33), 2.0 * t, true)
	for spark in impacts:
		var elapsed: float = 0.27 - spark.life
		var t: float = 1.0 - elapsed / 0.27
		var at: Vector2 = spark.at
		var tint: Color = spark.color
		if is_in_group(FX_GROUP) and get_tree().has_group(&"alise_power_fx"):
			continue # Fire plates paint every contact now.
		if elapsed < 0.075:
			var core_alpha := (1.0 - elapsed / 0.075) * 0.88
			draw_circle(at, spark.radius * 0.34 * t, Color(tint, core_alpha * 0.38), true, -1.0, true)
			draw_circle(at, spark.radius * 0.15 * t, Color(1,1,0.94,core_alpha), true, -1.0, true)
		draw_arc(at, lerpf(8.0, spark.radius, 1.0 - t), 0, TAU, 18, Color(tint, t * t * 0.72), 1.6, true)
		var star: float = spark.get("star",0.0)
		if star > 0.0 and elapsed < 0.15:
			# A long slash and a short cross: reads as a hit even on a phone.
			var q := 1.0-elapsed/0.15
			var stretch := lerpf(1.15,0.55,q)
			var tilt: float = spark.tilt
			_spike(at,tilt,star*stretch,star*0.13*q,Color(tint,q*0.80))
			_spike(at,tilt+PI*0.5,star*0.52*stretch,star*0.10*q,Color(tint,q*0.80))
			_spike(at,tilt,star*0.72*stretch,star*0.055*q,Color(1,1,0.95,q))
			_spike(at,tilt+PI*0.5,star*0.34*stretch,star*0.045*q,Color(1,1,0.95,q))
		for velocity: Vector2 in spark.rays:
			var tip := at + velocity * elapsed + Vector2(0, 265.0 * elapsed * elapsed)
			var tail := tip - velocity.normalized() * (4.0 + 15.0 * t)
			draw_line(tail, tip, Color(tint, t * t), lerpf(1.0, 2.7, t), true)
			if t > 0.67:
				draw_circle(tip, 1.5, Color(1,1,0.91,t), true, -1.0, true)
