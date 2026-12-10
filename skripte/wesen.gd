extends Node2D
## A creature: body chemistry (drives), behaviour and drawing. Decisions come from the brain (gehirn.gd).

const C = preload("res://skripte/konst.gd")
const Gehirn = preload("res://skripte/gehirn.gd")
const Genom = preload("res://skripte/genom.gd")

const SICHT := 1200.0
const AUFWAND := 0.04  # every action costs a little, so useless habits fade
const TEMPO := 70.0
const KIND_AB := 600.0
const ERWACHSEN_AB := 1800.0  # game seconds until fully grown
const TRAGZEIT := 90.0  # pregnancy until the egg is laid

var spiel: Node  # main.gd: welt, objekte, alle_wesen, hand_pos, hand_aktiv(), entfernen(o), ei_legen(...)
var gehirn := Gehirn.new()
var genom: RefCounted
var rng := RandomNumberGenerator.new()

var id := 0
var eltern := [-1, -1]  # mother id, father id
var generation := 1
var name_text := "Pippa"
var farbe := Color("f0a35e")
var alter := 0.0
var triebe := PackedFloat32Array([0.3, 0.1, 0.3, 0.0, 0.3, 0.0])
var gesundheit := 1.0
var tot := false
var tot_seit := 0.0
var ursache := ""
var schwanger := -1.0  # < 0: not pregnant, else time since conception
var vater_genom: RefCounted = null
var vater_id := -1

# current action
var aktion := -1
var ziel: Node2D = null  # null = no object (category "nichts") or the hand
var ziel_kat := C.K_NICHTS
var ziel_x := 0.0
var aktion_zeit := 0.0  # time since arriving at the target (or since the start)
var gesamt_zeit := 0.0  # time since the decision; never reset, ends any action after 25 s
var angekommen := false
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
	return lerpf(0.55, 1.0, clampf(alter / ERWACHSEN_AB, 0.0, 1.0)) * genom.gene["groesse"]


func lebensphase() -> String:
	if alter < KIND_AB:
		return "Baby"
	if alter < ERWACHSEN_AB:
		return "Kind"
	if alter < genom.gene["lebensdauer"] * 0.8:
		return "Erwachsen"
	return "Alt"


func weiblich() -> bool:
	return genom.weiblich()


func fruchtbar() -> bool:
	return not tot and lebensphase() == "Erwachsen" and gesundheit > 0.5


## A new creature hatches from an egg with genome g.
func schluepfen(g: RefCounted, neue_id: int, eltern_ids: Array, gen: int, saat: int) -> void:
	rng.seed = saat
	genom = g
	id = neue_id
	eltern = eltern_ids
	generation = gen
	gehirn.von_genom(g, rng)
	farbe = g.farbe()
	name_text = Genom.name_neu(rng)


# ---------------------------------------------------------------- simulation

func sim(dt: float) -> void:
	if tot:
		tot_seit += dt
		return
	alter += dt
	_chemie(dt)
	if tot:
		return
	if schwanger >= 0.0:
		schwanger += dt
		if schwanger >= TRAGZEIT:
			schwanger = -1.0
			spiel.ei_legen(self)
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
	triebe[C.HUNGER] += dt * (0.0045 if schlaf else 0.007) * genom.gene["stoffwechsel"]
	triebe[C.MUEDE] += dt * 0.004
	triebe[C.LANGEWEILE] += dt * (0.002 if schlaf else 0.008)
	triebe[C.SCHMERZ] -= dt * 0.02
	triebe[C.EINSAM] += dt * 0.0025
	triebe[C.LIEBE] += dt * (0.004 if fruchtbar() and schwanger < 0.0 else -0.01)
	for t in C.TRIEBE:
		triebe[t] = clampf(triebe[t], 0.0, 1.0)
	# health: starving, strong pain and old age wear it down, otherwise it recovers
	var schaden := 0.0
	var grund := ""
	if triebe[C.HUNGER] >= 0.95:
		schaden += 0.004
		grund = "Hunger"
	if triebe[C.SCHMERZ] >= 0.8:
		schaden += 0.006
		grund = "Schmerz"
	if alter > genom.gene["lebensdauer"]:
		schaden += 0.003
		grund = "Alter"
	if schaden > 0.0:
		gesundheit -= schaden * dt
	else:
		gesundheit = minf(1.0, gesundheit + 0.002 * dt)
	if gesundheit <= 0.0:
		gesundheit = 0.0
		tot = true
		ursache = grund
		aktion = -1
		spiel.gestorben(self)


