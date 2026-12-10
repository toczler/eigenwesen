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
const KRANK_DAUER := 300.0
const IMMUN_DAUER := 600.0
const WORT_SICHER := 0.3  # a word counts as known from this strength on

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
var krank := 0.0  # remaining time of the sniffles (0 = healthy)
var immun := 0.0  # remaining immunity after an illness
var niesen := 0.0
# language: word -> [concept, strength]; concepts are categories (nouns) or actions (verbs)
var nomen := {}
var verben := {}
var gehorsam := 0.3  # how much a command counts; grows when obeying pays off
var befehl := {}  # {"k": category or -1, "a": action or -1, "zeit": remaining}
var befolgt := false  # the current action follows a command
var sprechblase := ""
var sprech_zeit := 0.0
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
	return lerpf(0.7, 1.25, clampf(alter / ERWACHSEN_AB, 0.0, 1.0)) * genom.gene["groesse"]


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
	_abstand(dt)
	position.y = spiel.welt.boden_y(position.x)
	freude = move_toward(freude, 0.0, dt * 0.3)
	for e in effekte:
		e[2] += dt
	effekte = effekte.filter(func(e): return e[2] < 1.5)


## Keep a little distance from others, unless playing or cuddling with them.
func _abstand(dt: float) -> void:
	for w in spiel.alle_wesen:
		if w == self or w.tot or w == ziel or w.ziel == self:
			continue
		var dx: float = position.x - w.position.x
		var min_abstand: float = 30.0 * (groesse() + w.groesse())
		if absf(dx) < min_abstand:
			var richtung := signf(dx) if dx != 0.0 else (1.0 if id > w.id else -1.0)
			position.x = clampf(position.x + richtung * 40.0 * dt, spiel.welt.links + 20, spiel.welt.rechts - 20)


func _chemie(dt: float) -> void:
	var schlaf := aktion == C.A_RUHEN and am_ziel
	triebe[C.HUNGER] += dt * (0.0045 if schlaf else 0.007) * genom.gene["stoffwechsel"]
	triebe[C.MUEDE] += dt * 0.004
	triebe[C.LANGEWEILE] += dt * (0.002 if schlaf else 0.008)
	triebe[C.SCHMERZ] -= dt * 0.02
	triebe[C.EINSAM] += dt * 0.0025
	triebe[C.LIEBE] += dt * (0.004 if fruchtbar() and schwanger < 0.0 else -0.01)
	sprech_zeit = maxf(0.0, sprech_zeit - dt)
	if not befehl.is_empty():
		befehl["zeit"] -= dt
		if befehl["zeit"] <= 0.0:
			befehl = {}
	immun = maxf(0.0, immun - dt)
	if krank > 0.0:
		krank -= dt
		triebe[C.MUEDE] += dt * 0.004
		if triebe[C.SCHMERZ] < 0.5:
			triebe[C.SCHMERZ] += dt * 0.03  # aches, but not dangerously
		niesen += dt
		if niesen > 8.0:
			niesen = rng.randf_range(0.0, 3.0)
			_effekt("hatschi")
			for w in spiel.alle_wesen:
				if w != self and not w.tot and absf(w.position.x - position.x) < 90.0 and rng.randf() < 0.5:
					w.anstecken()
		if krank <= 0.0:
			krank = 0.0
			immun = IMMUN_DAUER
	elif immun <= 0.0 and rng.randf() < dt / 4000.0:
		anstecken()  # rarely catches something by itself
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
	if krank > 0.0:
		schaden += 0.0015
		if grund == "":
			grund = "Krankheit"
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
	for g in spiel.grummel:
		if not g.flieht and absf(g.position.x - position.x) < SICHT:
			liste.append([g, C.K_GRUMMEL])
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
			s += _befehl_bonus(k, a)
			if s > beste:
				beste = s
				wahl = [kand[0], k, a]
	if triebe[C.MUEDE] >= 0.98:
		wahl = [null, C.K_NICHTS, C.A_RUHEN]  # exhausted: falls asleep where it stands
	ziel = wahl[0]
	ziel_kat = wahl[1]
	aktion = wahl[2]
	befolgt = _befehl_bonus(ziel_kat, aktion) > 0.0
	if befolgt:
		befehl = {}
	if befolgt or rng.randf() < 0.35:
		_sprechen()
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
		var v: float = triebe[t] * C.TRIEB_DRANG[t] * gehirn.gewicht(t, ziel_kat, aktion)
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
				C.K_KRAUT:
					triebe[C.HUNGER] -= 0.05
					if krank > 0.0:
						krank = 0.0
						immun = IMMUN_DAUER
						triebe[C.SCHMERZ] -= 0.4
						_effekt("herz")
					spiel.entfernen(ziel)
				C.K_GRUMMEL:
					geschlagen(ziel)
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
				C.K_GRUMMEL:
					geschlagen(ziel)
					_beenden()
					return
				C.K_FRUCHT, C.K_PILZ, C.K_KRAUT:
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
			if ziel_kat == C.K_GRUMMEL:
				geschlagen(ziel)
				_beenden()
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
	if o.get("flieht") != null:
		return o.flieht
	if o.get("tot") != null:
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
	if befolgt:
		# obeying pays off (or not): next time a command counts more (or less)
		gehorsam = clampf(gehorsam + 0.3 * belohnung, 0.05, 1.0)
		befolgt = false
	letzte_belohnung = belohnung
	freude = clampf(freude + belohnung * 2.0, -1.0, 1.0)
	aktion = -1
	ziel = null


