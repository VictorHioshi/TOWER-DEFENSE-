extends Node2D
## One presentation state resolver. The motor still owns every action.

enum Pose { IDLE, RUN, RISE, APEX, FALL, LAND, DOUBLE_JUMP, DASH, DODGE, ATTACK, HURT, DEATH, SKILL, LEGACY, CROUCH }
const ArtFit := preload("res://alise_art_fit.gd")
const HandWeapon := preload("res://alise_hand_weapon.gd")
const RifleLook := preload("res://rifle_shot_presentation.gd")
const FRAMES_PATH := "res://assets/alise/alise_active_sprite_frames.tres"
const PROVISIONAL := {
	Pose.IDLE: [&"ataque_pistola", 0],
}
const SKILLS := {
	&"reticula": Vector2(1, 0.69), &"ascuas": Vector2(2, 0.55),
	&"recarga": Vector2(4, 0.32), &"danza": Vector2(0, 0.50),
	&"ejecucion": Vector2(5, 0.46), &"escudo": Vector2(3, 0.24),
	&"burst": Vector2(7, 0.22), &"rafaga": Vector2(0, 0.12),
}
const HURT_CLIP := &"golpe_recibido"
const SKILL_CLIP := &"habilidades_referencia"
# Shared atlas coordinates measured from the character, not from the force of a VFX.
const HURT_PIVOTS := [Vector2(200,429),Vector2(186,429),Vector2(179,428),Vector2(193,429)]
const SKILL_PIVOTS := [Vector2(183,432),Vector2(175,432),Vector2(165,433),Vector2(167,433),Vector2(170,432),Vector2(160,432),Vector2(170,433),Vector2(171,431)]
const DEFAULT_MUZZLE := Vector2(40.0, -25.0)
const FOOT := Vector2(0.0, 50.0)
const MEDIA_SIZE := {&"ataque_pistola": Vector2(298,319), &"ataque_pistola_b": Vector2(337,339)}
const BASE_SHADOW_POS := Vector2(0.0, 610.0)
const ATTACKS := [&"ataque_pistola", &"ataque_pistola_b"]
# Hand-calibrated upright poses. The alternate old cell 04 is a deep
# lunge and chops about 20 px off the silhouette during sustained fire.
const UPRIGHT_AIM := [3, 5]
const STANDING_SCALE := [0.76, 0.725]
const A_IDLE_FEET_X := 9.0
# World-space visual displacement only, in pistol / rifle / Magnum order.
const STANDING_KICK := [Vector3(2.2,4.1,2.1), Vector3(1.75,3.2,1.1), Vector3(2.8,5.1,3.1)]
const STANDING_RETURN := [0.137,0.103,0.193]
const SHOT_LANDING_SETTLE := 0.10
const SHOT_MESH_X := [0.0,0.28,0.46,0.62,0.76,0.89,1.0]
const SHOT_MESH_Y := [0.0,0.23,0.35,0.49,0.62,0.76,0.88,1.0]
# Rehearsed body beats in world pixels. A wind-up loads the hips,
# release shifts the lead shoulder, and the torso settles last.
const SKILL_BODY_BEATS := {
	&"reticula": [Vector2(-1.8,1.7),Vector2(3.0,-0.8),Vector2(-1.1,0.7)],
	&"ascuas": [Vector2(-2.1,2.6),Vector2(1.2,-5.0),Vector2(1.6,-1.5)],
	&"recarga": [Vector2(0.6,2.9),Vector2(-3.3,-2.7),Vector2(0.4,0.9)],
	&"danza": [Vector2(-3.4,1.1),Vector2(4.1,-1.6),Vector2(-1.9,-0.4)],
	&"ejecucion": [Vector2(-2.7,-2.1),Vector2(5.3,3.0),Vector2(2.1,1.3)],
	&"escudo": [Vector2(-2.0,2.4),Vector2(1.4,-1.5),Vector2(-0.6,0.6)],
	&"burst": [Vector2(-1.2,3.4),Vector2(0.4,-4.4),Vector2(0.2,-1.0)],
	&"rafaga": [Vector2(-3.1,1.4),Vector2(4.0,-1.4),Vector2(-0.8,0.8)],
}


class RifleIdleCanvas extends Node2D:
	var presenter: Node2D

	func _draw() -> void:
		presenter.draw_hd_rifle_support(self, false)

class StandingShotCanvas extends Node2D:
	var presenter: Node2D

	func _draw() -> void:
		presenter.draw_standing_shot(self)

@export_range(0.15, 0.60, 0.005) var alise_screen_scale := 0.35
@onready var body: AnimatedSprite2D = $Body
@onready var muzzle: Marker2D = $Muzzle
@onready var motor = get_parent()
@onready var kit = get_node("../CrimsonSkills")
@onready var legacy = get_node("../Rig")

var frames: SpriteFrames
var motion_fx: Node2D
var pose: Pose = Pose.IDLE
var age := 0.0
var seconds := 0.0
var dodge_left := 0.0
var land_left := 0.0
var land_clip: StringName = &"salto"
var hurt_left := 0.0
var shot_age := INF
var shot_pose_kick := 0.0
var shot_duration := 0.24
var shot_weapon := 0
var hd_stationary_shot := false
var landing_shot_bridge := false
var _air_shot_serial := -1
var shooting_dir := 1.0
var shot_clip: StringName = ATTACKS[0]
var skill_id: StringName = &""
var skill_left := 0.0
var reticle_pose_pulse := 0.0
var skill_direction := 1.0
var prev_grounded := false
var prev_dash := false
var prev_air_jump := true
var initialized := false
var death_sprite: AnimatedSprite2D
var death_age := INF
var contact_shadow: Sprite2D
var held_weapon: Sprite2D
var rifle_idle_support: RifleIdleCanvas
var stationary_canvas: StandingShotCanvas
var _standing_cache: Dictionary = {}
var _standing_redraw_counter := 0
var _standing_signature := 0
var _had_muzzle_draw := false

