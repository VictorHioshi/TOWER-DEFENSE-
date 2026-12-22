extends SceneTree
const ENEMY = preload("res://world_one_boss.gd")
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(valid: bool, what: String) -> void:
	if not valid:
		failed = true
		printerr("FAIL: ", what)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func verify() -> void:
	var fx = root.get_node("VFXManager")
	var p = root.get_node("Progression")
	p.load_from("")
	fx.set_visual_profile("fast")
	check(fx.enemy_mesh_cells()==12 and is_equal_approx(fx.decorative_scale(),0.42),"mobile Fast uses independent art budget")
	check(ENEMY._skin_mesh(12).surface_get_array_index_len(0)==864 and ENEMY._skin_mesh().surface_get_array_index_len(0)==3456,
		"shared fast mesh uses 75 percent fewer indices than desktop")
	var world = load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await ticks(48)
	check(world.live_foes.size()==5,"full first wave retained")
	world.set_physics_process(false)
	world.alise.set_physics_process(false)
	for entry in world.live_foes:
		var foe = entry.node
		foe.set_physics_process(false)
		foe.mode = foe.PURSUE
		foe.clock = 0.0
		foe._update_visual(0.0)
		check(foe.picture.mesh == ENEMY._skin_mesh(12),"live enemies choose shared Fast rig")
	world._update_roaming_patrol(0.0)
	var selected = world.shown_patrol_hud
	check(is_instance_valid(selected) and selected.hud.visible,"one actual patrol warning visible")
	var invalidations := [0]
	selected.hud.visibility_changed.connect(func(): invalidations[0]+=1)
	for i in 20:
		world._update_roaming_patrol(0.0)
	check(invalidations[0]==0,"stable HUD is not hidden and shown each physics tick")
	var art = world.arena.get_node("CrimsonArt")
	art._emit(Vector2.ZERO,180,1,art.Ink.SPARK,Color.WHITE,Vector2.RIGHT,0.6,100.0,0.5)
	check(art.particles.size()<=roundi(art.MAX_PARTICLES*0.42) and art.particles.size()>0,"decorative particles retain feedback within mobile budget")
	check(fx.play_vfx(&"energy",Vector2.ZERO),"real energy emitter remains available")
	check(fx._presets[&"energy"][0].node.amount==27,"GPU emitter uses mobile particle amount")
	var before: int = selected.hp
	selected.accept_damage(10)
	check(selected.hp < before,"real damage still works")
	fx.set_visual_profile("hd")
	selected._update_visual(0.0)
	check(selected.picture.mesh == ENEMY._skin_mesh() and fx.decorative_scale()==1.0,"HD recovers full art without reload")
	fx.set_visual_profile("auto")
	selected._update_visual(0.0)
	check(selected.picture.mesh == ENEMY._skin_mesh(18),"Auto keeps middle-detail articulation")
	fx.set_visual_profile("lite")
	check(fx.enemy_mesh_cells()==12 and is_equal_approx(fx.decorative_scale(),0.28),"Lite retains articulation at a lower decoration budget")
	fx.set_visual_profile("hd")
	fx.reset_effects()
	world.queue_free()
	await process_frame
	await process_frame
	if not failed:
		print("Mobile profile: enemy LOD, stable HUD, bounded effects, damage and live HD switch pass.")
	quit(int(failed))