func _kandidaten() -> Array:
	var liste: Array = [[null, C.K_NICHTS]]
	for o in spiel.objekte:
		if o.kat != C.K_EI and not o.getragen and absf(o.position.x - position.x) < SICHT:
			liste.append([o, o.kat])
	if spiel.hand_aktiv() and spiel.hand_pos.distance_to(position) < SICHT * 0.7:
		liste.append([null, C.K_HAND])
	for w in spiel.alle_wesen:
		if w != self and not w.tot and absf(w.position.x - position.x) < SICHT:
			liste.append([w, C.K_WESEN])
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
			aktionen = [C.A_ESSEN, C.A_SPIELEN, C.A_RUHEN, C.A_WEG, C.A_KUSCHELN]
		var weg := 0.0
		if kand[0] != null:
			weg = absf(kand[0].position.x - position.x) / SICHT * 0.08
		for a in aktionen:
			var s: float = gehirn.bewertung(triebe, k, a) + rng.randf() * gehirn.neugier - weg
			if s > beste:
				beste = s
				wahl = [kand[0], k, a]
	if triebe[C.MUEDE] >= 0.98:
		wahl = [null, C.K_NICHTS, C.A_RUHEN]  # exhausted: falls asleep where it stands
	ziel = wahl[0]
	ziel_kat = wahl[1]
	aktion = wahl[2]
	aktion_zeit = 0.0
	gesamt_zeit = 0.0
	am_ziel = ziel_kat == C.K_NICHTS
	angekommen = am_ziel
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
	gesamt_zeit += dt
	if gesamt_zeit > 25.0:
		_beenden()
		return
	# the object may have vanished (eaten, carried away)
	if ziel_kat != C.K_NICHTS and ziel_kat != C.K_HAND and (ziel == null or not is_instance_valid(ziel) or _weg(ziel)):
		_beenden()
		return
	if ziel_kat == C.K_HAND and not spiel.hand_aktiv():
		_beenden()
		return
	if not angekommen and aktion_zeit > 16.0:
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
				if am_ziel and not angekommen:
					angekommen = true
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
				if am_ziel and not angekommen:
					angekommen = true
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
				C.K_WESEN:
					triebe[C.LANGEWEILE] -= dt * 0.05
					triebe[C.EINSAM] -= dt * 0.04
					ziel.triebe[C.EINSAM] = maxf(0.0, ziel.triebe[C.EINSAM] - dt * 0.02)
					schritt += dt * 6.0
					am_ziel = absf(ziel.position.x - position.x) < 50.0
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
				if am_ziel and not angekommen:
					angekommen = true
					aktion_zeit = 0.0
				return
			var gut := 0.07 if ziel_kat == C.K_NEST else 0.025
			triebe[C.MUEDE] -= dt * gut
			if triebe[C.MUEDE] < 0.03 or aktion_zeit > 12.0:
				_beenden()
		C.A_KUSCHELN:
			if not am_ziel:
				am_ziel = _gehe_zu(_ziel_pos().x, dt)
				if am_ziel and not angekommen:
					angekommen = true
					aktion_zeit = 0.0
				return
			if ziel_kat == C.K_WESEN:
				triebe[C.EINSAM] -= dt * 0.06
				ziel.triebe[C.EINSAM] = maxf(0.0, ziel.triebe[C.EINSAM] - dt * 0.03)
				if absf(ziel.position.x - position.x) > 60.0:
					am_ziel = false
			elif ziel_kat == C.K_HAND:
				triebe[C.EINSAM] -= dt * 0.04
			if aktion_zeit > 3.0:
				if ziel_kat == C.K_WESEN:
					_kuscheln_fertig(ziel)
				_beenden()
	for t in C.TRIEBE:
		triebe[t] = clampf(triebe[t], 0.0, 1.0)


func _weg(o) -> bool:
	if o is Node2D and o.get("tot") != null:
		return o.tot
	return o.getragen


## After cuddling another creature: two fertile adults of different sex may conceive an egg.
func _kuscheln_fertig(partner) -> void:
	_effekt("herz")
	if not (fruchtbar() and partner.fruchtbar() and weiblich() != partner.weiblich()):
		triebe[C.LIEBE] -= 0.1
		return
	triebe[C.LIEBE] -= 0.7
	partner.triebe[C.LIEBE] = maxf(0.0, partner.triebe[C.LIEBE] - 0.5)
	var mutter = self if weiblich() else partner
	var vater = partner if weiblich() else self
	if mutter.schwanger < 0.0 and spiel.platz_frei():
		mutter.schwanger = 0.0
		mutter.vater_genom = vater.genom
		mutter.vater_id = vater.id
		mutter._effekt("herz")


func _beenden() -> void:
	if aktion < 0:
		return
	var belohnung: float = gehirn.lernen(triebe_vorher, triebe, ziel_kat, aktion, extern, AUFWAND)
	letzte_belohnung = belohnung
	freude = clampf(freude + belohnung * 2.0, -1.0, 1.0)
	aktion = -1
	ziel = null


# ---------------------------------------------------------------- player

func streicheln() -> void:
	if tot:
		return
	extern += 0.35
	triebe[C.EINSAM] = maxf(0.0, triebe[C.EINSAM] - 0.2)
	freude = 1.0
	_effekt("herz")


