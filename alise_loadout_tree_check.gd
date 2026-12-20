extends SceneTree

const PROGRESSION := preload("res://alise_progression.gd")
const PATH := "user://_loadout_tree_check.cfg"
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func expect(valid: bool, why: String) -> void:
	if not valid:
		failures += 1
		printerr("FAIL: ",why)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func verify() -> void:
	# Start with a genuine legacy file: no loadout keys, an earned passive,
	# an old-level XP total, and an already chosen permanent final reward.
	var legacy := ConfigFile.new()
	var xp: int = PROGRESSION.required_total(5)+17
	legacy.set_value("progress","version",1)
	legacy.set_value("progress","xp",xp)
	legacy.set_value("progress","passives",["pulso"])
	legacy.set_value("progress","finale_defeated",true)
	legacy.set_value("progress","finale_reward","escudo")
	expect(legacy.save(PATH)==OK,"legacy fixture writes")
	var progress: Node = root.get_node("Progression")
	progress.load_from(PATH)
	expect(progress.equipped_weapon==0 and progress.active_skills==[0,1,5],"legacy gets default loadout")
	expect(progress.level==5 and progress.total_xp==xp and progress.owned.has(&"pulso") and progress.finale_reward==&"escudo",
		"legacy level, passive and selected reward survive migration")
	expect(progress.unspent_points()==2 and progress.weapon_passive(1)==0,"masteries share old points, nothing spent on migration")
	expect(not progress.equip_weapon(-1) and not progress.equip_weapon(3),"weapons outside the three values are rejected")
	var invalid: Array[int] = [0,0,2]
	expect(not progress.set_active_skills(invalid),"duplicate slots are rejected")
	invalid = [0,1,6]
	expect(not progress.set_active_skills(invalid),"Burst cannot be selected as a basic slot")
	invalid = [0,5]
	expect(not progress.set_active_skills(invalid),"a short loadout is rejected")
	root.size = Vector2i(1560,702)
	root.content_scale_size = Vector2i(1280,720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var campaign: Node = preload("res://world_one_campaign.tscn").instantiate()
	root.add_child(campaign)
	await frames(4)
	campaign.toggle_menu()
	var open_tree: Button = campaign.menu.find_child("OpenAbilityTree",true,false)
	expect(open_tree != null,"main menu tree button exists")
	if open_tree == null:
		quit(1)
		return
	open_tree.pressed.emit()
	await frames(4)
	var panel: Control = campaign.progression_panel
	var tabs: TabContainer = panel.find_child("ProgressionPages",true,false)
	var rifle: Button = panel.find_child("EquipWeapon_1",true,false)
	var magnum: Button = panel.find_child("EquipWeapon_2",true,false)
	var unlocked: Button = panel.find_child("MasterWeapon_1",true,false)
	expect(panel.visible and tabs.current_tab==0 and rifle.is_visible_in_tree(),"tree opens on weapon page")
	var viewport := panel.get_viewport_rect()
	var box := panel.get_global_rect()
	expect(viewport.encloses(box),"tree fits 20:9 gameplay viewport")
	expect(rifle.get_global_rect().size.y>=42.0 and unlocked.get_global_rect().size.y>=40.0,"proper touch targets")
	expect(not unlocked.disabled and not rifle.disabled and not magnum.disabled,"any unbought weapon can equip; mastery can purchase")
	rifle.pressed.emit()
	unlocked.pressed.emit()
	expect(progress.equipped_weapon==1 and progress.weapon_passive(1)==1 and progress.unspent_points()==1,
		"equip is free, unlock consumes exactly one point")
	expect(not progress.unlock_weapon_passive(1) and progress.unspent_points()==1,"repeat cannot consume another point")
	tabs.current_tab = 1
	await frames(2)
	var slot: OptionButton = panel.find_child("ActivePower_2",true,false)
	expect(slot.is_visible_in_tree() and slot.get_global_rect().size.y>=45.0,"loadout visible with large touch selectors")
	expect(slot.is_item_disabled(0) and slot.is_item_disabled(1) and not slot.is_item_disabled(3),"occupied powers disabled per slot")
	slot.select(3)
	slot.item_selected.emit(3)
	expect(progress.active_skills==[0,1,3],"real selector changes just one power")
	tabs.current_tab = 2
	await frames(2)
	var old_passive: Button = panel.find_child("Passive_mira",true,false)
	old_passive.pressed.emit()
	expect(progress.unspent_points()==0 and progress.owned.has(&"mira") and not progress.unlock_weapon_passive(0),
		"general and weapon purchases truly share the same wallet")
	var restored: Node = PROGRESSION.new()
	restored.load_from(PATH)
	expect(restored.equipped_weapon==1 and restored.active_skills==[0,1,3] and restored.weapon_passive(1)==1
		and restored.owned.has(&"pulso") and restored.owned.has(&"mira") and restored.total_xp==xp
		and restored.finale_defeated and restored.finale_reward==&"escudo","reload all new and old fields faithfully")
	restored.free()
	# Invalid new settings may fall back but must never reset the rest.
	var broken := ConfigFile.new()
	broken.load(PATH)
	broken.set_value("loadout","weapon","rifle")
	broken.set_value("loadout","active_skills",[1,1,6])
	broken.save(PATH)
	progress.load_from(PATH)
	expect(progress.equipped_weapon==0 and progress.active_skills==[0,1,5] and progress.weapon_passive(1)==1
		and progress.total_xp==xp and progress.finale_reward==&"escudo","damaged loadout falls back without erasing earned progress")
	campaign.queue_free()
	await frames(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("Weapon tree: legacy migration, three slots, shared points, real controls, 20:9 panel, save/reload.")
	quit(mini(failures,1))
