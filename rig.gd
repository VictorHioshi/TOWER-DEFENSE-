extends Node2D
# Articulated visual prototype; locomotion remains authoritative.
const BURST_IDLE := preload("res://assets/characters/alise/sprites/alise_burst_idle_strip.png")
const BURST_DASH := preload("res://assets/characters/alise/sprites/alise_burst_dash_strip.png")
const HOVER_CELS := preload("res://assets/characters/alise/sprites/alise_burst_hover_strip.png")
# Paired strip sections: original illustrated arm sampled from hover cel 0,
# then fitted from pauldron to cuff to glove in the pointing pose. Each entry
# is (left X, right X, Y) in the original logical 176x168 cel.
const COMMAND_SOURCE: Array[Vector3] = [
	Vector3(81.0,87.4,55.5), Vector3(79.9,88.0,58.6),
	Vector3(79.1,87.3,62.0), Vector3(78.6,85.7,65.5),
	Vector3(77.2,83.2,69.4), Vector3(76.3,81.4,73.0),
	Vector3(74.1,79.9,77.0), Vector3(72.8,78.0,81.0),
	Vector3(71.0,76.0,85.0), Vector3(70.0,74.8,88.1),
	Vector3(68.8,74.1,91.2), Vector3(69.8,72.6,94.0)
]
# (X, Y, half-width) of the authored reference. Two fixed-length bones
# rotate this profile; the mesh keeps the original armor and silhouette.
const COMMAND_PROFILE: Array[Vector3] = [
	Vector3(87.7,61.2,4.35), Vector3(90.7,61.2,5.82),
	Vector3(94.1,61.95,5.54), Vector3(98.0,63.0,4.93),
	Vector3(102.1,63.9,4.22), Vector3(106.4,64.04,3.68),
	Vector3(110.5,63.7,4.38), Vector3(114.4,62.95,4.03),
	Vector3(118.0,61.55,3.27), Vector3(121.0,60.45,2.46),
	Vector3(124.1,59.98,2.63), Vector3(126.5,59.65,1.10)
]
const COMMAND_SHOULDER := Vector2(87.7,61.2)
const COMMAND_ELBOW := Vector2(106.4,64.04)
const COMMAND_WRIST := Vector2(121.0,60.45)
const COMMAND_KNUCKLE := Vector2(125.0,58.75)
const COMMAND_UPPER := 19.0
const COMMAND_FOREARM := 15.5
const COMMAND_COLUMNS: Array[float] = [0.0, 0.13, 0.86, 1.0]
const COMMAND_EDGE: Array[float] = [0.0, 1.0, 1.0, 0.0]
const COMMAND_FINGER: Array[Vector2] = [
	Vector2(-1.1, 1.7), Vector2(-1.3, -0.1), Vector2(1.0, -0.92),
	Vector2(3.9, -0.72), Vector2(6.0, -0.18), Vector2(7.15, 0.37),
	Vector2(6.6, 0.81), Vector2(4.4, 0.76), Vector2(2.2, 1.21), Vector2(0.6, 1.81)
]
# Palm down: index leads, the other two visible fingers curve underneath
# rather than turning the knuckles into a rectangular extension.
const COMMAND_LOWER_FINGERS: Array = [
	[Vector2(-0.8,1.0),Vector2(1.3,0.9),Vector2(3.0,1.85),
		Vector2(4.0,3.0),Vector2(3.35,4.25),Vector2(2.6,3.3),Vector2(0.8,2.55),Vector2(-0.8,2.7)],
	[Vector2(-1.7,1.5),Vector2(-0.5,1.3),Vector2(1.0,2.25),
		Vector2(1.95,3.8),Vector2(1.4,4.85),Vector2(0.62,3.8),Vector2(-0.47,3.15),Vector2(-1.7,3.15)]
]
const COMMAND_REST_CUTS: Array[Rect2] = [
	Rect2(57.0,76.0,12.0,16.0), Rect2(75.0,81.0,7.0,20.0), Rect2(68.0,92.0,7.0,15.0)
]
# Additional joins only on the hover mesh. Head, sleeve, coat tails and
# boots can settle independently without scaling the character or camera.
const HOVER_MOTION_CUTS: Array[Rect2] = [
	Rect2(12.0,35.0,34.0,24.0), Rect2(39.0,69.0,24.0,29.0),
	Rect2(34.0,112.0,30.0,25.0), Rect2(76.0,130.0,24.0,21.0)
]
const HOVER_MUZZLES := [Vector2(141.5, 61.0), Vector2(142.5, 61.5), Vector2(143.0, 61.0), Vector2(141.5, 58.0)]
const SKILL_PATHS := {
	&"reticula": "res://assets/characters/alise/sprites/alise_cast_reticula_strip.png",
	&"ascuas": "res://assets/characters/alise/sprites/alise_cast_ascuas_strip.png",
	&"recarga": "res://assets/characters/alise/sprites/alise_cast_recarga_strip.png",
	&"danza": "res://assets/characters/alise/sprites/alise_cast_danza_strip.png",
	&"ejecucion": "res://assets/characters/alise/sprites/alise_cast_ejecucion_strip.png",
	&"escudo": "res://assets/characters/alise/sprites/alise_cast_escudo_strip.png"
}
const SKILL_TIMING := {
	&"reticula": Vector3(0.25,0.69,0.83), &"ascuas": Vector3(0.15,0.43,0.58),
	&"recarga": Vector3(0.10,0.31,0.50), &"danza": Vector3(0.04,0.23,0.43),
	&"ejecucion": Vector3(0.25,0.42,0.62), &"escudo": Vector3(0.04,0.23,0.42)
}
# Per skill: load pose, release, and recoil/settle (torso X, Y,
# and an additional lead-arm stretch). Units are in authored cel pixels.
const CAST_KEYS := {
	&"reticula": [Vector3(-6,3,-3), Vector3(13,-2,9), Vector3(-4,1,-2)],
	&"ascuas": [Vector3(-9,2,-2), Vector3(2,-16,8), Vector3(4,-4,3)],
	&"recarga": [Vector3(1,7,-11), Vector3(-8,-7,8), Vector3(5,2,1)],
	&"danza": [Vector3(-11,2,-7), Vector3(13,-4,14), Vector3(-7,-1,-5)],
	&"ejecucion": [Vector3(-9,-11,-4), Vector3(12,8,12), Vector3(3,3,4)],
	&"escudo": [Vector3(-7,4,-9), Vector3(3,-5,16), Vector3(-2,1,5)]
}
var burst_hover_offset: float = 0.0
var hover_clock := 0.0
var hover_bank := 0.0
var hover_speed := 0.0
var cast_clip: StringName = &""
var cast_age := 0.0
var reticle_recoil_age := INF
var reticle_round_index := -1
const SHARED_HIT_FLASH := preload("res://vfx/enemy_flash.gdshader")
const BURST_PALETTE := preload("res://assets/crimson/alise_burst_palette.gdshader")
const CHARACTER_GRADE := preload("res://assets/alise/alise_character_grade.gdshader")
var grade_material: ShaderMaterial
var command_grade_material: ShaderMaterial
var burst_material: ShaderMaterial
var silk_lag := Vector2.ZERO
var _last_silk_velocity := Vector2.ZERO
var is_burst_form := false
@onready var burst_skills: Node = get_node_or_null("../CrimsonSkills")

const ART_TORSO = preload("res://assets/characters/alise/torso.svg")
const ART_HEAD = preload("res://assets/characters/alise/head.svg")
const ART_HAIR = preload("res://assets/characters/alise/hair.svg")
const ART_CAPE = preload("res://assets/characters/alise/cape.svg")
const ART_UPPER_ARM = preload("res://assets/characters/alise/upper_arm.svg")
const ART_FOREARM = preload("res://assets/characters/alise/forearm.svg")
const ART_THIGH = preload("res://assets/characters/alise/thigh.svg")
const ART_SHIN = preload("res://assets/characters/alise/shin.svg")
const ART_BOOT = preload("res://assets/characters/alise/boot.svg")
const ART_GUN = preload("res://assets/characters/alise/gun.svg")
const LEGACY_PATHS = {
	"idle": "res://assets/characters/alise/sprites/alise_idle_strip.png",
	"caminata": "res://assets/characters/alise/sprites/alise_caminata_strip.png",
	"carrera": "res://assets/characters/alise/sprites/alise_carrera_strip.png",
	"ataque": "res://assets/characters/alise/sprites/alise_ataque_strip.png",
	"salto": "res://assets/characters/alise/sprites/alise_salto_strip.png",
	"doble_salto": "res://assets/characters/alise/sprites/alise_doble_salto_strip.png",
	"dash": "res://assets/characters/alise/sprites/alise_dash_strip.png",
	"crouch": "res://assets/characters/alise/sprites/alise_crouch_strip.png",
	"crouch_attack": "res://assets/characters/alise/sprites/alise_crouch_attack_strip.png",
	"caminata_ataque": "res://assets/characters/alise/sprites/alise_caminata_ataque_strip.png",
	"carrera_ataque": "res://assets/characters/alise/sprites/alise_carrera_ataque_strip.png",
	"salto_ataque": "res://assets/characters/alise/sprites/alise_salto_ataque_strip.png",
	"doble_salto_ataque": "res://assets/characters/alise/sprites/alise_doble_salto_ataque_strip.png"
}
# Load the old atlas only when the old composition is on screen (crouch or
# Burst). The HD strip already covers base motion; holding both sets in VRAM
# added more than 50 MiB before a single skill ran.
# The original movement cels must be resident during play. In Web, loading
# one from disk on every walk/run/attack switch causes a main-thread stall.
const MOTION_ATLASES := {
	"caminata": preload("res://assets/characters/alise/sprites/alise_caminata_strip.png"),
	"carrera": preload("res://assets/characters/alise/sprites/alise_carrera_strip.png"),
	"caminata_ataque": preload("res://assets/characters/alise/sprites/alise_caminata_ataque_strip.png"),
	"carrera_ataque": preload("res://assets/characters/alise/sprites/alise_carrera_ataque_strip.png"),
	"salto": preload("res://assets/characters/alise/sprites/alise_salto_strip.png"),
	"doble_salto": preload("res://assets/characters/alise/sprites/alise_doble_salto_strip.png"),
	"salto_ataque": preload("res://assets/characters/alise/sprites/alise_salto_ataque_strip.png"),
	"doble_salto_ataque": preload("res://assets/characters/alise/sprites/alise_doble_salto_ataque_strip.png"),
	"dash": preload("res://assets/characters/alise/sprites/alise_dash_strip.png"),
}
var _legacy_draw_texture: Texture2D
var _legacy_draw_path := ""

