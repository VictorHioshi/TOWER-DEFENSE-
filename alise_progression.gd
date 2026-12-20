extends Node
## Local progression for the playable Pistolero. Other classes are data only.
signal changed
signal xp_gained(amount: int, attained_level: int)

const SAVE_PATH := "user://alise_progression_v1.cfg"
const MAX_LEVEL := 200
const PASSIVE_MILESTONES: Array[int] = [2,3,5,8,13,21]
const BASE_HP := 100
const STAT_LIMIT := 40
const STAT_IDS: Array[StringName] = [&"vitalidad",&"potencia",&"magia",&"defensa",&"critico"]
const STAT_TITLES := {
	&"vitalidad":"Vitalidad", &"potencia":"Ataque físico", &"magia":"Ataque mágico",
	&"defensa":"Defensa", &"critico":"Prob. crítica"
}
const STAT_INCREMENTS := {
	&"vitalidad":"+2 HP", &"potencia":"+0,75% físico", &"magia":"+0,75% magia y fuego",
	&"defensa":"+0,5 puntos de reducción", &"critico":"+0,5 puntos de prob. crítica"
}
const BASE_CRIT_CHANCE := 0.10
const BASE_CRIT_DAMAGE := 0.40
const PLAYABLE_CLASS := &"pistolero"
const FINALE_REWARDS: Array[StringName] = [&"fuego", &"escudo"]
# Burst values are additive contributions to that stat, not multipliers.
const CLASSES := {
	&"pistolero": {"title":"Pistolero","physical":0.20,"defense":0.20,"magic":0.30},
	&"mago": {"title":"Mago","physical":0.05,"defense":0.14,"magic":0.48},
	&"asesino": {"title":"Asesino","physical":0.31,"defense":0.12,"magic":0.22},
	&"lancero": {"title":"Lancero","physical":0.26,"defense":0.24,"magic":0.20},
	&"arquero": {"title":"Arquero","physical":0.24,"defense":0.13,"magic":0.30},
	&"guerrero": {"title":"Guerrero","physical":0.29,"defense":0.28,"magic":0.12},
	&"nigromante": {"title":"Nigromante","physical":0.10,"defense":0.22,"magic":0.39},
	&"defensor": {"title":"Defensor","physical":0.14,"defense":0.44,"magic":0.0},
}
const PASSIVES := {
	&"maestria_pistolas": {"title":"Cadena infernal","description":"El remate del enlace da +12 de carga fuera de Burst","rank":2,"requires":&""},
	&"maestria_rifle": {"title":"Mira del halcón","description":"Un impacto aéreo marca: tu siguiente bala suma 16 de daño base","rank":2,"requires":&""},
	&"maestria_magnum": {"title":"Quiebraguardias","description":"Acierta en una apertura para romper la armadura durante 1,5 s","rank":2,"requires":&""},
	&"pulso": {"title":"Pulso firme","description":"+6% de daño físico","rank":2,"requires":&""},
	&"mira": {"title":"Mira precisa","description":"+5 pts. de prob. crítica","rank":2,"requires":&""},
	&"temple": {"title":"Temple","description":"5% menos daño recibido","rank":2,"requires":&""},
	&"cuervo": {"title":"Cuervo carmesí","description":"+10% físico en Burst","rank":3,"requires":&"pulso"},
	&"ascua": {"title":"Ascua latente","description":"+10% mágico en Burst","rank":3,"requires":&"mira"},
	&"blindaje": {"title":"Blindaje carmesí","description":"10% menos daño en Burst","rank":3,"requires":&"temple"},
}
const WEAPON_NAMES: Array[String] = ["Doble pistola", "Rifle", "Magnum"]
const DEFAULT_ACTIVE_SKILLS: Array[int] = [0,1,5]
const BASIC_SKILL_COUNT := 6
const WEAPON_PASSIVE_IDS: Array[StringName] = [&"maestria_pistolas",&"maestria_rifle",&"maestria_magnum"]
const PASSIVE_ORDER: Array[StringName] = [&"pulso",&"mira",&"temple",&"cuervo",&"ascua",&"blindaje"]

var _stat_ranks: Dictionary = {}
var _cleared_missions: Array[int] = []
var lancer_support_enabled := false
var equipped_weapon := 0
var active_skills: Array[int] = DEFAULT_ACTIVE_SKILLS.duplicate()
var total_xp := 0
var level := 1
var owned: Array[StringName] = []
var finale_defeated := false
var finale_reward: StringName = &""
var _save_path := SAVE_PATH
var crit_rng := RandomNumberGenerator.new()
var _crit_roll_for_test := -1.0

func _ready() -> void:
	crit_rng.randomize()
	load_from(_save_path)

static func xp_for_next(from_level: int) -> int:
	if from_level >= MAX_LEVEL:
		return 0
	var l := maxi(1,from_level)
	return 70 + l*30 + roundi(pow(float(l-1),1.18)*5.0)

static func required_total(for_level: int) -> int:
	var result := 0
	for rank in range(1,clampi(for_level,1,MAX_LEVEL)):
		result += xp_for_next(rank)
	return result