func _ready() -> void:
	if not ResourceLoader.exists(FRAMES_PATH):
		return
	frames = load(FRAMES_PATH) as SpriteFrames
	if frames == null:
		return
	body.sprite_frames = frames
	var grade := ShaderMaterial.new()
	grade.shader = preload("res://assets/alise/alise_character_grade.gdshader")
	body.material = grade
	body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	body.centered = true
	stationary_canvas = StandingShotCanvas.new()
	stationary_canvas.name = "StandingShotCanvas"
	stationary_canvas.presenter = self
	stationary_canvas.texture_filter = body.texture_filter
	stationary_canvas.material = grade
	add_child(stationary_canvas)
	move_child(stationary_canvas, body.get_index())
	stationary_canvas.hide()
	held_weapon = Sprite2D.new()
	held_weapon.name = "HeldWeapon"
	held_weapon.texture_filter = body.texture_filter
	body.add_child(held_weapon)
	held_weapon.hide()
	rifle_idle_support = RifleIdleCanvas.new()
	rifle_idle_support.name = "RifleIdleBrace"
	rifle_idle_support.presenter = self
	add_child(rifle_idle_support)
	rifle_idle_support.hide()
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = glow # Only custom draw on this node; Body has its own blend/flash.
	muzzle.position = DEFAULT_MUZZLE
	kit.ability_fx.connect(_skill)
	kit.reticle_round.connect(_on_reference_reticle_round)
	_play_frame(PROVISIONAL[Pose.IDLE][0], 0, false)
	_install_world_presenters.call_deferred()

func _install_world_presenters() -> void:
	if not is_inside_tree():
		return
	var motion_path := "res://alise_motion_fx.gd"
	if ResourceLoader.exists(motion_path):
		motion_fx = load(motion_path).new()
		motor.get_parent().add_child(motion_fx)
	contact_shadow = Sprite2D.new()
	contact_shadow.name = "AliseContactShadow"
	contact_shadow.z_index = -1
	contact_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.26, 0.68, 1.0])
	fade.colors = PackedColorArray([Color(0.048,0.032,0.081,0.76), Color(0.048,0.032,0.081,0.58), Color(0.048,0.032,0.081,0.25), Color(0.048,0.032,0.081,0.0)])
	var texture := GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	contact_shadow.texture = texture
	motor.get_parent().add_child(contact_shadow)
	contact_shadow.position = Vector2(motor.global_position.x, BASE_SHADOW_POS.y)
	death_sprite = body.duplicate() as AnimatedSprite2D
	death_sprite.visible = false
	death_sprite.animation = &"muerte"
	death_sprite.z_index = 1
	motor.get_parent().add_child(death_sprite)

func _exit_tree() -> void:
	if is_instance_valid(contact_shadow):
		contact_shadow.queue_free()
	if is_instance_valid(motion_fx):
		motion_fx.queue_free()
	if is_instance_valid(death_sprite):
		death_sprite.queue_free()

func _skill(id: StringName, _at: Vector2, _target: Vector2, direction: float) -> void:
	if SKILLS.has(id):
		skill_id = id
		skill_left = SKILLS[id].y
		skill_direction = direction

func _on_reference_reticle_round(_a: Vector2, _b: Vector2, _dir: float, _index: int, _hit: bool) -> void:
	if skill_id == &"reticula" and skill_left > 0.0:
		reticle_pose_pulse = 0.065

func _present_reference_skill(left: bool) -> void:
	var elapsed: float = SKILLS[skill_id].y-skill_left
	var cell := -1
	match skill_id:
		&"ejecucion":
			cell = 0 if elapsed < 0.25 else 1
		&"recarga":
			cell = 2 if elapsed < 0.15 else 3
		&"reticula":
			cell = 5 if reticle_pose_pulse > 0.0 else 4
		&"burst":
			cell = 6 if elapsed < 0.08 else 7
	var faces_left := skill_direction < 0.0 if skill_id in [&"reticula",&"ascuas"] else left
	if cell < 0:
		_play_frame(&"habilidades_poses",int(SKILLS[skill_id].x),faces_left)
		return
	_play_frame(SKILL_CLIP,cell,faces_left)
	if skill_id == &"burst":
		body.position.y -= 12.0*smoothstep(0.065,0.22,elapsed)

func has_hd_body() -> bool:
	return frames != null and body.visible

func _clip_scale(clip: StringName) -> float:
	# Keep the standing HD pack at the original locomotion body height.
	var height_match: float = STANDING_SCALE[ATTACKS.find(clip)] if clip in ATTACKS else 1.0
	if clip == HURT_CLIP:
		height_match = 0.66
	if clip == SKILL_CLIP:
		height_match = 1.30
	if clip == &"muerte" or clip == &"esquiva" or clip == &"habilidades_poses":
		height_match = 0.77
	return alise_screen_scale * ArtFit.SIZE * height_match / _source_density(clip).y

func _source_density(clip: StringName) -> Vector2:
	if not MEDIA_SIZE.has(clip):
		return Vector2.ONE
	return frames.get_frame_texture(clip, 0).get_size() / MEDIA_SIZE[clip]

func _play_frame(clip: StringName, cell: int, left: bool) -> void:
	if body.animation != clip:
		body.animation = clip
	var target := clampi(cell,0,frames.get_frame_count(clip)-1)
	if body.frame != target or not is_zero_approx(body.frame_progress):
		body.set_frame_and_progress(target,0.0)
	if body.flip_h != left:
		body.flip_h = left
	var tex := frames.get_frame_texture(clip, body.frame)
	body.offset = Vector2(0.0, -tex.get_height() * 0.5)
	body.scale = Vector2(_source_density(clip).y / _source_density(clip).x, 1.0) * _clip_scale(clip)
	body.position = FOOT
	if clip in [HURT_CLIP,SKILL_CLIP]:
		var anchor: Vector2 = (HURT_PIVOTS if clip == HURT_CLIP else SKILL_PIVOTS)[body.frame]
		body.position += Vector2((tex.get_width()*0.5-anchor.x)*(-1.0 if left else 1.0),tex.get_height()-anchor.y)*body.scale
	# Feet midpoint in atlas pixels (not a changing alpha box). B's wide
	# drawing uses a shifted canvas origin; flip that correction explicitly.
	var slot := ATTACKS.find(clip)
	if slot >= 0:
		const A_PLANT := [A_IDLE_FEET_X, 15.0, 8.0, -9.0, -1.0, 27.5, 20.5, 18.5]
		const B_PLANT := [18.0, 43.5, -35.0, -28.0, 51.5, 47.0, 56.5, 62.5]
		var planted_x: float = (A_PLANT if slot == 0 else B_PLANT)[body.frame]
		body.position.x -= planted_x * body.scale.x * (-1.0 if left else 1.0)
	body.skew = 0.0
	body.rotation = 0.0