var ANIME: Dictionary:
	get:
		return _load_reference_atlases(LEGACY_PATHS)

var SKILL_POSES: Dictionary:
	get:
		return _load_reference_atlases(SKILL_PATHS)

func _load_reference_atlases(paths: Dictionary) -> Dictionary:
	var atlas := {}
	for clip in paths:
		atlas[clip] = load(paths[clip])
	return atlas

func _load_legacy_draw(path: String) -> Texture2D:
	if _legacy_draw_path != path or _legacy_draw_texture == null:
		_legacy_draw_texture = load(path) as Texture2D
		_legacy_draw_path = path
	return _legacy_draw_texture

func _release_hidden_legacy_atlas() -> void:
	if not visible:
		_legacy_draw_texture = null
		_legacy_draw_path = ""

const COUNTS = {"idle": 4, "caminata": 8, "carrera": 12, "ataque": 12, "salto": 6, "doble_salto": 6, "dash": 6, "crouch": 3, "crouch_attack": 3, "caminata_ataque": 8, "carrera_ataque": 12, "salto_ataque": 6, "doble_salto_ataque": 6}
# Foot contacts measured from the run atlas, in source pixels.
# Heel/toe contacts measured on the actual idle-handed and aiming walk cels.
# The fourth cel of each half is the hand-off, not an extra planted foot.
const WALK_CONTACTS := [116.5,87.0,92.0,69.5,121.5,90.0,88.5,67.0]
const WALK_AIM_CONTACTS := [110.5,80.0,94.5,80.25,113.0,102.0,89.0,67.0]
const WALK_SOLES := [159.0,159.0,160.0,160.0,159.0,159.0,159.0,160.0]
const WALK_AIM_SOLES := [159.0,160.0,159.0,160.0,160.0,160.0,159.0,160.0]
const WALK_HALF_CELS := 4
const WALK_SUPPORT_CELS := 3
const WALK_STANCE_PHASE := 0.375
const WALK_STEP_REACH := 18.5
# Longer visual steps at medium analog input, not a slower motor or
# a slower playback rate detached from travel. Running keeps its phase.
const WALK_STRIDE_BONUS := 0.34
const RUN_CONTACT_X := [126.5, 99.0, 71.0, 47.0, 0.0, 0.0, 126.5, 103.25, 75.0, 49.0, 0.0, 0.0]
const ArtFit := preload("res://alise_art_fit.gd")
const HandWeapon := preload("res://alise_hand_weapon.gd")
const RifleLook := preload("res://rifle_shot_presentation.gd")
const RUN_ART_SCALE := 0.78 * ArtFit.SIZE
const CROUCH_ART_SCALE := 0.76 * ArtFit.SIZE
# The two six-cel dash strips were painted larger than the run strip,
# mainly on the stretched stride and final upright frames. Keep the
# loading crouch and stylized extension, but calibrate each to the
# run's ~94 px standing scale about the same belt axis and boot plane.
const DASH_FIT: Array[Vector2] = [
	Vector2(0.96, 1.00), Vector2(0.94, 0.970), Vector2(0.93, 0.925),
	Vector2(0.84, 0.950), Vector2(0.92, 0.940), Vector2(0.93, 0.905),
]
const BURST_DASH_FIT: Array[Vector2] = [
	Vector2(0.96, 0.995), Vector2(0.92, 0.970), Vector2(0.91, 0.930),
	Vector2(0.85, 0.940), Vector2(0.91, 0.930), Vector2(0.92, 0.905),
]
const ATLAS_CEL := Vector2i(352, 336)
const RUN_STEP_REACH := 28.0
const RUN_STANCE_PHASE := 1.0 / 3.0
const RUN_HALF_CELS := 6
const RUN_SUPPORT_CELS := 4
# Timed from confirmed virtual shots, not render FPS or animation rollover.
const RECOIL_SECONDS := [0.161, 0.109, 0.255]
const RECOIL_BACK := [0.92, 1.12, 1.86]
const RECOIL_LIFT := [0.28, 0.34, 0.63]
const FLASH_SECONDS := [0.037, 0.033, 0.045]
const AIM_MUZZLES := {
	"caminata_ataque": [Vector2(123.0, 65.0), Vector2(123.0, 65.0), Vector2(123.0, 65.0), Vector2(123.0, 65.0), Vector2(122.0, 65.0), Vector2(122.5, 64.5), Vector2(123.5, 64.5), Vector2(121.5, 65.0)],
	"carrera_ataque": [Vector2(143.0, 70.0), Vector2(143.5, 69.0), Vector2(141.0, 68.5), Vector2(140.5, 71.0), Vector2(145.5, 70.0), Vector2(145.5, 69.5), Vector2(141.5, 69.0), Vector2(139.0, 70.0), Vector2(148.5, 69.5), Vector2(146.0, 72.0), Vector2(141.5, 67.5), Vector2(141.0, 68.5)],
	"salto_ataque": [Vector2(140.0, 70.0), Vector2(139.5, 64.0), Vector2(141.0, 69.0), Vector2(140.0, 70.0), Vector2(141.5, 61.0), Vector2(141.0, 66.5)],
	"doble_salto_ataque": [Vector2(142.5, 64.0), Vector2(141.5, 68.0), Vector2(141.5, 68.0), Vector2(140.5, 66.0), Vector2(140.0, 66.5), Vector2(140.0, 62.0)]
}
const RUN_AIM_CONTACT_X := [128.5, 99.5, 66, 38.25, 0, 0, 122.5, 99, 74.5, 45, 0, 0]
# Muzzle anchors, measured in the common 176x168 logical cel.
const SHOT_MUZZLES := [
	Vector2(0, 0), Vector2(0, 0), Vector2(131, 62), Vector2(134, 58),
	Vector2(134, 58), Vector2(124, 47), Vector2(123, 45), Vector2(121, 50),
	Vector2(128, 61), Vector2(123, 63), Vector2(92, 80), Vector2(0, 0)
]
var shot_visual_age := 999.0
var shot_visual_weapon := 0
var shot_visual_count := 0
var sprite_state := "idle"
var _run_pose_latched := false
var sprite_clock := 0.0
var crouch_visual_age := 0.0
var air_motion_key := ""
var air_motion_age := 0.0
var sprite_frame := 0
var cloth_time := 0.0
func part(tex: Texture2D, start: Vector2, finish: Vector2, width: float, shade: Color = Color.WHITE) -> void:
	var v := finish-start
	var side := v.normalized().orthogonal()*width*0.5
	var pts := PackedVector2Array([start-side,start+side,finish+side,finish-side])
	var uv := PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
	draw_polygon(pts,PackedColorArray([shade]),uv,tex)

var phase := 0.0
var gait = preload("res://gait.gd").new()
var ground_mix := 0.0
var visual_facing := 1.0
@export var stride_px: float = 80.0
@export var max_walk_speed: float = 390.0
@export var facing_deadzone_vx: float = 15.0
var base_transform: Transform2D
var was_grounded_moving := false
var was_dashing := false
var walk_active := false
var run_pitch := 0.0
var run_bob := 0.0
# Visual-only transfer of weight and delayed trailing fabric. The motor's
# velocity, collider and accepted inputs are never changed here.
var travel_lean := 0.0
var cloth_lag := 0.0
var _travel_speed := 0.0
var _cloth_speed := 0.0
var _planted_run_half := -1
var _planted_run_direction := 0.0
var _planted_run_x := 0.0
var _run_release_delta := 0.0
var _walk_phase := 0.0
var _walk_stride := 80.0
var _walk_weight := 0.0
var _planted_walk_half := -1
var _planted_walk_direction := 0.0
var _planted_walk_x := 0.0
var _walk_release_delta := 0.0
var _torso_shift := 0.0
var _stance_shift := 0.0
var _walk_sole_lift := 0.0
var _torso_facing := 1.0
var _torso_bob := 0.0
@export var show_motion_debug := false
var debug_label: Label
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visibility_changed.connect(_release_hidden_legacy_atlas)
	burst_material = ShaderMaterial.new()
	burst_material.shader = BURST_PALETTE
	grade_material = ShaderMaterial.new()
	grade_material.shader = CHARACTER_GRADE
	command_grade_material = ShaderMaterial.new()
	command_grade_material.shader = CHARACTER_GRADE
	command_grade_material.set_shader_parameter("command_detail",true)
	material = grade_material
	if is_instance_valid(burst_skills):
		burst_skills.ability_fx.connect(_on_skill_cast)
		if burst_skills.has_signal(&"reticle_round"):
			burst_skills.connect(&"reticle_round", _on_reticle_round)
	base_transform = transform
	gait.stride_px = maxf(stride_px, 1.0)
	if not show_motion_debug:
		return
	var layer := CanvasLayer.new()
	add_child(layer)
	debug_label = Label.new()
	layer.add_child(debug_label)
	debug_label.position = Vector2(16, 110)
	debug_label.add_theme_font_size_override("font_size", 18)
