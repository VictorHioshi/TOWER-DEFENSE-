extends "res://training_boss.gd"
## Regular foes for 1-1 only. Original practice arena retains its independent Golem.
## Source drawings are keyed at render time and articulated procedurally; they are not sprite sheets.

const TEAM_LIFT_DURATION := 1.30
const GROUND_EDGE_CLEARANCE := 35.0
const KEY := preload("res://assets/world1/world_boss_key.gdshader")
const PORTRAITS := [
	preload("res://assets/world1/knight_11.jpg"),
	preload("res://assets/world1/gryphon_11.jpg"),
]
const MATTES := [
	preload("res://assets/world1/knight_11_mask.png"),
	preload("res://assets/world1/gryphon_11_mask.png"),
]
const BACKDROPS := [Vector3(108.0,131.0,146.0)/255.0, Vector3(238.0,238.0,238.0)/255.0]
const BOSS_BODY := 1.42
const KNIGHT := 0
const GRYPHON := 1
const ARMORED := 2
# New independent 1-1 foe. Existing variants retain original IDs and art.
const CENTINELA := 3
const CENTINELA_IDLE := preload("res://assets/world1/centinela/centinela_idle.png")
const CENTINELA_ATTACK := preload("res://assets/world1/centinela/centinela_attack.png")
const CENTINELA_ANCHOR := Vector2(650.0,744.0)
const CENTINELA_SCALE := 0.18
const CENTINELA_WINDUP := 0.86
const CENTINELA_REACH := 108.0
const CENTINELA_RECOVERY := 0.94
const CENTINELA_DAMAGE := 11
const CENTINELA_STRIKE_POSE := 0.28
# Pantera Solar #025 is the second independently authored esbirro.
const PANTERA := 4
const PANTERA_IDLE := preload("res://assets/world1/pantera/pantera_idle.png")
const PANTERA_ATTACK := preload("res://assets/world1/pantera/pantera_attack.png")
const PANTERA_ANCHOR := Vector2(330.0,720.0)
const PANTERA_SCALE := 0.20
const PANTERA_WARNING := 0.66
const PANTERA_LEAP_DURATION := 0.46
const PANTERA_RECOVERY := 0.82
const PANTERA_START_REACH := 154.0
const PANTERA_MAX_TRAVEL := 140.0
const PANTERA_APEX := 54.0
const PANTERA_CLAW_REACH := 39.0
const PANTERA_CLAW_RADIUS := 14.0
const PANTERA_DAMAGE := 10
const PANTERA_INK := Color("#ffc36d")
const ARQUERA := 5
const ARQUERA_IDLE := preload("res://assets/world1/arquera/arquera_idle.png")
const ARQUERA_ATTACK := preload("res://assets/world1/arquera/arquera_attack.png")
const ARQUERA_ANCHOR := Vector2(450,744)
const ARQUERA_SCALE := 0.17
const ARQUERA_WARNING := 0.72
const ARQUERA_RECOVERY := 1.05
const ARQUERA_RANGE := 390.0
const ARQUERA_SPEED := 430.0
const ARQUERA_DAMAGE := 9
const ARQUERA_INK := Color("#b8d9f6")
const SEGADORA := 6
const SEGADORA_IDLE := preload("res://assets/world1/segadora/segadora_idle.png")
const SEGADORA_ATTACK := preload("res://assets/world1/segadora/segadora_attack.png")
const SEGADORA_ANCHOR := Vector2(450,752)
const SEGADORA_SCALE := 0.18
const SEGADORA_ARRIVAL := 0.72
const SEGADORA_WARNING := 0.90
const SEGADORA_REACH := 86.0
const SEGADORA_DAMAGE := 12
const SEGADORA_RECOVERY := 1.13
const SEGADORA_INK := Color("#83e0cd")
const VERDUGO := 7
const VERDUGO_IDLE := preload("res://assets/world1/verdugo/verdugo_idle.png")
const VERDUGO_ATTACK := preload("res://assets/world1/verdugo/verdugo_attack.png")
const VERDUGO_ANCHOR := Vector2(470,760)
const VERDUGO_SCALE := 0.21
const VERDUGO_WARNING := 1.28
const VERDUGO_REACH := 104.0
const VERDUGO_DAMAGE := 23
const VERDUGO_RECOVERY := 1.64
const VERDUGO_INK := Color("#ef84a4")
const SOBERANO := 8
const SOBERANO_IDLE := preload("res://assets/world1/soberano/soberano_idle.png")
const SOBERANO_ATTACK := preload("res://assets/world1/soberano/soberano_attack.png")
const SOBERANO_FURY := preload("res://assets/world1/soberano/soberano_fury.png")
const SOBERANO_ANCHOR := Vector2(450,680)
const SOBERANO_SCALE := 0.27
const SOBERANO_HP := 960
const SOBERANO_AWAKEN := 0.78
const SOBERANO_NORMAL_WARNING := 1.05
const SOBERANO_FURY_WARNING := 0.79
const SOBERANO_NORMAL_REACH := 118.0
const SOBERANO_FURY_REACH := 145.0
const SOBERANO_NORMAL_DAMAGE := 17
const SOBERANO_FURY_DAMAGE := 24
const SOBERANO_NORMAL_RECOVER := 1.32
const SOBERANO_FURY_RECOVER := 1.03
const SOBERANO_INK := Color("#ffd36a")
const VITALITY := [350, 350, 500, 350, 350, 145, 150, 420, SOBERANO_HP]
const ARMOR_INK := Color("#ffa267")
const GUARD_WARNING := 0.83
const GUARD_REACH := 129.0
const GUARD_RECOVERY := 0.99
const ROLE: StringName = &"esbirro"
const ELITE_INK := Color("#ff9eec")
const ELITE_WARNING := 1.02
const ELITE_REACH := 158.0
const ELITE_RECOVERY := 1.17
const LANCE_WARNING := 0.62
const LANCE_RECOVERY := 0.74
const LANCE_RANGE := 101.0
const LANCE_DAMAGE := 8
const DIVE_WARNING := 0.73
const DIVE_DURATION := 0.44
const DIVE_RECOVERY := 0.92
const DIVE_DAMAGE := 9
const GUST_RADIUS := 78.0
const GUST_WINDUP := 0.43
const GUST_DAMAGE := 7
const GRYPHON_PASS_RADIUS := 37.0
const DIVE_LINE_HEIGHT := 22.0
const AIR_INK := Color("#69dcff")
const GOLD_ART := Color("#ffd87e")
const GROUND_LINE_GAP := 99.0
const AIR_LINE_GAP := 125.0
const WAVE_ATTACK_BREATH := 0.42
const BODY_SCALE := 0.84
const ELITE_BODY_SCALE := 0.90
const POWER_WINDUP := 0.67
const POWER_RECOVERY := 0.86
const BLADE_SPEED := 490.0
const FEATHER_SPEED := 420.0
const BLADE_RANGE := 345.0
const FEATHER_RANGE := 390.0
const BLADE_RADIUS := 10.0
const FEATHER_RADIUS := 12.0
var world_variant := KNIGHT
var is_boss := false
var toss_left := 0.0
var toss_total := 1.0
var toss_force := 0.0
var toss_speed := 0.0
enum { STAB, LOW_SWEEP, SHIELD_BASH, RUNE_BLADE }
var attack_style := STAB
var resolved_swings := 0
var air_press := false
static var shared_skin: ArrayMesh
static var shared_skin_lods: Dictionary = {}
var visual_cells := 24
var _visual_redraw_tick := 0
var _visual_previous_mode := -1
var _visual_previous_hp := -1
@onready var render_profile: Node = get_node_or_null("/root/VFXManager")
var picture: MeshInstance2D
var centinela_picture: Sprite2D
var pantera_picture: Sprite2D
var arquera_picture: Sprite2D
var segadora_picture: Sprite2D
var verdugo_picture: Sprite2D
var soberano_picture: Sprite2D
var soberano_awaken_left:=0.0
var soberano_furious_attack:=false
var key_material: ShaderMaterial
var flight_height := 0.0
var team_lift_left := 0.0
var team_lift_marked := false
var roam_min := -420.0
var roam_max := 1890.0
var has_ground_lane := false
var ground_min := -420.0
var ground_max := 1890.0
var wave_health := 350
var approach_speed := 0.0
var elite := false
var wave_participant := false
var arrival_left := 0.0
var wave_order := -1
var air_rank := 0
var last_wave_attack_left := 0.0
var guard_glint := 0.0
var mastery_guard_break := 0.0
var gust_resolved := false
# Projectile data lives on the foe. No particles or transient Nodes for casts.
var _power_aim := Vector2.ZERO
var _power_start := Vector2.ZERO
var _power_position := Vector2.ZERO
var _power_remaining := 0.0
var _power_cooldown := 0.0
var _power_hover := 0.0
var _casting_feather := false
var _power_impact_left := 0.0

func configure_world_variant(variant: int, vitality := 0, special := false) -> void:
	world_variant = clampi(variant,KNIGHT,SOBERANO)
	elite = world_variant==VERDUGO or (special and world_variant == ARMORED)
	soberano_awaken_left=0.0
	soberano_furious_attack=false
	wave_participant = false
	wave_order = -1
	air_rank = 0
	last_wave_attack_left = 0.0
	arrival_left = SEGADORA_ARRIVAL if world_variant==SEGADORA else 0.0
	wave_health = vitality if vitality>0 else VITALITY[world_variant]
	hp = max_health()
	mode = PURSUE
	clock = 0.0
	visual_time = 0.0
	charge_cooldown = 1.08 if world_variant == GRYPHON else 0.0
	charge_origin = position.x
	charge_finish = position.x
	charge_contact = false
	moving = false
	flash = 0.0
	hit_sign = 0.0
	stride = 0.0
	approach_speed = 0.0
	guard_glint = 0.0
	mastery_guard_break = 0.0
	attack_style = STAB
	resolved_swings = 0
	air_press = false
	gust_resolved = false
	_casting_feather = false
	_power_remaining = 0.0
	_power_impact_left = 0.0
	_power_cooldown = 1.25
	flight_height = 86.0 if world_variant == GRYPHON else 0.0
	if is_instance_valid(picture):
		_install_portrait()
		_update_visual(0.0)
		health_bar.max_value = max_health()
		_update_hud()
		queue_redraw()

## Stage bosses are bigger, tougher versions of the lancer and the gryphon.
## Call before adding the actor to the arena.
func crown_as_boss() -> void:
	is_boss = true

func raging() -> bool:
	return is_boss and hp > 0 and hp*2 <= max_health()

func _pace_scale() -> float:
	return 1.35 if raging() else 1.0

func _tempo() -> float:
	return 0.76 if raging() else 1.0

## Which soul Alise takes from this body.
func soul_kind() -> StringName:
	return &"grifo" if world_variant == GRYPHON else &"acorazado" if world_variant == ARMORED else &"lancero"