# ---------------------------------------------------------------- illness, the Grummel

func anstecken() -> void:
	if tot or krank > 0.0 or immun > 0.0:
		return
	krank = KRANK_DAUER
	niesen = 0.0


## Hit by a Grummel (it attacked, or the creature bothered it).
func geschlagen(g) -> void:
	triebe[C.SCHMERZ] = minf(1.0, triebe[C.SCHMERZ] + 0.25)
	freude = -1.0
	_effekt("au")
	if g != null:
		g.wut = 1.0
	if rng.randf() < 0.35:
		anstecken()


# ---------------------------------------------------------------- language

## Learn that `wort` means `konzept` (strength grows; a word used for something else weakens first).
static func _lernen_wort(liste: Dictionary, wort: String, konzept: int, menge: float) -> void:
	if liste.has(wort) and liste[wort][0] == konzept:
		liste[wort][1] = minf(1.0, liste[wort][1] + menge)
	elif liste.has(wort):
		liste[wort][1] -= menge
		if liste[wort][1] <= 0.0:
			liste[wort] = [konzept, menge]
	else:
		liste[wort] = [konzept, menge]


func lernen_nomen(wort: String, k: int, menge := 0.35) -> void:
	_lernen_wort(nomen, wort, k, menge)


func lernen_verb(wort: String, a: int, menge := 0.35) -> void:
	_lernen_wort(verben, wort, a, menge)


static func _wort_fuer(liste: Dictionary, konzept: int) -> String:
	var bestes := ""
	var staerke := WORT_SICHER
	for wort in liste:
		if liste[wort][0] == konzept and liste[wort][1] >= staerke:
			bestes = wort
			staerke = liste[wort][1]
	return bestes


func woerter() -> int:
	var n := 0
	for l in [nomen, verben]:
		for wort in l:
			if l[wort][1] >= WORT_SICHER:
				n += 1
	return n


## A command from the player, e.g. "ball spielen". Returns false if no word was understood.
func befehlen(text: String) -> bool:
	var k := -1
	var a := -1
	for wort in text.to_lower().split(" ", false):
		if nomen.has(wort) and nomen[wort][1] >= WORT_SICHER:
			k = nomen[wort][0]
		elif verben.has(wort) and verben[wort][1] >= WORT_SICHER:
			a = verben[wort][0]
	if k < 0 and a < 0:
		_sagen("?")
		return false
	befehl = {"k": k, "a": a, "zeit": 20.0}
	if aktion >= 0 and not angekommen:
		_beenden()  # rethink now
	return true


func _befehl_bonus(k: int, a: int) -> float:
	if befehl.is_empty():
		return 0.0
	if befehl["k"] >= 0 and befehl["k"] != k:
		return 0.0
	if befehl["a"] >= 0 and befehl["a"] != a:
		return 0.0
	return gehorsam * 1.2