var dash_blend := 0.0
var dash_lean := 0.0
var torso_lean := 0.0
var crouch := 0.0
var blend := 0.0
var spin := 0.0
var last_air_jump := true
var pose := PackedFloat32Array([0,0,0,0,0,0,0,0])
@onready var motor = get_parent()
func update_motion(dt: float, real_vx: float, dashing: bool) -> void:
	hover_clock += dt
	cast_age += dt
	reticle_recoil_age += dt
	if has_cast() and cast_age >= SKILL_TIMING[cast_clip].z:
		cast_clip = &""
	crouch_visual_age = crouch_visual_age + dt if motor.is_crouching else 0.0
	cloth_time += dt
	if motor.shot_count != shot_visual_count:
		shot_visual_count = motor.shot_count
		shot_visual_age = 0.0
		shot_visual_weapon = motor.weapon
	else:
		shot_visual_age += dt
	var abs_vx := absf(real_vx)
	var anim_speed_scale := abs_vx / maxf(max_walk_speed, 1.0)
	_update_travel_visual(dt, abs_vx, dashing)
	var grounded: bool = motor.is_on_floor() and not dashing and abs_vx > 1.0
	walk_active = grounded
	var entered_dash := dashing and not was_dashing
	var stopped: bool = was_grounded_moving and motor.is_on_floor() and abs_vx <= 1.0
	gait.configure_for_speed(anim_speed_scale, maxf(stride_px, 1.0))
	if dashing or motor.attack_left > 0.0:
		visual_facing = motor.facing
	elif visual_facing > 0.0 and real_vx < -facing_deadzone_vx:
		visual_facing = -1.0
	elif visual_facing < 0.0 and real_vx > facing_deadzone_vx:
		visual_facing = 1.0
	if entered_dash or stopped:
		gait.reset()
		ground_mix = 0.0
	elif grounded:
		var world_scale_x := maxf(global_transform.x.length(), 0.001)
		gait.advance(abs_vx * dt / world_scale_x)
	phase = gait.phase * TAU
	ground_mix = 1.0 if grounded else move_toward(ground_mix, 0.0, dt * 12.0)
	blend = move_toward(blend, clampf(anim_speed_scale,0.0,1.0),dt*8.0)
	was_grounded_moving = grounded
	was_dashing = dashing
	if last_air_jump and not motor.air_jump:
		spin = 0.30
	last_air_jump = motor.air_jump
	spin = move_toward(spin,0.0,dt)
	var target := PackedFloat32Array([sin(phase)*0.7*blend, maxf(0.0,cos(phase))*0.9*blend,-sin(phase)*0.7*blend,maxf(0.0,-cos(phase))*0.9*blend,-sin(phase)*0.65*blend,-0.35,sin(phase)*0.65*blend,-0.35])
	if not motor.is_on_floor():
		target = PackedFloat32Array([-0.30,0.55,-0.12,0.42,-0.42,-0.65,0.28,-0.55])
	if spin > 0.0 and not motor.is_on_floor():
		var tuck := sin(PI * clampf(spin / 0.30,0.0,1.0))
		target = PackedFloat32Array([-0.18-tuck*0.25,0.25+tuck*0.5,-0.12,0.35+tuck*0.25,-0.5-tuck*0.4,-0.6,0.2,-0.5])
	dash_blend = move_toward(dash_blend,1.0 if dashing else 0.0,dt*18.0)
	if dashing:
		var d: float = 1.0 - motor.dash_left / motor.DASH_TIME
		var push := smoothstep(0.0,0.35,d)
		var recover := smoothstep(0.65,1.0,d)
		target = PackedFloat32Array([lerpf(-1.05,-0.75,push),lerpf(1.65,1.45,push),lerpf(0.15,1.05,push),lerpf(0.55,0.05,push),-0.85,-0.65,0.35,-1.25])
		if motor.weapon != 0:
			target[6] = -0.65
			target[7] = -0.8
		dash_lean = lerpf(0.38,0.75,push)*(1.0-recover*0.75)
	else:
		dash_lean = move_toward(dash_lean,0.0,dt*3.5)
	if motor.attack_left > 0.0 and not dashing:
		var progress: float = 1.0 - motor.attack_left / motor.attack_duration
		target[4] = -1.57 - (0.32 if motor.attack_combo != 1 else 0.04) * exp(-progress*12.0)
		target[5] = -0.12
		target[6] = -1.57 - (0.32 if motor.attack_combo == 1 else 0.04) * exp(-progress*12.0)
		target[7] = -0.10
		if motor.weapon != 0:
			target[4] = -1.57 - (0.45 if motor.weapon == 2 else 0.12)*exp(-progress*12.0)
			target[6] = -1.25
			target[7] = -0.45
	for i in range(8):
		var response := 32.0 if dashing else (48.0 if i >= 4 and motor.attack_left > 0.0 else 18.0)
		pose[i] = lerpf(pose[i],target[i],1.0-exp(-dt*response))
	transform = Transform2D(base_transform.x * visual_facing, base_transform.y, position)
	var gait_pitch := lerpf(0.025, 0.17, smoothstep(0.28, 0.94, anim_speed_scale)) if grounded else 0.0
	run_pitch = lerpf(run_pitch, gait_pitch, 1.0 - exp(-dt * 16.0))
	run_bob = lerpf(run_bob, (0.5 + 0.5 * cos(phase * 2.0)) * 2.0 * blend if grounded else 0.0, 1.0 - exp(-dt * 30.0))
	torso_lean = lerpf(torso_lean,dash_lean,1.0-exp(-dt*28.0))
	crouch = lerpf(crouch,10.0*dash_blend,1.0-exp(-dt*24.0))
	if debug_label:
		debug_label.text = "vx %.1f | real_vx %.1f | speed_scale %.2f | phase %.3f | frame %d/8 | %s | %s" % [motor.velocity.x, real_vx, anim_speed_scale if grounded else 0.0, gait.phase, int(gait.phase * 8.0), motor.state, motor.WEAPON_NAMES[motor.weapon]]
	var next := "idle"
	var firing: bool = motor.attack_left > 0.0
	var air_motion := ""
	if dashing:
		next = "dash"
	elif not motor.is_on_floor():
		air_motion = "doble_salto" if not motor.air_jump else "salto"
		next = air_motion + "_ataque" if firing else air_motion
	elif motor.is_crouching:
		next = "crouch_attack" if firing else "crouch"
	elif abs_vx >= 19.0:
		next = _ground_clip(anim_speed_scale, firing)
	elif firing:
		_run_pose_latched = false
		next = "ataque"
	else:
		_run_pose_latched = false
	if air_motion != air_motion_key:
		air_motion_key = air_motion
		air_motion_age = 0.0
	else:
		air_motion_age += dt
	if next != sprite_state:
		sprite_state = next
		sprite_clock = 0.0
	else:
		sprite_clock += dt
	var count: int = COUNTS[sprite_state]
	_update_walk_timing(dt, abs_vx, anim_speed_scale)
	match sprite_state:
		"caminata", "caminata_ataque":
			sprite_frame = mini(count-1, int(_walk_phase * count))
		"carrera", "carrera_ataque":
			sprite_frame = mini(count-1, int(gait.phase * count))
		"dash":
			sprite_frame = clampi(int((1.0-motor.dash_left/motor.DASH_TIME)*count),0,count-1)
		"ataque":
			sprite_frame = attack_pose_cel()
		"crouch":
			if crouch_visual_age < 0.065:
				sprite_frame = 0
			else:
				sprite_frame = 1 + (int((crouch_visual_age - 0.065) * 6.0) % 2)
		"crouch_attack":
			# Use real time so the quick rifle still shows the kick.
			var since_shot: float = shot_visual_age
			sprite_frame = 0 if since_shot < 0.068 else 2
		"salto", "doble_salto", "salto_ataque", "doble_salto_ataque":
			sprite_frame = mini(count - 1, int(air_motion_age * 10.0))
		"idle":
			sprite_frame = int(sprite_clock * 5.0) % count
		_:
			sprite_frame = mini(count-1,int(sprite_clock*10.0))
	_update_burst_attire(dt)
	_update_run_plant()
	_update_walk_plant()
	_update_ground_silhouette(dt)
	queue_redraw()

func _on_skill_cast(id: StringName, _origin: Vector2, _target: Vector2, _direction: float) -> void:
	if SKILL_PATHS.has(id):
		cast_clip = id
		cast_age = 0.0

func _on_reticle_round(_origin: Vector2, _target: Vector2, _direction: float, index: int, _hit: bool) -> void:
	# A miss still kicks the weapon. Other active skills retain their own cast
	# silhouette; the short impulse can layer on them without restarting either.
	reticle_round_index = index
	reticle_recoil_age = 0.0

func reticle_recoil_motion() -> Vector3:
	if reticle_round_index < 0:
		return Vector3.ZERO
	var final := reticle_round_index >= 3
	var duration := 0.115 if final else 0.079
	if reticle_recoil_age >= duration:
		return Vector3.ZERO
	var level := 1.0 - smoothstep(0.011, duration, reticle_recoil_age)
	var magnitude: float = 1.52 if final else [0.85, 1.0, 0.90][clampi(reticle_round_index, 0, 2)]
	return Vector3(-13.0, -3.8, -8.6) * level * magnitude

func has_cast_deformation() -> bool:
	return has_cast() or reticle_recoil_age < 0.115

func has_cast() -> bool:
	return cast_clip != &""

func uses_cast_sprite() -> bool:
	# Motion wins: don't replace moving or aerial legs with a stationary pose.
	return has_cast() and not is_burst_form and sprite_state == "idle"

func cast_pose_frame() -> int:
	if not has_cast():
		return -1
	var timing: Vector3 = SKILL_TIMING[cast_clip]
	return 0 if cast_age < timing.x else (1 if cast_age < timing.y else 2)

func is_hover_clip(clip: String) -> bool:
	return is_burst_form and clip in ["idle", "caminata", "carrera", "ataque", "caminata_ataque", "carrera_ataque"]

func burst_airborne() -> bool:
	return is_burst_form and sprite_state in ["salto", "doble_salto", "salto_ataque", "doble_salto_ataque"]

func _update_burst_attire(dt: float) -> void:
	is_burst_form = is_instance_valid(burst_skills) and burst_skills.burst_left > 0.0
	var needs_hover := is_hover_clip(sprite_state)
	var motion := clampf(absf(motor.get_real_velocity().x) / motor.SPEED, 0.0, 1.0)
	hover_speed = lerpf(hover_speed, motion if needs_hover else 0.0, 1.0 - exp(-dt * 13.0))
	var countersteer: bool = absf(motor.intent_axis) > 0.15 and motor.intent_axis * visual_facing < 0.0
	var bank_target := (hover_speed * (0.92 if not countersteer else -0.64)) if needs_hover else 0.0
	hover_bank = lerpf(hover_bank, bank_target, 1.0 - exp(-dt * 14.0))
	var target := 23.5 + hover_speed * 3.5 + sin(hover_clock*3.2)*6.2 if needs_hover else 0.0
	if is_burst_form and sprite_state == "dash":
		# The colliding body still follows the original dash path. This air
		# arc is solely presentation, shared verbatim with the afterimage.
		var progress: float = clampf(1.0 - motor.dash_left / motor.DASH_TIME, 0.0, 1.0)
		var sweep := smoothstep(0.0, 0.32, progress) * (1.0 - smoothstep(0.50, 1.0, progress))
		burst_hover_offset = 23.0 + 13.0 * sweep
	else:
		burst_hover_offset = move_toward(burst_hover_offset, target, dt*(99.0 if needs_hover else 195.0))
	var has_redrawn_cel := (needs_hover and not uses_cast_sprite()) or sprite_state == "dash"
	var desired: Material = burst_material if is_burst_form and not has_redrawn_cel else grade_material
	if needs_hover:
		desired = command_grade_material
	if material is ShaderMaterial and material.shader == SHARED_HIT_FLASH and not is_burst_form:
		return # The existing VFXManager owns and restores this brief flash.
	if material != desired:
		material = desired
	if desired == burst_material:
		burst_material.set_shader_parameter("airborne", 1.0 if burst_airborne() else 0.0)