func soul_picture() -> Array:
	var art := GRYPHON if world_variant==GRYPHON else KNIGHT
	return [PORTRAITS[art],MATTES[art],BACKDROPS[art],world_variant==GRYPHON]

func set_roam_window(min_x: float,max_x: float) -> void:
	roam_min = min_x
	roam_max = maxf(min_x,max_x)
	if not has_ground_lane:
		ground_min = roam_min
		ground_max = roam_max

func set_wave_arrival(slot: int) -> void:
	wave_participant = true
	wave_order = slot
	arrival_left = 0.27+float(slot%4)*0.13
	charge_cooldown += float(slot%4)*0.34 if world_variant==GRYPHON else 0.0

func max_health() -> int:
	return wave_health

func encounter_role() -> StringName:
	if world_variant==SOBERANO: return &"jefe"
	return &"especial" if elite else ROLE

func variant_name() -> String:
	if world_variant==SOBERANO: return "SOBERANO DEL ARCO SOLAR"
	if is_boss: return "GRIFO ALFA" if world_variant == GRYPHON else "CAPITÁN DE MARFIL"
	if world_variant == VERDUGO: return "VERDUGO DEL PUENTE"
	if elite: return "CENTINELA DE MARFIL"
	if world_variant == CENTINELA: return "CENTINELA DEL ALBA"
	if world_variant == PANTERA: return "PANTERA SOLAR"
	if world_variant == ARQUERA: return "ARQUERA DE BRUMA"
	if world_variant == SEGADORA: return "SEGADORA DE CAMPANAS"
	match world_variant:
		GRYPHON: return "GRIFO DE ZAFIRO"
		ARMORED: return "GUARDIA ACORAZADO"
	return "LANCERO DE MARFIL"

func _lance_windup() -> float:
	if world_variant==SOBERANO: return SOBERANO_FURY_WARNING if soberano_furious_attack else SOBERANO_NORMAL_WARNING
	return _style_windup()*_tempo()

func _style_windup() -> float:
	if world_variant==VERDUGO: return VERDUGO_WARNING
	if world_variant == SEGADORA: return SEGADORA_WARNING
	if world_variant == ARQUERA: return ARQUERA_WARNING
	if world_variant == CENTINELA:
		return CENTINELA_WINDUP
	if attack_style == RUNE_BLADE:
		return POWER_WINDUP
	if attack_style == SHIELD_BASH:
		return 0.52
	if attack_style == LOW_SWEEP:
		return 0.72
	return ELITE_WARNING if elite else GUARD_WARNING if world_variant==ARMORED else LANCE_WARNING

func _lance_reach() -> float:
	if world_variant==SOBERANO: return SOBERANO_FURY_REACH if soberano_furious_attack else SOBERANO_NORMAL_REACH
	return _style_reach()*(1.22 if is_boss else 1.0)

func _style_reach() -> float:
	if world_variant==VERDUGO: return VERDUGO_REACH
	if world_variant == SEGADORA: return SEGADORA_REACH
	if world_variant == PANTERA:
		return PANTERA_START_REACH
	if world_variant == CENTINELA:
		return CENTINELA_REACH
	if attack_style == SHIELD_BASH:
		return 78.0
	if attack_style == LOW_SWEEP:
		return 123.0
	return ELITE_REACH if elite else GUARD_REACH if world_variant==ARMORED else LANCE_RANGE

func choose_ground_attack(distance: float,closing_speed: float,crouched: bool) -> int:
	if elite or world_variant == CENTINELA:
		return STAB
	if world_variant == ARMORED:
		return SHIELD_BASH if distance < 63.0 else STAB
	elif crouched or closing_speed > 130.0 or (resolved_swings>0 and resolved_swings%3==2):
		return LOW_SWEEP
	return STAB

func _attack_damage() -> int:
	return roundi(_style_damage()*(1.5 if is_boss else 1.0))

func _style_damage() -> int:
	if world_variant == CENTINELA:
		return CENTINELA_DAMAGE
	if attack_style == SHIELD_BASH:
		return 10
	if attack_style == LOW_SWEEP:
		return 9
	return 17 if elite else 13 if world_variant==ARMORED else LANCE_DAMAGE

func _can_gust() -> bool:
	return not _casting_feather and (air_press or empowered_dive())
func armor_protecting() -> bool:
	return world_variant in [ARMORED,CENTINELA] and hp>0 and mode!=SLAM_RECOVER and mastery_guard_break <= 0.0

func check_mastery_magnum_opening() -> bool:
	return world_variant==ARMORED and hp>0 and mode==SLAM_RECOVER and mastery_guard_break <= 0.0

func break_armor_from_opening() -> void:
	if check_mastery_magnum_opening():
		mastery_guard_break = 1.5
		queue_redraw()

# All damage paths (including burn) respect the phase threshold. A lethal
# hit cannot skip the original fury pose and its brief transformation.
func _deduct_health(damage:int)->bool:
	if world_variant!=SOBERANO:
		return super._deduct_health(damage)
	if hp<=0 or damage<=0 or soberano_awaken_left>0.0: return false
	var threshold:=ceili(max_health()*0.5)
	if hp>threshold and hp-damage<=threshold:
		hp=threshold
		soberano_awaken_left=SOBERANO_AWAKEN
		mode=PURSUE
		clock=0.0
		approach_speed=0.0
		moving=false
		_update_visual(0.0)
		_update_hud()
		queue_redraw()
		return true
	return super._deduct_health(damage)

func _damage_from(damage: int, from_x: float) -> bool:
	if armor_protecting() and damage>0 and (from_x-global_position.x)*facing >= 0.0:
		guard_glint = 0.17
		return super.accept_damage(maxi(1,roundi(float(damage)*0.55)))
	return super.accept_damage(damage)

func accept_damage(damage: int) -> bool:
	return _damage_from(damage,player.global_position.x)

func empowered_dive() -> bool:
	return world_variant==GRYPHON and max_health()>=500

func _ready() -> void:
	super._ready()
	has_ground_lane = get_parent().has_node("WorldOneTerrain")
	if has_ground_lane:
		# The ledges are one-way floor caps for Alise; the lancer stays on the
		# continuous ground lane and may follow her past its original spawn window.
		var bounds: Vector2 = get_parent().get_node("WorldOneTerrain").playable_span()
		ground_min = bounds.x + GROUND_EDGE_CLEARANCE
		ground_max = bounds.y - GROUND_EDGE_CLEARANCE
	hp = max_health()
	health_bar.max_value = max_health()
	health_bar.hide() # Esbirros use an unobtrusive world-space health pip.
	_update_hud()
	picture = MeshInstance2D.new()
	visual_cells = render_profile.enemy_mesh_cells() if is_instance_valid(render_profile) else 24
	picture.mesh = _skin_mesh(visual_cells)
	picture.name = "BossIllustration"
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	key_material = ShaderMaterial.new()
	key_material.shader = KEY
	picture.material = key_material
	add_child(picture)
	_install_portrait()
	_update_visual(0.0)