func _shot_cell() -> int:
	if shot_weapon == 0 and motor.shot_pitch > 0.0 and shot_clip == ATTACKS[0]:
		# Existing raised pistol pose; only the manually elevated shot uses it.
		return 5
	# All actual shots start on an authored upright muzzle pose. The rifle
	# keeps its brace during repeat fire; only the two pistols swap sheets.
	if shot_weapon == 1:
		return UPRIGHT_AIM[1]
	if shot_weapon == 2:
		# One anchored cel across the whole impulse. The wrist and shoulder
		# absorb the Magnum's weight instead of stepping to a different atlas plant.
		return UPRIGHT_AIM[0]
	if shot_clip == ATTACKS[1]:
		return 7 if shot_age >= shot_duration * 0.83 else UPRIGHT_AIM[1]
	if shot_age < minf(0.036, shot_duration * 0.22):
		return UPRIGHT_AIM[0]
	return 4 if shot_age < shot_duration * 0.64 else 6

func _present_shot() -> void:
	shot_pose_kick = standing_shot_kick()
	_play_frame(shot_clip, _shot_cell(), shooting_dir < 0.0)
	var duration: float = [0.082, 0.061, 0.124][shot_weapon]
	var impulse := 1.0 - smoothstep(0.005, duration, shot_age)
	# Tiny body compensation at the planted foot. The larger Magnum impulse
	# is drawn in the shoulder/forearm lattice and never moves the root.
	var lean: float = [0.0, 0.006, 0.010][shot_weapon]
	body.skew = -shooting_dir * lean * impulse
	_update_muzzle()


func standing_shot_kick() -> float:
	if not is_finite(shot_age):
		return 0.0
	# The accepted shot starts the jolt; release eases through the shoulder.
	# Stop before the next legitimate shot, even when Infernal fire is active.
	var end: float = minf(STANDING_RETURN[shot_weapon], shot_duration * 0.86)
	return lerpf(0.74, 1.0, smoothstep(0.0, 0.018, shot_age)) * (1.0 - smoothstep(0.019, end, shot_age))

func standing_shot_point(local: Vector2, dimensions: Vector2) -> Vector2:
	var base := body.transform * local
	var height := clampf(-local.y / dimensions.y, 0.0, 1.0)
	var side := local.x * shooting_dir / dimensions.x + 0.5
	# Zero displacement below the hip. The head follows the chest softly
	# while the aimed hand takes most of the impulse, not the planted boots.
	var chest := smoothstep(0.36,0.69,height) * lerpf(1.0,0.64,smoothstep(0.82,0.99,height))
	var reach := smoothstep(0.56,0.90,side) * smoothstep(0.42,0.63,height)
	var force: Vector3 = STANDING_KICK[shot_weapon]
	var cloth: Vector2 = legacy.silk_deform_at(Vector2(side*176.0, (1.0-height)*168.0))
	var pixel := dimensions * body.scale / Vector2(176,168)
	var compression := smoothstep(0.0,SHOT_LANDING_SETTLE,land_left)
	# A braced transfer through the hips and knees. The authored boot
	# anchors remain intact; the stock and muzzle use the same upper solve.
	var knee := smoothstep(0.09,0.27,height)*(1.0-smoothstep(0.42,0.61,height))
	var hip := smoothstep(0.26,0.43,height)*(1.0-smoothstep(0.56,0.66,height))
	var brace := Vector2(-shooting_dir*(0.54*knee+1.20*hip),0.64*knee+1.52*hip)*shot_pose_kick

	# Continue the airborne follow-through from a lightly compressed shoulder.
	# Both recoil and landing compression go to zero below the pelvis.
	return base + brace + shot_pose_kick * Vector2(-shooting_dir * (force.x*chest + force.y*reach), -force.z*reach) \
		+ Vector2(shooting_dir * 1.8, 3.2) * compression * chest \
		+ cloth * pixel * Vector2(shooting_dir,1.0)

func idle_motion(uv: Vector2, clock: float) -> Vector2:
	# The chest expands by a small amount; the pelvis/soles never breathe.
	# The face translates as a unit, while the hair roots remain attached.
	var breath := 0.58*sin(clock*2.55) + 0.42*sin(clock*2.55-0.43)
	var upper := 1.0-smoothstep(0.45,0.68,uv.y)
	var ribs := smoothstep(0.24,0.39,uv.y)*(1.0-smoothstep(0.53,0.64,uv.y))
	var free_hair := (1.0-smoothstep(0.19,0.40,uv.x))*smoothstep(0.15,0.31,uv.y) \
		*(1.0-smoothstep(0.46,0.60,uv.y))
	var free_cape := (1.0-smoothstep(0.27,0.55,uv.x))*smoothstep(0.51,0.66,uv.y) \
		*(1.0-smoothstep(0.85,0.96,uv.y))
	var hair := Vector2(sin(clock*4.1-uv.y*9.3),0.75*cos(clock*3.7-uv.x*6.1))*2.1*free_hair
	var cape := Vector2(sin(clock*2.6-uv.y*8.4-0.85),cos(clock*3.0-uv.x*6.4-0.62))*1.7*free_cape
	var attend := Vector2((uv.x-0.48)*3.2*ribs, -1.28*upper)*breath
	return attend+hair+cape