func body_atlas_for(clip: String) -> Texture2D:
	if is_burst_form and clip == "dash":
		return BURST_DASH
	if is_hover_clip(clip):
		return HOVER_CELS
	if MOTION_ATLASES.has(clip):
		return MOTION_ATLASES[clip]
	return _load_legacy_draw(LEGACY_PATHS[clip])

func atlas_cel_rect(texture: Texture2D, frame: int) -> Rect2:
	# A fixed authored cel preserves each boot contact and muzzle anchor,
	# independent of whether an atlas has one row or a compact grid.
	@warning_ignore("integer_division")
	var columns := maxi(1, texture.get_width() / ATLAS_CEL.x)
	@warning_ignore("integer_division")
	var row := frame / columns
	var origin := Vector2i(frame % columns, row) * ATLAS_CEL
	return Rect2(Vector2(origin), Vector2(ATLAS_CEL))

func dash_visual_destination() -> Rect2:
	var fit := BURST_DASH_FIT if is_burst_form else DASH_FIT
	var scale_px: Vector2 = fit[clampi(sprite_frame, 0, fit.size() - 1)] * RUN_ART_SCALE
	# Logical x=88 and y=160 are the unchanged world anchors. The rig
	# applies facing outside this rect, so both sides use the same fit.
	return Rect2(Vector2(-88.0 * scale_px.x, 50.0 - 160.0 * scale_px.y - (burst_hover_offset if is_burst_form else 0.0)),
		Vector2(176.0, 168.0) * scale_px)

func _dash_echo_recipe(texture: Texture2D) -> Dictionary:
	return {
		"texture": texture,
		"source": atlas_cel_rect(texture, sprite_frame),
		"dest": dash_visual_destination(),
	}

func base_dash_echo() -> Dictionary:
	if is_burst_form or sprite_state != "dash":
		return {}
	return ArtFit.dash_recipe(ArtFit.dash_frame(1.0 - motor.dash_left / motor.DASH_TIME))

func burst_dash_echo() -> Dictionary:
	if not is_burst_form or sprite_state != "dash":
		return {}
	return _dash_echo_recipe(BURST_DASH)

func limb(origin: Vector2, a: float, b: float, l1: float, l2: float, width: float, color: Color) -> void:
	var joint := origin + Vector2.DOWN.rotated(a)*l1
	var tip := joint + Vector2.DOWN.rotated(a+b)*l2
	part(ART_UPPER_ARM,origin,joint,12.0)
	part(ART_FOREARM,joint,tip,10.0)
func _update_travel_visual(dt: float, speed: float, dashing: bool) -> void:
	var grounded_visual: bool = motor.is_on_floor() and not dashing and not motor.is_crouching
	var weight := clampf((speed - _travel_speed) / (maxf(dt, 0.001) * 2300.0), -1.0, 1.0)
	travel_lean = lerpf(travel_lean, weight if grounded_visual else 0.0, 1.0 - exp(-dt * 20.0))
	var speed_fraction := clampf(speed / maxf(max_walk_speed, 1.0), 0.0, 1.0)
	if grounded_visual:
		_cloth_speed = lerpf(_cloth_speed, speed_fraction, 1.0 - exp(-dt * 7.0))
		cloth_lag = lerpf(cloth_lag, clampf(speed_fraction - _cloth_speed, -0.55, 0.55), 1.0 - exp(-dt * 20.0))
	else:
		_cloth_speed = speed_fraction
		cloth_lag = 0.0
	var axis := Vector2(speed, motor.velocity.y)
	var impulse := (axis - _last_silk_velocity) / maxf(dt, 0.001)
	var wind := Vector2(clampf(speed / 180.0 + impulse.x / 700.0,-3.8,4.6),
		clampf(-axis.y / 135.0 - impulse.y / 2300.0,-4.0,4.0))
	silk_lag = silk_lag.lerp(wind,1.0-exp(-dt*11.0))
	_last_silk_velocity = axis
	_travel_speed = speed

func _ground_clip(speed_ratio: float, firing: bool) -> String:
	# Don't flip between two silhouettes when an analog stick hovers at
	# the crossover. It has no effect on speed, facing or stride phase.
	_run_pose_latched = speed_ratio > (0.615 if _run_pose_latched else 0.67)
	var ground := "carrera" if _run_pose_latched else "caminata"
	return ground + "_ataque" if firing else ground

func _is_run_clip() -> bool:
	return sprite_state in ["carrera", "carrera_ataque"] and not is_hover_clip(sprite_state)

func _is_walk_clip() -> bool:
	return sprite_state in ["caminata", "caminata_ataque"] and not is_hover_clip(sprite_state)

func _run_contacts() -> Array:
	return RUN_AIM_CONTACT_X if sprite_state == "carrera_ataque" else RUN_CONTACT_X

func _plant_contact_x() -> float:
	return (_run_contacts()[sprite_frame] - 88.0) * RUN_ART_SCALE

func _update_run_plant() -> void:
	if not _is_run_clip():
		_planted_run_half = -1
		_run_release_delta = 0.0
	else:
		if visual_facing != _planted_run_direction:
			_planted_run_half = -1
			_run_release_delta = 0.0
			_planted_run_direction = visual_facing
		var half_cel := sprite_frame % RUN_HALF_CELS
		if half_cel < RUN_SUPPORT_CELS:
			var half := sprite_frame / RUN_HALF_CELS
			if _planted_run_half != half:
				_planted_run_half = half
				_planted_run_x = to_global(Vector2(_nominal_run_foot_offset() + _plant_contact_x(), 50.0)).x
			_run_release_delta = run_foot_offset() - _nominal_run_foot_offset()
		else:
			_planted_run_half = -1

func run_foot_offset() -> float:
	if _is_run_clip():
		if _planted_run_half == sprite_frame / RUN_HALF_CELS and sprite_frame % RUN_HALF_CELS < RUN_SUPPORT_CELS:
			return to_local(Vector2(_planted_run_x, global_position.y)).x - _plant_contact_x()
		var release := smoothstep(RUN_STANCE_PHASE, 0.5, fposmod(gait.phase, 0.5))
		return _nominal_run_foot_offset() + _run_release_delta * (1.0 - release)
	return 0.0

func _nominal_run_foot_offset() -> float:
	var half_cycle := fposmod(gait.phase, 0.5)
	var half_cel := sprite_frame % RUN_HALF_CELS
	var contacts := _run_contacts()
	if half_cel < RUN_SUPPORT_CELS:
		# Track distance rather than time. The planted toe/heel stays put
		# between cel changes while the body advances.
		return RUN_STEP_REACH - gait.stride_px * half_cycle - (contacts[sprite_frame] - 88.0) * RUN_ART_SCALE
	var previous: int = sprite_frame - half_cel + RUN_SUPPORT_CELS - 1
	var next: int = (sprite_frame - half_cel + RUN_HALF_CELS) % COUNTS.carrera
	var release: float = RUN_STEP_REACH - gait.stride_px * RUN_STANCE_PHASE - (contacts[previous] - 88.0) * RUN_ART_SCALE
	var land: float = RUN_STEP_REACH - (contacts[next] - 88.0) * RUN_ART_SCALE
	return lerpf(release, land, smoothstep(RUN_STANCE_PHASE, 0.5, half_cycle))

func _update_walk_timing(dt: float, abs_vx: float, speed_ratio: float) -> void:
	var walking := _is_walk_clip()
	# Rejoin the common phase on entry only. Switching hands to aim never
	# resets the walking stride. Burst hover uses its own existing cycle.
	if walking:
		_walk_stride = gait.stride_px + stride_px * WALK_STRIDE_BONUS * smoothstep(0.15, 0.47, speed_ratio)
		var travel := abs_vx * dt / maxf(global_transform.x.length(), 0.001)
		_walk_phase = fposmod(_walk_phase + travel / maxf(_walk_stride, 1.0), 1.0)
	else:
		_walk_phase = gait.phase
	_walk_weight = lerpf(_walk_weight, 1.0 if walking else 0.0, 1.0 - exp(-dt * 16.0))

func _walk_contacts() -> Array:
	return WALK_AIM_CONTACTS if sprite_state == "caminata_ataque" else WALK_CONTACTS

func _walk_contact_x() -> float:
	return (_walk_contacts()[sprite_frame] - 88.0) * RUN_ART_SCALE

func _nominal_walk_foot_offset() -> float:
	var half_phase := fposmod(_walk_phase, 0.5)
	var half_cel := sprite_frame % WALK_HALF_CELS
	if half_cel < WALK_SUPPORT_CELS:
		return WALK_STEP_REACH - _walk_stride * half_phase - _walk_contact_x()
	var contacts := _walk_contacts()
	var previous := sprite_frame - half_cel + WALK_SUPPORT_CELS - 1
	var next := (sprite_frame - half_cel + WALK_HALF_CELS) % COUNTS.caminata
	var release: float = WALK_STEP_REACH - _walk_stride * WALK_STANCE_PHASE - (contacts[previous] - 88.0) * RUN_ART_SCALE
	var land: float = WALK_STEP_REACH - (contacts[next] - 88.0) * RUN_ART_SCALE
	return lerpf(release, land, smoothstep(WALK_STANCE_PHASE, 0.5, half_phase))

func _update_walk_plant() -> void:
	_walk_sole_lift = 0.0
	if not _is_walk_clip():
		_planted_walk_half = -1
		_walk_release_delta = 0.0
		return
	if visual_facing != _planted_walk_direction:
		_planted_walk_half = -1
		_planted_walk_direction = visual_facing
		_walk_release_delta = 0.0
	if sprite_frame % WALK_HALF_CELS >= WALK_SUPPORT_CELS:
		_planted_walk_half = -1
		return
	@warning_ignore("integer_division")
	var half := sprite_frame / WALK_HALF_CELS
	if _planted_walk_half != half:
		_planted_walk_half = half
		_planted_walk_x = to_global(Vector2(_nominal_walk_foot_offset() + _walk_contact_x(), 50.0)).x
	_walk_release_delta = walk_foot_offset() - _nominal_walk_foot_offset()
	var soles := WALK_AIM_SOLES if sprite_state == "caminata_ataque" else WALK_SOLES
	_walk_sole_lift = 160.0 - soles[sprite_frame]

