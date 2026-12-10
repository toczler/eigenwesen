extends Node2D
## A creature: body chemistry (drives), behaviour and drawing. Decisions come from the brain (gehirn.gd).

const C = preload("res://skripte/konst.gd")
const Gehirn = preload("res://skripte/gehirn.gd")
const Genom = preload("res://skripte/genom.gd")
const S = preload("res://skripte/stimmung.gd")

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
var ebene := 0  # floor: 0 = ground, 1 and 2 only inside the house
var schwebt := false  # floating in a light lift
var schwebe_ziel := 0
var stoffe := PackedFloat32Array([0.2, 0.0, 0.0, 0.0, 0.0])  # body chemistry, see konst.gd
var stoff_verlauf: Array = []  # one sample of stoffe every 2 s (last 4 minutes), for the body view
var verlauf_zeit := 0.0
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
var ziel_e := 0  # floor for wandering / going away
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
	if schwebt:
		_schweben(dt)
	_ausfuehren(dt)
	_abstand(dt)
	if not schwebt:
		position.y = spiel.welt.boden_y(position.x, ebene)
	freude = move_toward(freude, 0.0, dt * 0.3)
	for e in effekte:
		e[2] += dt
	effekte = effekte.filter(func(e): return e[2] < 1.5)


## Keep a little distance from others, unless playing or cuddling with them.
func _abstand(dt: float) -> void:
	if schwebt:
		return
	for w in spiel.alle_wesen:
		if w == self or w.tot or w == ziel or w.ziel == self or w.ebene != ebene or w.schwebt:
			continue
		var dx: float = position.x - w.position.x
		var min_abstand: float = 30.0 * (groesse() + w.groesse())
		if absf(dx) < min_abstand:
			var richtung := signf(dx) if dx != 0.0 else (1.0 if id > w.id else -1.0)
			position.x = clampf(position.x + richtung * 40.0 * dt, spiel.welt.wand_links(ebene) + 20, spiel.welt.wand_rechts(ebene) - 20)


func _chemie(dt: float) -> void:
	var schlaf := aktion == C.A_RUHEN and am_ziel
	triebe[C.HUNGER] += dt * (0.0045 if schlaf else 0.007) * genom.gene["stoffwechsel"]
	triebe[C.MUEDE] += dt * 0.004
	triebe[C.LANGEWEILE] += dt * (0.002 if schlaf else 0.008)
	triebe[C.SCHMERZ] -= dt * 0.02
	triebe[C.EINSAM] += dt * 0.0025
	triebe[C.LIEBE] += dt * (0.004 if fruchtbar() and schwanger < 0.0 else -0.01)
	_stoffe(dt)
	sprech_zeit = maxf(0.0, sprech_zeit - dt)
	if not befehl.is_empty():
		befehl["zeit"] -= dt
		if befehl["zeit"] <= 0.0:
			befehl = {}
	immun = maxf(0.0, immun - dt)
	if krank > 0.0:
		krank -= dt
		# the immune response builds up and ends the illness (how fast is in the genes)
		stoffe[C.ABWEHR] = minf(1.0, stoffe[C.ABWEHR] + dt * 0.0035 * genom.gene["abwehr"])
		if stoffe[C.ABWEHR] >= 0.8:
			krank = 0.0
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
	if stoffe[C.GIFT] > 0.6:
		schaden += 0.003
		grund = "Vergiftung"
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


## Substances change slowly and act on the drives.
func _stoffe(dt: float) -> void:
	# sugar is burnt and keeps hunger down
	var verbrannt := minf(stoffe[C.ZUCKER], dt * 0.01)
	stoffe[C.ZUCKER] -= verbrannt
	triebe[C.HUNGER] -= verbrannt * 0.5
	# poison hurts until the body has broken it down
	triebe[C.SCHMERZ] += stoffe[C.GIFT] * 0.015 * dt
	stoffe[C.GIFT] = maxf(0.0, stoffe[C.GIFT] - genom.gene["entgiftung"] * dt)
	# adrenaline: a Grummel nearby frightens; it makes faster but tires
	for g in spiel.grummel:
		if not g.flieht and absf(g.position.x - position.x) < 200.0:
			stoffe[C.ADRENALIN] = maxf(stoffe[C.ADRENALIN], 0.4)
	triebe[C.MUEDE] += stoffe[C.ADRENALIN] * 0.004 * dt
	stoffe[C.ADRENALIN] = maxf(0.0, stoffe[C.ADRENALIN] - 0.03 * dt)
	# happiness eases pain and boredom
	triebe[C.SCHMERZ] -= stoffe[C.GLUECK] * 0.02 * dt
	triebe[C.LANGEWEILE] -= stoffe[C.GLUECK] * 0.004 * dt
	stoffe[C.GLUECK] = maxf(0.0, stoffe[C.GLUECK] - 0.01 * dt)
	if krank <= 0.0:
		stoffe[C.ABWEHR] = maxf(0.0, stoffe[C.ABWEHR] - 0.0008 * dt)
	verlauf_zeit += dt
	if verlauf_zeit >= 2.0:
		verlauf_zeit = 0.0
		stoff_verlauf.append(stoffe.duplicate())
		if stoff_verlauf.size() > 120:
			stoff_verlauf.pop_front()