func skill_body_beat(id: StringName, fraction: float) -> Vector2:
	if not SKILL_BODY_BEATS.has(id):
		return Vector2.ZERO
	var keys: Array = SKILL_BODY_BEATS[id]
	var u := clampf(fraction,0.0,1.0)
	# Anticipation ends just ahead of the already-authoritative hit.
	var release: float = {&"ascuas":0.50,&"ejecucion":0.41,&"reticula":0.27,&"escudo":0.19}.get(id,0.31)
	if u < release:
		return keys[0] * sin(PI*0.5*u/release)
	if u < release + 0.20:
		return keys[0].lerp(keys[1],smoothstep(release,release+0.12,u))
	if u < 0.78:
		return keys[1].lerp(keys[2],smoothstep(release+0.20,0.78,u))
	return keys[2]*(1.0-smoothstep(0.78,1.0,u))

func stationary_point(local: Vector2, dimensions: Vector2) -> Vector2:
	if pose == Pose.ATTACK:
		return standing_shot_point(local,dimensions)
	var f := -1.0 if body.flip_h else 1.0
	var uv := Vector2(local.x*f/dimensions.x+0.5,local.y/dimensions.y+1.0)
	var base := body.transform*local
	if pose == Pose.IDLE:
		var settle: float = legacy.travel_lean*(1.0-smoothstep(0.02,0.17,age))
		return base+(idle_motion(uv,seconds)+Vector2(-2.3*settle,0.9*absf(settle)) \
			*(1.0-smoothstep(0.39,0.71,uv.y)))*Vector2(f,1.0)
	if pose == Pose.SKILL:
		var duration: float = SKILLS[skill_id].y
		var elapsed := duration-skill_left
		var beat := skill_body_beat(skill_id,elapsed/duration)
		if skill_id == &"reticula":
			beat += Vector2(-1.7,-0.75)*smoothstep(0.0,0.055,reticle_pose_pulse)
		if skill_id == &"danza":
			for hit in [0.0,0.20,0.43]:
				if elapsed >= hit:
					beat += Vector2(2.18,-1.07)*(1.0-smoothstep(hit,hit+0.072,elapsed))
		var grounded := 1.0-smoothstep(0.55,0.97,uv.y)
		var lead := smoothstep(0.55,0.87,uv.x)*(1.0-smoothstep(0.50,0.66,uv.y))
		return base+beat*Vector2(f,1.0)*grounded*(0.78+lead*0.39)
	return base

func _magitech_pistol_pose(dimensions: Vector2, facing: float, alternate: bool) -> Transform2D:
	var pair: Vector4 = (HandWeapon.HD_B if alternate else HandWeapon.HD_A)[body.frame]
	if not alternate and body.frame == 0:
		pair = Vector4(114.0,91.0,133.5,119.0)
	var size := dimensions/Vector2(176,168)
	var pivot := Vector2(dimensions.x*0.5,dimensions.y)
	var grip_local := Vector2(pair.x,pair.y)*size-pivot
	var tip_local := Vector2(pair.z,pair.w)*size-pivot
	grip_local.x *= facing
	tip_local.x *= facing
	var grip := stationary_point(grip_local,dimensions)
	var tip := stationary_point(tip_local,dimensions)
	var x_axis := (tip-grip)/HandWeapon.PAINTED_BARREL
	var y_axis := -x_axis.orthogonal()*facing
	return Transform2D(x_axis,y_axis,grip)

func _standing_layout(region: Rect2, texture_size: Vector2, masks: Array[Rect2], lite: bool) -> Dictionary:
	var key := str([region,texture_size,masks,lite])
	if _standing_cache.has(key):
		return _standing_cache[key]
	var columns := PackedFloat32Array([0.0,0.28,0.46,0.62,0.80,1.0] if lite else SHOT_MESH_X)
	var rows := PackedFloat32Array([0.0,0.23,0.35,0.49,0.68,0.88,1.0] if lite else SHOT_MESH_Y)
	if not masks.is_empty():
		columns = HandWeapon.cut_axis(columns,masks,0,176.0)
		rows = HandWeapon.cut_axis(rows,masks,1,168.0)
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var weights: Array[Vector4] = []
	for y in rows:
		for x in columns:
			var point := Vector2(x,y)
			points.append(point)
			var h := 1.0-y
			weights.append(Vector4(smoothstep(0.36,0.69,h)*lerpf(1.0,0.64,smoothstep(0.82,0.99,h)),
				smoothstep(0.56,0.90,x)*smoothstep(0.42,0.63,h),
				smoothstep(0.09,0.27,h)*(1.0-smoothstep(0.42,0.61,h)),
				smoothstep(0.26,0.43,h)*(1.0-smoothstep(0.56,0.66,h))))
			uv.append((region.position+Vector2(0.5,0.5)+point*(region.size-Vector2.ONE))/texture_size)
	var row := columns.size()
	for y in range(rows.size()-1):
		for x in range(row-1):
			var center := Vector2((columns[x]+columns[x+1])*88.0,(rows[y]+rows[y+1])*84.0)
			if not masks.is_empty() and HandWeapon.is_masked(center,masks):
				continue
			var index := y*row+x
			indices.append_array(PackedInt32Array([index,index+1,index+row+1,index,index+row+1,index+row]))
	if _standing_cache.size() >= 64:
		_standing_cache.clear()
	var layout := {"points":points,"uv":uv,"indices":indices,"weights":weights}
	_standing_cache[key] = layout
	return layout


