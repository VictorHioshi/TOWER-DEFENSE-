extends SceneTree

const CAMPAIGN := preload("res://world_one_campaign.tscn")
const CAMERA := preload("res://alise_focus_camera.gd")
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var profile = root.get_node_or_null("Progression")
	if profile:
		profile.load_from("")
	var world := CAMPAIGN.instantiate()
	root.add_child(world)
	# Defeat the actual last troop before reaching the gate (normal campaign
	# removal/clear calculation, not a synthetic enemy fixture).
	for quota: int in [5,6,9]:
		for wait in range(86):
			if world.live_foes.size() == quota:
				break
			await physics_frame
		_check(world.live_foes.size() == quota,"real complete wave spawned")
		for entry: Dictionary in world.live_foes.duplicate():
			if entry.node.hp > 0:
				entry.node.accept_damage(9999)
		await _ticks(63)
	_check(world.defeated == 20 and world.live_foes.is_empty() and world.gate.unlocked and not world.won,
		"real 1-1 gate open after all 20 troops")
	for aspect: Vector2i in [Vector2i(1280,720),Vector2i(1600,720)]:
		root.size = aspect
		for completed in [false,true]:
			world.won = false
			var hero = world.alise
			var camera: Camera2D = hero.get_node("Camera2D")
			var terrain = world.arena.get_node("WorldOneTerrain")
			var slot: int = terrain.route.size()-(1 if completed else 2)
			var ledge: Vector4 = terrain.route[slot]
			var feet_offset := 50.0
			hero.position = Vector2(ledge.x,ledge.y-feet_offset-4.0)
			hero.velocity = Vector2.ZERO
			hero.reset_physics_interpolation()
			camera.reset_smoothing()
			await _ticks(25)
			_check(hero.is_on_floor() and world.won == completed,"real ledge near gate is grounded before/after auto-clear")
			var start_y: float = hero.position.y
			hero.touch_jump = true
			var highest := start_y
			var floor_margin := INF
			var landing_ledge_margin := INF
			var head_margin := INF
			var count := 0
			for tick in range(110):
				if tick == 23:
					hero.touch_jump = true
				await physics_frame
				if tick < 4 or hero.is_on_floor():
					continue
				var screen := root.get_canvas_transform()
				var pixels := root.get_visible_rect().size
				var main: Vector2 = screen*Vector2(hero.position.x,610.0)
				var landing: Vector2 = screen*Vector2(ledge.x,ledge.y+34.0)
				var head: Vector2 = screen*Vector2(hero.position.x,hero.position.y-63.0)
				floor_margin = minf(floor_margin,pixels.y-main.y)
				landing_ledge_margin = minf(landing_ledge_margin,pixels.y-landing.y)
				head_margin = minf(head_margin,head.y)
				highest = minf(highest,hero.position.y)
				count += 1
			_check(count > 48 and start_y-highest > 200.0,"actual full double jump from exit platform")
			_check(landing_ledge_margin > 42.0 and floor_margin > 15.0 and head_margin > 12.0,
				"1-1 %s completed=%s: stage floor, landing ledge and Alise all stay visible (%.1f / %.1f / %.1f)" %
				[aspect,completed,floor_margin,landing_ledge_margin,head_margin])
			_check(hero.is_on_floor(),"real landing restored on the same platform")
			print("Near gate ",aspect," completed=",completed," visible margins floor=",floor_margin,
				" landing=",landing_ledge_margin," head=",head_margin)
	await _check_live_high_air(world)
	for message in failures:
		printerr(message)
	quit(0 if failures.is_empty() else 1)

## Repeat the toughest platform jumps using real living actors in the boss
## group. Park their AI so camera differences cannot come from a moving foe.
func _check_live_high_air(world: Node) -> void:
	world.set_physics_process(false)
	for index: int in [1,4]:
		for aspect: Vector2i in [Vector2i(1280,720),Vector2i(1600,720)]:
			root.size = aspect
			world.play_map(index)
			var hero = world.alise
			var camera: Camera2D = hero.get_node("Camera2D")
			var terrain = world.arena.get_node("WorldOneTerrain")
			for entry: Dictionary in world.live_foes:
				entry.node.hp = 0
				entry.node.set_physics_process(false)
			world.live_foes.clear()
			var ledge: Vector4 = terrain.route[0]
			for candidate: Vector4 in terrain.route:
				if candidate.y < ledge.y:
					ledge = candidate
			world._spawn_foe({"x":ledge.x+240.0,"variant":0,"hp":500})
			var foe: Node2D = world.live_foes[0].node
			foe.set_physics_process(false)
			hero.position = Vector2(ledge.x,ledge.y-54.0)
			hero.velocity = Vector2.ZERO
			hero.reset_physics_interpolation()
			camera.reset_smoothing()
			await _ticks(29)
			_check(foe.hp == 500 and foe.is_in_group(&"training_boss") and hero.is_on_floor(),"actual living foe and highest ledge ready")
			hero.touch_jump = true
			var floor_margin := INF
			var ledge_margin := INF
			var head_margin := INF
			var min_zoom := camera.zoom.x
			var apex := INF
			for tick in range(105):
				if tick == 23:
					hero.touch_jump = true
				await physics_frame
				if tick<4 or hero.is_on_floor():
					continue
				var canvas := root.get_canvas_transform()
				var pixels := root.get_visible_rect().size
				var floor_point: Vector2 = canvas * Vector2(hero.position.x,terrain.landing_deck_world_y())
				var ledge_point: Vector2 = canvas * Vector2(hero.position.x,ledge.y+34.0)
				var visible_head: Vector2 = canvas * Vector2(hero.position.x,hero.position.y-63.0)
				floor_margin = minf(floor_margin,pixels.y-floor_point.y)
				ledge_margin = minf(ledge_margin,pixels.y-ledge_point.y)
				head_margin = minf(head_margin,visible_head.y)
				min_zoom = minf(min_zoom,camera.zoom.x)
				apex = minf(apex,hero.position.y)
			_check(apex < ledge.y-248.0 and hero.is_on_floor(),"highest platform double jump and real landing while foe survives")
			_check(floor_margin > 19.0 and ledge_margin > 42.0 and head_margin > 13.0,
				"live high-air 1-%d %s, floor/ledge/head %.1f/%.1f/%.1f remain visible" %
				[index,aspect,floor_margin,ledge_margin,head_margin])
			print("Live high-air 1-",index," ",aspect," floor/ledge/head %.1f / %.1f / %.1f; min zoom %.3f" %
				[floor_margin,ledge_margin,head_margin,min_zoom])

func _ticks(total: int) -> void:
	for _n in total:
		await physics_frame

func _check(value: bool,label: String) -> void:
	if not value:
		failures.append(label)