func _stoff(n: int, menge: float) -> void:
	stoffe[n] = clampf(stoffe[n] + menge, 0.0, 1.0)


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
	for t in spiel.tiere:
		if absf(t.position.x - position.x) < SICHT * 0.6:
			liste.append([t, C.K_TIER])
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
			weg += absi(_ebene_von(kand[0]) - ebene) * 0.03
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
	ziel_e = ebene
	if aktion == C.A_UMHER:
		if spiel.welt.im_haus(position.x) and rng.randf() < 0.3:
			# explore another floor of the house
			ziel_e = rng.randi() % spiel.welt.EBENEN
			ziel_x = rng.randf_range(spiel.welt.HAUS_A + 60, spiel.welt.HAUS_B - 60)
		else:
			ziel_x = position.x + rng.randf_range(-320, 320)
	elif aktion == C.A_WEG:
		var von := _ziel_pos().x
		ziel_x = position.x + signf(position.x - von + 0.01) * 220.0
	ziel_x = clampf(ziel_x, spiel.welt.wand_links(ziel_e) + 30, spiel.welt.wand_rechts(ziel_e) - 30)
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


## Floor of a target (creatures, objects; the Grummel and hoppers are always on the ground).
func _ebene_von(o) -> int:
	var e = o.get("ebene")
	return e if e != null else 0


func _ziel_ebene() -> int:
	if ziel_kat == C.K_HAND:
		return spiel.welt.ebene_bei(spiel.hand_pos)
	if ziel != null and is_instance_valid(ziel):
		return _ebene_von(ziel)
	return ebene


## Close to the target: on the same floor and within d.
func _nah(d: float) -> bool:
	return ebene == _ziel_ebene() and not schwebt and absf(_ziel_pos().x - position.x) < d


## Go to x on floor e (-1 = this floor). Another floor: walk to a light lift and float. True when there.
func _gehe_zu(x: float, dt: float, e := -1) -> bool:
	if e < 0:
		e = ebene
	if schwebt:
		return false
	if e != ebene:
		if _laufen(spiel.welt.lift_x(position.x), dt, 4.0):
			schwebt = true
			schwebe_ziel = e
		return false
	return _laufen(x, dt)


func _schweben(dt: float) -> void:
	var zy: float = spiel.welt.boden_y(position.x, schwebe_ziel)
	position.y = move_toward(position.y, zy, 110.0 * dt)
	schritt += dt * 3.0
	if absf(position.y - zy) < 0.5:
		ebene = schwebe_ziel
		schwebt = false