func walk_foot_offset() -> float:
	if not _is_walk_clip():
		return 0.0
	if _planted_walk_half >= 0:
		return to_local(Vector2(_planted_walk_x, global_position.y)).x - _walk_contact_x()
	var release := smoothstep(WALK_STANCE_PHASE, 0.5, fposmod(_walk_phase, 0.5))
	return _nominal_walk_foot_offset() + _walk_release_delta * (1.0 - release)

func _update_ground_silhouette(dt: float) -> void:
	var grounded_gait := _is_run_clip() or _is_walk_clip()
	if _torso_facing != visual_facing:
		_torso_shift *= -1.0
		_torso_facing = visual_facing
	_stance_shift = run_foot_offset() if _is_run_clip() else walk_foot_offset()
	# Keep foot contacts exact, but let the chest take a small fraction
	# of the instant atlas correction. This keeps turns and clip changes
	# from snapping the face sideways while a foot is holding the floor.
	var target := clampf(_stance_shift * 0.32, -4.0, 4.0)
	_torso_shift = lerpf(_torso_shift, target if grounded_gait else 0.0, 1.0 - exp(-dt * 19.0))
	var cadence: float = _walk_phase if _is_walk_clip() else gait.phase
	var bob_target := (0.5 - 0.5 * cos(cadence * TAU * 2.0)) * (2.15 if _is_run_clip() else 0.82)
	_torso_bob = lerpf(_torso_bob, bob_target if grounded_gait else 0.0, 1.0 - exp(-dt * 26.0))

func gait_mesh_offset(local: Vector2) -> Vector2:
	if not _is_walk_clip() and not _is_run_clip():
		return Vector2.ZERO
	# One connected mesh, no crossfade or doubled limbs. All rows from the
	# ankle down retain the exact planted horizontal coordinate.
	var upper := 1.0 - smoothstep(81.0, 149.0, local.y)
	var ankle := smoothstep(136.0, 155.0, local.y)
	# Upright shoulders and a small forward weight transfer on landing;
	# leave the knee/ankle plane and the running silhouette alone.
	var shoulder := smoothstep(0.0, 54.0, 94.0 - local.y)
	var step_weight := (0.68 * sin(_walk_phase * TAU * 2.0) - 2.15) * shoulder * _walk_weight if _is_walk_clip() else 0.0
	return Vector2(((_torso_shift - _stance_shift) / RUN_ART_SCALE + step_weight) * upper,
		-_torso_bob * upper + _walk_sole_lift * ankle)

func attack_pose_cel() -> int:
	# Keep a calm, consistently aimed silhouette. The kick and return are
	# continuous on the upper rig, rather than switching to an extreme drawing.
	var recovery: float = shot_visual_age / RECOIL_SECONDS[shot_visual_weapon]
	if recovery < 0.34:
		return 4
	if recovery < 0.68:
		return 8
	return 3

func recoil_strength() -> float:
	var return_time: float = minf(RECOIL_SECONDS[shot_visual_weapon], motor.attack_duration * 0.96)
	var recovery: float = shot_visual_age / maxf(0.035, return_time)
	# Start with a visible snap; the peak follows one tick later. The stable
	# ready pose has zero procedural kick, not a repeated breathing motion.
	if recovery < 0.14:
		return lerpf(0.62, 1.0, recovery / 0.14)
	return pow(1.0 - smoothstep(0.14, 0.95, recovery), 1.12)

func cast_motion() -> Vector3:
	if not has_cast():
		return Vector3.ZERO
	var timing: Vector3 = SKILL_TIMING[cast_clip]
	var keys: Array = CAST_KEYS[cast_clip]
	var windup: Vector3 = keys[0]
	var release: Vector3 = keys[1]
	var settle: Vector3 = keys[2]
	if cast_clip == &"reticula":
		if cast_age < timing.x:
			return windup * smoothstep(0.0, timing.x * 0.76, cast_age)
		if cast_age < timing.y:
			return windup.lerp(Vector3(9.0, -1.2, 5.0), smoothstep(timing.x, timing.x + 0.054, cast_age))
		return Vector3(9.0, -1.2, 5.0) * (1.0 - smoothstep(timing.y, timing.z, cast_age))
	if cast_age < timing.x:
		return windup * smoothstep(0.0, timing.x * 0.82, cast_age)
	if cast_age < timing.y:
		var snap := smoothstep(timing.x, timing.x + 0.025, cast_age)
		var return_fraction := smoothstep(timing.x + 0.040, timing.y, cast_age)
		return windup.lerp(release, snap).lerp(settle, return_fraction)
	return settle * (1.0 - smoothstep(timing.y, timing.z, cast_age))

func _has_travel_deform() -> bool:
	return (_is_run_clip() or _is_walk_clip()) and (absf(travel_lean) > 0.055 or absf(cloth_lag) > 0.035)

func _has_hover_deform() -> bool:
	return is_hover_clip(sprite_state) and absf(hover_bank) > 0.04

func travel_deform_at(local: Vector2, pelvis_y: float = 94.0) -> Vector2:
	if _has_hover_deform():
		var shoulder := smoothstep(0.0, 50.0, pelvis_y - local.y)
		var trailing := 1.0 - smoothstep(32.0, 87.0, local.x)
		return Vector2(hover_bank * (7.2 * shoulder - trailing * 2.1), hover_bank * (2.2 * shoulder - trailing * 4.0))
	if not _has_travel_deform():
		return Vector2.ZERO
	var upper := smoothstep(0.0, 48.0, pelvis_y - local.y)
	var tip := upper * (1.0 - smoothstep(32.0, 105.0, local.x))
	# Soft fabric lags behind the torso, and never bends the boot/contact
	# row. The same warp is sampled by actual muzzle-flash coordinates.
	var travel_gain := lerpf(1.0, 0.54, _walk_weight) if _is_walk_clip() else 1.0
	return Vector2(4.8 * travel_lean * upper - 8.0 * cloth_lag * tip,
		2.5 * absf(travel_lean) * upper + 3.5 * cloth_lag * tip) * travel_gain

func silk_deform_at(point: Vector2) -> Vector2:
	# Two overlapping fabric regions share the same painted atlas. Their
	# roots, face, gun muzzle and boot rows are fixed during deformation.
	var tip := 1.0 - smoothstep(21.0, 66.0, point.x)
	var hair := tip * smoothstep(15.0,44.0,point.y)*(1.0-smoothstep(77.0,104.0,point.y))
	var hem := tip * smoothstep(92.0,115.0,point.y)*(1.0-smoothstep(131.0,152.0,point.y))
	var t := cloth_time
	return Vector2((-silk_lag.x + sin(t*8.0-point.y*0.07)*1.4)*hair
		+ (-silk_lag.x*1.18+sin(t*6.0-point.y*0.055-1.45)*1.65)*hem,
		(silk_lag.y*0.57 + sin(t*7.0-point.x*0.1)*1.32)*hair
		+ (silk_lag.y*0.82 + sin(t*5.3-point.x*0.085-1.6)*1.8)*hem)

func _fit_gait_head(local: Vector2) -> Vector2:
	if not _is_walk_clip() and not _is_run_clip():
		return Vector2.ZERO
	# Old walk/run atlases have matching feet but slightly different head
	# proportions. Correct around the face, not by scaling the entire cel.
	var gain := 0.08 if _is_walk_clip() else -0.045
	var mask := smoothstep(20.0, 34.0, local.y) * (1.0 - smoothstep(59.0, 73.0, local.y))
	return Vector2(0.0, (local.y - 49.0) * gain * mask)

func _weapon_recoil_at(local: Vector2, kick: float, pelvis_y: float) -> Vector2:
	return _recoil_profile(local,kick,pelvis_y,shot_visual_weapon,motor.attack_combo)

func _recoil_profile(local: Vector2, kick: float, pelvis_y: float, weapon: int, combo: int) -> Vector2:
	# Upper and forward only; the existing lower-body gait never sees this.
	var upper := clampf((pelvis_y - local.y) / 34.0, 0.0, 1.0)
	var hand := smoothstep(80.0, 141.0, local.x) * upper
	if is_burst_form:
		return -Vector2(RECOIL_BACK[weapon], RECOIL_LIFT[weapon]) * kick * hand
	match weapon:
		0:
			# Bias the recoil toward the alternate arm channel without changing
			# the running/crouching atlas or their hip and foot anchors.
			var other_arm := combo % 2 == 0
			var weight := smoothstep(81.0, 137.0, local.x) if other_arm else smoothstep(104.0, 144.0, local.x)
			return (Vector2(-1.52, -0.47) if other_arm else Vector2(-1.42, -1.08)) * upper * weight * kick
		1:
			# Long rifle stock takes the recoil into the shoulder, not the legs.
			var stock := smoothstep(69.0, 113.0, local.x) * upper
			return -(Vector2(0.84, 0.12) * hand + Vector2(0.28, 0.04) * stock) * kick
		_:
			# Heavier Magnum lift transfers back through the upper body only.
			var chest := smoothstep(74.0, 103.0, local.x) * upper
			return -(Vector2(1.09, 1.15) * hand + Vector2(0.45,0.16) * chest) * kick

func dorsal_gesture_strength() -> float:
	# A sustained command pose, not a second recoil animation.
	return 1.0 if is_hover_clip(sprite_state) else 0.0

func command_finger_angle(age: float) -> float:
	# One subtle knuckle flick; the wrist, forearm and palm never recoil.
	var flick := smoothstep(0.0,0.030,age)*(1.0-smoothstep(0.046,0.117,age))
	return -0.045 - flick * 0.20