func draw_standing_shot(canvas: Node2D) -> void:
	if pose not in [Pose.ATTACK,Pose.IDLE,Pose.SKILL] or not body.visible:
		return
	var tex := frames.get_frame_texture(body.animation, body.frame)
	var atlas := tex as AtlasTexture
	var region := atlas.region if atlas else Rect2(Vector2.ZERO,tex.get_size())
	var base_tex := atlas.atlas if atlas else tex
	var dimensions := tex.get_size()
	var verts := PackedVector2Array()
	var facing := -1.0 if body.flip_h else 1.0
	var compact := pose == Pose.ATTACK and shot_weapon == 1 and body.animation == ATTACKS[1] and body.frame == UPRIGHT_AIM[1]
	var alternate := body.animation == ATTACKS[1]
	var use_pistol: bool = (pose == Pose.IDLE and motor.weapon == 0) or (pose == Pose.ATTACK and shot_weapon == 0)
	var pistol_cuts := HandWeapon.pistol_cuts(alternate,body.frame) if pose in [Pose.ATTACK,Pose.IDLE] and body.animation in ATTACKS else []
	var masks: Array[Rect2] = []
	masks.assign(HandWeapon.HD_RIFLE_MASK if compact else pistol_cuts)
	var layout := _standing_layout(region,base_tex.get_size(),masks,legacy.mobile_art_level() >= 2)
	if use_pistol and not pistol_cuts.is_empty():
		canvas.draw_set_transform_matrix(_magitech_pistol_pose(dimensions,facing,alternate))
		canvas.draw_texture_rect(HandWeapon.pistol_texture(alternate),HandWeapon.BOXES[0],false,body.modulate*HandWeapon.SHEEN)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	var points: PackedVector2Array = layout.points
	verts.resize(points.size())
	var transform := body.transform
	var pixel := dimensions*body.scale/Vector2(176,168)
	var compression := smoothstep(0.0,SHOT_LANDING_SETTLE,land_left)
	var force: Vector3 = STANDING_KICK[shot_weapon]
	var weights: Array = layout.weights
	var fast_attack := pose == Pose.ATTACK and facing == shooting_dir
	for i in points.size():
		var point := points[i]
		var local := Vector2((point.x-0.5)*dimensions.x*facing,(point.y-1.0)*dimensions.y)
		if fast_attack:
			# Identical standing-shot formula, but static chest/arm/knee
			# weights and engine properties are fetched only once per grid/draw.
			var w: Vector4 = weights[i]
			var cloth: Vector2 = legacy.silk_deform_at(point*Vector2(176,168))
			var brace := Vector2(-shooting_dir*(0.54*w.z+1.20*w.w),0.64*w.z+1.52*w.w)*shot_pose_kick
			verts[i] = transform*local+brace+shot_pose_kick*Vector2(-shooting_dir*(force.x*w.x+force.y*w.y),-force.z*w.y) \
				+Vector2(shooting_dir*1.8,3.2)*compression*w.x+cloth*pixel*Vector2(shooting_dir,1.0)
		else:
			verts[i] = stationary_point(local,dimensions)

	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),layout.indices,verts,
		PackedColorArray([body.modulate]),layout.uv,PackedInt32Array(),PackedFloat32Array(),base_tex.get_rid())

	var drawn_weapon: int = shot_weapon if pose == Pose.ATTACK else (motor.weapon if pose == Pose.IDLE else 0)
	if drawn_weapon > 0:
		# Draw the hand attachment in the same space as the mesh; the regular
		# Sprite2D inheritance/interpolation can lag a new firing cel by a tick.
		canvas.draw_set_transform_matrix(body.transform * _hd_weapon_pose(body.animation,body.frame))
		canvas.draw_texture_rect(HandWeapon.TEXTURES[drawn_weapon],HandWeapon.BOXES[drawn_weapon],false,body.modulate*HandWeapon.SHEEN)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
		if compact:
			var receiver := body.transform * _hd_weapon_pose(body.animation,body.frame)
			var map_source := func(pos: Vector2) -> Vector2:
				var point := (pos / Vector2(176,168) - Vector2(0.5,1.0)) * dimensions
				point.x *= facing
				return standing_shot_point(point,dimensions)
			HandWeapon.draw_compact_brace(canvas,map_source,receiver,receiver.x.length(),true)
		elif pose == Pose.ATTACK and drawn_weapon == 1:
			draw_hd_rifle_support(canvas, true)


func hd_rifle_support_points(aimed: bool) -> PackedVector2Array:
	# Measured on the active HD B cels: arm joins the near shoulder in the
	# standing low-ready sheet and the shoulder seam in the aim sheet.
	var clip := body.animation
	var cell := body.frame
	var dimensions := frames.get_frame_texture(clip, cell).get_size()
	var unit := dimensions / Vector2(176,168)
	var facing := -1.0 if body.flip_h else 1.0
	var shoulder_uv := Vector2(111,41) if aimed else Vector2(107,57)
	var shoulder_local := shoulder_uv * unit - Vector2(dimensions.x * 0.5,dimensions.y)
	shoulder_local.x *= facing
	var shoulder := stationary_point(shoulder_local,dimensions)
	var held := body.transform * _hd_weapon_pose(clip,cell)
	return HandWeapon.rifle_support(shoulder,held * HandWeapon.RIFLE_FOREGRIP,held.x.length(),facing)


func draw_hd_rifle_support(canvas: Node2D, aimed: bool) -> void:
	var pixel := (body.transform * _hd_weapon_pose(body.animation,body.frame)).x.length()
	HandWeapon.draw_rifle_support(canvas, hd_rifle_support_points(aimed),pixel)


func _air_frame(clip: StringName, cell: int, left: bool) -> void:
	_play_frame(clip, cell, left)
	var fit: Vector3 = (ArtFit.DOUBLE if clip == &"doble_salto" else ArtFit.JUMP)[cell]
	var tex := frames.get_frame_texture(clip, cell)
	var px := fit.z * ArtFit.SIZE * (alise_screen_scale / 0.395)
	body.scale = Vector2.ONE * px
	body.position = FOOT + Vector2((tex.get_width() * 0.5 - fit.x) * px * (-1.0 if left else 1.0),
		(tex.get_height() - fit.y) * px)
	# Centered facing changes and the transition from tuck to extension
	# use the same explicit art anchor even if the authored canvas differs.


func begin_shot(combo: int, kind: int, duration: float, direction: float, fallback: Vector2) -> Vector2:
	landing_shot_bridge = false
	_air_shot_serial = -1 if motor.is_on_floor() else motor.shot_count
	shot_weapon = kind
	shot_duration = duration
	shooting_dir = direction
	shot_clip = ATTACKS[(combo + 1) % 2] if kind == 0 else ATTACKS[1 if kind == 1 else 0]
	hd_stationary_shot = frames != null and kit.burst_left <= 0.0 and not motor.is_crouching \
		and not _moving(motor.velocity.x, motor.is_on_floor())
	if not hd_stationary_shot:
		shot_age = INF
		if motor.is_crouching:
			return legacy.crouch_hand_muzzle(direction,kind,combo)
		return legacy.burst_hand_muzzle(direction, fallback) if kit.burst_left > 0.0 else legacy.moving_hand_muzzle(direction, fallback, kind, combo)
	shot_age = 0.0
	_present_shot()
	# Confirmed impacts keep their existing shake. Firing in empty space
	# no longer moves the camera or rocks the whole stationary sprite.
	return muzzle.global_position