static func _skin_mesh(cells: int = 24) -> ArrayMesh:
	cells = clampi(cells,12,24)
	if cells == 24 and shared_skin != null:
		return shared_skin
	if shared_skin_lods.has(cells):
		return shared_skin_lods[cells]
	# Shared topology; lower detail keeps the same shader and UVs, the
	# articulation parameters and hitboxes are not tied to this grid.
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for y in range(cells+1):
		for x in range(cells+1):
			var uv := Vector2(x,y)/float(cells)
			uvs.append(uv)
			verts.append((uv-Vector2.ONE*0.5)*1024.0)
	for y in cells:
		for x in cells:
			var base := y*(cells+1)+x
			indices.append_array(PackedInt32Array([base,base+1,base+cells+1,base+1,base+cells+2,base+cells+1]))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = verts
	data[Mesh.ARRAY_TEX_UV] = uvs
	data[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	shared_skin_lods[cells] = mesh
	if cells == 24:
		shared_skin = mesh
	return mesh

func _request_visual_redraw() -> void:
	_visual_redraw_tick += 1
	var light: bool = is_instance_valid(render_profile) and render_profile.mobile_render_level > 0
	var critical := mode != PURSUE or team_lift_left > 0.0 or guard_glint > 0.0 or mastery_guard_break > 0.0 or _power_remaining > 0.0 or _power_impact_left > 0.0
	if not light or critical or mode != _visual_previous_mode or hp != _visual_previous_hp or _visual_redraw_tick % 2 == 0:
		queue_redraw()
		_visual_previous_mode = mode
		_visual_previous_hp = hp


func _install_portrait() -> void:
	if is_instance_valid(soberano_picture): soberano_picture.hide()
	if world_variant==SOBERANO:
		picture.hide()
		if is_instance_valid(verdugo_picture): verdugo_picture.hide()
		if is_instance_valid(segadora_picture): segadora_picture.hide()
		if is_instance_valid(arquera_picture): arquera_picture.hide()
		if is_instance_valid(pantera_picture): pantera_picture.hide()
		if is_instance_valid(centinela_picture): centinela_picture.hide()
		if not is_instance_valid(soberano_picture):
			soberano_picture=Sprite2D.new()
			soberano_picture.name="SoberanoDelArcoSolar"
			soberano_picture.centered=false
			soberano_picture.offset=-SOBERANO_ANCHOR
			soberano_picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(soberano_picture)
		soberano_picture.texture=SOBERANO_IDLE
		soberano_picture.show()
		return
	if is_instance_valid(verdugo_picture): verdugo_picture.hide()
	if world_variant==VERDUGO:
		picture.hide()
		if is_instance_valid(segadora_picture): segadora_picture.hide()
		if is_instance_valid(arquera_picture): arquera_picture.hide()
		if is_instance_valid(pantera_picture): pantera_picture.hide()
		if is_instance_valid(centinela_picture): centinela_picture.hide()
		if not is_instance_valid(verdugo_picture):
			verdugo_picture=Sprite2D.new()
			verdugo_picture.name="VerdugoDelPuente"
			verdugo_picture.centered=false
			verdugo_picture.offset=-VERDUGO_ANCHOR
			verdugo_picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(verdugo_picture)
		verdugo_picture.texture=VERDUGO_IDLE
		verdugo_picture.show()
		return
	if is_instance_valid(segadora_picture): segadora_picture.hide()
	if world_variant == SEGADORA:
		picture.hide()
		if is_instance_valid(arquera_picture): arquera_picture.hide()
		if is_instance_valid(pantera_picture): pantera_picture.hide()
		if is_instance_valid(centinela_picture): centinela_picture.hide()
		if not is_instance_valid(segadora_picture):
			segadora_picture = Sprite2D.new()
			segadora_picture.name = "SegadoraDeCampanas"
			segadora_picture.centered = false
			segadora_picture.offset = -SEGADORA_ANCHOR
			segadora_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(segadora_picture)
		segadora_picture.texture=SEGADORA_IDLE
		segadora_picture.show()
		return
	if is_instance_valid(arquera_picture): arquera_picture.hide()
	if world_variant == ARQUERA:
		picture.hide()
		if is_instance_valid(pantera_picture): pantera_picture.hide()
		if is_instance_valid(centinela_picture): centinela_picture.hide()
		if not is_instance_valid(arquera_picture):
			arquera_picture = Sprite2D.new()
			arquera_picture.name = "ArqueraDeBruma"
			arquera_picture.centered = false
			arquera_picture.offset = -ARQUERA_ANCHOR
			arquera_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(arquera_picture)
		arquera_picture.texture = ARQUERA_IDLE
		arquera_picture.show()
		return
	if is_instance_valid(pantera_picture):
		pantera_picture.hide()
	if world_variant == PANTERA:
		picture.hide()
		if is_instance_valid(centinela_picture):
			centinela_picture.hide()
		if not is_instance_valid(pantera_picture):
			pantera_picture = Sprite2D.new()
			pantera_picture.name = "PanteraSolar"
			pantera_picture.centered = false
			pantera_picture.offset = -PANTERA_ANCHOR
			pantera_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(pantera_picture)
		pantera_picture.texture = PANTERA_IDLE
		pantera_picture.show()
		return
	if world_variant == CENTINELA:
		picture.hide()
		if not is_instance_valid(centinela_picture):
			centinela_picture = Sprite2D.new()
			centinela_picture.name = "CentinelaDelAlba"
			centinela_picture.centered = false
			centinela_picture.offset = -CENTINELA_ANCHOR
			centinela_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(centinela_picture)
		centinela_picture.texture = CENTINELA_IDLE
		centinela_picture.show()
		return
	picture.show()
	if is_instance_valid(centinela_picture):
		centinela_picture.hide()
	var art_index := GRYPHON if world_variant==GRYPHON else KNIGHT
	picture.texture = PORTRAITS[art_index]
	key_material.set_shader_parameter("is_gryphon",world_variant==GRYPHON)
	key_material.set_shader_parameter("backdrop", BACKDROPS[art_index])
	key_material.set_shader_parameter("silhouette",MATTES[art_index])

func can_receive_team_lift() -> bool:
	return world_variant==KNIGHT and hp>0 and not elite and team_lift_left<=0.0 and arrival_left<=0.0 and mode in [PURSUE,SLAM_RECOVER,CHARGE_RECOVER]

func begin_team_lift() -> bool:
	if not can_receive_team_lift():
		return false
	team_lift_left = TEAM_LIFT_DURATION
	team_lift_marked = false
	mode = SLAM_RECOVER
	clock = 0.0
	moving = false
	queue_redraw()
	return true

func team_height() -> float:
	if toss_left > 0.0:
		return 96.0*toss_force*sin(clampf(1.0-toss_left/toss_total,0.0,1.0)*PI)
	if team_lift_left <= 0.0:
		return 0.0
	var progress := clampf(1.0-team_lift_left/TEAM_LIFT_DURATION,0.0,1.0)
	return 72.0*sin(progress*PI)

func _physics_process(dt: float) -> void:
	# Campaign controller advances after defeat; don't auto-respawn the practice boss.
	if hp <= 0:
		if world_variant == PANTERA:
			flight_height = move_toward(flight_height,0.0,dt*260.0)
		team_lift_left = maxf(0.0,team_lift_left-dt)
		_power_remaining = 0.0
		_power_impact_left = 0.0
		clock += dt
		flash = maxf(0.0,flash-dt)
		_update_hud()
		_update_visual(dt)
		_request_visual_redraw()
		return
	if not is_instance_valid(combat_fx):
		combat_fx = get_tree().get_first_node_in_group(&"aod_combat_fx")
	if combat_fx != null and combat_fx.is_hitstopped():
		return
	clock += dt
	last_wave_attack_left = maxf(0.0,last_wave_attack_left-dt)
	_power_cooldown = maxf(0.0,_power_cooldown-dt)
	_step_power(dt)
	visual_time += dt
	flash = maxf(0.0,flash-dt)
	charge_cooldown = maxf(0.0,charge_cooldown-dt)
	guard_glint = maxf(0.0,guard_glint-dt)
	mastery_guard_break = maxf(0.0,mastery_guard_break-dt)
	moving = false
	if team_lift_left > 0.0:
		team_lift_left = maxf(0.0,team_lift_left-dt)
		if team_lift_left <= 0.0:
			team_lift_marked = false
			clock = 0.0
		_update_visual(dt)
		_update_hud()
		_request_visual_redraw()
		return
	if toss_left > 0.0:
		toss_left = maxf(0.0,toss_left-dt)
		position.x = clampf(position.x+toss_speed*dt,ground_min if world_variant!=GRYPHON else roam_min,ground_max if world_variant!=GRYPHON else roam_max)
		toss_speed = move_toward(toss_speed,0.0,dt*220.0)
		_update_hud()
		_update_visual(dt)
		_request_visual_redraw()
		return
	if arrival_left > 0.0:
		arrival_left = maxf(0.0,arrival_left-dt)
		if world_variant==SEGADORA: _update_hud()
		_update_visual(dt)
		_request_visual_redraw()
		return
	var dx: float = player.global_position.x-global_position.x
	if world_variant==SOBERANO:
		_soberano_step(dt,dx)
	elif world_variant==VERDUGO:
		_verdugo_step(dt,dx)
	elif world_variant == SEGADORA:
		_segadora_step(dt,dx)
	elif world_variant == ARQUERA:
		_arquera_step(dt,dx)
	elif world_variant == PANTERA:
		_pantera_step(dt,dx)
	elif world_variant != GRYPHON:
		_lancer_step(dt,dx)
	else:
		_gryphon_step(dt,dx)
	_update_hud()
	_update_visual(dt)
	_request_visual_redraw()

func aim_point() -> Vector2:
	var body := projectile_hitbox()
	return body.get_center()

func _body_art_scale() -> float:
	var size := ELITE_BODY_SCALE if elite else BODY_SCALE
	return size*(BOSS_BODY if is_boss else 1.0)

func _power_distance() -> float:
	if world_variant == ARQUERA: return ARQUERA_RANGE
	return FEATHER_RANGE if world_variant == GRYPHON else BLADE_RANGE

func _power_color() -> Color:
	if world_variant == ARQUERA: return ARQUERA_INK
	return AIR_INK if world_variant == GRYPHON else ELITE_INK if elite else ARMOR_INK if world_variant == ARMORED else GOLD_ART

func _prepare_power() -> void:
	var air := world_variant == GRYPHON
	_power_hover = flight_height
	_power_start = Vector2(facing*(34.0 if air else 47.0),-45.0-flight_height)
	_power_aim = (_player_capsule_center() - (global_position + _power_start)).normalized() if air else Vector2(facing,0.0)
	if _power_aim.length_squared() < 0.9:
		_power_aim = Vector2(facing,0.0)
	if world_variant == ARQUERA:
		# Bow grip from the original released pose, not from the body center.
		_power_start = Vector2(facing*33.0,-79.0)
		_power_aim = (_player_capsule_center()-(global_position+_power_start)).normalized()
		if _power_aim.length_squared()<0.9: _power_aim=Vector2(facing,0)
	clock = 0.0

func _player_capsule_center() -> Vector2:
	if is_instance_valid(player.body_collider):
		return player.body_collider.global_position
	return player.global_position

func _release_power() -> void:
	_power_position = global_position+_power_start
	_power_remaining = _power_distance()
	_power_cooldown = 2.3 if world_variant==ARQUERA else 2.6 if raging() else 4.3

func _step_power(dt: float) -> void:
	_power_impact_left = maxf(0.0,_power_impact_left-dt)
	if _power_remaining <= 0.0:
		return
	var air := world_variant == GRYPHON
	var distance := minf(_power_remaining,dt*(ARQUERA_SPEED if world_variant==ARQUERA else FEATHER_SPEED if air else BLADE_SPEED))
	var from := _power_position
	var next := from+_power_aim*distance
	var radius := 5.0 if world_variant==ARQUERA else FEATHER_RADIUS if air else BLADE_RADIUS
	# Test the traversed segment against the actual standing/crouched capsule.
	# A dodging player is handled by receive_hit; contact still consumes the shot.
	var collider: CollisionShape2D = player.body_collider
	if is_instance_valid(collider) and collider.shape is CapsuleShape2D:
		var capsule := collider.shape as CapsuleShape2D
		var spine := Vector2(0.0,maxf(0.0,capsule.height*0.5-capsule.radius))
		var center := collider.global_position
		var nearest := Geometry2D.get_closest_points_between_segments(from,next,center-spine,center+spine)
		if nearest[0].distance_squared_to(nearest[1]) <= pow(capsule.radius+radius,2.0):
			_power_position = nearest[0]
			_power_remaining = 0.0
			_power_impact_left = 0.15
			player.receive_hit(ARQUERA_DAMAGE if world_variant==ARQUERA else 9 if air else 12 if elite else 10 if world_variant == ARMORED else 8,from)
			return
	_power_position = next
	_power_remaining -= distance

## Thrown by a power: airborne, helpless and pushed back. Bosses only flinch.
func toss(force: float, direction: float) -> void:
	if hp <= 0 or is_boss or elite or team_lift_left > 0.0 or arrival_left > 0.0:
		return
	if world_variant == PANTERA:
		flight_height = 0.0
	toss_total = 0.38+0.34*force
	toss_left = toss_total
	toss_force = force
	toss_speed = direction*150.0*force
	mode = PURSUE
	clock = 0.0
	approach_speed = 0.0
	_casting_feather = false
	air_press = false

func deflect_power(center: Vector2, radius: float) -> void:
	if _power_remaining > 0.0 and _power_position.distance_to(center) <= radius:
		_power_remaining = 0.0
		_power_impact_left = 0.15

func _has_attack_slot() -> bool:
	if wave_participant and last_wave_attack_left > 0.0:
		return false
	for peer in get_tree().get_nodes_in_group(&"training_boss"):
		if peer == self or peer.get_parent() != get_parent() or peer.hp<=0 or not peer.has_method(&"encounter_role"):
			continue
		if peer.forecast_progress()>=0.0 or peer.mode==CHARGE or (peer.mode==SLAM_RECOVER and peer.clock<0.28):
			return false
		# Do not announce another attack while an earlier projectile is
		# still crossing the lane, or immediately on its impact.
		if wave_participant and peer.wave_participant and (peer._power_remaining>0.0 or peer.last_wave_attack_left>0.78):
			return false
	return true

func _wave_after_attack() -> void:
	if wave_participant:
		last_wave_attack_left = 0.78 + WAVE_ATTACK_BREATH

func _formation_slot(dx: float, air: bool) -> Vector2i:
	var rank := 0
	var count := 1
	var side := -1.0 if dx > 0.0 else 1.0
	for peer in get_tree().get_nodes_in_group(&"training_boss"):
		if peer == self or peer.get_parent()!=get_parent() or peer.hp<=0 or not peer.has_method(&"encounter_role"):
			continue
		if not peer.wave_participant or (peer.world_variant==GRYPHON)!=air:
			continue
		var ahead: float = (global_position.x-peer.global_position.x)*side
		var peer_side: float = (peer.global_position.x-player.global_position.x)*side
		if peer_side >= 0.0:
			count += 1
			if ahead>0.05 or (absf(ahead)<=0.05 and peer.wave_order<wave_order):
				rank += 1
	return Vector2i(rank,count)

func _move_wave_slot(dt: float, dx: float, slot: Vector2i, air: bool, pace: float) -> void:
	var side := -1.0 if dx > 0.0 else 1.0
	var inner := 133.0 if air else _lance_reach()*0.68
	var preferred_gap := AIR_LINE_GAP if air else GROUND_LINE_GAP
	var bounds := Vector2(roam_min,roam_max) if air else Vector2(ground_min,ground_max)
	var room: float = (bounds.y-player.global_position.x) if side>0.0 else (player.global_position.x-bounds.x)
	# Share scarce wall-side space among all slots rather than funneling
	# the last two into one position.
	var reachable := maxf(0.0,room)
	var tail := maxi(0,slot.y-1)
	var first := minf(inner,reachable/(1.0+float(tail)*0.29))
	var gap := minf(preferred_gap,(reachable-first)/float(maxi(1,tail)))
	var resting := clampf(player.global_position.x+side*(first+float(slot.x)*gap),bounds.x,bounds.y)
	if slot.x > 0 and absf(resting-position.x)>1.0:
		# Do not walk through the unit in front of this slot. This also
		# decongests fixed spawn points as they march into formation.
		for peer in get_tree().get_nodes_in_group(&"training_boss"):
			if peer == self or peer.get_parent()!=get_parent() or peer.hp<=0 or not peer.has_method(&"encounter_role"):
				continue
			if not peer.wave_participant or (peer.world_variant==GRYPHON)!=air:
				continue
			var offset: float = (position.x-peer.position.x)*side
			if offset>=0.0 and offset<gap and (peer.position.x-player.position.x)*side>=0.0:
				resting = clampf(player.global_position.x + side*maxf((resting-player.global_position.x)*side,(peer.position.x-player.global_position.x)*side+gap),bounds.x,bounds.y)
	var delta_x := resting-position.x
	var desired := clampf(delta_x*4.7,-pace,pace)
	var before := position.x
	approach_speed = move_toward(approach_speed,desired,dt*(410.0 if air else 510.0))
	position.x = clampf(position.x+approach_speed*dt,bounds.x,bounds.y)
	var travelled := absf(position.x-before)
	moving = travelled>0.025
	if not air:
		stride = fposmod(stride+travelled/55.0,1.0)

# Ranged fighter keeps distance and never changes aim after the warning.
func _arquera_step(dt: float, dx: float) -> void:
	match mode:
		PURSUE:
			facing = signf(dx) if absf(dx)>1.0 else facing
			var gap := absf(dx)
			var behind := position.x-ground_min if facing>0 else ground_max-position.x
			var desired := 0.0
			if gap<155.0 and behind>2.0:
				desired=-facing*138.0
			elif gap>290.0:
				desired=facing*102.0
			elif _power_cooldown<=0.0 and _power_remaining<=0.0 and _has_attack_slot() and global_position.distance_to(_player_capsule_center())<ARQUERA_RANGE:
				approach_speed=0.0
				attack_style=RUNE_BLADE
				_prepare_power()
				mode=SLAM_READY
				return
			approach_speed=move_toward(approach_speed,desired,dt*580.0)
			var before := position.x
			position.x=clampf(position.x+approach_speed*dt,ground_min,ground_max)
			moving=absf(position.x-before)>0.01
		SLAM_READY:
			if clock>=ARQUERA_WARNING:
				_release_power()
				resolved_swings+=1
				_wave_after_attack()
				mode=SLAM_RECOVER
				clock=0.0
		SLAM_RECOVER:
			if clock>=ARQUERA_RECOVERY:
				mode=PURSUE
				clock=0.0
				attack_style=STAB

# A warned ambush followed by a committed low sweep. No inherited rune,
# shield, or tracking of the player after the direction is locked.
# The elite telegraphs the sword above its head, then commits to one
# heavy frontal strike. Direction is locked for the entire windup.
# Cast a committed two-blade arc. Furia changes the next attack's stats;
# the warning, marked reach and strike use the same locked phase.
func _soberano_step(dt:float,dx:float)->void:
	if soberano_awaken_left>0.0:
		soberano_awaken_left=maxf(0.0,soberano_awaken_left-dt)
		return
	match mode:
		PURSUE:
			facing=signf(dx) if absf(dx)>1.0 else facing
			var reach:=SOBERANO_FURY_REACH if raging() else SOBERANO_NORMAL_REACH
			if absf(dx)<=reach*0.82 and _in_lance_height() and _has_attack_slot():
				soberano_furious_attack=raging()
				approach_speed=0.0
				mode=SLAM_READY
				clock=0.0
			else:
				var desired:=facing*(136.0 if raging() else 92.0) if absf(dx)>reach*0.75 else 0.0
				approach_speed=move_toward(approach_speed,desired,dt*530.0)
				var before:=position.x
				position.x=clampf(position.x+approach_speed*dt,ground_min,ground_max)
				moving=absf(position.x-before)>0.01
		SLAM_READY:
			if clock>=_lance_windup():
				var along:=dx*facing
				if along>=-14.0 and along<=_lance_reach() and _in_lance_height():
					player.receive_hit(SOBERANO_FURY_DAMAGE if soberano_furious_attack else SOBERANO_NORMAL_DAMAGE,global_position+Vector2(facing*50,-48))
				resolved_swings+=1
				mode=SLAM_RECOVER
				clock=0.0
		SLAM_RECOVER:
			if clock>=(SOBERANO_FURY_RECOVER if soberano_furious_attack else SOBERANO_NORMAL_RECOVER):
				mode=PURSUE
				clock=0.0

func _verdugo_step(dt:float,dx:float)->void:
	match mode:
		PURSUE:
			facing=signf(dx) if absf(dx)>1.0 else facing
			if absf(dx)<=VERDUGO_REACH*0.82 and _in_lance_height() and _has_attack_slot():
				approach_speed=0.0
				mode=SLAM_READY
				clock=0.0
			else:
				var desired:=facing*74.0 if absf(dx)>VERDUGO_REACH*0.75 else 0.0
				approach_speed=move_toward(approach_speed,desired,dt*380.0)
				var before:=position.x
				position.x=clampf(position.x+approach_speed*dt,ground_min,ground_max)
				moving=absf(position.x-before)>0.01
		SLAM_READY:
			if clock>=VERDUGO_WARNING:
				var along:=dx*facing
				if along>=-12.0 and along<=VERDUGO_REACH and _in_lance_height():
					player.receive_hit(VERDUGO_DAMAGE,global_position+Vector2(facing*45,-48))
				resolved_swings+=1
				mode=SLAM_RECOVER
				clock=0.0
				_wave_after_attack()
		SLAM_RECOVER:
			if clock>=VERDUGO_RECOVERY:
				mode=PURSUE
				clock=0.0

func _segadora_step(dt:float,dx:float)->void:
	match mode:
		PURSUE:
			facing=signf(dx) if absf(dx)>1.0 else facing
			if absf(dx)<=SEGADORA_REACH*0.86 and _in_lance_height() and _has_attack_slot():
				approach_speed=0.0
				attack_style=LOW_SWEEP
				mode=SLAM_READY
				clock=0.0
			else:
				var desired:=facing*132.0 if absf(dx)>SEGADORA_REACH*0.74 else 0.0
				approach_speed=move_toward(approach_speed,desired,dt*630.0)
				var before:=position.x
				position.x=clampf(position.x+approach_speed*dt,ground_min,ground_max)
				moving=absf(position.x-before)>0.01
		SLAM_READY:
			if clock>=SEGADORA_WARNING:
				var along:=dx*facing
				if along>=-14.0 and along<=SEGADORA_REACH and _in_lance_height():
					player.receive_hit(SEGADORA_DAMAGE,global_position+Vector2(facing*30,-42))
				resolved_swings+=1
				_wave_after_attack()
				mode=SLAM_RECOVER
				clock=0.0
		SLAM_RECOVER:
			if clock>=SEGADORA_RECOVERY:
				mode=PURSUE
				clock=0.0

func _lancer_step(dt: float, dx: float) -> void:
	match mode:
		PURSUE:
			facing = signf(dx) if absf(dx)>1.0 else facing
			if world_variant != CENTINELA and _power_cooldown <= 0.0 and _power_remaining <= 0.0 and absf(dx)>=164.0 and absf(dx)<=312.0 and _in_lance_height() and _has_attack_slot():
				approach_speed = 0.0
				attack_style = RUNE_BLADE
				_prepare_power()
				mode = SLAM_READY
			elif wave_participant:
				var slot := _formation_slot(dx,false)
				var stance := choose_ground_attack(absf(dx),-player.get_real_velocity().x*facing,player.is_crouching)
				var reach := 78.0 if stance==SHIELD_BASH else 123.0 if stance==LOW_SWEEP else _lance_reach()
				var backs_to_wall := (dx>=0.0 and position.x-ground_min<2.0) or (dx<0.0 and ground_max-position.x<2.0)
				var has_room := absf(dx)>=minf(56.0,reach*0.54) or backs_to_wall
				if slot.x==0 and has_room and absf(dx)<=reach*0.82 and _in_lance_height() and _has_attack_slot():
					approach_speed = 0.0
					attack_style = stance
					mode = SLAM_READY
					clock = 0.0
				else:
					_move_wave_slot(dt,dx,slot,false,(95.0 if world_variant in [ARMORED,CENTINELA] else 116.0)*_pace_scale())
			elif absf(dx)>_lance_reach()*0.76:
				var pace := (79.0 if world_variant in [ARMORED,CENTINELA] else 108.0)*_pace_scale()
				approach_speed = move_toward(approach_speed,facing*pace,dt*510.0)
				var before := position.x
				position.x = clampf(position.x+approach_speed*dt,ground_min,ground_max)
				var travelled := absf(position.x-before)
				moving = travelled > 0.01
				if not moving:
					approach_speed = 0.0
				stride = fposmod(stride+travelled/55.0,1.0)
			else:
				approach_speed = 0.0
				if _in_lance_height() and _has_attack_slot():
					attack_style = choose_ground_attack(absf(dx),-player.get_real_velocity().x*facing,player.is_crouching)
					mode = SLAM_READY
					clock = 0.0
		SLAM_READY:
			if clock >= _lance_windup():
				_wave_after_attack()
				mode = SLAM_RECOVER
				clock = 0.0
				if attack_style == RUNE_BLADE:
					_release_power()
					return
				var along := dx*facing
				if along >= -14.0 and along <= _lance_reach() and _in_lance_height():
					player.receive_hit(_attack_damage(),global_position+Vector2(facing*17.0,-42.0))
				resolved_swings += 1
		SLAM_RECOVER:
			if clock >= (CENTINELA_RECOVERY if world_variant == CENTINELA else POWER_RECOVERY if attack_style == RUNE_BLADE else ELITE_RECOVERY if elite else GUARD_RECOVERY if world_variant==ARMORED else LANCE_RECOVERY):
				mode = PURSUE
				attack_style = STAB
				clock = 0.0

# Pantera sprints on the existing ground lane and locks a short arc before
# jumping. The drawn claw location and the swept capsule test share one arc.
func _pantera_step(dt: float, dx: float) -> void:
	match mode:
		PURSUE:
			flight_height = 0.0
			facing = signf(dx) if absf(dx)>1.0 else facing
			var slot := _formation_slot(dx,false) if wave_participant else Vector2i.ZERO
			if slot.x==0 and absf(dx)<=PANTERA_START_REACH and _in_lance_height() and _has_attack_slot():
				approach_speed = 0.0
				charge_origin = position.x
				charge_finish = clampf(position.x+facing*clampf(absf(dx)-26.0,0.0,PANTERA_MAX_TRAVEL),ground_min,ground_max)
				charge_contact = false
				mode = CHARGE_READY
				clock = 0.0
			elif wave_participant:
				_move_wave_slot(dt,dx,slot,false,174.0)
			elif absf(dx)>PANTERA_START_REACH*0.73:
				approach_speed = move_toward(approach_speed,facing*172.0,dt*690.0)
				var before := position.x
				position.x = clampf(position.x+approach_speed*dt,ground_min,ground_max)
				moving = absf(position.x-before)>0.01
				if not moving:approach_speed = 0.0
				stride = fposmod(stride+absf(position.x-before)/55.0,1.0)
			else:
				approach_speed = 0.0
		CHARGE_READY:
			if clock >= PANTERA_WARNING:
				mode = CHARGE
				clock = 0.0
		CHARGE:
			_pantera_leap()
		SLAM_RECOVER:
			flight_height = 0.0
			if clock >= PANTERA_RECOVERY:
				mode = PURSUE
				clock = 0.0

func _pantera_leap() -> void:
	var t := clampf(clock/PANTERA_LEAP_DURATION,0.0,1.0)
	var previous_claw := global_position+Vector2(facing*PANTERA_CLAW_REACH,-53.0-flight_height)
	position.x = lerpf(charge_origin,charge_finish,smoothstep(0.0,1.0,t))
	flight_height = PANTERA_APEX*sin(t*PI)
	moving = true
	var claw := global_position+Vector2(facing*PANTERA_CLAW_REACH,-53.0-flight_height)
	if t>=0.38 and not charge_contact:
		var collider: CollisionShape2D = player.body_collider
		if is_instance_valid(collider) and collider.shape is CapsuleShape2D:
			var capsule := collider.shape as CapsuleShape2D
			var spine := Vector2(0,maxf(0.0,capsule.height*0.5-capsule.radius))
			var center := collider.global_position
			var nearest := Geometry2D.get_closest_points_between_segments(previous_claw,claw,center-spine,center+spine)
			if nearest[0].distance_squared_to(nearest[1])<=pow(capsule.radius+PANTERA_CLAW_RADIUS,2.0):
				charge_contact = true
				player.receive_hit(PANTERA_DAMAGE,claw)
	if t>=1.0:
		position.x = charge_finish
		flight_height = 0.0
		resolved_swings += 1
		_wave_after_attack()
		mode = SLAM_RECOVER
		clock = 0.0

func _in_lance_height() -> bool:
	var dy: float = global_position.y-player.global_position.y
	return dy >= -10.0 and dy < 54.0

func _gryphon_step(dt: float, dx: float) -> void:
	match mode:
		PURSUE:
			if absf(dx)>12.0:
				facing = signf(dx)
			if charge_cooldown <= 0.0 and absf(dx)<470.0 and _has_attack_slot():
				var lift: float = global_position.y-player.global_position.y
				if absf(dx)>=106.0 and absf(dx)<=319.0 and lift>101.0 and lift<270.0:
					_casting_feather = true
					charge_cooldown = 3.12
					_prepare_power()
					mode = CHARGE_READY
				elif absf(dx)<75.0 and lift<67.0:
					air_press = true
					charge_cooldown = 2.8
					gust_resolved = false
					mode = CHARGE_RECOVER
					clock = 0.0
				else:
					_start_dive(dx)
					charge_cooldown *= _tempo()
			elif wave_participant:
				var slot := _formation_slot(dx,true)
				air_rank = slot.x
				_move_wave_slot(dt,dx,slot,true,139.0)
			else:
				var desired := facing*142.0 if absf(dx)>240.0 else (-facing*91.0 if absf(dx)<88.0 else sin(visual_time*3.0)*52.0)
				approach_speed = move_toward(approach_speed,desired,dt*360.0)
				position.x = clampf(position.x+approach_speed*dt,roam_min,roam_max)
				moving = absf(approach_speed)>3.0
		CHARGE_READY:
			if clock >= (POWER_WINDUP if _casting_feather else DIVE_WARNING):
				mode = CHARGE_RECOVER if _casting_feather else CHARGE
				clock = 0.0
				if _casting_feather:
					_wave_after_attack()
					_release_power()
		CHARGE:
			_gryphon_dive()
		CHARGE_RECOVER:
			if _can_gust() and not gust_resolved and clock >= GUST_WINDUP:
				gust_resolved = true
				_wave_after_attack()
				var lift: float = global_position.y-player.global_position.y
				if absf(dx)<=GUST_RADIUS and lift>=-10.0 and lift<68.0:
					player.receive_hit(GUST_DAMAGE,global_position+Vector2(0,-13))
			if clock >= DIVE_RECOVERY:
				mode = PURSUE
				air_press = false
				_casting_feather = false
				clock = 0.0

func _start_dive(dx: float) -> void:
	air_press = false
	charge_origin = position.x
	charge_finish = clampf(position.x + facing*clampf(absf(dx)+59.0,168.0,360.0), roam_min,roam_max)
	charge_contact = false
	charge_cooldown = 3.22
	gust_resolved = false
	mode = CHARGE_READY
	clock = 0.0

func _gryphon_dive() -> void:
	var progress := clampf(clock/DIVE_DURATION,0.0,1.0)
	var past_x := global_position.x
	position.x = lerpf(charge_origin,charge_finish,smoothstep(0.0,1.0,progress))
	moving = true
	var hero := player.global_position as Vector2
	var lift := global_position.y-hero.y
	# Initial flight is high. At mid-swoop, a low lane hits only grounded actors;
	# use the swept interval so faster frames cannot skip a valid contact.
	if progress >= 0.23 and flight_height < 33.0 and not charge_contact and lift >= -10.0 and lift < 53.0 		and hero.x >= minf(past_x,global_position.x)-GRYPHON_PASS_RADIUS*_body_art_scale() 		and hero.x <= maxf(past_x,global_position.x)+GRYPHON_PASS_RADIUS*_body_art_scale():
		charge_contact = true
		player.receive_hit(DIVE_DAMAGE,global_position+Vector2(-facing*11.0,-47.0))
	if progress >= 1.0:
		_wave_after_attack()
		mode = CHARGE_RECOVER
		clock = 0.0

func projectile_hitbox() -> Rect2:
	if world_variant==SOBERANO:
		return Rect2(global_position+Vector2(-34,-141-team_height()),Vector2(68,140))
	if world_variant==VERDUGO:
		return Rect2(global_position+Vector2(-37,-140-team_height()),Vector2(74,139))
	if world_variant == SEGADORA:
		return Rect2(global_position+Vector2(-27,-114-team_height()),Vector2(54,113))
	if world_variant == ARQUERA:
		return Rect2(global_position+Vector2(-25.0,-108.0-team_height()),Vector2(50,107))
	if world_variant == PANTERA:
		return Rect2(global_position+Vector2(-35.0,-108.0-flight_height-team_height()),Vector2(70.0,106.0))
	if world_variant == CENTINELA:
		return Rect2(global_position+Vector2(-32.0,-103.0-team_height()),Vector2(64.0,101.0))
	var air := world_variant == GRYPHON
	var fit := _body_art_scale()
	# Hair/helmet and raised shoulders remain visible above the compact
	# body. Include that silhouette so an early jump shot is not a ghost hit.
	var height := (88.0 if air else 119.0 if world_variant==ARMORED else 111.0)*fit + (0.0 if air else 18.0*fit)
	var width := (88.0 if air else 78.0 if world_variant==ARMORED else 62.0)*fit
	var lift := flight_height*0.78 if air else team_height()
	var top := global_position+Vector2(-width*0.5,-height-5.0*fit-lift)
	return Rect2(top,Vector2(width,height))

func hit_segment(a: Vector2,b: Vector2,damage: int) -> bool:
	if hp <= 0:
		return false
	var body := projectile_hitbox()
	var top := body.position
	if body.has_point(a) or body.has_point(b):
		return _damage_from(damage,a.x)
	var r := body.end
	var edges := PackedVector2Array([top,Vector2(r.x,top.y),r,Vector2(top.x,r.y),top])
	for i in range(4):
		if Geometry2D.segment_intersects_segment(a,b,edges[i],edges[i+1]) != null:
			return _damage_from(damage,a.x)
	return false

func forecast_progress() -> float:
	if hp <= 0:
		return -1.0
	if world_variant == PANTERA:
		return clampf(clock/PANTERA_WARNING,0.0,1.0) if mode==CHARGE_READY else -1.0
	if world_variant != GRYPHON:
		return clampf(clock/_lance_windup(),0.0,1.0) if mode==SLAM_READY else -1.0
	if mode == CHARGE_READY:
		return clampf(clock/(POWER_WINDUP if _casting_feather else DIVE_WARNING),0.0,1.0)
	if _can_gust() and mode==CHARGE_RECOVER and not gust_resolved:
		return clampf(clock/GUST_WINDUP,0.0,1.0)
	return -1.0

func _power_winding_up() -> bool:
	return (mode == SLAM_READY and attack_style == RUNE_BLADE) or (mode == CHARGE_READY and _casting_feather)

func forecast_span() -> Vector2:
	if world_variant == PANTERA:
		return Vector2(-12.0*facing,charge_finish-charge_origin+facing*PANTERA_CLAW_REACH)
	if _power_winding_up():
		return Vector2(_power_start.x,_power_start.x+_power_aim.x*_power_distance())
	if world_variant != GRYPHON:
		return Vector2(-14.0*facing,_lance_reach()*facing)
	if mode==CHARGE_RECOVER:
		return Vector2(-GUST_RADIUS,GUST_RADIUS)
	var radius := GRYPHON_PASS_RADIUS*_body_art_scale()
	return Vector2(-facing*radius,charge_finish-charge_origin+facing*radius)

func draw_forecast_on(on: CanvasItem,basis: Transform2D,foreground := false) -> void:
	var t := forecast_progress()
	if t < 0.0:
		return
	if world_variant == SEGADORA:
		on.draw_set_transform_matrix(basis)
		var end:=facing*SEGADORA_REACH
		on.draw_colored_polygon(PackedVector2Array([Vector2(-14*facing,-23),Vector2(end,-23),Vector2(end,4),Vector2(-14*facing,4)]),Color(SEGADORA_INK,0.12+t*0.23))
		if foreground: on.draw_line(Vector2(-14*facing,-9),Vector2(end,-9),Color("#131426"),7.0,true)
		on.draw_line(Vector2(-14*facing,-9),Vector2(end,-9),SEGADORA_INK,2.7,true)
		on.draw_line(Vector2(-14*facing,-9),Vector2(lerpf(-14*facing,end,t),-9),Color("#effff4"),3.4,true)
		on.draw_arc(Vector2(end*0.5,-9),15,0,TAU,24,SEGADORA_INK,2,true)
		on.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	if world_variant == PANTERA:
		_pantera_forecast(on,basis,t,foreground)
		return
	if _power_winding_up():
		_draw_power_forecast(on,basis,t,foreground)
		return
	if world_variant != GRYPHON:
		_lance_forecast(on,basis,t,foreground)
		return
	if mode==CHARGE_RECOVER:
		on.draw_set_transform_matrix(basis*Transform2D(0.0,Vector2(1.0,0.22),0.0,Vector2.ZERO))
		if foreground:
			on.draw_arc(Vector2.ZERO,GUST_RADIUS,0.0,TAU,38,Color("#10192b"),8.0,true)
		on.draw_circle(Vector2.ZERO,GUST_RADIUS,Color(AIR_INK,0.15+t*0.18),true)
		on.draw_arc(Vector2.ZERO,GUST_RADIUS,0.0,TAU,38,AIR_INK,3.2,true)
		on.draw_arc(Vector2.ZERO,lerpf(14.0,GUST_RADIUS,t),0.0,TAU,34,Color("#bff8ff"),2.2,true)
		on.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var radius := GRYPHON_PASS_RADIUS*_body_art_scale()
	var tail := charge_finish-charge_origin+facing*radius
	var lead := -facing*radius
	on.draw_set_transform_matrix(basis)
	var lane := PackedVector2Array([Vector2(lead,-DIVE_LINE_HEIGHT),Vector2(tail,-DIVE_LINE_HEIGHT),Vector2(tail,4),Vector2(lead,4)])
	on.draw_colored_polygon(lane,Color(AIR_INK,0.15+0.13*t))
	for y in [-DIVE_LINE_HEIGHT,4.0]:
		if foreground:
			on.draw_line(Vector2(lead,y),Vector2(tail,y),Color("#131426"),7.0,true)
		on.draw_line(Vector2(lead,y),Vector2(tail,y),Color(AIR_INK,0.88),2.2,true)
	for i in range(5):
		var x := lerpf(lead+facing*20.0,tail-facing*22.0,float(i)/4.0)
		var point := PackedVector2Array([Vector2(x-facing*11.0,-26),Vector2(x,-9),Vector2(x-facing*11.0,8)])
		var bright := smoothstep(float(i)/6.0,float(i)/6.0+0.21,t)
		if foreground:
			on.draw_polyline(point,Color("#131426"),6.0,true)
		on.draw_polyline(point,Color(AIR_INK.lerp(Color.WHITE,bright*0.82),0.91),2.4,true)
	on.draw_line(Vector2(lead,-8),Vector2(lerpf(lead,tail,t),-8),Color("#d1f6ff"),2.0,true)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)