func command_arm_pose(phase_time: float, elapsed: float, remaining: float) -> PackedVector2Array:
	# Enter through a bent guard once, then alternate between relaxed and
	# extended. No dependency on when the projectile leaves the cannon.
	var reach := smoothstep(0.24,1.18,elapsed)*smoothstep(0.0,0.32,remaining)
	var phase := elapsed*3.85 + sin(phase_time*2.15)*0.24
	var aim := Vector2(29.6+3.7*sin(phase),-2.8+2.6*cos(phase+0.52))
	var wish := Vector2(18.4,9.5).lerp(aim,reach)
	var axis := wish.normalized()
	var length := clampf(wish.length(),7.0,COMMAND_UPPER+COMMAND_FOREARM-0.25)
	var wrist := COMMAND_SHOULDER+axis*length
	# Analytic elbow intersection, elbow down on the unmirrored sprite.
	var along := (COMMAND_UPPER*COMMAND_UPPER-COMMAND_FOREARM*COMMAND_FOREARM+length*length)/(2.0*length)
	var deep := sqrt(maxf(0.0,COMMAND_UPPER*COMMAND_UPPER-along*along))
	var elbow := COMMAND_SHOULDER+axis*along+axis.orthogonal()*deep
	var palm_angle := lerpf(0.45,-0.13+sin(phase+0.84)*0.14,reach)
	var palm_axis := Vector2.from_angle(palm_angle)
	return PackedVector2Array([COMMAND_SHOULDER,elbow,wrist,palm_axis])

func command_palm_point(joints: PackedVector2Array, local: Vector2) -> Vector2:
	return joints[2] + joints[3]*local.x + joints[3].orthogonal()*local.y

func hover_life_warp(local: Vector2, phase_time: float) -> Vector2:
	if not is_hover_clip(sprite_state):
		return Vector2.ZERO
	# Slow torso/neck sway and a soft ankle read beneath the skirt. Never
	# scale the outline or key the pose to the fire button.
	var slow := phase_time*3.2
	var breath := sin(slow-0.63)
	var torso := 1.0-smoothstep(70.0,117.0,local.y)
	var head := (1.0-smoothstep(40.0,60.0,local.y))*smoothstep(53.0,75.0,local.x)
	var ankle := smoothstep(115.0,151.0,local.y)*smoothstep(70.0,82.0,local.x)
	var legs := Vector2(sin(slow-1.22)*3.2,cos(slow-1.17)*1.5)*ankle
	var shape := Vector2(2.15*cos(slow-0.35),-breath*1.9)*torso
	shape += Vector2(sin(slow-1.45)*1.25,cos(slow-1.12)*0.82)*head
	# The fibers higher on the head lag less than the loose hem. Travel
	# deformation and the original four cels still provide the directional flow.
	var hair := (1.0-smoothstep(22.0,68.0,local.x))*smoothstep(22.0,44.0,local.y)*(1.0-smoothstep(68.0,104.0,local.y))
	var hem := (1.0-smoothstep(42.0,79.0,local.x))*smoothstep(98.0,118.0,local.y)*(1.0-smoothstep(139.0,162.0,local.y))
	var silk := Vector2(sin(slow*1.49-local.y*0.071)*5.8,cos(slow*1.52-local.x*0.068)*3.1)*hair
	silk += Vector2(sin(slow*1.22-local.y*0.052-0.8)*6.3,cos(slow*1.36-local.x*0.065-0.5)*3.8)*hem
	return shape + legs + silk

func hover_command_shift(phase_time: float) -> Vector2:
	# Anchor the limb to the actual shoulder warp. Its joints move
	# independently underneath this inherited body motion.
	return hover_life_warp(COMMAND_SHOULDER,phase_time)+travel_deform_at(COMMAND_SHOULDER)

func _draw_dorsal_command(dest: Rect2) -> void:
	var px := dest.size / Vector2(176.0,168.0)
	dest.position += hover_command_shift(hover_clock)*px
	var age: float = burst_skills.dorsal_shot_age
	var remaining: float = burst_skills.burst_left
	var elapsed: float = burst_skills.BURST_DURATION-remaining
	# Mirroring happens on the Rig, so both poses are left/right consistent.
	var joints := command_arm_pose(hover_clock,elapsed,remaining)
	var knuckle := dest.position+command_palm_point(joints,COMMAND_KNUCKLE-COMMAND_WRIST)*px
	var palm_angle := joints[3].angle()
	var angle := palm_angle+command_finger_angle(age)
	for outline in COMMAND_LOWER_FINGERS:
		var curl := PackedVector2Array()
		for point: Vector2 in outline:
			curl.append(knuckle+point.rotated(palm_angle)*px)
		draw_colored_polygon(curl, Color("#402632"))
		var rim_down := curl.duplicate()
		rim_down.append(curl[0])
		draw_polyline(rim_down, Color("#2f1d29"), 0.63, true)
	var finger := PackedVector2Array()
	for point in COMMAND_FINGER:
		finger.append(knuckle + point.rotated(angle)*px)
	draw_colored_polygon(finger, Color("#533039"))
	var rim := finger.duplicate()
	rim.append(finger[0])
	draw_polyline(rim, Color("#321e2c"), 0.68, true)
	draw_line(knuckle + Vector2(2.0,-0.23).rotated(angle)*px,
		knuckle + Vector2(5.6,0.05).rotated(angle)*px, Color("#a77460"), 0.74, true)
	_draw_command_arm_atlas(dest,px,joints)
	if age < 0.105:
		var tip := knuckle + Vector2(7.65,0.35).rotated(angle)*px
		var glow := 1.0-smoothstep(0.025,0.105,age)
		draw_circle(tip,3.5*px.x,Color(1,0.43,0.21,0.19*glow),true,-1,true)
		draw_circle(tip,1.15*px.x,Color(1,0.86,0.53,0.82*glow),true,-1,true)

func _draw_command_arm_atlas(dest: Rect2, px: Vector2, joints: PackedVector2Array) -> void:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var tint := PackedColorArray()
	var triangles := PackedInt32Array()
	var cel := atlas_cel_rect(HOVER_CELS,0)
	var atlas_size := HOVER_CELS.get_size()
	var upper_axis := joints[0].direction_to(joints[1])
	var lower_axis := joints[1].direction_to(joints[2])
	for row in COMMAND_SOURCE.size():
		var original := COMMAND_SOURCE[row]
		var profile := COMMAND_PROFILE[row]
		var center: Vector2
		var across: Vector2
		if row <= 5:
			var t := inverse_lerp(COMMAND_SHOULDER.x,COMMAND_ELBOW.x,profile.x)
			center = joints[0].lerp(joints[1],t)
			across = upper_axis.lerp(lower_axis,smoothstep(0.70,1.0,t)*0.5).normalized().orthogonal()
		elif row <= 9:
			var t := inverse_lerp(COMMAND_ELBOW.x,COMMAND_WRIST.x,profile.x)
			center = joints[1].lerp(joints[2],t)
			across = lower_axis.lerp(upper_axis,(1.0-smoothstep(0.0,0.30,t))*0.5)
			across = across.lerp(joints[3],smoothstep(0.73,1.0,t)).normalized().orthogonal()
		else:
			center = command_palm_point(joints,Vector2(profile.x,profile.y)-COMMAND_WRIST)
			across = joints[3].orthogonal()
		for col in COMMAND_COLUMNS.size():
			var u := COMMAND_COLUMNS[col]
			var at := center+across*(u*2.0-1.0)*profile.z
			vertices.append(dest.position + at*px)
			var sample := Vector2(lerpf(original.x,original.y,u),original.z)
			uv.append((cel.position + sample*cel.size/Vector2(176.0,168.0))/atlas_size)
			var root_blend := 0.16 if row == 0 else 1.0
			tint.append(Color(1.0,1.0,1.0,COMMAND_EDGE[col]*root_blend))
			if row > 0 and col > 0:
				var idx := row*4+col
				triangles.append_array(PackedInt32Array([idx-5,idx-1,idx,idx-5,idx,idx-4]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),triangles,
		vertices,tint,uv,PackedInt32Array(),PackedFloat32Array(),HOVER_CELS.get_rid())

func command_rest_hand_offset(local: Vector2) -> Vector2:
	if not is_hover_clip(sprite_state):
		return Vector2.ZERO
	# A slight open rest pose pulled off the cape. The pulse, wrist and
	# shoulder are unchanged; the real painted fingers remain visible.
	var only_trailing := smoothstep(57.0,69.0,local.x)*(1.0-smoothstep(75.0,82.0,local.x))
	var below_elbow := smoothstep(76.0,92.0,local.y)*(1.0-smoothstep(100.0,107.0,local.y))
	return Vector2(-5.9,1.15)*only_trailing*below_elbow

func recoil_warp(local: Vector2, kick: float, pelvis_y: float = 94.0) -> Vector2:
	var above_hip := clampf((pelvis_y - local.y) / 35.0, 0.0, 1.0)
	var shoulder := above_hip * lerpf(1.0, 0.55, smoothstep(36.0, 58.0, pelvis_y - local.y))
	var result := local + _weapon_recoil_at(local, kick, pelvis_y) + _fit_gait_head(local)
	if has_cast_deformation() and not is_hover_clip(sprite_state):
		var layering := 0.62 if has_cast() and cast_clip != &"reticula" else 1.0
		var action := cast_motion() + reticle_recoil_motion() * layering
		var arm := smoothstep(88.0, 151.0, local.x)
		# The texture below the pelvis is unchanged, including planted feet.
		result += Vector2(action.x + action.z * arm, action.y * (0.82 + 0.18 * arm)) * shoulder
	return result + travel_deform_at(local, pelvis_y) + gait_mesh_offset(local) + silk_deform_at(local) + command_rest_hand_offset(local) + hover_life_warp(local,hover_clock)

func hand_weapon_pair(clip: String, frame: int, muzzle_pin: Vector2) -> Vector4:
	match clip:
		"caminata":
			return HandWeapon.WALK[frame]
		"carrera":
			return HandWeapon.RUN[frame]
		"crouch":
			return HandWeapon.CROUCH_READY[frame]
		"crouch_attack":
			return HandWeapon.CROUCH_AIM[frame]
		"hover_neutral":
			return HandWeapon.HOVER_IDLE[frame]
		"ataque", "hover_aim":
			if muzzle_pin != Vector2.ZERO:
				return HandWeapon.aimed(muzzle_pin, 23.0)
		_:
			if muzzle_pin != Vector2.ZERO:
				return HandWeapon.aimed(muzzle_pin, 18.0 if clip == "caminata_ataque" else 24.0)
	return Vector4.ZERO

func _hand_weapon_index() -> int:
	# A real released shot keeps the shot's artwork, but once the player
	# switches into low ready never show the old receiver on the new grip.
	return shot_visual_weapon if motor.attack_left > 0.0 and shot_visual_age < 0.055 else motor.weapon