## Say what it is about to do, with the words it knows. Others nearby pick the words up.
func _sprechen() -> void:
	var n := _wort_fuer(nomen, ziel_kat) if ziel_kat != C.K_NICHTS else ""
	var v := _wort_fuer(verben, aktion)
	var satz := ("%s %s" % [n, v]).strip_edges()
	if satz == "":
		if lebensphase() == "Baby" and rng.randf() < 0.5:
			_sagen(["ba", "mimi", "dada", "uu"][rng.randi() % 4])
		return
	_sagen(satz + "!")
	for w in spiel.alle_wesen:
		if w != self and not w.tot and absf(w.position.x - position.x) < 260.0:
			if n != "":
				w.lernen_nomen(n, ziel_kat, 0.08)
			if v != "":
				w.lernen_verb(v, aktion, 0.08)


func _sagen(text: String) -> void:
	sprechblase = text
	sprech_zeit = 2.5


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
		"genom": genom.speichern(), "w": gehirn.w, "x": position.x, "seed": rng.seed, "state": rng.state,
		"krank": krank, "immun": immun, "nomen": nomen, "verben": verben, "gehorsam": gehorsam, "kategorien": C.KATEGORIEN}


func laden(d: Dictionary) -> void:
	var alte_kat: int = d.get("kategorien", 7)  # v0.2 had 7 categories
	genom = Genom.aus(d["genom"], alte_kat)
	gehirn.lernrate = genom.gene["lernrate"]
	gehirn.neugier = genom.gene["neugier"]
	gehirn.w = C.umbauen(d["w"], alte_kat)
	for n in ["krank", "immun", "nomen", "verben", "gehorsam"]:
		if d.has(n):
			set(n, d[n])
	farbe = genom.farbe()
	for n in ["id", "eltern", "generation", "alter", "triebe", "gesundheit", "tot", "tot_seit", "ursache", "schwanger", "vater_id"]:
		set(n, d[n])
	name_text = d["name"]
	vater_genom = Genom.aus(d["vater_genom"], alte_kat) if d["vater_genom"] != null else null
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


func _ellipse_rot(m: Vector2, r: Vector2, winkel: float, n := 20) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(m + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(winkel))
	return p


