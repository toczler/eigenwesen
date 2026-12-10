extends Node2D
## A creature: body chemistry (drives), behaviour and drawing. Decisions come from the brain (gehirn.gd).

const C = preload("res://skripte/konst.gd")
const Gehirn = preload("res://skripte/gehirn.gd")

const SICHT := 1200.0
const AUFWAND := 0.04  # every action costs a little, so useless habits fade
const TEMPO := 70.0
const ERWACHSEN_AB := 1800.0  # game seconds until fully grown

var spiel: Node  # main.gd: welt, objekte, hand_pos, hand_aktiv(), entfernen(o)
var gehirn := Gehirn.new()
var rng := RandomNumberGenerator.new()

var name_text := "Pippa"
var farbe := Color("f0a35e")
var alter := 0.0
var triebe := PackedFloat32Array([0.3, 0.1, 0.3, 0.0, 0.3])

# current action
var aktion := -1
var ziel: Node2D = null  # null = no object (category "nichts") or the hand
var ziel_kat := C.K_NICHTS
var ziel_x := 0.0
var aktion_zeit := 0.0
var am_ziel := false
var triebe_vorher := PackedFloat32Array()
var extern := 0.0  # petting/slapping since the action started

# looks
var blick := 1.0
var schritt := 0.0
var freude := 0.0  # >0 happy, <0 sad (fades)
var effekte: Array = []  # [text/kind, position, age]
var gedanke := ""
var letzte_belohnung := 0.0


func groesse() -> float:
	return lerpf(0.6, 1.0, clampf(alter / ERWACHSEN_AB, 0.0, 1.0))


func lebensphase() -> String:
	if alter < 600.0:
		return "Baby"
	if alter < ERWACHSEN_AB:
		return "Kind"
	return "Erwachsen"


func neu(saat: int) -> void:
	rng.seed = saat
	gehirn.instinkte(rng)
	farbe = Color.from_hsv(rng.randf(), 0.45, 0.95)
	var namen := ["Pippa", "Moki", "Fenn", "Lumo", "Tiri", "Wubb", "Nala", "Kiro", "Puck", "Ysa"]
	name_text = namen[rng.randi() % namen.size()]


# ---------------------------------------------------------------- simulation

func sim(dt: float) -> void:
	alter += dt
	_chemie(dt)
	if aktion < 0:
		_entscheiden()
	_ausfuehren(dt)
	position.y = spiel.welt.boden_y(position.x)
	freude = move_toward(freude, 0.0, dt * 0.3)
	for e in effekte:
		e[2] += dt
	effekte = effekte.filter(func(e): return e[2] < 1.5)


func _chemie(dt: float) -> void:
	var schlaf := aktion == C.A_RUHEN and am_ziel
	triebe[C.HUNGER] += dt * (0.0045 if schlaf else 0.007)
	triebe[C.MUEDE] += dt * 0.004
	triebe[C.LANGEWEILE] += dt * (0.002 if schlaf else 0.008)
	triebe[C.SCHMERZ] -= dt * 0.02
	triebe[C.EINSAM] += dt * 0.0025
	for t in C.TRIEBE:
		triebe[t] = clampf(triebe[t], 0.0, 1.0)


func _kandidaten() -> Array:
	var liste: Array = [[null, C.K_NICHTS]]
	for o in spiel.objekte:
		if not o.getragen and absf(o.position.x - position.x) < SICHT:
			liste.append([o, o.kat])
	if spiel.hand_aktiv() and spiel.hand_pos.distance_to(position) < SICHT * 0.7:
		liste.append([null, C.K_HAND])
	return liste