func klapsen() -> void:
	if tot:
		return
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
	return {"id": id, "eltern": eltern, "generation": generation, "name": name_text, "alter": alter,
		"triebe": triebe, "gesundheit": gesundheit, "tot": tot, "tot_seit": tot_seit, "ursache": ursache,
		"schwanger": schwanger, "vater_id": vater_id,
		"vater_genom": vater_genom.speichern() if vater_genom else null,
		"genom": genom.speichern(), "w": gehirn.w, "x": position.x, "seed": rng.seed, "state": rng.state}


func laden(d: Dictionary) -> void:
	genom = Genom.aus(d["genom"])
	gehirn.lernrate = genom.gene["lernrate"]
	gehirn.neugier = genom.gene["neugier"]
	gehirn.w = d["w"]
	farbe = genom.farbe()
	for n in ["id", "eltern", "generation", "alter", "triebe", "gesundheit", "tot", "tot_seit", "ursache", "schwanger", "vater_id"]:
		set(n, d[n])
	name_text = d["name"]
	vater_genom = Genom.aus(d["vater_genom"]) if d["vater_genom"] != null else null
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
	var hops := 0.0 if schlaeft or tot else absf(sin(schritt)) * 4.0
	modulate.a = clampf(1.0 - (tot_seit - 20.0) / 10.0, 0.0, 1.0)
	if spiel and spiel.auswahl == self and not tot:
		var p := Vector2(0, -100 * s - 8)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -10), p + Vector2(8, -10), p]), Color.WHITE)
		draw_polyline(PackedVector2Array([p + Vector2(-8, -10), p + Vector2(8, -10), p, p + Vector2(-8, -10)]), C.UMRISS, 2.0)
	if tot:
		# lying on its back
		draw_set_transform(Vector2(0, -26 * s), PI / 2 * blick, Vector2(s * blick, s))
	else:
		draw_set_transform(Vector2(0, -hops), 0.0, Vector2(s * blick, s))
		# shadow
		draw_colored_polygon(_ellipse(Vector2(0, hops / s), Vector2(26, 5)), Color(0, 0, 0, 0.18))
	var haut := farbe
	if lebensphase() == "Alt" or tot:
		haut = haut.lerp(Color("b8b0a8"), 0.45)
	var dunkel := haut.darkened(0.25)
	# feet
	var fuss := sin(schritt) * 6.0
	_form(_ellipse(Vector2(-11 + fuss, -4), Vector2(9, 5), 12), dunkel)
	_form(_ellipse(Vector2(11 - fuss, -4), Vector2(9, 5), 12), dunkel)
	# tail
	_form(_ellipse(Vector2(-30, -30), Vector2(10, 8), 12), haut.lightened(0.2))
	# ears
	var ohr := 0.0 if freude >= 0 else 6.0
	var lang: float = 28.0 * genom.gene["ohren"]
	_form(PackedVector2Array([Vector2(-16, -56), Vector2(-26, -56 - lang + ohr), Vector2(-4, -62)]), dunkel)
	_form(PackedVector2Array([Vector2(6, -62), Vector2(18, -58 - lang + ohr), Vector2(22, -56)]), dunkel)
	if not weiblich():
		for i in 3:
			draw_line(Vector2(-4 + i * 5, -62), Vector2(-8 + i * 7, -74), C.UMRISS, 2.5)
	# body
	var koerper_h := 30.0 if not schlaeft else 24.0
	_form(_ellipse(Vector2(0, -34 + (30.0 - koerper_h)), Vector2(30, koerper_h)), haut)
	var bauch := 1.25 if schwanger >= 0.0 else 1.0
	_form(_ellipse(Vector2(4, -24), Vector2(16, 13) * bauch, 16), haut.lightened(0.35))
	# eyes
	var auge := Vector2(10, -44)
	if tot:
		for o in [Vector2.ZERO, Vector2(-15, 1)]:
			draw_line(auge + o + Vector2(-5, -5), auge + o + Vector2(5, 5), C.UMRISS, 3.0)
			draw_line(auge + o + Vector2(-5, 5), auge + o + Vector2(5, -5), C.UMRISS, 3.0)
	elif schlaeft:
		draw_line(auge + Vector2(-6, 0), auge + Vector2(6, 0), C.UMRISS, 3.0)
		draw_line(auge + Vector2(-20, 0), auge + Vector2(-10, 0), C.UMRISS, 3.0)
	else:
		if weiblich():
			for o in [Vector2.ZERO, Vector2(-15, 1)]:
				draw_line(auge + o + Vector2(-5, -7), auge + o + Vector2(-8, -11), C.UMRISS, 2.0)
				draw_line(auge + o + Vector2(4, -7), auge + o + Vector2(7, -11), C.UMRISS, 2.0)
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
