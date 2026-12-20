extends SceneTree

const STAGE = preload("res://world_one_stage.gd")
const SCENE = preload("res://training.tscn")
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for index in range(1, 5):
		var scene := SCENE.instantiate() as Node2D
		STAGE.install(scene, index)
		root.add_child(scene)
		var terrain := scene.get_node_or_null("WorldOneTerrain")
		var hero := scene.get_node("Alise") as CharacterBody2D
		var camera := hero.get_node("Camera2D") as Camera2D
		scene.get_node("Golem").process_mode = Node.PROCESS_MODE_DISABLED
		_check(terrain != null and terrain.get_node_or_null("Panorama") != null, "stage %d art" % index)
		_check(not scene.get_node("Cathedral").visible and not scene.get_node("Floor/Ground").visible, "stage %d duplicate cathedral" % index)
		if terrain == null:
			quit(1)
			return
		var ledge := terrain.get_node("Ledge1") as StaticBody2D
		var collision := ledge.get_node("Collision") as CollisionShape2D
		_check(collision.one_way_collision and (collision.shape as RectangleShape2D).size.x > 75, "stage %d ledge shape" % index)
		_check(camera.enabled and scene.get_node_or_null("Golem") != null, "stage %d lost inherited play scene" % index)
		hero.position = Vector2(STAGE.fit_stage_x(index,STAGE.EXIT_X), 595)
		hero.velocity = Vector2.ZERO
		await _ticks(30)
		_check(hero.is_on_floor(), "stage %d floor at route exit" % index)
		_check(scene.get_node_or_null("ArenaDetail") == null and scene.get_node_or_null("Floor/PavingRelief") == null,
			"stage %d deferred Cathedral paving must not cover panorama beneath the deck" % index)
		hero.position = Vector2(ledge.position.x, 595)
		hero.velocity = Vector2.ZERO
		await _ticks(20)
		hero.touch_jump = true
		var reached_above := false
		var landed_ledge := false
		for beat in 100:
			await physics_frame
			reached_above = reached_above or hero.position.y < ledge.position.y-8.0
			if beat > 8 and hero.is_on_floor() and hero.position.y < STAGE.FLOOR_Y-40:
				landed_ledge = true
				break
		_check(reached_above and landed_ledge, "stage %d one-way jump through + land" % index)
		var limits := STAGE.playable_bounds(index)
		_check(terrain.get_node("BoundaryL").position.x == limits.x and terrain.get_node("BoundaryR").position.x == limits.y,
			"stage %d uses actual authored limits" % index)
		var width := limits.y-limits.x
		var authored_width := STAGE.RIGHT_BARRIER-STAGE.LEFT_BARRIER
		_check(width < authored_width*0.85 and width > authored_width*0.80 if index == 1 else width == authored_width,
			"only 1-1 trims 15-20%% of its playable width")
		await _check_stops(terrain,hero,index)
		var first: Vector4 = terrain.route[0]
		hero.position = Vector2(first.x,first.y-55.0)
		hero.velocity = Vector2.ZERO
		await _ticks(16)
		await _follow_route(terrain,hero,index)
		await _check_edge_escape(terrain,hero,index)
		await _check_framing(terrain,hero,camera,index)
		print("World 1-%d: 16:9/20:9 framing, all %d ledges, and ground exit checked" % [index,STAGE.LEDGES[index-1].size()])
		scene.queue_free()
		await process_frame
	var original := SCENE.instantiate()
	root.add_child(original)
	await _ticks(6)
	_check(original.get_node("Cathedral").visible and original.get_node("Floor/Ground").visible and original.get_node_or_null("Floor/PavingRelief") != null, "original Cathedral retained its visible deferred paving")
	original.queue_free()
	for msg in failures:
		printerr(msg)
	quit(0 if failures.is_empty() else 1)

func _check_stops(terrain: Node2D, hero, index: int) -> void:
	var limits: Vector2 = terrain.playable_span()
	var deck: Vector2 = terrain.deck_visual_span()
	var segments: Array = terrain.deck_sections()
	var actor_radius := ((hero.get_node("Collision") as CollisionShape2D).shape as CapsuleShape2D).radius
	var left_wall := terrain.get_node("BoundaryL/Collision") as CollisionShape2D
	var right_wall := terrain.get_node("BoundaryR/Collision") as CollisionShape2D
	var summed := 0.0
	for segment: Rect2 in segments:
		_check(segment.position.x >= deck.x and segment.end.x <= deck.y+0.1,"stage %d no deck tile paints beyond either solid wall" % index)
		summed += segment.size.x
	var wall_inner_left := limits.x+(left_wall.shape as RectangleShape2D).size.x*0.5
	var wall_inner_right := limits.y-(right_wall.shape as RectangleShape2D).size.x*0.5
	_check(is_equal_approx(deck.x,wall_inner_left) and is_equal_approx(deck.y,wall_inner_right)
		and is_equal_approx(summed,deck.y-deck.x),"stage %d uninterrupted atlas detaches at both actual wall faces" % index)
	for direction: float in [-1.0,1.0]:
		var edge := deck.x if direction < 0.0 else deck.y
		hero.position = Vector2(edge-direction*126.0, 550)
		hero.velocity = Vector2.ZERO
		await _ticks(15)
		hero.touch_axis = direction
		await _ticks(38)
		_check(hero.is_on_wall() and absf(hero.position.x-(edge-direction*actor_radius))<1.1,
			"stage %d physically stops beside its visibly clipped deck at x=%.1f (direction %.0f)" % [index,edge,direction])
		hero.touch_axis = 0.0
		await _ticks(7)