func _pantera_forecast(on: CanvasItem,basis: Transform2D,t: float,foreground: bool) -> void:
	var lane := forecast_span()
	on.draw_set_transform_matrix(basis)
	on.draw_colored_polygon(PackedVector2Array([Vector2(lane.x,-14),Vector2(lane.y,-14),Vector2(lane.y,3),Vector2(lane.x,3)]),Color(PANTERA_INK,0.15+t*0.18))
	if foreground:
		on.draw_line(Vector2(lane.x,-7),Vector2(lane.y,-7),Color("#131426"),7.0,true)
	on.draw_line(Vector2(lane.x,-7),Vector2(lane.y,-7),PANTERA_INK,2.5,true)
	on.draw_line(Vector2(lane.x,-7),Vector2(lerpf(lane.x,lane.y,t),-7),Color("#fff2c6"),3.5,true)
	for i in range(3):
		var x := lerpf(lane.x+18.0*facing,lane.y-9.0*facing,float(i)/2.0)
		on.draw_polyline(PackedVector2Array([Vector2(x-9.0*facing,-18),Vector2(x,-7),Vector2(x-9.0*facing,4)]),PANTERA_INK,3.0,true)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_power_forecast(on: CanvasItem,basis: Transform2D,t: float,foreground: bool) -> void:
	var end := _power_start+_power_aim*_power_distance()
	var tint := _power_color()
	on.draw_set_transform_matrix(basis)
	on.draw_line(_power_start,end,Color("#15162a") if foreground else Color(tint,0.17),9.0,true)
	for i in 8:
		var start := _power_start.lerp(end,float(i)/8.0)
		var tip := _power_start.lerp(end,(float(i)+0.65)/8.0)
		on.draw_line(start,tip,Color(tint,0.55+t*0.40),2.5,true)
	on.draw_circle(_power_start,lerpf(5.0,12.0,t),Color(tint,0.75),false,2.4,true)
	on.draw_circle(_power_start,3.7,Color("#fff8e7"),true)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_power() -> void:
	var center := to_local(_power_position)
	if _power_remaining > 0.0:
		if world_variant == ARQUERA:
			var side := _power_aim.orthogonal()
			var back := center-_power_aim*27.0
			var tip := center+_power_aim*10.0
			draw_line(back,tip,ARQUERA_INK,2.5,true)
			draw_colored_polygon(PackedVector2Array([tip,center+side*5.0,center-side*5.0]),Color("#f0f7ff"))
			draw_line(back+side*5.0,back+_power_aim*9.0,ARQUERA_INK,2.0,true)
			draw_line(back-side*5.0,back+_power_aim*9.0,ARQUERA_INK,2.0,true)
			return
		var side := _power_aim.orthogonal()
		var tip := center+_power_aim*13.0
		var back := center-_power_aim*(32.0 if world_variant == GRYPHON else 42.0)
		var width := FEATHER_RADIUS if world_variant == GRYPHON else BLADE_RADIUS
		var tint := _power_color()
		draw_colored_polygon(PackedVector2Array([tip,center+side*width,back,center-side*width]),Color(tint,0.24))
		draw_colored_polygon(PackedVector2Array([tip,center+side*(width*0.55),back.lerp(center,0.40),center-side*(width*0.55)]),tint)
		draw_line(back.lerp(center,0.35),tip,Color("#fff8e7"),2.5,true)
	elif _power_impact_left > 0.0:
		var t := 1.0-_power_impact_left/0.15
		draw_arc(center,lerpf(7.0,25.0,t),0.0,TAU,16,Color(_power_color(),1.0-t),2.6,true)