func _entscheiden() -> void:
	var beste := -INF
	var wahl: Array = [null, C.K_NICHTS, C.A_WARTEN]
	for kand in _kandidaten():
		var k: int = kand[1]
		var aktionen: Array
		if k == C.K_NICHTS:
			aktionen = [C.A_WARTEN, C.A_UMHER, C.A_RUHEN]
		else:
			aktionen = [C.A_ESSEN, C.A_SPIELEN, C.A_RUHEN, C.A_WEG]
		var weg := 0.0
		if kand[0] != null:
			weg = absf(kand[0].position.x - position.x) / SICHT * 0.08
		for a in aktionen:
			var s: float = gehirn.bewertung(triebe, k, a) + rng.randf() * gehirn.neugier - weg
			if s > beste:
				beste = s
				wahl = [kand[0], k, a]
	ziel = wahl[0]
	ziel_kat = wahl[1]
	aktion = wahl[2]
	aktion_zeit = 0.0
	am_ziel = ziel_kat == C.K_NICHTS
	extern = 0.0
	triebe_vorher = triebe.duplicate()
	if aktion == C.A_UMHER:
		ziel_x = clampf(position.x + rng.randf_range(-320, 320), spiel.welt.links + 30, spiel.welt.rechts - 30)
	elif aktion == C.A_WEG:
		var von := _ziel_pos().x
		ziel_x = clampf(position.x + signf(position.x - von + 0.01) * 220.0, spiel.welt.links + 30, spiel.welt.rechts - 30)
	gedanke = "%s → %s %s" % [tr(C.TRIEB_NAMEN[_grund()]), tr(C.KAT_NAMEN[ziel_kat]), tr(C.AKT_NAMEN[aktion])]


## The drive that contributed most to the current decision.
func _grund() -> int:
	var m := 0
	var beste := -INF
	for t in C.TRIEBE:
		var v: float = triebe[t] * gehirn.gewicht(t, ziel_kat, aktion)
		if v > beste:
			beste = v
			m = t
	return m


func _ziel_pos() -> Vector2:
	if ziel_kat == C.K_HAND:
		return spiel.hand_pos
	if ziel != null and is_instance_valid(ziel):
		return ziel.position
	return position


func _gehe_zu(x: float, dt: float) -> bool:
	var dx := x - position.x
	if absf(dx) < 26.0 * groesse():
		return true
	blick = signf(dx)
	position.x += signf(dx) * minf(absf(dx), TEMPO * groesse() * dt)
	schritt += dt * 9.0
	return false


func _ausfuehren(dt: float) -> void:
	aktion_zeit += dt
	# the object may have vanished (eaten, carried away)
	if ziel_kat != C.K_NICHTS and ziel_kat != C.K_HAND and (ziel == null or not is_instance_valid(ziel) or ziel.getragen):
		_beenden()
		return
	if ziel_kat == C.K_HAND and not spiel.hand_aktiv():
		_beenden()
		return
	if aktion_zeit > 16.0:
		_beenden()
		return
	match aktion:
		C.A_WARTEN:
			if aktion_zeit > 2.5:
				_beenden()
		C.A_UMHER:
			triebe[C.LANGEWEILE] -= dt * 0.012
			if _gehe_zu(ziel_x, dt) or aktion_zeit > 7.0:
				_beenden()
		C.A_WEG:
			if _gehe_zu(ziel_x, dt) or aktion_zeit > 5.0:
				_beenden()
		C.A_ESSEN:
			if not am_ziel:
				am_ziel = _gehe_zu(_ziel_pos().x, dt)
				if am_ziel:
					aktion_zeit = 0.0
				return
			if aktion_zeit < 1.2:
				return
			match ziel_kat:
				C.K_FRUCHT:
					triebe[C.HUNGER] -= 0.45
					_effekt("mampf")
					spiel.entfernen(ziel)
				C.K_PILZ:
					triebe[C.HUNGER] -= 0.1
					triebe[C.SCHMERZ] += 0.55
					_effekt("bah")
					spiel.entfernen(ziel)
				_:
					_effekt("?")
			_beenden()
		C.A_SPIELEN:
			if not am_ziel:
				am_ziel = _gehe_zu(_ziel_pos().x, dt)
				if am_ziel:
					aktion_zeit = 0.0
				return
			match ziel_kat:
				C.K_BALL:
					triebe[C.LANGEWEILE] -= dt * 0.09
					triebe[C.MUEDE] += dt * 0.008
					if absf(ziel.position.x - position.x) < 40.0 and absf(ziel.geschw.x) < 40.0:
						ziel.geschw = Vector2(blick * rng.randf_range(120, 220), -rng.randf_range(150, 320))
					am_ziel = absf(ziel.position.x - position.x) < 60.0
				C.K_HAND:
					triebe[C.LANGEWEILE] -= dt * 0.05
					triebe[C.EINSAM] -= dt * 0.04
					schritt += dt * 6.0
				C.K_FRUCHT, C.K_PILZ:
					triebe[C.LANGEWEILE] -= dt * 0.02
					if absf(ziel.geschw.x) < 10.0:
						ziel.geschw = Vector2(blick * 60.0, -80.0)
					am_ziel = absf(ziel.position.x - position.x) < 50.0
			if aktion_zeit > 4.0:
				_beenden()
		C.A_RUHEN:
			if not am_ziel:
				am_ziel = _gehe_zu(_ziel_pos().x, dt)
				if am_ziel:
					aktion_zeit = 0.0
				return
			var gut := 0.07 if ziel_kat == C.K_NEST else 0.025
			triebe[C.MUEDE] -= dt * gut
			if triebe[C.MUEDE] < 0.03 or aktion_zeit > 12.0:
				_beenden()
	for t in C.TRIEBE:
		triebe[t] = clampf(triebe[t], 0.0, 1.0)