func _laufen(x: float, dt: float, genau := -1.0) -> bool:
	x = clampf(x, spiel.welt.wand_links(ebene) + 20, spiel.welt.wand_rechts(ebene) - 20)
	var dx := x - position.x
	if genau > 0.0:
		if absf(dx) < genau:
			position.x = x
			return true
	elif absf(dx) < 26.0 * groesse():
		return true
	blick = signf(dx)
	var tempo := TEMPO * groesse() * (1.0 + 0.8 * stoffe[C.ADRENALIN])
	position.x += signf(dx) * minf(absf(dx), tempo * dt)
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
			if _gehe_zu(ziel_x, dt, ziel_e) or aktion_zeit > 12.0:
				_beenden()
		C.A_WEG:
			if _gehe_zu(ziel_x, dt, ziel_e) or aktion_zeit > 5.0:
				_beenden()
		C.A_ESSEN:
			if not am_ziel:
				am_ziel = _gehe_zu(_ziel_pos().x, dt, _ziel_ebene())
				if am_ziel and not angekommen:
					angekommen = true
					aktion_zeit = 0.0
				return
			if aktion_zeit < 1.2:
				return
			match ziel_kat:
				C.K_FRUCHT:
					if ziel.daten.has("beere"):
						triebe[C.HUNGER] -= 0.35
						_stoff(C.ZUCKER, 0.25)
					else:
						triebe[C.HUNGER] -= 0.45
						_stoff(C.ZUCKER, 0.35)
					_effekt("mampf")
					spiel.entfernen(ziel)
				C.K_PILZ:
					triebe[C.HUNGER] -= 0.1
					triebe[C.SCHMERZ] += 0.4
					_stoff(C.GIFT, 0.5)
					_effekt("bah")
					spiel.entfernen(ziel)
				C.K_KRAUT:
					triebe[C.HUNGER] -= 0.05
					_stoff(C.ABWEHR, 0.6)
					if krank > 0.0:
						krank = 0.0
						immun = IMMUN_DAUER
						triebe[C.SCHMERZ] -= 0.4
						_effekt("herz")
					spiel.entfernen(ziel)
				C.K_GRUMMEL:
					geschlagen(ziel)
				C.K_TIER:
					ziel.erschrecken(position.x)
					_effekt("?")
				_:
					_effekt("?")
			_beenden()
		C.A_SPIELEN:
			if not am_ziel:
				am_ziel = _gehe_zu(_ziel_pos().x, dt, _ziel_ebene())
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
					am_ziel = _nah(60.0)
				C.K_HAND:
					triebe[C.LANGEWEILE] -= dt * 0.05
					triebe[C.EINSAM] -= dt * 0.04
					schritt += dt * 6.0
				C.K_WESEN:
					triebe[C.LANGEWEILE] -= dt * 0.05
					triebe[C.EINSAM] -= dt * 0.04
					ziel.triebe[C.EINSAM] = maxf(0.0, ziel.triebe[C.EINSAM] - dt * 0.02)
					schritt += dt * 6.0
					am_ziel = _nah(50.0)
				C.K_GRUMMEL:
					geschlagen(ziel)
					_beenden()
					return
				C.K_TIER:
					# chasing a hopper: great fun, it hops away
					triebe[C.LANGEWEILE] -= dt * 0.07
					_stoff(C.GLUECK, dt * 0.02)
					if absf(ziel.position.x - position.x) < 50.0:
						ziel.erschrecken(position.x)
					am_ziel = _nah(90.0)
				C.K_FRUCHT, C.K_PILZ, C.K_KRAUT:
					triebe[C.LANGEWEILE] -= dt * 0.02
					if absf(ziel.geschw.x) < 10.0:
						ziel.geschw = Vector2(blick * 60.0, -80.0)
					am_ziel = _nah(50.0)
			if aktion_zeit > 4.0:
				_beenden()
		C.A_RUHEN:
			if not am_ziel:
				am_ziel = _gehe_zu(_ziel_pos().x, dt, _ziel_ebene())
				if am_ziel and not angekommen:
					angekommen = true
					aktion_zeit = 0.0
				return
			var gut := 0.07 if ziel_kat == C.K_NEST else 0.025
			if spiel.welt.im_haus(position.x):
				gut += 0.02  # sleeps better in the house
				stoffe[C.ADRENALIN] = maxf(0.0, stoffe[C.ADRENALIN] - dt * 0.05)
			triebe[C.MUEDE] -= dt * gut
			if triebe[C.MUEDE] < 0.03 or aktion_zeit > 12.0:
				_beenden()
		C.A_KUSCHELN:
			if not am_ziel:
				am_ziel = _gehe_zu(_ziel_pos().x, dt, _ziel_ebene())
				if am_ziel and not angekommen:
					angekommen = true
					aktion_zeit = 0.0
				return
			if ziel_kat == C.K_GRUMMEL:
				geschlagen(ziel)
				_beenden()
				return
			if ziel_kat == C.K_TIER:
				ziel.kuscheln()
				triebe[C.EINSAM] -= dt * 0.03
				_stoff(C.GLUECK, dt * 0.03)
			if ziel_kat == C.K_WESEN:
				_stoff(C.GLUECK, dt * 0.04)
				triebe[C.EINSAM] -= dt * 0.06
				ziel.triebe[C.EINSAM] = maxf(0.0, ziel.triebe[C.EINSAM] - dt * 0.03)
				if not _nah(60.0):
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
	if tot or krank > 0.0 or immun > 0.0 or rng.randf() < stoffe[C.ABWEHR]:
		return
	krank = KRANK_DAUER
	niesen = 0.0