## Soft round body: a taller dome on top (the head), a flatter bottom.
func _koerper(m: Vector2, b: float, h_oben: float, h_unten: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		var y := sin(a)
		p.append(m + Vector2(cos(a) * b, y * (h_unten if y > 0.0 else h_oben)))
	return p


func _auge(p: Vector2, e: float, zustand: String, haut: Color) -> void:
	match zustand:
		"tot":
			draw_line(p + Vector2(-4, -4) * e, p + Vector2(4, 4) * e, C.UMRISS, 3.0)
			draw_line(p + Vector2(-4, 4) * e, p + Vector2(4, -4) * e, C.UMRISS, 3.0)
		"schlaf":
			draw_arc(p + Vector2(0, -2) * e, 5.0 * e, 0.35, PI - 0.35, 10, C.UMRISS, 3.0)
		"froh":
			draw_arc(p + Vector2(0, 3) * e, 5.0 * e, PI + 0.4, TAU - 0.4, 10, C.UMRISS, 3.0)
		_:
			var weiss := _ellipse(p, Vector2(6.5, 8.0) * e, 18)
			draw_colored_polygon(weiss, Color.WHITE)
			draw_colored_polygon(_ellipse(p + Vector2(1.5, 1.0) * e, Vector2(4.4, 5.8) * e, 16), C.UMRISS)
			draw_circle(p + Vector2(3.0, -2.0) * e, 2.1 * e, Color.WHITE)
			draw_circle(p + Vector2(-0.2, 3.2) * e, 1.0 * e, Color.WHITE)
			if zustand == "alt":
				# heavy eyelid
				var lid := PackedVector2Array()
				for i in 11:
					var a := PI + PI * i / 10.0
					lid.append(p + Vector2(cos(a) * 7.0, sin(a) * 8.5 + 2.0) * e)
				draw_colored_polygon(lid, haut)
				draw_line(p + Vector2(-7, 2) * e, p + Vector2(7, 2) * e, C.UMRISS, 2.0)
			weiss.append(weiss[0])
			draw_polyline(weiss, C.UMRISS, 2.5)


func _draw() -> void:
	var s := groesse()
	var wachs := clampf(alter / ERWACHSEN_AB, 0.0, 1.0)
	var schlaeft := aktion == C.A_RUHEN and am_ziel and not tot
	var bewegt := not (schlaeft or tot)
	var hops := absf(sin(schritt)) * 4.0 if bewegt else 0.0
	var quetsch := 1.0 + (sin(schritt * 2.0) * 0.03 if bewegt else 0.0)
	if schlaeft:
		quetsch = 0.88 + sin(alter * 2.0) * 0.015  # slow breathing
	modulate.a = clampf(1.0 - (tot_seit - 20.0) / 10.0, 0.0, 1.0)
	if spiel and spiel.auswahl == self and not tot:
		var p := Vector2(0, -92 * s - 10)
		var pfeil := PackedVector2Array([p + Vector2(-8, -10), p + Vector2(8, -10), p])
		draw_colored_polygon(pfeil, Color.WHITE)
		pfeil.append(pfeil[0])
		draw_polyline(pfeil, C.UMRISS, 2.0)
	if tot:
		draw_set_transform(Vector2(0, -26 * s), PI / 2 * blick, Vector2(s * blick, s))
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
		draw_colored_polygon(_ellipse(Vector2(0, 0), Vector2(28, 5)), Color(0, 0, 0, 0.16))
		draw_set_transform(Vector2(0, -hops), 0.0, Vector2(s * blick, s * quetsch))
	var alt := lebensphase() == "Alt"
	var haut := farbe
	if alt or tot:
		haut = haut.lerp(Color("c4bdb5"), 0.45)
	var dunkel := haut.darkened(0.22)
	var hell := haut.lightened(0.4)
	var rosa := haut.lerp(Color("ff9fb5"), 0.55)
	var froh := freude > 0.3
	var traurig := freude < -0.2 or triebe[C.SCHMERZ] > 0.4
	var fuss := sin(schritt) * 5.0 if bewegt else 0.0

	# tail: a fluffy puff behind
	for o in [Vector2(-31, -22), Vector2(-36, -28), Vector2(-30, -31)]:
		draw_circle(o, 9.0, C.UMRISS)
	for o in [Vector2(-31, -22), Vector2(-36, -28), Vector2(-30, -31)]:
		draw_circle(o, 7.0, hell)
	# back paw
	_form(_ellipse(Vector2(-12 + fuss, -3), Vector2(10, 5.5), 14), dunkel)
	# ears (rounded leaves); they droop when sad or asleep
	var lang: float = 15.0 * genom.gene["ohren"]
	var haengen := 0.45 if traurig or schlaeft or tot else 0.0
	for ohr in [[Vector2(-10, -53), -0.45 - haengen], [Vector2(9, -55), 0.3 + haengen]]:
		var basis: Vector2 = ohr[0]
		var w: float = ohr[1]
		var mitte := basis + Vector2(0, -lang).rotated(w)
		_form(_ellipse_rot(mitte, Vector2(9.0, lang + 2.0), w), haut)
		draw_colored_polygon(_ellipse_rot(mitte + Vector2(0, 2).rotated(w), Vector2(4.5, lang - 3.0), w), rosa)
	# body
	var bauch := 1.2 if schwanger >= 0.0 else 1.0
	_form(_koerper(Vector2(0, -30), 31.0, 31.0, 26.0 * (0.95 + 0.05 * bauch)), haut)
	draw_colored_polygon(_ellipse(Vector2(4, -50), Vector2(16, 7)), haut.lightened(0.15))
	# inherited fur pattern
	var muster: float = genom.gene.get("flecken", 0.0)
	if muster > 0.66:
		for i in 3:
			var x := -22.0 + i * 8.0
			draw_line(Vector2(x, -52 + i * 2), Vector2(x - 4, -40 + i * 2), dunkel, 4.0)
	elif muster > 0.33:
		for f in [[Vector2(-18, -44), 5.0], [Vector2(-22, -30), 3.5], [Vector2(-9, -55), 3.0]]:
			draw_circle(f[0], f[1], dunkel)
	# belly
	draw_colored_polygon(_ellipse(Vector2(9, -19), Vector2(15, 12) * bauch, 18), hell)
	# front paw
	_form(_ellipse(Vector2(12 - fuss, -3), Vector2(10, 5.5), 14), dunkel)
	# sex: a small flower (female) or a curly tuft (male)
	if weiblich():
		var bl := Vector2(13, -60)
		for i in 5:
			draw_circle(bl + Vector2(0, -4.5).rotated(TAU * i / 5.0), 3.6, C.UMRISS)
		for i in 5:
			draw_circle(bl + Vector2(0, -4.5).rotated(TAU * i / 5.0), 2.6, Color("fff4c2"))
		draw_circle(bl, 2.6, Color("f2a93b"))
	else:
		draw_arc(Vector2(1, -64), 5.0, PI * 0.1, PI * 1.5, 12, C.UMRISS, 5.0)
		draw_arc(Vector2(1, -64), 5.0, PI * 0.1, PI * 1.5, 12, dunkel, 2.5)
	# face
	var ae := 1.0 + 0.35 * (1.0 - wachs)  # babies have bigger eyes
	var zustand := "auf"
	if tot:
		zustand = "tot"
	elif schlaeft:
		zustand = "schlaf"
	elif froh:
		zustand = "froh"
	elif alt:
		zustand = "alt"
	_auge(Vector2(1, -37), ae * 0.9, zustand, haut)
	_auge(Vector2(17, -36), ae, zustand, haut)
	if weiblich() and zustand == "auf":
		draw_line(Vector2(23, -41) * Vector2(1, 1), Vector2(27, -44), C.UMRISS, 2.0)
	if traurig and not tot and not schlaeft:
		draw_line(Vector2(12, -48), Vector2(20, -46), C.UMRISS, 2.5)
		draw_line(Vector2(-3, -47), Vector2(4, -49), C.UMRISS, 2.5)
	if krank > 0.0 and not tot:
		draw_circle(Vector2(27, -31), 4.0, C.UMRISS)
		draw_circle(Vector2(27, -31), 3.0, Color("e8505b"))
	# cheeks
	var rot := Color(1.0, 0.45, 0.55, 0.3 + 0.35 * maxf(freude, 0.0))
	draw_colored_polygon(_ellipse(Vector2(25, -27), Vector2(4.5, 3), 12), rot)
	draw_colored_polygon(_ellipse(Vector2(-4, -28), Vector2(3.5, 2.5), 12), rot)
	# mouth
	var mund := Vector2(13, -26)
	if tot:
		draw_line(mund + Vector2(-3, 0), mund + Vector2(3, 0), C.UMRISS, 2.0)
	elif aktion == C.A_ESSEN and am_ziel:
		var auf := 2.5 + absf(sin(alter * 12.0)) * 2.0
		draw_colored_polygon(_ellipse(mund, Vector2(4, auf), 12), C.UMRISS)
	elif froh:
		var lach := PackedVector2Array()
		for i in 9:
			var a := PI * i / 8.0
			lach.append(mund + Vector2(cos(a) * 5.0, sin(a) * 5.0 - 1.0))
		draw_colored_polygon(lach, C.UMRISS)
		draw_colored_polygon(_ellipse(mund + Vector2(0, 2.5), Vector2(2.5, 1.5), 10), Color("ff8fa3"))
	elif traurig:
		draw_arc(mund + Vector2(0, 4), 4.0, PI + 0.5, TAU - 0.5, 8, C.UMRISS, 2.5)
	else:
		draw_arc(mund + Vector2(-2.2, -1), 2.3, 0.2, PI - 0.2, 6, C.UMRISS, 2.0)
		draw_arc(mund + Vector2(2.2, -1), 2.3, 0.2, PI - 0.2, 6, C.UMRISS, 2.0)
	draw_set_transform(Vector2.ZERO)
	if sprech_zeit > 0.0 and not tot:
		_blase(Vector2(0, -92 * s - 26), sprechblase)
	if schlaeft:
		var z := fmod(alter, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(20, -76 * s - z * 12), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 1.0 - z / 2.0))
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


func _blase(p: Vector2, text: String) -> void:
	var font := ThemeDB.fallback_font
	var b := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16.0
	var r := Rect2(p - Vector2(b / 2.0, 14), Vector2(b, 24))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-5, 9), p + Vector2(5, 9), p + Vector2(0, 17)]), Color.WHITE)
	draw_rect(r, Color.WHITE)
	draw_rect(r, C.UMRISS, false, 2.0)
	draw_line(p + Vector2(-5, 10), p + Vector2(0, 17), C.UMRISS, 2.0)
	draw_line(p + Vector2(5, 10), p + Vector2(0, 17), C.UMRISS, 2.0)
	draw_string(font, r.position + Vector2(8, 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, C.UMRISS)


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