func _beenden() -> void:
	if aktion < 0:
		return
	var belohnung := extern - AUFWAND
	for t in C.TRIEBE:
		belohnung += triebe_vorher[t] - triebe[t]
	gehirn.lernen(triebe_vorher, ziel_kat, aktion, belohnung)
	letzte_belohnung = belohnung
	freude = clampf(freude + belohnung * 2.0, -1.0, 1.0)
	aktion = -1
	ziel = null


# ---------------------------------------------------------------- player

func streicheln() -> void:
	extern += 0.35
	triebe[C.EINSAM] = maxf(0.0, triebe[C.EINSAM] - 0.2)
	freude = 1.0
	_effekt("herz")


func klapsen() -> void:
	extern -= 0.5
	triebe[C.SCHMERZ] = minf(1.0, triebe[C.SCHMERZ] + 0.25)
	freude = -1.0
	_effekt("au")


func treffer(p: Vector2) -> bool:
	return p.distance_to(position + Vector2(0, -34) * groesse()) < 40.0 * groesse()


func _effekt(art: String) -> void:
	effekte.append([art, Vector2(rng.randf_range(-10, 10), -80 * groesse()), 0.0])


# ---------------------------------------------------------------- save

func speichern() -> Dictionary:
	return {"name": name_text, "farbe": farbe.to_html(), "alter": alter, "triebe": triebe,
		"w": gehirn.w, "x": position.x, "seed": rng.seed, "state": rng.state}


func laden(d: Dictionary) -> void:
	name_text = d["name"]
	farbe = Color(d["farbe"])
	alter = d["alter"]
	triebe = d["triebe"]
	gehirn.w = d["w"]
	position.x = d["x"]
	rng.seed = d["seed"]
	rng.state = d["state"]
	aktion = -1


# ---------------------------------------------------------------- drawing

func _ellipse(m: Vector2, r: Vector2, n := 24) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(m + Vector2(cos(a) * r.x, sin(a) * r.y))
	return p