func _follow_route(terrain: Node, hero, index: int) -> void:
	var route: Array = STAGE.safe_ledges(index)
	var feet_offset := ((hero.get_node("Collision") as CollisionShape2D).shape as CapsuleShape2D).height*0.5
	_check(route.size() == 7, "stage %d clear seven-platform layout" % index)
	var open_clusters := 0
	for i in range(1,route.size()):
		var prev: Vector4 = route[i-1]
		var target: Vector4 = route[i]
		var ledge := terrain.get_node("Ledge%d" % (i+1))
		_check(ledge.get_node("Collision").one_way_collision, "stage %d ledge %d collision" % [index,i+1])
		# Try each real transition in isolation if a prior failed; a failure still
		# fails the suite. Physics, jump input and collision are the normal motor.
		if target.x-prev.x > STAGE.CLUSTER_JUMP_MAX_X:
			open_clusters += 1
			# Walk through the open ground, not an impractical jump across a
			# combat pocket. Start the next cluster from the accessible floor.
			hero.position = Vector2(target.x,STAGE.FLOOR_Y-feet_offset-4.0)
			hero.velocity = Vector2.ZERO
			await _ticks(18)
		elif absf(hero.position.y+feet_offset-prev.y) > 2.0:
			hero.position = Vector2(prev.x,prev.y-feet_offset-5.0)
			hero.velocity = Vector2.ZERO
			await _ticks(18)
		hero.touch_jump = true
		var landed := false
		for beat in range(90):
			var aim: float = target.x - hero.position.x - hero.velocity.x*0.118
			hero.touch_axis = signf(aim) if absf(aim)>13.0 else 0.0
			await physics_frame
			if beat >= 15 and hero.is_on_floor():
				landed = absf(hero.position.y+feet_offset-target.y)<2.0 and absf(hero.position.x-target.x) < target.z*0.51
				break
		hero.touch_axis = 0.0
		_check(landed,"stage %d one-jump link %d→%d (%s at %s)" % [index,i,i+1,hero.position,target])
		if index > 1 and i in [1,floori(route.size()*0.5),route.size()-2]:
			var marker: Vector4 = route[i]
			var seal_location := Vector2(marker.x,marker.y-50.0)
			_check(hero.position.distance_to(seal_location)<48.0,"stage %d jump reaches seal %d" % [index,i])
		await _ticks(7)
	_check(open_clusters == 2,"stage %d two open combat pockets" % index)

func _check_edge_escape(terrain: Node2D, hero, index: int) -> void:
	var collider := hero.get_node("Collision") as CollisionShape2D
	var feet_offset := (collider.shape as CapsuleShape2D).height*0.5
	var limit: int = STAGE.LEDGES[index-1].size()
	var tightest := INF
	var narrow_x := 0.0
	var narrow_y := 0.0
	for i in range(1,limit):
		var left := terrain.get_node("Ledge%d" % i) as StaticBody2D
		var right := terrain.get_node("Ledge%d" % (i+1)) as StaticBody2D
		var lc := left.get_node("Collision") as CollisionShape2D
		var rc := right.get_node("Collision") as CollisionShape2D
		var xl := left.position.x + (lc.shape as RectangleShape2D).size.x*0.5
		var xr := right.position.x - (rc.shape as RectangleShape2D).size.x*0.5
		var throat_x := (xl+xr)*0.5
		if xr-xl < tightest:
			tightest = xr-xl
			narrow_x = throat_x
			narrow_y = maxf(left.position.y,right.position.y)
		# Drop straight into the narrow inter-platform throat, then prove it reaches
		# the floor without dash, teleport, or collision exceptions.
		hero.touch_axis = 0.0
		hero.position = Vector2(throat_x,minf(left.position.y,right.position.y)-feet_offset-30.0)
		hero.velocity = Vector2.ZERO
		await _ticks(50)
		_check(hero.is_on_floor() and absf(hero.position.y+feet_offset-STAGE.FLOOR_Y) < 2.0, "stage %d edge gap %d floor escape (gap %.1f; feet %.1f)" % [index,i,xr-xl,hero.position.y+feet_offset])

	# Each direction travels underneath the narrowest neighboring ledge pair.
	# The real dash action must not snag a tile's decorative / underside profile.
	for direction in [-1.0,1.0]:
		hero.position = Vector2(narrow_x,narrow_y+9.0)
		hero.velocity = Vector2.ZERO
		hero.facing = direction
		hero.air_dashes = 1
		hero.dash_cooldown = 0.0
		hero.touch_dash = true
		await _ticks(17)
		_check((hero.position.x-narrow_x)*direction > 140.0, "stage %d side dash through ledge gap dir %.0f" % [index,direction])
		await _ticks(20)