func _draw_recoil_pose(tex: Texture2D, dest: Rect2, source: Rect2, muzzle: Vector2, pelvis_y: float = 94.0, use_shot: bool = true, hand_pair := Vector4.ZERO) -> void:
	var kick := recoil_strength() if use_shot else 0.0
	var weapon := _hand_weapon_index()
	var compact := weapon == 1 and sprite_state == "carrera_ataque" and muzzle != Vector2.ZERO and not is_burst_form
	if compact:
		hand_pair = HandWeapon.run_rifle_aim(muzzle)
	var pitch: float = motor.shot_pitch * (1.0-smoothstep(0.14,0.24,shot_visual_age)) if muzzle != Vector2.ZERO else 0.0
	var logical_size := Vector2(176, 168)
	var follows_travel := _has_travel_deform() or _has_hover_deform()
	var cloth_active := not sprite_state.begins_with("crouch") and (is_hover_clip(sprite_state) or _is_run_clip() or _is_walk_clip() or AIM_MUZZLES.has(sprite_state))
	var fit_head := _is_walk_clip() or _is_run_clip()
	if kick <= 0.0001 and not has_cast_deformation() and not follows_travel and not cloth_active and not fit_head and not compact:
		draw_texture_rect_region(tex, dest, source)
	else:
		var tex_size := tex.get_size()
		# Contiguous texture bands, sharing vertex rows and UVs. This avoids
		# the visible seam of separately rotating a cropped half sprite.
		var rows := PackedFloat32Array([0.0, pelvis_y - 58.0, pelvis_y - 36.0, pelvis_y - 21.0, pelvis_y, 120.0, 144.0, 156.0, 168.0]
			if fit_head else [0.0, pelvis_y - 58.0, pelvis_y - 36.0, pelvis_y - 21.0, pelvis_y, 168.0])
		# Column boundaries keep the rendered forehead and muzzle deformation
		# in the same regions as the sampled flash anchor.
		var columns := PackedFloat32Array([0.0, 67.0, 106.0, 142.0, 176.0]
			if follows_travel or kick > 0.0001 else [0.0, 176.0])
		if is_hover_clip(sprite_state):
			columns = HandWeapon.cut_axis(columns,COMMAND_REST_CUTS,0)
			rows = HandWeapon.cut_axis(rows,COMMAND_REST_CUTS,1)
			columns = HandWeapon.cut_axis(columns,HOVER_MOTION_CUTS,0)
			rows = HandWeapon.cut_axis(rows,HOVER_MOTION_CUTS,1)
		if compact:
			columns = HandWeapon.cut_axis(columns,HandWeapon.RUN_RIFLE_MASK,0)
			rows = HandWeapon.cut_axis(rows,HandWeapon.RUN_RIFLE_MASK,1)
		if cloth_active:
			columns = HandWeapon.cut_axis(columns,[Rect2(27.0,43.0,28.0,88.0)],0)
			rows = HandWeapon.cut_axis(rows,[Rect2(27.0,43.0,28.0,88.0),Rect2(27.0,96.0,28.0,51.0)],1)
		var vertices := PackedVector2Array()
		var uv := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for row in rows:
			for col in columns:
				var p := Vector2(col, maxf(0.0, row))
				vertices.append(dest.position + recoil_warp(p, kick, pelvis_y) / logical_size * dest.size)
				uv.append((source.position + p / logical_size * source.size) / tex_size)
				colors.append(Color.WHITE)
		var stride_count := columns.size()
		for i in range(rows.size() - 1):
			if rows[i+1] <= maxf(0.0,rows[i]):
				continue
			for j in range(stride_count - 1):
				var center := Vector2((columns[j]+columns[j+1])*0.5,(rows[i]+rows[i+1])*0.5)
				if compact and HandWeapon.is_masked(center,HandWeapon.RUN_RIFLE_MASK):
					continue
				var tl := i * stride_count + j
				var next_row := tl + stride_count
				indices.append_array(PackedInt32Array([tl, tl+1, next_row+1, tl, next_row+1, next_row]))
		# Keep the upper-body lattice as a single atlas draw, even while
		# combining movement, cloth lag and recoil.
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,vertices,colors,uv,
			PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	var shown_muzzle := dest.position + recoil_warp(muzzle, kick, pelvis_y) / logical_size * dest.size
	var draw_carried_pistol := weapon == 0 and (sprite_state == "crouch" or (sprite_state == "carrera" and not is_burst_form))
	if not is_burst_form and hand_pair != Vector4.ZERO and (weapon > 0 or draw_carried_pistol):
		var hand := dest.position + recoil_warp(Vector2(hand_pair.x, hand_pair.y), kick, pelvis_y) / logical_size * dest.size
		var nose := dest.position + recoil_warp(Vector2(hand_pair.z, hand_pair.w), kick, pelvis_y) / logical_size * dest.size
		var scale_px := dest.size / logical_size
		draw_set_transform(hand,hand.angle_to_point(nose)-pitch,scale_px)
		if draw_carried_pistol:
			# Unarmed running and kneeling cels use the original illustrated pistol.
			draw_texture_rect(ART_GUN, Rect2(-4,-4,21,8), false)
		else:
			draw_texture_rect(HandWeapon.TEXTURES[weapon], HandWeapon.BOXES[weapon], false)
		draw_set_transform(Vector2.ZERO)
		var ray := hand.direction_to(nose).rotated(-pitch)
		shown_muzzle = hand + ray * HandWeapon.MUZZLES[weapon] * scale_px.x
		if compact:
			var compact_pose := Transform2D(ray.angle(),scale_px,0.0,hand)
			HandWeapon.draw_compact_brace(self,Callable(),compact_pose,scale_px.x,false)
		elif weapon == 1:
			# Low-ready running, crouch and hover also visibly support the
			# stock. Both hands stay pinned through carry -> aim -> recovery.
			var source_shoulder := Vector2(hand_pair.x-24.0,hand_pair.y-(7.0 if muzzle != Vector2.ZERO else 16.0))
			var shoulder := dest.position + recoil_warp(source_shoulder,kick,pelvis_y) / logical_size * dest.size
			var support := hand + ray * HandWeapon.RIFLE_FOREGRIP.x * scale_px.x + ray.orthogonal() * HandWeapon.RIFLE_FOREGRIP.y * scale_px.y
			HandWeapon.draw_rifle_support(self, HandWeapon.rifle_support(shoulder,support,scale_px.x,1.0),scale_px.x)
	var flash_seconds: float = FLASH_SECONDS[shot_visual_weapon]
	if not is_burst_form and muzzle != Vector2.ZERO:
		draw_set_transform(shown_muzzle,-pitch)
		if shot_visual_weapon == 1 and not is_burst_form:
			RifleLook.draw_muzzle(self,Vector2.ZERO,1.0,shot_visual_age)
		elif shot_visual_age < flash_seconds:
			_draw_muzzle_flash(Vector2.ZERO,1.0 - shot_visual_age / flash_seconds)
		draw_set_transform(Vector2.ZERO)

func _draw_muzzle_flash(at: Vector2, life: float) -> void:
	var size: float = [1.0, 0.84, 1.31][shot_visual_weapon]
	var glow := Color("#ffd377") if shot_visual_weapon == 2 else Color("#ffd9a9")
	var width := (15.0 + 10.0 * life) * size
	var height := (2.0 + 4.0 * life) * size
	draw_circle(at + Vector2(3.5 * size, 0), 9.0 * size * life, Color(glow, 0.21 * life), true)
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-2, 0), at + Vector2(width * 0.34, -height), at + Vector2(width, -1.5),
		at + Vector2(width * 0.29, height), at + Vector2(3, 2)
	]), Color(glow, 0.95 * life))
	draw_line(at, at + Vector2(width * 0.64, -1), Color(1.0, 0.97, 0.84, life), 2.8 * size, true)

func _hover_frame(moving: bool) -> int:
	return int(hover_clock * (8.2 if moving else 5.1)) % 4

func moving_hand_muzzle(direction: float, fallback: Vector2, weapon: int, combo: int) -> Vector2:
	var aim_clip := sprite_state if sprite_state.ends_with("_ataque") else sprite_state + "_ataque"
	if is_burst_form or not AIM_MUZZLES.has(aim_clip):
		return fallback
	var pins: Array = AIM_MUZZLES[aim_clip]
	var pin: Vector2 = pins[clampi(sprite_frame,0,pins.size()-1)]
	if weapon > 0:
		var pair := HandWeapon.run_rifle_aim(pin) if weapon == 1 and aim_clip == "carrera_ataque" else hand_weapon_pair(aim_clip, sprite_frame, pin)
		var attached := HandWeapon.from_pair(pair)
		pin = attached.origin + (attached.x * HandWeapon.MUZZLES[weapon]).rotated(-motor.shot_pitch)
	var displaced := recoil_warp(pin,0.0) + _recoil_profile(pin,0.62,94.0,weapon,combo)
	var local := Vector2((displaced.x - 88.0) * RUN_ART_SCALE + _stance_shift, 50.0 + (displaced.y - 160.0) * RUN_ART_SCALE - burst_hover_offset)
	return Transform2D(base_transform.x * direction, base_transform.y, motor.to_global(position)) * local

func burst_hand_muzzle(direction: float, fallback: Vector2) -> Vector2:
	# Preserve the previously calibrated elevated collision lane. The visible
	# ray and the actual light source are attached to the dorsal cannon.
	if not is_burst_form or not motor.is_on_floor() or motor.is_crouching or motor.dash_left > 0.0:
		return fallback
	var idx := _hover_frame(walk_active)
	var cell: Vector2 = HOVER_MUZZLES[idx]
	if motor.weapon > 0:
		var attached := HandWeapon.from_pair(hand_weapon_pair("hover_aim", idx, cell))
		cell = attached.origin + (attached.x * HandWeapon.MUZZLES[motor.weapon]).rotated(-motor.shot_pitch)
	var local := Vector2((cell.x - 88.0) * RUN_ART_SCALE,
		50.0 + (cell.y - 160.0) * RUN_ART_SCALE - burst_hover_offset)
	return Transform2D(base_transform.x * direction, base_transform.y, motor.to_global(position)) * local

func crouch_visual_destination() -> Rect2:
	# All six painted low cels have the same 160px boot plane. Do not
	# introduce a fit change just because the selected weapon starts firing.
	return Rect2(Vector2(-88.0, -160.0)*CROUCH_ART_SCALE+Vector2(0.0,50.0),
		Vector2(176.0,168.0)*CROUCH_ART_SCALE)