func _lance_forecast(on: CanvasItem,basis: Transform2D,t: float,foreground: bool) -> void:
	on.draw_set_transform_matrix(basis)
	var near := -14.0*facing
	var far := _lance_reach()*facing
	var ink := Color(ELITE_INK if elite else GOLD_ART,0.17+0.15*t)
	on.draw_colored_polygon(PackedVector2Array([Vector2(near,-13),Vector2(far,-13),Vector2(far,3),Vector2(near,3)]),ink)
	if foreground:
		on.draw_line(Vector2(near,-8),Vector2(far,-8),Color("#131426"),6.0,true)
	on.draw_line(Vector2(near,-8),Vector2(lerpf(near,far,t),-8),Color("#fff0bc"),3.0,true)
	for i in range(3):
		var x := lerpf(near+24.0*facing,far-8.0*facing,float(i)/2.0)
		var arrow := PackedVector2Array([Vector2(x-10.0*facing,-20),Vector2(x,-7),Vector2(x-10.0*facing,7)])
		if foreground:
			on.draw_polyline(arrow,Color("#131426"),6.0,true)
		on.draw_polyline(arrow,ELITE_INK if elite else GOLD_ART,2.4,true)
	if elite:
		on.draw_line(Vector2(near,0),Vector2(far,0),Color(ELITE_INK,0.7),2.0,true)
		for edge in [near,far]:
			on.draw_line(Vector2(edge,-18),Vector2(edge,4),ELITE_INK,2.4,true)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)