func _check_framing(terrain: Node2D, hero, camera: Camera2D, index: int) -> void:
	hero.set_physics_process(false)
	var panorama := terrain.get_node("Panorama") as Sprite2D
	var saved_size := root.size
	for resolution in [Vector2i(1280,720),Vector2i(2048,922)]:
		root.size = resolution
		await _ticks(5)
		var visited: Array[Rect2] = []
		var limits := STAGE.playable_bounds(index)
		for focus in [Vector2(limits.x+30.0,560),Vector2(400,365),
				Vector2(STAGE.fit_stage_x(index,1160.0),610),Vector2(STAGE.fit_stage_x(index,2030.0),378),Vector2(limits.y-30.0,560)]:
			hero.position = focus
			hero.reset_physics_interpolation()
			camera.reset_smoothing()
			await _ticks(12)
			await process_frame
			var view := terrain.get_global_transform_with_canvas().affine_inverse() * terrain.get_viewport_rect()
			var texture_size := panorama.texture.get_size()
			var art := Rect2(panorama.position,texture_size*panorama.scale)
			_check(absf(view.size.aspect()-Vector2(resolution).aspect()) < 0.02, "stage %d actual camera aspect %s" % [index,view.size])
			var extension := STAGE.panorama_extension(view,art)
			var actual := art.grow_individual(0.0,extension.x*art.size.y,0.0,extension.y*art.size.y)
			_check(actual.grow(1.0).encloses(view), "stage %d scene texture must fill canvas at %s (%s)" % [index,focus,resolution])
			_check(art.size.y < view.size.y*0.94 and maxf(extension.x,extension.y)<0.11, "stage %d lower scale, narrow art edges" % index)
			_check(terrain.get_node_or_null("Atmosphere") == null, "stage %d should have no flat backdrop extension" % index)
			var span: Vector2 = terrain.deck_visual_span()
			_check(view.position.x >= span.x-0.5 and view.end.x <= span.y+0.5,
				"stage %d world view ends at actual terrain bounds, not exterior (%s outside %s)" % [index,view,span])
			if absf(focus.x-limits.x-30.0) < 0.1:
				_check(absf(view.position.x-span.x)<1.0,"stage %d left edge closes at viewport" % index)
				_check(camera.fit_shake(Vector2(-12.0,4.0)).is_equal_approx(Vector2(0.0,4.0)),
					"stage %d hits do not shake past left edge, vertical feedback retained" % index)
			if absf(focus.x-limits.y+30.0) < 0.1:
				_check(absf(view.end.x-span.y)<1.0,"stage %d right edge closes at viewport" % index)
				_check(camera.fit_shake(Vector2(12.0,4.0)).is_equal_approx(Vector2(0.0,4.0)),
					"stage %d hits do not shake past right edge, vertical feedback retained" % index)
				var touch := terrain.get_parent().get_node("HUD/Touch")
				_check(bool(touch.overlap_mask & (1 << 1)) and touch.action_rect(&"ataque").size == Vector2(98.0,98.0),
					"stage %d overlapping attack overlay fades without changing its touch area" % index)
			_check(is_equal_approx(panorama.scale.x,panorama.scale.y) and panorama.scale.x < 1.4, "stage %d original proportions; no excessive rescale" % index)
			var uv := Rect2((view.position-art.position)/art.size,view.size/art.size)
			visited.append(uv)
		_check(visited.front().position.x < visited[2].position.x and visited.back().end.x > visited[2].end.x, "stage %d still scrolls the backdrop to both cropped ends at %s" % [index,resolution])
		_check(visited[2].position.x < 0.59 and visited[2].end.x > 0.48, "stage %d middle landmarks visible" % index)
	root.size = saved_size
	hero.set_physics_process(true)

func _ticks(count: int) -> void:
	for n in count:
		await physics_frame

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