func _calculate_level() -> void:
	var left := total_xp
	level = 1
	while level < MAX_LEVEL and left >= xp_for_next(level):
		left -= xp_for_next(level)
		level += 1

func level_xp() -> int:
	return total_xp-required_total(level)

func earned_passive_points() -> int:
	var earned := 0
	for milestone in PASSIVE_MILESTONES:
		if level >= milestone:
			earned += 1
	return earned

func unspent_points() -> int:
	return maxi(earned_passive_points()-owned.size(),0)

func mission_completed(id: int) -> bool:
	return id in _cleared_missions or (id == 4 and finale_defeated)

func record_mission_clear(id: int) -> void:
	if id < 1 or id > 4 or id in _cleared_missions:
		return
	_cleared_missions.append(id)
	_save()
	changed.emit()

func stat_rank(id: StringName) -> int:
	return int(_stat_ranks.get(id,0))

func available_stat_points() -> int:
	var spent := 0
	for id: StringName in STAT_IDS:
		spent += stat_rank(id)
	return maxi(0,level-1-spent)

func adjust_stat(id: StringName, delta: int) -> bool:
	if not STAT_IDS.has(id) or delta not in [-1,1]:
		return false
	var next := stat_rank(id)+delta
	if next < 0 or next > STAT_LIMIT or (delta == 1 and available_stat_points() == 0):
		return false
	_stat_ranks[id] = next
	_save()
	changed.emit()
	return true

func max_health() -> int:
	return BASE_HP+2*stat_rank(&"vitalidad")

func power_bonus(magical: bool, burst := false) -> float:
	var bonus := float(stat_rank(&"magia" if magical else &"potencia"))*0.0075
	if not magical and owned.has(&"pulso"):
		bonus += 0.06
	if burst:
		var stats: Dictionary = CLASSES[PLAYABLE_CLASS]
		bonus += float(stats.magic if magical else stats.physical)
		if magical and finale_reward == &"fuego":
			bonus += 0.20
		if (magical and owned.has(&"ascua")) or (not magical and owned.has(&"cuervo")):
			bonus += 0.10
	return bonus

func damage_reduction(burst := false) -> float:
	var reduction := float(stat_rank(&"defensa"))*0.005
	if owned.has(&"temple"):
		reduction += 0.05
	if burst:
		reduction += float(CLASSES[PLAYABLE_CLASS].defense)
		if owned.has(&"blindaje"):
			reduction += 0.10
	return clampf(reduction,0.0,0.80)

func _load_stat_ranks(data: Variant) -> void:
	if not data is Dictionary:
		return
	var earned := level-1
	var spent := 0
	var checked: Dictionary = {}
	for id: StringName in STAT_IDS:
		var value: Variant = data.get(String(id),0)
		if not value is int or value < 0 or value > STAT_LIMIT:
			return
		spent += value
		checked[id] = value
	if spent <= earned:
		_stat_ranks = checked

func can_unlock(id: StringName) -> bool:
	if not PASSIVES.has(id) or owned.has(id) or unspent_points() <= 0:
		return false
	var passive: Dictionary = PASSIVES[id]
	return level >= int(passive.rank) and (passive.requires == &"" or owned.has(passive.requires))

func unlock(id: StringName) -> bool:
	if not can_unlock(id):
		return false
	owned.append(id)
	_save()
	changed.emit()
	return true

func set_lancer_support(enabled: bool) -> void:
	if lancer_support_enabled != enabled:
		lancer_support_enabled = enabled
		_save()
		changed.emit()

func equip_weapon(weapon: int) -> bool:
	if weapon < 0 or weapon >= WEAPON_NAMES.size():
		return false
	if equipped_weapon != weapon:
		equipped_weapon = weapon
		_save()
		changed.emit()
	return true

static func _valid_active_skills(slots: Variant) -> bool:
	if not slots is Array or slots.size() != DEFAULT_ACTIVE_SKILLS.size():
		return false
	var used: Dictionary = {}
	for slot: Variant in slots:
		if not slot is int or slot < 0 or slot >= BASIC_SKILL_COUNT or used.has(slot):
			return false
		used[slot] = true
	return true

func set_active_skills(slots: Array[int]) -> bool:
	if not _valid_active_skills(slots):
		return false
	if active_skills != slots:
		active_skills.assign(slots)
		_save()
		changed.emit()
	return true

func weapon_passive(weapon: int) -> int:
	if weapon < 0 or weapon >= WEAPON_PASSIVE_IDS.size():
		return 0
	return int(owned.has(WEAPON_PASSIVE_IDS[weapon]))

func unlock_weapon_passive(weapon: int) -> bool:
	if weapon < 0 or weapon >= WEAPON_PASSIVE_IDS.size():
		return false
	return unlock(WEAPON_PASSIVE_IDS[weapon])

func gain_xp(amount: int) -> void:
	if amount <= 0 or level == MAX_LEVEL:
		return
	var old_xp := total_xp
	total_xp = mini(total_xp+amount,required_total(MAX_LEVEL))
	_calculate_level()
	_save()
	changed.emit()
	xp_gained.emit(total_xp-old_xp,level)