func _place_hud() -> void:
	super._place_hud()
	boss_label.position.y = 78.0

func _update_hud() -> void:
	if not is_instance_valid(hud) or (not hud.visible and not boss_label.visible):
		return
	var line := "%s · %s\nALISE %d/%d" % ["JEFE" if is_boss else "ESPECIAL" if elite else "ESBIRRO",variant_name(),player.health,player.max_hp]
	if world_variant==SOBERANO: line="SOBERANO DEL ARCO SOLAR %d/%d · FASE %d/2\nALISE %d/%d"%[hp,max_health(),2 if raging() else 1,player.health,player.max_hp]
	if hud.text != line:
		hud.text = line
	if health_bar.value != hp:
		health_bar.value = hp
	var cue := ""
	var color := Color("#ffd8a9")
	if hp <= 0:
		cue = "DERRIBADO"
		color = OPEN_COLOR
	elif world_variant==SOBERANO and soberano_awaken_left>0:
		cue="FURIA SOLAR  ·  EL ARCO DESPIERTA"
		color=SOBERANO_INK
	elif world_variant==SEGADORA and arrival_left>0:
		cue="CAMPANAS DE BRUMA  ·  PREPÁRATE"
		color=SEGADORA_INK
	elif mode == CHARGE_READY and world_variant == PANTERA:
		cue = "SALTO DE GARRAS  ·  RETROCEDE O SALTA"
		color = PANTERA_INK
	elif mode == CHARGE_READY:
		cue = "PLUMA DE TORMENTA  ·  CAMBIA DE ALTURA" if _casting_feather else "PICADO DEL GRIFO  ·  SALTA O ESQUIVA" if world_variant == GRYPHON else "CARGA DE LA LANZA  ·  SALTA O ESQUIVA"
		color = AIR_INK if world_variant == GRYPHON else GOLD_ART
	elif mode == SLAM_READY:
		if attack_style == RUNE_BLADE:
			cue = "FLECHA DE BRUMA  ·  CAMBIA DE ALTURA" if world_variant==ARQUERA else "FILO RÚNICO  ·  SALTA O ESQUIVA"
			color = _power_color()
		elif world_variant == SOBERANO:
			cue="ARCO SOLAR FURIOSO  ·  SALTA O RETROCEDE" if soberano_furious_attack else "DOBLE CORTE SOLAR  ·  SALTA O RETROCEDE"
			color=SOBERANO_INK
		elif world_variant == VERDUGO:
			cue = "TAJO DEL VERDUGO  ·  SALTA O RETROCEDE"
			color=VERDUGO_INK
		elif world_variant == SEGADORA:
			cue = "BARRIDO DE CAMPANAS  ·  SALTA O RETROCEDE"
			color = SEGADORA_INK
		elif world_variant == CENTINELA:
			cue = "ESTOCADA DEL ALBA  ·  SALTA O RETROCEDE"
		elif elite:
			cue = "ESTOCADA DEL CENTINELA  ·  SALTA O RETROCEDE"
			color = ELITE_INK
		else:
			match attack_style:
				SHIELD_BASH: cue = "EMPUJE DE PLACAS  ·  RETROCEDE"
				LOW_SWEEP: cue = "BARRIDO BAJO  ·  SALTA"
				_: cue = "GOLPE ACORAZADO  ·  SALTA O RETROCEDE" if world_variant==ARMORED else "ESTOCADA  ·  SALTA O RETROCEDE"
	elif mode==CHARGE_RECOVER and _can_gust() and not gust_resolved:
		cue = "RÁFAGA DE VIENTO  ·  SALTA O RETROCEDE"
		color = AIR_INK
	elif (mode == SLAM_RECOVER and clock>0.18) or mode == CHARGE_RECOVER:
		cue = "ABERTURA  ·  ATACA"
		color = OPEN_COLOR
	if boss_label.text != cue:
		boss_label.text = cue
		boss_label.add_theme_color_override("font_color",color)