## Hit by a Grummel (it attacked, or the creature bothered it).
func geschlagen(g) -> void:
	triebe[C.SCHMERZ] = minf(1.0, triebe[C.SCHMERZ] + 0.25)
	_stoff(C.ADRENALIN, 0.6)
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
	_stoff(C.GLUECK, 0.4)
	triebe[C.EINSAM] = maxf(0.0, triebe[C.EINSAM] - 0.2)
	freude = 1.0
	_effekt("herz")


func klapsen() -> void:
	if tot:
		return
	extern -= 0.5
	_stoff(C.ADRENALIN, 0.3)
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
		"krank": krank, "immun": immun, "nomen": nomen, "verben": verben, "gehorsam": gehorsam, "kategorien": C.KATEGORIEN,
		"stoffe": stoffe, "ebene": ebene}


func laden(d: Dictionary) -> void:
	var alte_kat: int = d.get("kategorien", 7)  # v0.2 had 7 categories
	genom = Genom.aus(d["genom"], alte_kat)
	gehirn.lernrate = genom.gene["lernrate"]
	gehirn.neugier = genom.gene["neugier"]
	gehirn.w = C.umbauen(d["w"], alte_kat)
	for n in ["krank", "immun", "nomen", "verben", "gehorsam", "stoffe", "ebene"]:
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


func _form(p: PackedVector2Array, f: Color, dicke := 3.0) -> void:
	draw_colored_polygon(p, f)
	var q := p.duplicate()
	q.append(p[0])
	draw_polyline(q, C.UMRISS, dicke)


func _process(_delta: float) -> void:
	queue_redraw()


func _ellipse_rot(m: Vector2, r: Vector2, winkel: float, n := 20) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(m + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(winkel))
	return p