func complete_finale(clear_xp: int) -> bool:
	if finale_defeated:
		return false
	finale_defeated = true
	if clear_xp > 0 and level < MAX_LEVEL:
		gain_xp(clear_xp)
	else:
		_save()
		changed.emit()
	return true

func choose_finale_reward(id: StringName) -> bool:
	if not finale_defeated or finale_reward != &"" or not FINALE_REWARDS.has(id):
		return false
	finale_reward = id
	_save()
	changed.emit()
	return true

func dungeon_foe_xp(stage: int) -> int:
	return 14 + maxi(0,stage-1)*4 if stage > 0 else 0

func dungeon_clear_xp(stage: int) -> int:
	return 35 + maxi(0,stage-1)*12 if stage > 0 else 0

func class_burst_stats(id: StringName = PLAYABLE_CLASS) -> Dictionary:
	return (CLASSES.get(id,CLASSES[PLAYABLE_CLASS]) as Dictionary).duplicate()

func crit_chance() -> float:
	return BASE_CRIT_CHANCE + (0.05 if owned.has(&"mira") else 0.0) + float(stat_rank(&"critico"))*0.005

func roll() -> float:
	if DisplayServer.get_name() == "headless" and _crit_roll_for_test >= 0.0:
		return clampf(_crit_roll_for_test,0.0,1.0)
	return crit_rng.randf()

func is_critical(crit_roll: float) -> bool:
	return crit_roll < crit_chance()

func outgoing_damage(amount: int, kind: StringName = &"physical", burst := false, allow_crit := true, crit_roll: float = -1.0) -> int:
	if amount <= 0:
		return 0
	var magical := kind == &"magic" or kind == &"magical" or kind == &"fire"
	var result := float(amount)*(1.0+power_bonus(magical,burst))
	if allow_crit:
		var result_roll := roll() if crit_roll < 0.0 else crit_roll
		if is_critical(result_roll):
			result *= 1.0 + BASE_CRIT_DAMAGE
	return maxi(1,roundi(result))

func incoming_damage(amount: int, burst := false) -> int:
	if amount <= 0:
		return 0
	return maxi(1,roundi(float(amount)*(1.0-damage_reduction(burst))))

func load_from(path: String = SAVE_PATH) -> void:
	_save_path = path
	total_xp = 0
	equipped_weapon = 0
	lancer_support_enabled = false
	active_skills.assign(DEFAULT_ACTIVE_SKILLS)
	owned.clear()
	_stat_ranks.clear()
	_cleared_missions.clear()
	finale_defeated = false
	finale_reward = &""
	var save := ConfigFile.new()
	if not _save_path.is_empty() and save.load(_save_path) == OK and int(save.get_value("progress","version",0)) == 1:
		finale_defeated = bool(save.get_value("progress","finale_defeated",false))
		var saved_reward := StringName(save.get_value("progress","finale_reward",""))
		if finale_defeated and FINALE_REWARDS.has(saved_reward):
			finale_reward = saved_reward
		total_xp = clampi(int(save.get_value("progress","xp",0)),0,required_total(MAX_LEVEL))
		_calculate_level()
		_load_stat_ranks(save.get_value("stats","allocations",{}))
		var missions: Variant = save.get_value("progress","missions",[])
		if missions is Array:
			for id: Variant in missions:
				if id is int and id >= 1 and id <= 4 and id not in _cleared_missions:
					_cleared_missions.append(id)
		lancer_support_enabled = save.get_value("loadout","lancer_support",false) == true
		var weapon: Variant = save.get_value("loadout","weapon",0)
		if weapon is int and weapon >= 0 and weapon < WEAPON_NAMES.size():
			equipped_weapon = weapon
		var slots: Variant = save.get_value("loadout","active_skills",[])
		if _valid_active_skills(slots):
			active_skills.assign(slots)
		var saved: Variant = save.get_value("progress","passives",[])
		if saved is Array:
			for id in PASSIVE_ORDER + WEAPON_PASSIVE_IDS:
				if (saved.has(id) or saved.has(String(id))) and can_unlock(id):
					owned.append(id)
	else:
		_calculate_level()
	changed.emit()

func _save() -> void:
	# Empty path is explicitly supported by headless fixtures. Production always
	# persists in the same project/origin across stage and release transitions.
	if _save_path.is_empty():
		return
	var save := ConfigFile.new()
	save.set_value("progress","version",1)
	save.set_value("progress","xp",total_xp)
	save.set_value("progress","passives",owned)
	save.set_value("progress","missions",_cleared_missions)
	save.set_value("progress","finale_defeated",finale_defeated)
	save.set_value("progress","finale_reward",String(finale_reward))
	save.set_value("loadout","weapon",equipped_weapon)
	save.set_value("loadout","lancer_support",lancer_support_enabled)
	save.set_value("loadout","active_skills",active_skills)
	var ranks: Dictionary = {}
	for id: StringName in STAT_IDS:
		if stat_rank(id)>0:
			ranks[String(id)] = stat_rank(id)
	save.set_value("stats","allocations",ranks)
	if save.save(_save_path) != OK:
		push_warning("No se pudo guardar la progresión local de Alise.")
