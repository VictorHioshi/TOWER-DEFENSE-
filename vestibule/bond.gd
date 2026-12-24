extends RefCounted
## What Alise remembers about the player: bond, chosen hour and small talk.
## Kept apart from the campaign save, so it can never damage progress.
const PATH := "user://alise_vinculo_v1.cfg"
const RANKS: Array[int] = [0,6,16,32,56,90]
const TITLES: Array[String] = ["Desconocidos","Conocidos","Camaradas","Confianza","Juramento","Alma compartida"]
const DAILY_LIMIT := 8
var points := 0
var hour_mode := 0
var _day := ""
var _today := 0
var _last := {}
var path := PATH

func load_file() -> void:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	points = clampi(int(file.get_value("alise","points",0)),0,9999)
	hour_mode = clampi(int(file.get_value("alise","hour",0)),0,4)
	_day = str(file.get_value("alise","day",""))
	_today = clampi(int(file.get_value("alise","today",0)),0,DAILY_LIMIT)

func save_file() -> void:
	var file := ConfigFile.new()
	file.set_value("alise","points",points)
	file.set_value("alise","hour",hour_mode)
	file.set_value("alise","day",_day)
	file.set_value("alise","today",_today)
	file.save(path)

func rank() -> int:
	var r := 0
	for i in RANKS.size():
		if points >= RANKS[i]:
			r = i
	return r

func progress() -> float:
	var r := rank()
	if r == RANKS.size()-1:
		return 1.0
	return float(points-RANKS[r])/float(RANKS[r+1]-RANKS[r])

## Talking helps a little each day; it returns true when the rank rises.
func talked() -> bool:
	var day := Time.get_date_string_from_system()
	if day != _day:
		_day = day
		_today = 0
	if _today >= DAILY_LIMIT:
		return false
	var before := rank()
	_today += 1
	points += 1
	save_file()
	return rank() > before

func pick(key: String, lines: Array) -> String:
	if lines.is_empty():
		return ""
	var i := randi() % lines.size()
	if lines.size() > 1 and i == int(_last.get(key,-1)):
		i = (i+1) % lines.size()
	_last[key] = i
	return lines[i]

func greeting(hour: int, cleared: int) -> String:
	if points == 0:
		return "Así que tú guiarás mis pasos. Soy Alise, cazadora carmesí. No me hagas esperar."
	var lines: Array[String] = []
	if hour < 6:
		lines = ["¿Aún despierto? Yo hago guardia. Tú deberías descansar.","De noche Drearia suena distinto. Escucha… nada. Eso me preocupa."]
	elif hour < 12:
		lines = ["Buenos días. Las pistolas ya están limpias.","El alba nos favorece. Los Guardianes de Marfil ven peor contra el sol."]
	elif hour < 19:
		lines = ["Volviste. Bien. La puerta está abierta.","Buenas tardes. ¿Entrenamos o cazamos?"]
	else:
		lines = ["Buenas noches. El Santuario enciende las antorchas por ti.","Llegas con la noche. Me gusta trabajar de noche."]
	if cleared >= 4:
		lines.append("El Gólem cayó y la plaza es nuestra. Aún me cuesta creerlo.")
	return pick("hola",lines)

func about(zone: StringName) -> String:
	var r := rank()
	match zone:
		&"cabeza":
			var a := ["¿El pelo? Tardo una hora en trenzarlo. Cuidado.","…Tienes la mano fría.","¿Tengo ceniza en la cara? Dímelo sin rodeos."]
			if r >= 2: a.append("Está bien. Solo un momento. Y no se lo cuentes al Lancero.")
			if r >= 3: a.append("La flor dorada era de mi hermana. Por eso nunca me la quito.")
			return pick("cabeza",a)
		&"pistola":
			var b := ["Se llaman Alba y Ocaso. Alba dispara primero.","Dedo fuera del gatillo. Regla número uno.","¿Escuchas ese clic? Es el sonido de estar a salvo."]
			if r >= 2: b.append("Las forjó mi maestro. Dijo que pesarían menos cuando tuviera un motivo.")
			return pick("pistola",b)
		&"lancero":
			return pick("lancero",["Fue mi enemigo. Le perdoné la vida y ahora no se separa de mí.","No habla mucho. Por eso nos llevamos bien.","Cuando levante a un esbirro, dispara hacia arriba. El remate es nuestro."])
		&"antorcha":
			return pick("antorcha",["El fuego me reconoce. Siempre lo ha hecho.","Las antorchas arden más cuando estamos cerca."])
	var c := ["¿Alguna orden?","Mi vestido lleva placas por dentro. No es solo estilo.","Si vamos a salir, revisa antes mis poderes.","No sonrío mucho. No significa que esté molesta."]
	if r >= 1: c.append("Al principio pensé que durarías un día. Me equivoqué.")
	if r >= 2: c.append("Los Guardianes protegían este lugar. Algo los corrompió desde dentro.")
	if r >= 3: c.append("Cuando uso el Crimson Burst oigo una voz. No es la mía.")
	if r >= 4: c.append("Si algún día esa voz gana… confío en que apuntarás bien.")
	if r >= 5: c.append("Ya no peleo por venganza. Peleo para volver aquí, contigo esperando.")
	return pick("charla",c)
