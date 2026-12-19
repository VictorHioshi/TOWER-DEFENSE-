extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(valid: bool, what: String) -> void:
	if not valid:
		failed = true
		printerr("FAIL: ", what)

func ticks(n: int) -> void:
	for _i in range(n):
		await physics_frame

func verify() -> void:
	var fx = root.get_node("VFXManager")
	var old_scale := Engine.time_scale
	check(not fx.pause_whole_tree, "Drearia must keep a local hitstop")
	var ui := [false]
	create_timer(0.020, true, true, true).timeout.connect(func(): ui[0] = true)
	fx.hitstop(0.10)
	await ticks(3)
	check(ui[0] and fx.is_hitstopped() and not paused, "Hitstop interrupted an independent UI timer")
	await ticks(8)
	check(not fx.is_hitstopped() and old_scale == Engine.time_scale, "Hitstop did not expire")
	var enemy := Sprite2D.new()
	root.add_child(enemy)
	check(fx.flash_enemy(enemy), "Enemy flash failed")
	var first_material := enemy.material
	check(fx.flash_enemy(enemy) and enemy.material == first_material, "A repeated flash allocated a new material")
	check(is_equal_approx(first_material.get_shader_parameter("flash_amount"), 1.0), "Wrong flash uniform")
	await ticks(10)
	check(enemy.material == null, "Flash didn't restore enemy drawing")
	var custom := CanvasItemMaterial.new()
	enemy.material = custom
	check(not fx.flash_enemy(enemy) and enemy.material == custom, "Flash overwrote an existing material")
	var count: int = fx._world.get_child_count(true)
	for i in range(fx.NUMBER_COUNT):
		check(fx.damage_number(Vector2(95,86),maxi(1,i),i%2==0), "Number slot missing")
	check(not fx.damage_number(Vector2.ZERO,17), "Number budget exhausted without dropping")
	check(fx.play_vfx(&"energy",Vector2.ZERO,true) and fx.play_vfx(&"energy",Vector2.ZERO)
		and not fx.play_vfx(&"fire",Vector2.ZERO), "GPU live-particle budget not respected")
	var burst = fx._presets[&"energy"][0].node
	check(burst.emitting and burst.amount == 64 and burst.scale.x < 0 and burst.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
		"GPU emitter restart or Add/material/flip failed")
	check(fx.play_vfx(&"shockwave",Vector2(31,42)) and not fx.play_vfx(&"shockwave",Vector2.ZERO),
		"Shockwave must use one reusable screen buffer")
	check(fx._wave_copy.copy_mode == BackBufferCopy.COPY_MODE_RECT, "Shockwave uses a full screen or no BackBufferCopy")
	await ticks(48)
	check(fx._screen_wave.visible == false and fx._wave_copy.copy_mode == BackBufferCopy.COPY_MODE_DISABLED,
		"Wave failed to stop its buffer copy")
	check(fx.damage_number(Vector2.ONE,17) and fx.play_vfx(&"fire",Vector2.ONE)
		and fx._world.get_child_count(true) == count, "Pools did not reuse the same nodes")
	fx.distortion_enabled = false
	check(fx.play_vfx(&"shockwave",Vector2.ONE) and fx._wave_copy.copy_mode == BackBufferCopy.COPY_MODE_DISABLED,
		"Low preset still copies the framebuffer")
	fx.reset_effects()
	var cam := Camera2D.new()
	root.add_child(cam)
	cam.offset = Vector2(11,8)
	fx.bind_camera(cam)
	fx.shake(9.0,0.15)
	await ticks(3)
	check(not cam.offset.is_equal_approx(Vector2(11,8)), "Shake never moved camera offset")
	await ticks(13)
	check(cam.offset.is_equal_approx(Vector2(11,8)), "Shake drifted away from base camera offset")
	fx.pause_whole_tree = true
	var ui2 := [false]
	create_timer(0.020,true,true,true).timeout.connect(func(): ui2[0] = true)
	fx.hitstop(0.08)
	check(paused, "Standalone mode did not pause the world")
	await ticks(3)
	check(ui2[0] and paused, "Independent UI clock stopped in standalone mode")
	await ticks(8)
	check(not paused, "Owned pause remained after hitstop")
	paused = true
	fx.hitstop(0.04)
	await ticks(7)
	check(paused, "Hitstop released a pause it didn't own")
	paused = false
	fx.pause_whole_tree = false
	print("VFX: local and standalone hitstop, independent UI timer, bounded reusable pools, flash restoration, shake and scoped copy.")
	quit(1 if failed else 0)