func crouch_hand_muzzle(direction: float, weapon: int, combo: int) -> Vector2:
	var pin := Vector2(142.3,84.7)
	if weapon > 0:
		pin = HandWeapon.from_pair(HandWeapon.CROUCH_AIM[0]) * Vector2(HandWeapon.MUZZLES[weapon],0)
	var point := recoil_warp(pin,0.0,111.0) + _recoil_profile(pin,0.62,111.0,weapon,combo)
	var at := crouch_visual_destination().position + point * CROUCH_ART_SCALE
	return Transform2D(base_transform.x * direction,base_transform.y,motor.to_global(position)) * at

func _draw() -> void:
	if sprite_state == "dash":
		var dash_cel := burst_dash_echo() if is_burst_form else base_dash_echo()
		draw_texture_rect_region(dash_cel.texture, dash_cel.dest, dash_cel.source, Color.WHITE, false, true)
		return
	var art_scale := RUN_ART_SCALE
	var hovered := is_hover_clip(sprite_state)
	var shift_x := _stance_shift
	var hover_y := burst_hover_offset
	var dest := Rect2(-88.0*art_scale + shift_x,50.0-160.0*art_scale-hover_y,176.0*art_scale,168.0*art_scale)
	if uses_cast_sprite():
		var pose_atlas := _load_legacy_draw(SKILL_PATHS[cast_clip])
		_draw_recoil_pose(pose_atlas, dest, atlas_cel_rect(pose_atlas, cast_pose_frame()), Vector2.ZERO, 94.0, false)
		return
	var tex: Texture2D = body_atlas_for(sprite_state)
	if hovered:
		var phase_cel := _hover_frame(walk_active)
		# First four frames are the unarmed hover. The second half of the
		# atlas has a painted pistol; Burst no longer presents those cels.
		_draw_recoil_pose(tex,dest,atlas_cel_rect(tex,phase_cel),Vector2.ZERO,94.0,false)
		_draw_dorsal_command(dest)
		return
	if is_burst_form and sprite_state.ends_with("_ataque"):
		# Do not show the painted weapons in airborne/crouched aim cels.
		var unarmed_clip := sprite_state.trim_suffix("_ataque")
		var airy := body_atlas_for(unarmed_clip)
		_draw_recoil_pose(airy,dest,atlas_cel_rect(airy,mini(sprite_frame,COUNTS[unarmed_clip]-1)),Vector2.ZERO,94.0,false)
		return
	if is_burst_form and sprite_state == "crouch_attack":
		var ready := body_atlas_for("crouch")
		_draw_recoil_pose(ready,crouch_visual_destination(),atlas_cel_rect(ready,0),Vector2.ZERO,111.0,false)
		return

	var source := atlas_cel_rect(tex, sprite_frame)
	if sprite_state == "ataque":
		_draw_recoil_pose(tex, dest, source, SHOT_MUZZLES[sprite_frame], 94.0, true, hand_weapon_pair(sprite_state, sprite_frame, SHOT_MUZZLES[sprite_frame]))
	elif sprite_state == "crouch":
		_draw_recoil_pose(tex,crouch_visual_destination(),source,Vector2.ZERO,111.0,false,
			hand_weapon_pair(sprite_state,sprite_frame,Vector2.ZERO))
	elif sprite_state == "crouch_attack":
		_draw_recoil_pose(tex, crouch_visual_destination(), source, Vector2(142.30, 84.70) if sprite_frame == 0 else Vector2.ZERO, 111.0, true, hand_weapon_pair(sprite_state, sprite_frame, Vector2.ZERO))
	elif AIM_MUZZLES.has(sprite_state):
		_draw_recoil_pose(tex, dest, source, AIM_MUZZLES[sprite_state][sprite_frame], 94.0, true, hand_weapon_pair(sprite_state, sprite_frame, AIM_MUZZLES[sprite_state][sprite_frame]))
	elif (has_cast_deformation() and sprite_state != "dash") or _has_travel_deform() or _is_walk_clip() or _is_run_clip():
		_draw_recoil_pose(tex,dest,source,Vector2.ZERO,94.0,true,hand_weapon_pair(sprite_state,sprite_frame,Vector2.ZERO))
	else:
		draw_texture_rect_region(tex,dest,source)

func _draw_vector_reference() -> void:
	if dash_blend > 0.02:
		for i in range(3):
			var y := -25.0 + i*23.0
			draw_line(Vector2(-18,y),Vector2(-65-i*15,y),Color(0.65,0.8,1.0,dash_blend*0.35),3.0,true)
	var cloth := Color("#423b69")
	var skin := Color("#eac2ae")
	var armor := Color("#b4a6df")
	var body_y := crouch + run_bob
	var body_pitch := torso_lean + run_pitch
	draw_set_transform(Vector2(0,body_y))
	draw_texture_rect(ART_CAPE,Rect2(-29-blend*9.0,-3,40,49),false)
	leg(Vector2(-6,8),pose[2],pose[3],phase+PI,cloth.darkened(0.3))
	leg(Vector2(6,8),pose[0],pose[1],phase,cloth)
	# Upper body pivots at the pelvis, not the whole character.
	draw_set_transform(Vector2(0,8+body_y)-Vector2(0,8).rotated(body_pitch),body_pitch)
	var aim_compensation := run_pitch if motor.attack_left > 0.0 else 0.0
	limb(Vector2(-8,-25),pose[6]-aim_compensation,pose[7],15,16,8,armor.darkened(0.3))
	pistol(Vector2(-8,-25),pose[6]-aim_compensation,pose[7],true)
	draw_texture_rect(ART_TORSO,Rect2(-16,-32,32,44),false)
	var neck := Vector2(0,-31)
	var head_angle := -body_pitch*0.85
	draw_set_transform(Vector2(0,8+body_y)-Vector2(0,8).rotated(body_pitch)+neck.rotated(body_pitch)-neck.rotated(body_pitch+head_angle),body_pitch+head_angle)
	draw_texture_rect(ART_HAIR,Rect2(-34-blend*10.0,-55,37+blend*10.0,57+sin(cloth_time*5.0)*1.5),false)
	draw_texture_rect(ART_HEAD,Rect2(-16,-58,32,32),false)
	draw_set_transform(Vector2(0,8+body_y)-Vector2(0,8).rotated(body_pitch),body_pitch)
	limb(Vector2(8,-25),pose[4]-aim_compensation,pose[5],15,16,8,armor)


	pistol(Vector2(8,-25),pose[4]-aim_compensation,pose[5],false)
	draw_set_transform(Vector2.ZERO)

func pistol(shoulder: Vector2, upper: float, lower: float, rear: bool) -> void:
	if rear and motor.weapon != 0:
		return
	var elbow := shoulder + Vector2.DOWN.rotated(upper)*15.0
	var hand := elbow + Vector2.DOWN.rotated(upper+lower)*16.0
	var aim := Vector2.DOWN.rotated(upper+lower)
	var side := aim.orthogonal()
	var barrel := 32.0 if motor.weapon == 1 else (19.0 if motor.weapon == 2 else 13.0)
	var gun_start := hand-aim*3.0
	var gun_end := hand+aim*barrel
	var edge := side*5.0
	draw_polygon(PackedVector2Array([gun_start-edge,gun_end-edge,gun_end+edge,gun_start+edge]),PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]),ART_GUN)
	if motor.attack_left > motor.attack_duration - 0.055 and (motor.weapon != 0 or rear == (motor.attack_combo == 1)):
		hand += aim * (barrel-13.0)
		draw_circle(hand+aim*17.0,6.0,Color("#ffcf78"))
		draw_line(hand+aim*12.0,hand+aim*29.0,Color("#fff4d0"),4,true)
		draw_line(hand+aim*18.0,hand+aim*28.0,Color("#ffe5ac"),2,true)

func foot_at(hip: Vector2, upper: float, lower: float, cycle: float) -> Vector2:
	var animated_offset := Vector2.DOWN.rotated(upper)*23.0 + Vector2.DOWN.rotated(upper+lower)*24.0
	var walking_offset: Vector2 = gait.foot((cycle-phase)/TAU)
	# The foot trajectory is authoritative during locomotion.
	walking_offset.y -= crouch + run_bob
	if walk_active:
		walking_offset.y += 3.0
	var foot := hip + animated_offset.lerp(walking_offset,ground_mix)
	var offset := foot-hip
	if not walk_active:
		offset = offset.limit_length(46.5)
	return hip + offset

func leg(hip: Vector2, upper: float, lower: float, cycle: float, color: Color) -> void:
	var foot := foot_at(hip, upper, lower, cycle)
	var offset := foot - hip
	var distance := maxf(offset.length(),2.0)
	var along := (529.0-576.0+distance*distance)/(2.0*distance)
	var knee := hip+offset.normalized()*along+Vector2(offset.y,-offset.x).normalized()*sqrt(maxf(0.0,529.0-along*along))
	part(ART_THIGH,hip,knee,14.0)
	part(ART_SHIN,knee,foot,12.0)
	if not walk_active:
		draw_texture_rect(ART_BOOT,Rect2(foot-Vector2(4,5),Vector2(16,9)),false)
		return
	# Rotate the shoe around its planted contact, never the gait anchor.
	var t := fposmod(gait.phase + (cycle-phase)/TAU, 1.0)
	var shoe_angle := 0.0
	var pivot := 0.0
	if t < gait.stance_ratio:
		var u := t / float(gait.stance_ratio)
		if u < 0.25:
			shoe_angle = -0.22 * (1.0-smoothstep(0.0,0.25,u))
		elif u > 0.70:
			shoe_angle = 0.28 * smoothstep(0.70,1.0,u)
			pivot = 9.0 * smoothstep(0.70,1.0,u)
	else:
		var u: float = (t-float(gait.stance_ratio))/(1.0-float(gait.stance_ratio))
		shoe_angle = lerpf(0.28,-0.22,smoothstep(0.0,1.0,u))
		pivot = 9.0 * (1.0-smoothstep(0.0,1.0,u))
	var heel := foot + Vector2(-pivot,0).rotated(shoe_angle)
	var toe := foot + Vector2(9.0-pivot,0).rotated(shoe_angle)
	var shoe_side := (toe-heel).normalized().orthogonal()
	var shoe_dir := (toe-heel).normalized()
	var back := heel-shoe_dir*4.0
	var front := toe+shoe_dir*3.0
	draw_polygon(PackedVector2Array([back-shoe_side*5.0,front-shoe_side*5.0,front+shoe_side*4.0,back+shoe_side*4.0]),PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]),ART_BOOT)