func _update_visual(dt: float) -> void:
	if not is_instance_valid(picture):
		return
	if world_variant==SOBERANO:
		_update_soberano_visual()
		return
	if world_variant==VERDUGO:
		_update_verdugo_visual()
		return
	if world_variant == SEGADORA:
		_update_segadora_visual()
		return
	if world_variant == ARQUERA:
		_update_arquera_visual()
		return
	if world_variant == PANTERA:
		_update_pantera_visual()
		return
	if world_variant == CENTINELA:
		_update_centinela_visual()
		return
	var cells: int = render_profile.enemy_mesh_cells() if is_instance_valid(render_profile) else 24
	if cells != visual_cells:
		visual_cells = cells
		picture.mesh = _skin_mesh(cells)
	var air := world_variant == GRYPHON
	var target := 0.0
	var lean := 0.0
	var magnify := Vector2.ONE
	if hp <= 0:
		lean = facing*minf(clock*1.25,0.7)
		picture.modulate = Color(1.0,1.0,1.0,maxf(0.27,1.0-clock*0.58))
	elif air:
		picture.modulate = Color(1.28,0.80,0.84) if raging() else Color.WHITE
		match mode:
			PURSUE:
				var tier := float(air_rank%2)*39.0 if wave_participant else 0.0
				target = 88.0+tier+16.0*sin(visual_time*4.0)+absf(approach_speed)*0.09
			CHARGE_READY:
				target = 91.0+27.0*smoothstep(0.0,DIVE_WARNING,clock)
				lean = -facing*0.10
			CHARGE:
				target = lerpf(117.0,0.0,smoothstep(0.0,DIVE_DURATION*0.46,clock))
				lean = facing*0.13
			CHARGE_RECOVER: target = 2.0
		if _casting_feather:
			target = _power_hover
		var breath := 0.022*sin(visual_time*9.0)
		magnify = Vector2(1.0+breath,1.0-breath*0.63)
	else:
		picture.modulate = Color(1.28,0.80,0.78) if raging() else Color("#e7b2e6") if elite else Color("#d0afb0") if world_variant==ARMORED else Color.WHITE
		var weight := sin(stride*TAU*2.0) if moving else sin(visual_time*3.4)*0.24
		magnify = Vector2(1.0+weight*0.015,1.0-weight*0.025)
		if mode == SLAM_READY or mode == CHARGE_READY:
			lean = -facing*0.12*maxf(0.0,forecast_progress())
		elif mode == CHARGE or mode == SLAM_RECOVER:
			lean = facing*0.14*(1.0-smoothstep(0.0,0.64,clock))
	flight_height = move_toward(flight_height,target,dt*(685.0 if mode==CHARGE else 205.0))
	var fit := _body_art_scale()
	var art_scale := (180.0 if air else 163.0 if world_variant==ARMORED else 148.0)*fit/1024.0
	# Both original drawings face left. Body X centers differ from the canvas.
	var x_bias := (7.0 if air else 15.0)*facing*fit
	var footwork := sin(stride*TAU*2.0)*3.0 if moving and not air else 0.0
	var lunge := facing*14.0*sin(clampf(clock/0.24,0.0,1.0)*PI) if mode==SLAM_RECOVER else 0.0
	picture.position = Vector2(x_bias+lunge,-(75.0 if air else 78.0 if world_variant==ARMORED else 69.0)*fit-flight_height-team_height()+footwork)
	# Short drawn recoil on each confirmed hit. Hitboxes and position stay put.
	if hp > 0:
		picture.position.x -= facing*7.0*clampf(flash/0.12,0.0,1.0)
	if is_boss and not air:
		picture.position.y += 9.0
	if toss_left > 0.0:
		lean -= facing*0.75*sin(clampf(1.0-toss_left/toss_total,0.0,1.0)*PI)
	picture.rotation = lean
	picture.scale = Vector2(-facing*art_scale*magnify.x,art_scale*magnify.y)
	key_material.set_shader_parameter("grounded_pose",grounded_pose())
	key_material.set_shader_parameter("flight_pose",flight_pose())
	key_material.set_shader_parameter("flash_amount",0.62*pow(clampf(flash/0.12,0.0,1.0),2.2))

# The two untouched poses share a source-pixel scale and foot anchor.
# No warping, recolour, generated walk frames or shader keying on the sprite.
func _update_centinela_visual() -> void:
	if not is_instance_valid(centinela_picture):
		return
	var strike := hp>0 and mode==SLAM_RECOVER and clock<CENTINELA_STRIKE_POSE
	var pose := CENTINELA_ATTACK if strike else CENTINELA_IDLE
	if centinela_picture.texture != pose:
		centinela_picture.texture = pose
	# Use the actual basis rather than decomposing negative Node2D scale;
	# it keeps the foot pivot stable in both directions.
	centinela_picture.transform = Transform2D(Vector2(-facing*CENTINELA_SCALE,0.0),
		Vector2(0.0,CENTINELA_SCALE),Vector2(0.0,-team_height()))
	centinela_picture.modulate = Color(1.0,1.0,1.0,maxf(0.27,1.0-clock*0.58)) if hp<=0 else Color.WHITE

func _update_soberano_visual()->void:
	if not is_instance_valid(soberano_picture): return
	var pose:=SOBERANO_FURY if raging() else SOBERANO_IDLE
	if hp>0 and mode==SLAM_RECOVER and clock<0.35: pose=SOBERANO_ATTACK
	if soberano_picture.texture!=pose: soberano_picture.texture=pose
	soberano_picture.transform=Transform2D(Vector2(-facing*SOBERANO_SCALE,0),Vector2(0,SOBERANO_SCALE),Vector2(0,-team_height()))
	soberano_picture.modulate=Color(1,1,1,maxf(0.27,1.0-clock*0.58)) if hp<=0 else Color.WHITE

func _update_verdugo_visual() -> void:
	if not is_instance_valid(verdugo_picture): return
	# Original raised blade is the windup; original lowered blade is the
	# follow-through. No invented third image.
	var pose := VERDUGO_ATTACK if hp>0 and mode==SLAM_READY else VERDUGO_IDLE
	if verdugo_picture.texture!=pose: verdugo_picture.texture=pose
	verdugo_picture.transform=Transform2D(Vector2(-facing*VERDUGO_SCALE,0),Vector2(0,VERDUGO_SCALE),Vector2(0,-team_height()))
	verdugo_picture.modulate=Color(1,1,1,maxf(0.27,1.0-clock*0.58)) if hp<=0 else Color.WHITE

func _update_segadora_visual() -> void:
	if not is_instance_valid(segadora_picture): return
	var pose := SEGADORA_ATTACK if hp>0 and mode==SLAM_RECOVER and clock<0.46 else SEGADORA_IDLE
	if segadora_picture.texture!=pose: segadora_picture.texture=pose
	segadora_picture.transform=Transform2D(Vector2(-facing*SEGADORA_SCALE,0),Vector2(0,SEGADORA_SCALE),Vector2(0,-team_height()))
	var opacity:=maxf(0.27,1.0-clock*0.58) if hp<=0 else lerpf(0.32,1.0,1.0-arrival_left/SEGADORA_ARRIVAL)
	segadora_picture.modulate=Color(1,1,1,opacity)

func _update_arquera_visual() -> void:
	if not is_instance_valid(arquera_picture): return
	var pose := ARQUERA_ATTACK if hp>0 and mode==SLAM_RECOVER and clock<0.42 else ARQUERA_IDLE
	if arquera_picture.texture!=pose: arquera_picture.texture=pose
	arquera_picture.transform=Transform2D(Vector2(-facing*ARQUERA_SCALE,0),Vector2(0,ARQUERA_SCALE),Vector2(0,-team_height()))
	arquera_picture.modulate=Color(1,1,1,maxf(0.27,1.0-clock*0.58)) if hp<=0 else Color.WHITE

func _update_pantera_visual() -> void:
	if not is_instance_valid(pantera_picture):
		return
	var pose := PANTERA_ATTACK if hp>0 and mode==CHARGE else PANTERA_IDLE
	if pantera_picture.texture != pose:
		pantera_picture.texture = pose
	pantera_picture.transform = Transform2D(Vector2(-facing*PANTERA_SCALE,0.0),
		Vector2(0.0,PANTERA_SCALE),Vector2(0.0,-flight_height-team_height()))
	pantera_picture.modulate = Color(1.0,1.0,1.0,maxf(0.27,1.0-clock*0.58)) if hp<=0 else Color.WHITE