func _hd_weapon_pose(clip: StringName, cell: int) -> Transform2D:
	var pair: Vector4 = (HandWeapon.HD_A if clip == ATTACKS[0] else HandWeapon.HD_B)[cell]
	if shot_weapon == 1 and clip == ATTACKS[1] and cell == UPRIGHT_AIM[1]:
		pair = HandWeapon.HD_RIFLE_AIM
	var dimensions := frames.get_frame_texture(clip, cell).get_size()
	var unit := dimensions / Vector2(176,168)
	var grip := Vector2(pair.x,pair.y) * unit - Vector2(dimensions.x * 0.5, dimensions.y)
	var ray := Vector2(pair.z-pair.x,pair.w-pair.y) * unit
	var facing := -1.0 if body.flip_h else 1.0
	var held := Transform2D(ray.angle(), Vector2.ONE * unit.y, 0.0,grip) if facing > 0 else Transform2D(
		Vector2(-cos(ray.angle()), sin(ray.angle())) * unit.y,
		Vector2(sin(ray.angle()), cos(ray.angle())) * unit.y, Vector2(-grip.x,grip.y))
	if pose == Pose.ATTACK or (hd_stationary_shot and shot_age == 0.0 and clip == shot_clip):
		var inverse := body.transform.affine_inverse()
		var anchor := inverse * standing_shot_point(held.origin,dimensions)
		var tip := inverse * standing_shot_point(held * Vector2(24.0,0.0),dimensions)
		var magnum_lift := 0.075 * shot_pose_kick if shot_weapon == 2 else 0.0
		var twist: float = (tip-anchor).angle() - held.x.angle() - (motor.shot_pitch+magnum_lift)*facing
		return Transform2D(held.x.rotated(twist),held.y.rotated(twist),anchor)
	if pose == Pose.IDLE:
		var inverse := body.transform.affine_inverse()
		var grip_at := inverse * stationary_point(held.origin,dimensions)
		var ahead := inverse * stationary_point(held * Vector2(20.0,0.0),dimensions)
		var arc_amount := (ahead-grip_at).angle()-held.x.angle()
		return Transform2D(held.x.rotated(arc_amount),held.y.rotated(arc_amount),grip_at)
	return held

func _present_held_weapon() -> void:
	var weapon: int = shot_weapon if pose == Pose.ATTACK else motor.weapon
	if kit.burst_left > 0.0 or not body.visible or body.animation not in ATTACKS or weapon <= 0:
		held_weapon.hide()
		return
	if held_weapon.texture != HandWeapon.TEXTURES[weapon]:
		held_weapon.texture = HandWeapon.TEXTURES[weapon]
	var box: Rect2 = HandWeapon.BOXES[weapon]
	# Texture pixels per drawn unit, whatever size the prop is shown at.
	var fit := box.size / held_weapon.texture.get_size()
	held_weapon.offset = box.get_center() / fit
	held_weapon.self_modulate = HandWeapon.SHEEN
	held_weapon.transform = _hd_weapon_pose(body.animation, body.frame).scaled_local(fit)
	held_weapon.show()

func _update_muzzle() -> void:
	if shot_weapon > 0:
		muzzle.position = body.transform * (_hd_weapon_pose(shot_clip, body.frame) * Vector2(HandWeapon.MUZZLES[shot_weapon],0))
		return
	var size := frames.get_frame_texture(shot_clip, body.frame).get_size()
	if not HandWeapon.pistol_cuts(shot_clip == ATTACKS[1],body.frame).is_empty():
		muzzle.position = _magitech_pistol_pose(size,shooting_dir,shot_clip == ATTACKS[1]) * Vector2(HandWeapon.MUZZLES[0],0.0)
		return
	var coord := _muzzle_pixel(shot_clip, body.frame)
	var local := coord * _source_density(shot_clip) - Vector2(size.x * 0.5, size.y)
	muzzle.position = standing_shot_point(Vector2(local.x * shooting_dir, local.y),size)

func _muzzle_pixel(clip: StringName, cell: int) -> Vector2:
	# Authored against the delivered 50% cels. The marker is mirrored around
	# x=0, not around a changing alpha bounding box.
	const PISTOL := [Vector2(288,74), Vector2(289,63), Vector2(292,57), Vector2(285,15), Vector2(252,170), Vector2(241,213)]
	const PISTOL_B := [Vector2(325,127), Vector2(332,128), Vector2(287,53), Vector2(323,36), Vector2(329,104), Vector2(160,259)]
	return (PISTOL_B if clip == ATTACKS[1] else PISTOL)[clampi(cell-2, 0, 5)]

func notify_hurt(fatal: bool, source: Vector2) -> void:
	if frames == null:
		return
	hurt_left = 0.20 if not fatal else 0.0
	shooting_dir = motor.facing if source == Vector2.INF else (1.0 if source.x >= motor.global_position.x else -1.0)
	if fatal:
		pose = Pose.DEATH
		rifle_idle_support.hide()
		_begin_death()
	else:
		var keep_stride: bool = motor.is_crouching or _moving(motor.velocity.x, motor.is_on_floor())
		if not keep_stride and kit.burst_left <= 0.0:
			rifle_idle_support.hide()
			_present_hurt(0.0)
			body.visible = true
			body.self_modulate.a = 1.0
			stationary_canvas.hide()
			legacy.visible = false
		var vfx := get_node_or_null("/root/VFXManager")
		if is_instance_valid(vfx):
			vfx.flash_enemy(legacy if keep_stride and not body.visible else body)