func _form(p: PackedVector2Array, f: Color) -> void:
	draw_colored_polygon(p, f)
	var q := p.duplicate()
	q.append(p[0])
	draw_polyline(q, C.UMRISS, 3.0)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var s := groesse()
	var schlaeft := aktion == C.A_RUHEN and am_ziel
	var hops := 0.0 if schlaeft else absf(sin(schritt)) * 4.0
	draw_set_transform(Vector2(0, -hops), 0.0, Vector2(s * blick, s))
	# shadow
	draw_colored_polygon(_ellipse(Vector2(0, hops / s), Vector2(26, 5)), Color(0, 0, 0, 0.18))
	var dunkel := farbe.darkened(0.25)
	# feet
	var fuss := sin(schritt) * 6.0
	_form(_ellipse(Vector2(-11 + fuss, -4), Vector2(9, 5), 12), dunkel)
	_form(_ellipse(Vector2(11 - fuss, -4), Vector2(9, 5), 12), dunkel)
	# tail
	_form(_ellipse(Vector2(-30, -30), Vector2(10, 8), 12), farbe.lightened(0.2))
	# ears
	var ohr := 0.0 if freude >= 0 else 6.0
	_form(PackedVector2Array([Vector2(-16, -56), Vector2(-26, -84 + ohr), Vector2(-4, -62)]), dunkel)
	_form(PackedVector2Array([Vector2(6, -62), Vector2(18, -86 + ohr), Vector2(22, -56)]), dunkel)
	# body
	var koerper_h := 30.0 if not schlaeft else 24.0
	_form(_ellipse(Vector2(0, -34 + (30.0 - koerper_h)), Vector2(30, koerper_h)), farbe)
	_form(_ellipse(Vector2(4, -24), Vector2(16, 13), 16), farbe.lightened(0.35))
	# eyes
	var auge := Vector2(10, -44)
	if schlaeft:
		draw_line(auge + Vector2(-6, 0), auge + Vector2(6, 0), C.UMRISS, 3.0)
		draw_line(auge + Vector2(-20, 0), auge + Vector2(-10, 0), C.UMRISS, 3.0)
	else:
		for o in [Vector2.ZERO, Vector2(-15, 1)]:
			draw_circle(auge + o, 8.0, C.UMRISS)
			draw_circle(auge + o, 6.5, Color.WHITE)
			draw_circle(auge + o + Vector2(2, 1), 3.5, C.UMRISS)
			draw_circle(auge + o + Vector2(3, -1), 1.2, Color.WHITE)
	# mouth
	var mund := Vector2(4, -30)
	if aktion == C.A_ESSEN and am_ziel:
		draw_circle(mund, 4.0 + absf(sin(alter * 12.0)) * 2.0, C.UMRISS)
	elif freude > 0.2:
		draw_arc(mund + Vector2(0, -3), 6.0, 0.3, PI - 0.3, 8, C.UMRISS, 2.5)
	elif freude < -0.2 or triebe[C.SCHMERZ] > 0.4:
		draw_arc(mund + Vector2(0, 5), 6.0, PI + 0.3, TAU - 0.3, 8, C.UMRISS, 2.5)
	else:
		draw_line(mund + Vector2(-4, 0), mund + Vector2(4, 0), C.UMRISS, 2.5)
	# cheeks
	if freude > 0.3:
		draw_circle(Vector2(20, -34), 4.0, Color(1, 0.45, 0.5, 0.6))
	draw_set_transform(Vector2.ZERO)
	if schlaeft:
		var z := fmod(alter, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(20, -80 * s - z * 12), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 1.0 - z / 2.0))
	for e in effekte:
		var p: Vector2 = e[1] + Vector2(0, -e[2] * 30.0)
		var a: float = 1.0 - e[2] / 1.5
		match e[0]:
			"herz":
				_herz(p, Color(0.93, 0.3, 0.45, a))
			"au":
				_stern(p, Color(1, 0.85, 0.2, a))
			_:
				draw_string(ThemeDB.fallback_font, p, tr(e[0]), HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(C.UMRISS, a))


func _herz(p: Vector2, f: Color) -> void:
	draw_circle(p + Vector2(-5, 0), 6.0, f)
	draw_circle(p + Vector2(5, 0), 6.0, f)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-11, 2), p + Vector2(11, 2), p + Vector2(0, 14)]), f)


func _stern(p: Vector2, f: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var r := 12.0 if i % 2 == 0 else 5.0
		var a := -PI / 2 + TAU * i / 10.0
		pts.append(p + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, f)