## Chunky rounded body (a "superellipse": between a circle and a box).
func _klotz(m: Vector2, r: Vector2, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		var c := cos(a)
		var s := sin(a)
		p.append(m + Vector2(signf(c) * pow(absf(c), 0.7) * r.x, signf(s) * pow(absf(s), 0.7) * r.y))
	return p


func _rund_rechteck(r: Rect2, f: Color, umriss := true) -> void:
	var k := minf(4.0, r.size.y / 2.0)
	var p := PackedVector2Array([r.position + Vector2(k, 0), r.position + Vector2(r.size.x - k, 0), r.position + Vector2(r.size.x, k),
		r.end - Vector2(0, k), r.end - Vector2(k, 0), r.position + Vector2(k, r.size.y), r.position + Vector2(0, r.size.y - k), r.position + Vector2(0, k)])
	if umriss:
		_form(p, f)
	else:
		draw_colored_polygon(p, f)


## Eye colour: a bright glow in a hue opposite to the fur.
func augenfarbe() -> Color:
	if tot:
		return Color("8a8290")
	if krank > 0.0:
		return Color("d7e36b")
	var f := Color.from_hsv(fmod(genom.gene["farbe"] + 0.45, 1.0), 0.55, 1.0)
	if lebensphase() == "Alt":
		f = f.lerp(Color("bfb6c6"), 0.5)
	return f


func _draw() -> void:
	var s := groesse()
	var wachs := clampf(alter / ERWACHSEN_AB, 0.0, 1.0)
	var schlaeft := aktion == C.A_RUHEN and am_ziel and not tot
	var bewegt := not (schlaeft or tot)
	var hops := absf(sin(schritt)) * 3.0 if bewegt else 0.0
	var quetsch := 1.0
	if schlaeft:
		quetsch = 0.86 + sin(alter * 2.0) * 0.015  # slow breathing
	modulate.a = clampf(1.0 - (tot_seit - 20.0) / 10.0, 0.0, 1.0)
	if spiel and spiel.auswahl == self and not tot:
		var p := Vector2(0, -84 * s - 12)
		var pfeil := PackedVector2Array([p + Vector2(-8, -9), p + Vector2(8, -9), p])
		draw_colored_polygon(pfeil, S.AKZENT)
		pfeil.append(pfeil[0])
		draw_polyline(pfeil, S.UMRISS, 2.0)
	if tot:
		draw_set_transform(Vector2(0, -24 * s), PI / 2 * blick, Vector2(s * blick, s))
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
		draw_colored_polygon(_ellipse(Vector2(0, 0), Vector2(24, 4.5)), Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2(0, -hops), 0.0, Vector2(s * blick, s * quetsch))
	var alt := lebensphase() == "Alt"
	var haut := farbe
	if alt or tot:
		haut = haut.lerp(Color("8f8696"), 0.5)
	var schatten := haut.darkened(0.35)
	var hell := haut.lightened(0.3)
	var auge := augenfarbe()
	var froh := freude > 0.3
	var traurig := freude < -0.2 or triebe[C.SCHMERZ] > 0.4
	var fuss := sin(schritt) * 4.0 if bewegt else 0.0

	# tail fin
	_form(PackedVector2Array([Vector2(-19, -26), Vector2(-33, -36 + fuss * 0.5), Vector2(-28, -22), Vector2(-19, -14)]), schatten, 3.0)
	# feet peek out under the body
	_rund_rechteck(Rect2(Vector2(-14 - fuss, -9 - maxf(0.0, -fuss) * 0.6), Vector2(11, 9)), schatten.darkened(0.25))
	_rund_rechteck(Rect2(Vector2(3 + fuss, -9 - maxf(0.0, fuss) * 0.6), Vector2(11, 9)), schatten.darkened(0.1))
	# antennae: round glowing bulbs (female) or pointed tips (male); they droop when sad or asleep
	var lang: float = 9.0 + 9.0 * genom.gene["ohren"]
	var haengen := 0.9 if traurig or schlaeft or tot else 0.0
	for an in [[Vector2(-4, -52), -0.35], [Vector2(6, -53), 0.15]]:
		var basis: Vector2 = an[0]
		var richtung := Vector2(0, -1).rotated(an[1] - haengen)
		var mitte := basis + richtung * lang * 0.5 + Vector2(-3, 0)
		var spitze := basis + richtung * lang
		draw_polyline(PackedVector2Array([basis, mitte, spitze]), S.UMRISS, 5.0)
		draw_polyline(PackedVector2Array([basis, mitte, spitze]), schatten, 2.5)
		if not tot and not schlaeft:
			S.glimmen(self, spitze, 3.5, auge)
		if weiblich():
			draw_circle(spitze, 4.5, S.UMRISS)
			draw_circle(spitze, 3.0, auge if not schlaeft else auge.darkened(0.5))
		else:
			var d := PackedVector2Array([spitze + Vector2(0, -6), spitze + Vector2(4, 0), spitze + Vector2(0, 5), spitze + Vector2(-4, 0)])
			_form(d, auge if not schlaeft else auge.darkened(0.5), 2.0)
	# body: dark base, lit part offset to the upper right, a small highlight
	var bauch := 1.15 if schwanger >= 0.0 else 1.0
	_form(_klotz(Vector2(0, -29), Vector2(22, 25) * Vector2(bauch, 1.0)), schatten)
	draw_colored_polygon(_klotz(Vector2(2.5, -31), Vector2(19, 22) * Vector2(bauch, 1.0)), haut)
	draw_colored_polygon(_klotz(Vector2(6, -45), Vector2(9, 4)), hell)
	# inherited fur pattern on the back
	var muster: float = genom.gene.get("flecken", 0.0)
	if muster > 0.66:
		for i in 3:
			draw_line(Vector2(-14 + i * 6, -48 + i), Vector2(-18 + i * 6, -36 + i), schatten, 3.5)
	elif muster > 0.33:
		for f in [[Vector2(-12, -40), 3.5], [Vector2(-15, -28), 2.5], [Vector2(-5, -49), 2.0]]:
			draw_rect(Rect2(f[0] - Vector2(f[1], f[1]), Vector2(f[1], f[1]) * 2.0), schatten)
	# belly patch
	draw_colored_polygon(_klotz(Vector2(9, -19), Vector2(9 * bauch, 8), 20), hell)
	if schwanger >= 0.0:
		S.glimmen(self, Vector2(9 * bauch, -17), 3.0, auge)
		draw_circle(Vector2(9 * bauch, -17), 2.5, auge)
	# visor with glowing eyes (babies have a bigger one)
	var ae := 1.0 + 0.25 * (1.0 - wachs)
	var vis := Rect2(Vector2(1, -45), Vector2(22, 12) * ae)
	_rund_rechteck(vis, Color("1a1224"))
	var a1 := vis.position + Vector2(6, 6) * ae
	var a2 := vis.position + Vector2(15, 6) * ae
	if tot:
		for a in [a1, a2]:
			draw_line(a + Vector2(-2.5, -2.5), a + Vector2(2.5, 2.5), auge, 2.0)
			draw_line(a + Vector2(-2.5, 2.5), a + Vector2(2.5, -2.5), auge, 2.0)
	elif schlaeft:
		for a in [a1, a2]:
			draw_line(a + Vector2(-3, 1), a + Vector2(3, 1), auge.darkened(0.4), 2.0)
	elif froh:
		for a in [a1, a2]:
			S.glimmen(self, a, 3.0, auge)
			draw_polyline(PackedVector2Array([a + Vector2(-3, 1.5), a + Vector2(0, -2), a + Vector2(3, 1.5)]), auge, 2.5)
	else:
		for a in [a1, a2]:
			S.glimmen(self, a, 3.5, auge)
			var h := 5.0 if not alt else 3.0
			draw_rect(Rect2(a - Vector2(2, h / 2.0), Vector2(4, h)), auge)
			draw_rect(Rect2(a - Vector2(2, h / 2.0), Vector2(1.5, 1.5)), Color.WHITE)
		if traurig:
			draw_line(a1 + Vector2(-3, -4), a1 + Vector2(2, -2), Color("1a1224"), 2.5)
			draw_line(a2 + Vector2(3, -4), a2 + Vector2(-2, -2), Color("1a1224"), 2.5)
			draw_line(a1 + Vector2(-3, -4), a1 + Vector2(2, -2.5), haut, 1.5)
			draw_line(a2 + Vector2(3, -4), a2 + Vector2(-2, -2.5), haut, 1.5)
	# mouth under the visor
	var mund := Vector2(14, -29)
	if aktion == C.A_ESSEN and am_ziel and not tot:
		var auf := 1.5 + absf(sin(alter * 12.0)) * 2.5
		draw_rect(Rect2(mund - Vector2(3, 0), Vector2(6, auf)), Color("1a1224"))
	elif froh and not tot:
		draw_polyline(PackedVector2Array([mund + Vector2(-4, 0), mund + Vector2(0, 2.5), mund + Vector2(4, 0)]), Color("1a1224"), 2.0)
	elif traurig and not tot:
		draw_polyline(PackedVector2Array([mund + Vector2(-3, 2), mund + Vector2(0, 0), mund + Vector2(3, 2)]), Color("1a1224"), 2.0)
	else:
		draw_line(mund + Vector2(-2, 1), mund + Vector2(2, 1), Color("1a1224"), 2.0)
	if krank > 0.0 and not tot:
		draw_circle(Vector2(22, -26 + fmod(alter * 3.0, 6.0)), 2.0, Color("b9e36b"))
	draw_set_transform(Vector2.ZERO)
	if sprech_zeit > 0.0 and not tot:
		_blase(Vector2(0, -84 * s - 28), sprechblase)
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
				draw_string_outline(ThemeDB.fallback_font, p, tr(e[0]), HORIZONTAL_ALIGNMENT_CENTER, -1, 16, 4, Color(S.UMRISS, a))
				draw_string(ThemeDB.fallback_font, p, tr(e[0]), HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(S.TEXT, a))


func _blase(p: Vector2, text: String) -> void:
	var font := ThemeDB.fallback_font
	var b := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16.0
	var r := Rect2(p - Vector2(b / 2.0, 14), Vector2(b, 24))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-5, 9), p + Vector2(5, 9), p + Vector2(0, 17)]), S.PANEL)
	draw_rect(r, S.PANEL)
	draw_rect(r, S.AKZENT, false, 2.0)
	draw_line(p + Vector2(-5, 10), p + Vector2(0, 17), S.AKZENT, 2.0)
	draw_line(p + Vector2(5, 10), p + Vector2(0, 17), S.AKZENT, 2.0)
	draw_string(font, r.position + Vector2(8, 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, S.TEXT)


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