func _present_hurt(elapsed: float) -> void:
	var cell := 0 if elapsed < 0.04 else (1 if elapsed < 0.095 else (2 if elapsed < 0.145 else 3))
	_play_frame(HURT_CLIP,cell,motor.facing < 0.0)
	# The sheet supplies the reaction. Do not add a second full-body kick.
	body.skew = 0.0

func _begin_death() -> void:
	if not is_instance_valid(death_sprite):
		return
	death_age = 0.0
	death_sprite.global_position = to_global(FOOT)
	death_sprite.reset_physics_interpolation()
	death_sprite.scale = Vector2.ONE * _clip_scale(&"muerte")
	death_sprite.flip_h = motor.facing < 0.0
	death_sprite.modulate = Color.WHITE
	death_sprite.visible = true
	_draw_death_frame(0)
	if is_instance_valid(motion_fx):
		motion_fx.death(death_sprite.position - FOOT, motor.facing)

func _draw_death_frame(cell: int) -> void:
	death_sprite.set_frame_and_progress(cell, 0.0)
	death_sprite.offset = Vector2(0, -frames.get_frame_texture(&"muerte", cell).get_height() * 0.5)

func _process(delta: float) -> void:
	if death_age == INF or not is_instance_valid(death_sprite):
		return
	death_age += delta
	var fps := frames.get_animation_speed(&"muerte")
	var slow_age := minf(death_age, 0.25) * 0.56 + maxf(0, death_age - 0.25)
	var last := frames.get_frame_count(&"muerte") - 1
	_draw_death_frame(mini(last, int(slow_age * fps)))
	# Hold the final cel without looping; fade after the existing instant respawn.
	var fade_at := float(last + 1) / fps + 0.22
	death_sprite.modulate.a = 1.0 - smoothstep(fade_at, fade_at + 0.27, death_age)
	if death_sprite.modulate.a <= 0.0:
		death_sprite.visible = false
		death_age = INF

func step(dt: float, vx: float, vy: float, grounded: bool, dashing: bool, jump_available: bool) -> void:
	if frames == null:
		return
	seconds += dt
	age += dt
	hurt_left = maxf(hurt_left-dt, 0.0)
	dodge_left = maxf(dodge_left-dt, 0.0)
	land_left = maxf(land_left-dt, 0.0)
	skill_left = maxf(skill_left-dt, 0.0)
	reticle_pose_pulse = maxf(0.0,reticle_pose_pulse-dt)

	var feet := to_global(FOOT)
	if is_instance_valid(contact_shadow):
		# Cosmetic only: stick to existing cathedral floor, not the airborne
		# character. Shrink and fade as she rises.
		var height := clampf((BASE_SHADOW_POS.y - feet.y) / 230.0, 0.0, 1.0)
		contact_shadow.visible = feet.x >= -540.0 and feet.x <= 1820.0 and feet.y <= 628.0
		contact_shadow.global_position = Vector2(feet.x, BASE_SHADOW_POS.y + 1.0)
		contact_shadow.scale = Vector2(lerpf(1.22, 0.63, height), lerpf(0.23, 0.12, height))
		contact_shadow.modulate.a = lerpf(0.90, 0.13, height)
	if initialized:
		if grounded and not prev_grounded:
			land_left = SHOT_LANDING_SETTLE
			land_clip = &"salto" if prev_air_jump else &"doble_salto"
			if _air_shot_serial == motor.shot_count and motor.attack_left > 0.0 and shot_weapon == motor.weapon \
					and kit.burst_left <= 0.0 and not motor.is_crouching and not dashing and not _moving(vx, grounded):
				hd_stationary_shot = true
				landing_shot_bridge = true
				# Continue the real air shot's timer. Never spawn another projectile
				# or replay its flash when the feet reach the ground.
				shot_age = clampf(shot_duration-motor.attack_left, 0.0, shot_duration)
			_air_shot_serial = -1
			if is_instance_valid(motion_fx):
				motion_fx.land(feet)
		if dashing and not prev_dash and kit.burst_left <= 0.0 and is_instance_valid(motion_fx):
			motion_fx.dash_start(feet - FOOT, motor.facing)
		if prev_dash and not dashing and kit.burst_left <= 0.0:
			dodge_left = 0.13 if grounded else 0.0
			if is_instance_valid(motion_fx):
				motion_fx.dash_end(feet - FOOT, motor.facing)
				if dodge_left > 0.0 and absf(motor.intent_axis) < 0.15:
					motion_fx.dodge(feet - FOOT, motor.facing)
		if prev_air_jump and not jump_available and not grounded and is_instance_valid(motion_fx):
			motion_fx.double_jump(feet - FOOT, motor.facing)
	prev_grounded = grounded
	prev_dash = dashing
	prev_air_jump = jump_available
	initialized = true
	if _moving(vx, grounded):
		# Do not resume an old stationary gun pose if the player taps right
		# and releases it before that shot's cooldown expires.
		hd_stationary_shot = false
	var next := _resolve(vx, vy, grounded, dashing, jump_available)
	if next != pose:
		pose = next
		age = 0.0
	body.visible = pose in [Pose.IDLE, Pose.ATTACK, Pose.DODGE, Pose.HURT, Pose.SKILL, Pose.LAND] \
		or (motor.attack_left <= 0.0 and pose in [Pose.RISE, Pose.APEX, Pose.FALL, Pose.DOUBLE_JUMP])
	legacy.visible = not body.visible
	var left: bool = legacy.visual_facing < 0.0
	match pose:
		Pose.IDLE:
			if motor.weapon == 1:
				_play_frame(ATTACKS[1], 1, left)
			else:
				_play_frame(PROVISIONAL[Pose.IDLE][0], 0, left)

		Pose.RISE, Pose.APEX, Pose.FALL, Pose.DOUBLE_JUMP:
			if body.visible:
				var clip := &"doble_salto" if pose == Pose.DOUBLE_JUMP else &"salto"
				var cell := 0 if age < 0.022 and vy < -375.0 else (1 if vy < -205.0 else (2 if vy < -96.0 else
					(3 if vy < 35.0 else (4 if vy < 150.0 else (5 if vy < 290.0 else 6)))))
				_air_frame(clip, cell, left)
		Pose.LAND:
			if age < 0.038:
				_air_frame(&"salto", 6, left)
			else:
				_air_frame(land_clip, 7, left)
		Pose.DASH:
			_echo_dash()
		Pose.CROUCH:
			# One authored family for idle, attack and recovery. The old
			# dodge-sheet crouch abruptly swapped size and costume on fire.
			pass
		Pose.DODGE:
			# Only if neutral and already nearly stationary. Never replace
			# a planted running step with a stationary slide pose.
			_play_frame(&"esquiva", 4 + clampi(int((age / 0.13) * 4.0), 0, 3), left)
		Pose.ATTACK:
			_present_shot()
		Pose.HURT:
			_present_hurt(0.20 - hurt_left)
		Pose.SKILL:
			_present_reference_skill(left)
		_:
			pass
	_present_held_weapon()
	var mesh_active := pose in [Pose.ATTACK,Pose.IDLE,Pose.SKILL] and body.visible
	body.self_modulate.a = 0.0 if mesh_active else 1.0
	held_weapon.self_modulate.a = 0.0 if mesh_active else 1.0
	stationary_canvas.visible = mesh_active
	rifle_idle_support.visible = pose == Pose.IDLE and motor.weapon == 1 and body.visible
	_standing_redraw_counter += 1
	var signature := hash([pose,body.animation,body.frame,body.flip_h,motor.shot_count,motor.weapon])
	# Lite only: 30 Hz subpixel body warp, immediate for real new attack
	# cels and all arm/weapon transitions. The motor remains at 60 Hz.
	var refresh_mesh: bool = legacy.mobile_art_level() < 3 or signature != _standing_signature or _standing_redraw_counter%2==0
	if refresh_mesh:
		_standing_signature = signature
		if rifle_idle_support.visible:
			rifle_idle_support.queue_redraw()
		if mesh_active:
			stationary_canvas.queue_redraw()
	var muzzle_now := pose == Pose.ATTACK
	if muzzle_now or _had_muzzle_draw:
		queue_redraw()
	_had_muzzle_draw = muzzle_now
	if is_finite(shot_age):
		shot_age += dt