func grounded_pose() -> Vector4:
	if world_variant == GRYPHON:
		return Vector4.ZERO
	var pace := sin(stride*TAU)
	# Long strides swing the captain's boots visibly off the deck.
	var walking := (0.42 if is_boss else 1.0) if moving else 0.0
	var front := pace*0.33*walking
	var rear := -pace*0.33*walking
	var arm := sin(stride*TAU-0.7)*0.13*walking
	var brace := -pace*0.24*walking
	if mode == SLAM_READY:
		var wind := smoothstep(0.0,_lance_windup(),clock)
		front = -0.19*wind
		rear = 0.19*wind
		arm = (-0.48 if attack_style==LOW_SWEEP else -0.27)*wind
		brace = (0.60 if attack_style==SHIELD_BASH else 0.31)*wind
	elif mode == SLAM_RECOVER:
		var strike := 1.0-smoothstep(0.11,0.54,clock)
		front = 0.38*strike
		rear = -0.29*strike
		arm = (0.16 if attack_style==SHIELD_BASH else 0.62)*strike
		brace = (-0.50 if attack_style==SHIELD_BASH else -0.16)*strike
	if hp <= 0:
		var collapse := smoothstep(0.0,0.50,clock)
		return Vector4(-0.65,0.42,-0.20,-0.43)*collapse
	brace += guard_glint*1.9
	return Vector4(front,rear,arm,brace)

func flight_pose() -> Vector4:
	if world_variant != GRYPHON:
		return Vector4.ZERO
	var phase := visual_time*10.7
	var flap := sin(phase)
	var opposite := sin(phase+0.42)
	if hp <= 0:
		var slump := smoothstep(0.0,0.56,clock)
		return Vector4(-0.54,0.65,0.42,-0.15)*slump
	match mode:
		CHARGE_READY:
			var tuck := smoothstep(0.0,POWER_WINDUP if _casting_feather else DIVE_WARNING,clock)
			return Vector4(-0.34*tuck+flap*0.20,0.36*tuck-opposite*0.24,0.33*tuck,0.19*flap)
		CHARGE:
			var rake := sin(clampf(clock/DIVE_DURATION,0.0,1.0)*PI)
			return Vector4(-0.65*rake,0.65*rake,-0.66*rake,0.25*rake)
		CHARGE_RECOVER:
			var shock := sin(clampf(clock/GUST_WINDUP,0.0,1.0)*PI)
			return Vector4(0.32*shock+0.12,-0.26*shock-0.08,0.21*shock,0.19*flap)
	return Vector4(flap*0.43,-opposite*0.49,0.14*flap,0.24*opposite)

func _power_silhouettes() -> void:
	if world_variant==SOBERANO:
		if soberano_awaken_left>0:
			var t:=1.0-soberano_awaken_left/SOBERANO_AWAKEN
			draw_arc(Vector2(0,-66),lerpf(20,100,t),0,TAU,40,Color(SOBERANO_INK,0.7*(1-t)),3.4,true)
		elif mode==SLAM_RECOVER and clock<0.32:
			var t:=clock/0.32
			var a:=PI if facing<0 else 0.0
			for i in range(2):
				draw_arc(Vector2(0,-52+float(i)*22),_lance_reach()*(0.86+float(i)*0.09),a-0.83,a+0.83,28,Color(SOBERANO_INK,0.9*(1-t)),(7.0 if soberano_furious_attack else 4.5)*(1-t)+1.0,true)
		return
	if world_variant==VERDUGO:
		if hp>0 and mode==SLAM_RECOVER and clock<0.38:
			var t:=clock/0.38
			var a:=PI if facing<0 else 0.0
			draw_arc(Vector2(0,-42),VERDUGO_REACH*0.93,a-1.12,a+1.12,30,Color(VERDUGO_INK,0.95*(1-t)),8.0*(1-t)+1.0,true)
			draw_arc(Vector2(0,-42),VERDUGO_REACH*0.89,a-1.1,a+1.1,28,Color("#ffd7e2",0.8*(1-t)),2.2,true)
		return
	if world_variant==SEGADORA:
		if arrival_left>0:
			var t:=1.0-arrival_left/SEGADORA_ARRIVAL
			draw_arc(Vector2(0,-6),lerpf(17,41,t),0,TAU,32,Color(SEGADORA_INK,0.65*(1-t)),2.4,true)
		elif mode==SLAM_RECOVER and clock<0.26:
			var t:=clock/0.26
			var angle:=PI if facing<0 else 0.0
			draw_arc(Vector2(0,-40),SEGADORA_REACH*0.87,angle-0.75,angle+0.75,24,Color(SEGADORA_INK,0.85*(1-t)),5.0*(1-t)+1,true)
		return
	if world_variant==ARQUERA: return
	if hp <= 0:
		return
	if world_variant == PANTERA:
		# Brief motion strokes near the visible leading claws, not a projectile.
		if mode==CHARGE and clock>=PANTERA_LEAP_DURATION*0.38:
			var claw := Vector2(facing*PANTERA_CLAW_REACH,-53.0-flight_height)
			for i in range(3):
				var y := float(i-1)*6.0
				draw_line(claw+Vector2(facing*15.0,y-6.0),claw+Vector2(-facing*6.0,y+6.0),Color(PANTERA_INK,0.52),2.1,true)
		return
	if world_variant == CENTINELA:
		# A readable guard glint; the actual impact uses the drawn lance pose.
		if armor_protecting() and guard_glint>0.0:
			var hub := Vector2(facing*18.0,-60.0)
			draw_arc(hub,21.0,-1.08+PI*(0.0 if facing>0.0 else 1.0),1.08+PI*(0.0 if facing>0.0 else 1.0),
				20,Color("#fff0bc"),3.0,true)
		return
	if world_variant == GRYPHON and mode == CHARGE_READY and not _casting_feather:
		var rise := forecast_progress()
		var hub := Vector2(facing*14.0,-54.0-flight_height)
		for side in [-1.0,1.0]:
			var angle: float = -PI*0.5+float(side)*0.82
			draw_arc(hub,24.0+rise*21.0,angle-0.59,angle+0.54,14,
				Color(AIR_INK,0.28+0.56*rise),2.3,true)
	elif empowered_dive() and mode==CHARGE_RECOVER and gust_resolved and clock<GUST_WINDUP+0.26:
		var age := clock-GUST_WINDUP
		var ring := 1.0-smoothstep(0.02,0.26,age)
		draw_set_transform(Vector2(0,-5),0.0,Vector2(1.0,0.29))
		draw_arc(Vector2.ZERO,lerpf(GUST_RADIUS*0.73,GUST_RADIUS+17.0,age/0.26),
			0.0,TAU,40,Color(AIR_INK,ring),5.0,true)
		draw_set_transform(Vector2.ZERO)
	elif world_variant != GRYPHON and mode == SLAM_RECOVER and attack_style != RUNE_BLADE and clock < 0.23:
		var hit := 1.0-smoothstep(0.025,0.23,clock)
		var head := Vector2(facing*_lance_reach(),-28.0)
		var hilt := Vector2(facing*17.0,-43.0)
		var tint := ELITE_INK if elite else ARMOR_INK if world_variant==ARMORED else GOLD_ART
		draw_line(hilt,head,Color(tint,hit*0.75),7.0 if world_variant==ARMORED else 4.2,true)
		draw_line(hilt.lerp(head,0.45),head,Color("#fff3d7",hit),2.2,true)
	if world_variant == ARMORED and armor_protecting():
		var fit := _body_art_scale()
		var hub := Vector2(facing*31.0,-71.0)*fit
		var shine := clampf(guard_glint/0.17,0.0,1.0)
		draw_arc(hub,24.0*fit,-1.08+PI*(0.0 if facing>0.0 else 1.0),1.08+PI*(0.0 if facing>0.0 else 1.0),
			20,Color(ELITE_INK if elite else ARMOR_INK,0.51+shine*0.46),2.8+shine*2.5,true)

func _draw() -> void:
	if hp > 0:
		draw_forecast_on(self,Transform2D.IDENTITY)
		_power_silhouettes()
		_draw_power()
		var y := (-168.0 if world_variant==GRYPHON else -185.0 if world_variant==VERDUGO else -171.0 if world_variant==SEGADORA else -165.0 if world_variant==ARQUERA else -144.0)*_body_art_scale()-flight_height-team_height()
		if world_variant==SOBERANO: y=-185.0-team_height()
		var tint := ELITE_INK if elite else AIR_INK if world_variant==GRYPHON else GOLD_ART
		var half := 62.0 if is_boss else 24.0
		draw_rect(Rect2(-half,y,half*2.0,7.0 if is_boss else 5.0),Color("#131426"))
		draw_rect(Rect2(-half+1.0,y+1,(half*2.0-2.0)*float(hp)/float(max_health()),5.0 if is_boss else 3.0),tint)
		if team_lift_left > 0.0:
			var color := Color("#ffd895") if team_lift_marked else Color("#9ff5de")
			var label := "MARCADO  ·  REMATE" if team_lift_marked else "DÚO  ·  DISPARA ARRIBA"
			var font := ThemeDB.fallback_font
			var w := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+14
			draw_rect(Rect2(-w*0.5,y-25,w,19),Color("#142630ec"))
			draw_rect(Rect2(-w*0.5,y-25,w,19),Color(color,0.8),false,1)
			draw_string(font,Vector2(-w*0.5+7,y-12),label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,color)
			draw_line(Vector2(-w*0.5,y-6),Vector2(-w*0.5+w*team_lift_left/TEAM_LIFT_DURATION,y-6),color,2.0,true)
		if mastery_guard_break > 0.0:
			var opacity := smoothstep(0.0,0.24,mastery_guard_break)
			var at := Vector2(30.0,y+2.0)
			draw_arc(at,5.5,0.35,4.8,12,Color("#ffe2a2",opacity),1.65,true)
			draw_polyline(PackedVector2Array([at+Vector2(1,-5),at+Vector2(-2,0),at+Vector2(2,1),at+Vector2(0,5)]),
				Color("#fff1c5",opacity),1.45,true)
		if elite:
			draw_polyline(PackedVector2Array([Vector2(0,y-18),Vector2(7,y-12),Vector2(0,y-5),Vector2(-7,y-12),Vector2(0,y-18)]),ELITE_INK,2.4,true)
	draw_set_transform(Vector2(0,1),0.0,Vector2(1.0,0.19))
	draw_circle(Vector2.ZERO,33.0*_body_art_scale()+flight_height*0.10,Color(0.06,0.10,0.13,0.56-flight_height*0.004),true)
	draw_set_transform(Vector2.ZERO)
	if world_variant == GRYPHON and hp > 0 and (mode == CHARGE or mode == CHARGE_RECOVER):
		var brightness := 1.0-smoothstep(0.0,0.44,clock)
		for i in range(4):
			var start := Vector2(-facing*12.0,-18.0-9.0*float(i)-flight_height)
			var end := start+Vector2(-facing*(19.0+float(i)*11.0),-6.0)
			draw_line(start,end,Color(AIR_INK,brightness*(0.62-0.09*float(i))),2.0,true)