func _moving(vx: float, grounded: bool) -> bool:
	return not grounded or absf(vx) >= 19.0 or absf(motor.intent_axis) >= 0.15

func _resolve(vx: float, vy: float, grounded: bool, dashing: bool, jump_available: bool) -> Pose:
	# Locomotion has priority over decorative poses. The original Rig has
	# separate moving-fire assets, so the legs keep exactly the same gait.
	if dashing:
		return Pose.LEGACY if kit.burst_left > 0.0 else Pose.DASH
	if not grounded:
		if kit.burst_left > 0.0:
			return Pose.LEGACY
		if not jump_available:
			return Pose.DOUBLE_JUMP
		if absf(vy) <= 96.0:
			return Pose.APEX
		return Pose.RISE if vy < 0.0 else Pose.FALL
	if motor.is_crouching:
		return Pose.CROUCH
	if _moving(vx, grounded):
		return Pose.LEGACY if kit.burst_left > 0.0 else Pose.RUN
	if hurt_left > 0.0:
		return Pose.LEGACY if kit.burst_left > 0.0 else Pose.HURT
	if skill_left > 0.0 and (skill_id == &"burst" or (kit.burst_left <= 0.0 and not (motor.attack_left > 0.0 and hd_stationary_shot))):
		return Pose.SKILL
	if kit.burst_left > 0.0:
		return Pose.LEGACY
	if motor.attack_left > 0.0 and hd_stationary_shot:
		return Pose.ATTACK
	if dodge_left > 0.0 and motor.attack_left <= 0.0:
		return Pose.DODGE
	if land_left > 0.0:
		return Pose.LAND
	return Pose.IDLE

func _echo_dash() -> void:
	if not is_instance_valid(motion_fx):
		return
	var cel: Dictionary = legacy.base_dash_echo()
	if not cel.is_empty():
		motion_fx.dash_sample(legacy.global_transform, cel.texture, cel.source, cel.dest, ArtFit.dash_frame(1.0-motor.dash_left/motor.DASH_TIME))

func _draw() -> void:
	if frames == null or pose != Pose.ATTACK or landing_shot_bridge:
		return
	var pitch: float = motor.shot_pitch
	if shot_weapon == 1:
		draw_set_transform(muzzle.position,-pitch*shooting_dir)
		RifleLook.draw_muzzle(self,Vector2.ZERO,shooting_dir,shot_age,kit.reload_left > 0.0)
		draw_set_transform(Vector2.ZERO)
		return
	if shot_age > 0.056:
		return
	var life := 1.0 - shot_age / 0.056
	var at := muzzle.position
	var dir := Vector2(shooting_dir*cos(pitch),-sin(pitch))
	var n := Vector2(-dir.y*shooting_dir,dir.x*shooting_dir)
	var power: float = [1.0, 0.8, 1.3][shot_weapon]
	if kit.reload_left > 0.0:
		power *= 1.25
	if shot_weapon == 2:
		draw_circle(at, 15.0*power*life, Color(1.0,0.43,0.13,life*0.26),true,-1.0,true)
		for sign_y in [-1.0,1.0]:
			draw_line(at, at+dir*12.0*power+n*sign_y*11.0*life,Color(1.0,0.76,0.47,life*0.61),2.1,true)
	draw_circle(at, 11.0*power*life, Color(1.0, 0.37, 0.13, life * 0.29), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([at + n*5.0, at + dir * (36.0 * power), at - n*5.0, at - dir * 4.0]), Color(1, 0.62, 0.34, life))
	for side: float in [-1.0,1.0]:
		draw_colored_polygon(PackedVector2Array([at-dir*2.0,at+(dir*0.62+n*side).normalized()*19.0*power*life+dir*3.0,at+dir*8.0]),Color(1.0,0.55,0.25,life*0.85))
	draw_line(at, at + dir * 20.0*power, Color(1.0, 0.96, 0.79, life), 3.2, true)
