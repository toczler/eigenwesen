extends Node2D
## A creature: body chemistry (drives), behaviour and drawing. Decisions come from the brain (gehirn.gd).

const Arbeitsgesten = preload("res://skripte/arbeitsgesten.gd")
const C = preload("res://skripte/konst.gd")
const Gehirn = preload("res://skripte/gehirn.gd")
const Genom = preload("res://skripte/genom.gd")
const S = preload("res://skripte/stimmung.gd")
const Ausdruck = preload("res://skripte/ausdruck.gd")
const Leiter = preload("res://skripte/leiterschacht.gd")
const Klang = preload("res://skripte/klang.gd")
const Wortschatz = preload("res://skripte/wortschatz.gd")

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
var schwebt := false  # climbing; legacy name retained for diagnostic tools
var schwebe_ziel := 0
var kletter_richtung := -1.0  # screen y: negative up, positive down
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
var gesagt := {}  # 13.12.2026: the learned words it said last {"n", "k", "v", "a", "zeit"}; praise or a slap right after reinforces them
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
var arbeitsauftrag := false
var futtersuche := false  # transient survival search; normal decisions resume after eating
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
		_pflege_ende()
		return
	if schwanger >= 0.0:
		schwanger += dt
		if schwanger >= TRAGZEIT:
			schwanger = -1.0
			spiel.ei_legen(self)
	if aktion < 0:
		_entscheiden()
	if schwebt:
		_klettern(dt)
	_ausfuehren(dt)
	_abstand(dt)
	if not schwebt:
		position.y = spiel.welt.boden_y(position.x, ebene)
	freude = move_toward(freude, 0.0, dt * 0.3)
	for e in effekte:
		e[2] += dt
	effekte = effekte.filter(func(e): return e[2] < 1.5)


## Soft spacing is only for idle gatherings. Movement is not a solid collision:
## passing creatures must not shove sleepers/workers or cancel each other's progress.
func _unterwegs() -> bool:
	return aktion >= 0 and (not am_ziel or aktion in [C.A_UMHER, C.A_WEG])

func _standfest() -> bool:
	return am_ziel and (aktion in [C.A_ESSEN, C.A_RUHEN] or ziel_kat >= C.K_HERD)


func _abstand(dt: float) -> void:
	if schwebt or _unterwegs() or _standfest():
		return
	for w in spiel.alle_wesen:
		if w == self or w.tot or w == ziel or w.ziel == self or w.ebene != ebene or w.schwebt or w._unterwegs() or w._standfest():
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
	elif immun <= 0.0 and rng.randf() < dt / 4000.0 * (1.0 + 4.0 * frieren()):
		anstecken()  # rarely catches something by itself, more often when freezing
	var kalt := frieren()
	if kalt > 0.0:
		triebe[C.MUEDE] += dt * 0.004 * kalt
		if triebe[C.SCHMERZ] < 0.45:
			triebe[C.SCHMERZ] += dt * 0.025 * kalt  # cold aches; resting by the hearth eases them
	umhang = maxf(0.0, umhang - dt)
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
	for m in spiel.moebel:
		if m.verfuegbar() and absf(m.position.x - position.x) < SICHT:
			if m.has_method("noetig") and not m.noetig(self) and _befehl_bonus(m.kat, C.A_SPIELEN) <= 0.0: continue
			if m.has_method("frei_fuer") and not m.frei_fuer(self): continue
			liste.append([m, m.kat])
	if spiel.hand_aktiv() and spiel.hand_pos.distance_to(position) < SICHT * 0.7:
		liste.append([null, C.K_HAND])
	for w in spiel.alle_wesen:
		if w != self and not w.tot and absf(w.position.x - position.x) < SICHT:
			liste.append([w, C.K_WESEN])
	for g in spiel.grummel:
		if not g.flieht and absf(g.position.x - position.x) < SICHT:
			liste.append([g, C.K_GRUMMEL])
	for t in spiel.tiere:
		if not t.versteckt and not t.tot and absf(t.position.x - position.x) < SICHT * 0.6:
			liste.append([t, C.K_TIER])
	return liste


## 12.12.2026: division of labour. Whether to work stays a learned choice; once a creature
## freely picks a production step, a short meal chain sends it to the most urgent visible step
## (clean water first, then meals, then firewood). Commands and player orders are left alone.
const KETTEN := [["clean_water", ["boil", "stoke", "water", "filter"]],
	["meals", ["soup", "bake", "knead", "mill", "vegetables", "grain"]],
	["firewood", ["split", "woodcut"]]]
func _arbeitsteilung(wahl: Array) -> Array:
	var o = wahl[0]
	if wahl[2] != C.A_SPIELEN or not is_instance_valid(o) or not o.has_method("rezept"): return wahl
	if _befehl_bonus(wahl[1], wahl[2]) > 0.0: return wahl
	var r: Dictionary = o.rezept()
	if r.ertrag.is_empty() and r.id != "stoke": return wahl
	var lager: Dictionary = spiel.vorratslager
	var stationen := {}
	for kand in _kandidaten():
		if kand[1] >= C.K_ARBEIT and is_instance_valid(kand[0]):
			var id: String = kand[0].rezept().id
			if not stationen.has(id) or absf(kand[0].position.x - position.x) < absf(stationen[id].position.x - position.x):
				stationen[id] = kand[0]
	for kette in KETTEN:
		var menge: int = int(lager.get("bread", 0)) + int(lager.get("soup", 0)) if kette[0] == "meals" else int(lager.get(kette[0], 0))
		if menge >= 3: continue
		for id in kette[1]:
			if stationen.has(id):
				return [stationen[id], stationen[id].kat, C.A_SPIELEN]
	return wahl


## Emergency choices use visible safe meals, not invented learning rewards.
func _mahlzeit(o, k: int, a: int) -> bool:
	# A stale Object must reach this guard; a Node annotation rejects it before entry.
	if not is_instance_valid(o) or o.is_queued_for_deletion(): return false
	if a == C.A_ESSEN: return k in [C.K_FRUCHT, C.K_VORRAT]
	return a == C.A_SPIELEN and o.has_method("rezept") and float(o.rezept().effekt.get("hunger", 0)) < 0

func _notnahrung() -> Array:
	var wahl: Array = []
	var kuerzest := INF
	for kand in _kandidaten():
		var o = kand[0]
		var k: int = kand[1]
		var a := C.A_SPIELEN if k >= C.K_ARBEIT else C.A_ESSEN
		if not _mahlzeit(o, k, a): continue
		var weg: float = absf(o.position.x - position.x)
		var e := _ebene_von(o)
		if e != ebene:
			var leiter: float = spiel.welt.leiter_x(position.x)
			weg = absf(position.x - leiter) + absf(o.position.x - leiter) + absf(spiel.welt.boden_y(leiter, e) - position.y)
		if weg < kuerzest:
			kuerzest = weg
			wahl = [o, k, a]
	return wahl

## Look for replenishing landscape food within sight, without inspecting distant meals.
## Skip a source we are already standing at, so a depleted site does not trap the search.
func _futter_suchziel() -> float:
	var orte: Array = [spiel.welt.BAUM_X]
	orte.append_array(spiel.welt.FRUCHTWURZELN)
	for p in spiel.pflanzen:
		if p.reif(): orte.append(p.position.x)
	var beste := INF
	var ort := position.x + (320 if position.x < spiel.welt.BAUM_X else -320)
	for x in orte:
		var weg: float = absf(float(x) - position.x)
		if weg > 120 and weg < SICHT and weg < beste:
			beste = weg
			ort = float(x)
	return ort

func _entscheiden() -> void:
	futtersuche = false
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
	wahl = _arbeitsteilung(wahl)
	if _pflege_starten(wahl): return
	var notessen := _notnahrung() if triebe[C.HUNGER] >= 0.8 else []
	var flucht: bool = wahl[2] == C.A_WEG and wahl[1] == C.K_GRUMMEL
	if not notessen.is_empty() and not flucht:
		wahl = notessen
	elif triebe[C.HUNGER] >= 0.8 and not flucht:
		futtersuche = true
		wahl = [null, C.K_NICHTS, C.A_UMHER]
	elif triebe[C.MUEDE] >= 0.98 and not flucht:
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
		if futtersuche:
			ziel_e = 0
			ziel_x = _futter_suchziel()
		elif spiel.welt.im_haus(position.x) and rng.randf() < 0.3:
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
	if futtersuche: gedanke = tr("Hunger → Nahrung suchen")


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


## Go to x on floor e (-1 = this floor). Another floor: use the nearest ladder.
func _gehe_zu(x: float, dt: float, e := -1, genau := -1.0) -> bool:
	if e < 0:
		e = ebene
	if schwebt:
		return false
	if e != ebene:
		if _laufen(spiel.welt.leiter_x(position.x), dt, 4.0):
			schwebt = true
			schwebe_ziel = e
			kletter_richtung = signf(spiel.welt.boden_y(position.x, e) - position.y)
		return false
	return _laufen(x, dt, genau)


func _klettern(dt: float) -> void:
	var zy: float = spiel.welt.boden_y(position.x, schwebe_ziel)
	position.x = spiel.welt.leiter_x(position.x)
	kletter_richtung = signf(zy - position.y)
	var vorher := position.y
	position.y = move_toward(position.y, zy, 70.0 * dt if kletter_richtung < 0 else 85.0 * dt)
	schritt += absf(position.y - vorher) / Leiter.SPROSSENABSTAND * PI
	if absf(position.y - zy) < 0.5:
		ebene = schwebe_ziel
		schwebt = false


## Compatibility entry point for older diagnostic tools.
func _schweben(dt: float) -> void:
	_klettern(dt)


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
	# Validate before passing a target to helpers. Food can disappear between frames
	# or be eaten by another creature earlier in the very same simulation step.
	if ziel_kat != C.K_NICHTS and ziel_kat != C.K_HAND and (not is_instance_valid(ziel) or _weg(ziel)):
		_beenden()
		return
	# A long player order must not suppress immediate survival needs. Keep flight and
	# real eating/rest intact; interrupted workplace progress belongs to the fixture.
	if aktion >= 0 and aktion != C.A_WEG and not _mahlzeit(ziel, ziel_kat, aktion):
		if triebe[C.HUNGER] >= 0.8 and (not futtersuche or not _notnahrung().is_empty()):
			_beenden()
			return
		if arbeitsauftrag and triebe[C.MUEDE] >= 0.98:
			_beenden()
			return
	if not pflege.is_empty():
		_pflege(dt)
		return
	aktion_zeit += dt
	gesamt_zeit += dt
	var notmahlzeit := futtersuche or (triebe[C.HUNGER] >= 0.8 and _mahlzeit(ziel, ziel_kat, aktion))
	if gesamt_zeit > (180.0 if arbeitsauftrag else 80.0 if notmahlzeit else 25.0):
		_beenden()
		return
	if ziel_kat == C.K_HAND and not spiel.hand_aktiv():
		_beenden()
		return
	if not angekommen and aktion_zeit > (160.0 if arbeitsauftrag else 65.0 if notmahlzeit else 16.0):
		_beenden()
		return
	if ziel_kat >= C.K_HERD and aktion != C.A_WEG:
		_moebel_aktion(dt)
		return
	match aktion:
		C.A_WARTEN:
			if aktion_zeit > 2.5:
				_beenden()
		C.A_UMHER:
			triebe[C.LANGEWEILE] -= dt * 0.012
			if _gehe_zu(ziel_x, dt, ziel_e) or aktion_zeit > (65.0 if futtersuche else 12.0):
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
			if ziel_kat == C.K_NEST:
				gut += float(ziel.daten.get("polster", 0)) * 0.03
				ziel.daten["polster"] = maxf(0, float(ziel.daten.get("polster", 0)) - dt / 1200.0)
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
	if o.is_queued_for_deletion(): return true
	if o.get("versteckt") == true:
		return true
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
	if mutter.schwanger < 0.0 and spiel.empfaengnis_erlaubt():
		spiel.letzte_empfaengnis = spiel.zeit
		mutter.schwanger = 0.0
		mutter.vater_genom = vater.genom
		mutter.vater_id = vater.id
		mutter._effekt("herz")


func _beenden() -> void:
	futtersuche = false
	arbeitsauftrag = false
	if not pflege.is_empty():
		_pflege_ende()
		return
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


## 13.12.2026: words from the word list are stored under their German key, so a word taught in English
## is understood in German too and spoken in the game's language. Own names are stored as typed.
func lernen_nomen(wort: String, k: int, menge := 0.35) -> void:
	_lernen_wort(nomen, Wortschatz.schluessel(wort, Wortschatz.kat_konzept(k), "n"), k, menge)


func lernen_verb(wort: String, a: int, menge := 0.35) -> void:
	_lernen_wort(verben, Wortschatz.schluessel(wort, Wortschatz.akt_konzept(a), "v"), a, menge)


## How sure it is of a word (0 = never heard); `wort` may be typed in either language.
func wortstaerke(wort: String) -> float:
	var beste := 0.0
	for l in [nomen, verben]:
		for schl in Wortschatz.alle_schluessel(wort):
			if l.has(schl):
				beste = maxf(beste, l[schl][1])
	return beste


## Repeats a word it was just taught: unsure with "?", sure with "!".
func nachsprechen(schl: String) -> void:
	var st := 0.0
	for l in [nomen, verben]:
		if l.has(schl):
			st = maxf(st, l[schl][1])
	var w := Wortschatz.zeige(schl)
	if st < WORT_SICHER:
		_sagen(w.substr(0, maxi(1, ceili(w.length() * 0.6))) + "…?")
	else:
		_sagen(w + ("!" if st >= 0.6 else "?"))


## A sorted list of the words it knows (display form), strongest first.
func wortliste() -> PackedStringArray:
	var paare := []
	for l in [nomen, verben]:
		for schl in l:
			if l[schl][1] >= WORT_SICHER:
				paare.append([l[schl][1], Wortschatz.zeige(schl)])
	paare.sort_custom(func(a, b): return a[0] > b[0])
	var aus := PackedStringArray()
	for p in paare:
		aus.append(p[1])
	return aus


## Old saves stored words as typed ("apple"): move them to the list key ("apfel") and keep the stronger.
static func _umschreiben(liste: Dictionary, nomen_art: bool) -> Dictionary:
	var aus := {}
	for wort in liste:
		var konz: int = liste[wort][0]
		var schl := Wortschatz.schluessel(wort, Wortschatz.kat_konzept(konz) if nomen_art else Wortschatz.akt_konzept(konz), "n" if nomen_art else "v")
		if not aus.has(schl) or aus[schl][1] < liste[wort][1]:
			aus[schl] = [konz, liste[wort][1]]
	return aus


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
	for wort in Wortschatz.zerlegen(text):
		for schl in Wortschatz.alle_schluessel(wort):
			if nomen.has(schl) and nomen[schl][1] >= WORT_SICHER:
				k = nomen[schl][0]
			elif verben.has(schl) and verben[schl][1] >= WORT_SICHER:
				a = verben[schl][0]
	if k < 0 and a < 0:
		_sagen(tr("Fremde Worte."))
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
	var satz := Ausdruck.gelernt(Wortschatz.zeige(n) if n != "" else "", Wortschatz.zeige(v) if v != "" else "")
	if satz == "":
		if lebensphase() == "Baby":
			if rng.randf() < 0.5:
				_sagen(Ausdruck.JUNGE_LAUTE[rng.randi() % Ausdruck.JUNGE_LAUTE.size()])
		else:
			_sagen(tr(Ausdruck.ungelehrt(aktion, ziel_kat, triebe, stoffe[C.ADRENALIN])))
		return
	_sagen(satz)
	gesagt = {"n": n, "k": ziel_kat, "v": v, "a": aktion, "zeit": alter}
	for w in spiel.alle_wesen:
		if w != self and not w.tot and absf(w.position.x - position.x) < 260.0:
			if n != "":
				w.lernen_nomen(n, ziel_kat, 0.08)
			if v != "":
				w.lernen_verb(v, aktion, 0.08)


func _sagen(text: String) -> void:
	sprechblase = text
	sprech_zeit = 2.5
	var jetzt := Time.get_ticks_msec() / 1000.0
	if jetzt - float(get_meta("stimme_t", -9.0)) > 1.4:  # a coo, not a chatter
		set_meta("stimme_t", jetzt)
		Klang.stimme(self)


# ---------------------------------------------------------------- player

func streicheln() -> void:
	if tot:
		return
	extern += 0.35
	_stoff(C.GLUECK, 0.4)
	triebe[C.EINSAM] = maxf(0.0, triebe[C.EINSAM] - 0.2)
	freude = 1.0
	_effekt("herz")
	_bestaerken(0.12)


func klapsen() -> void:
	if tot:
		return
	extern -= 0.5
	_stoff(C.ADRENALIN, 0.3)
	triebe[C.SCHMERZ] = minf(1.0, triebe[C.SCHMERZ] + 0.25)
	freude = -1.0
	_effekt("au")
	_bestaerken(-0.15)


## 13.12.2026: praise (stroking) within a few seconds of saying learned words makes them stick,
## a slap makes them weaker. This is how the player corrects a word it uses for the wrong thing.
func _bestaerken(menge: float) -> void:
	if gesagt.is_empty() or alter - float(gesagt["zeit"]) > 5.0:
		return
	for paar in [[nomen, "n", "k"], [verben, "v", "a"]]:
		var schl: String = gesagt[paar[1]]
		if schl != "" and paar[0].has(schl) and paar[0][schl][0] == gesagt[paar[2]]:
			paar[0][schl][1] = clampf(paar[0][schl][1] + menge, 0.0, 1.0)
	gesagt = {}


func treffer(p: Vector2) -> bool:
	# Include the raised cranium and the hanging hands at every inherited body size.
	return Rect2(-42, -90, 84, 94).has_point((p - position) / groesse())


func _effekt(art: String) -> void:
	effekte.append([art, Vector2(rng.randf_range(-10, 10), -95 * groesse()), 0.0])


# ---------------------------------------------------------------- save

func speichern() -> Dictionary:
	return {"id": id, "eltern": eltern, "generation": generation, "name": name_text, "alter": alter,
		"triebe": triebe, "gesundheit": gesundheit, "tot": tot, "tot_seit": tot_seit, "ursache": ursache,
		"schwanger": schwanger, "vater_id": vater_id, "umhang": umhang,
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
	umhang = d.get("umhang", 0.0)
	nomen = _umschreiben(nomen, true)
	verben = _umschreiben(verben, false)
	name_text = d["name"]
	vater_genom = Genom.aus(d["vater_genom"], alte_kat) if d["vater_genom"] != null else null
	position.x = d["x"]
	rng.seed = d["seed"]
	rng.state = d["state"]
	aktion = -1


# ---------------------------------------------------------------- drawing

## Entirely new creature anatomy: a stooped, asymmetric living organism.
func _oval(m: Vector2, r: Vector2, n := 32) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(m + Vector2(cos(a), sin(a)) * r)
	return p


func _form(p: PackedVector2Array, f: Color, breite := 1.5) -> void:
	S.form(self, S.weich(p) if p.size() < 24 else p, f, breite)


## 13.12.2026: drawn facing, which turns through the middle like a paper figure instead of flipping
var blick_bild := 0.0
var _letzter_tritt := 0

func _process(delta: float) -> void:
	if blick_bild == 0.0: blick_bild = blick
	blick_bild = move_toward(blick_bild, blick, delta * 11.0)
	# a soft footfall at every step (sound only, while walking on the ground)
	var tritt_nr := floori(schritt / PI)
	if tritt_nr != _letzter_tritt:
		if not schwebt and not tot and aktion in [C.A_UMHER, C.A_WEG] or not am_ziel and not schwebt and not tot:
			Klang.ton("schritt", position, clampf(1.15 / maxf(groesse(), 0.4), 0.8, 1.6), 0.22)
		_letzter_tritt = tritt_nr
	S.neu_zeichnen(self, 260.0, true)  # 13.12.2026 frame rate: no _draw far off screen; pose at BILDTAKT


## Unequal muscle volumes swell between attachment points and taper into tendons.
func _muskel(a: Vector2, b: Vector2, wa: float, wb: float, haut: Color, licht: Color) -> void:
	var n := (b - a).normalized().orthogonal()
	var m := a.lerp(b, 0.43)
	var w := maxf(wa, wb) * 1.2
	var dunkel := haut.lerp(Color("34252d"), 0.56)
	_form(PackedVector2Array([a - n * wa, m - n * w, b - n * wb, b + n * wb, m + n * w * 0.78, a + n * wa]), haut)
	S.lasur(self,S.weich(PackedVector2Array([a, m, b, b + n * wb, m + n * w * 0.78, a + n * wa])), dunkel)
	draw_polyline(S.kurve(PackedVector2Array([a - n * wa * 0.55, m - n * w * 0.65, b - n * wb * 0.5])), licht, 1.5)


func _sehne(a: Vector2, b: Vector2, c: Vector2, breite: float, haut: Color, licht: Color) -> void:
	_muskel(a, b, breite * 0.48, breite * 0.3, haut, licht)
	_muskel(b, c, breite * 0.3, breite * 0.19, haut, licht)
	S.lasur(self,_oval(b, Vector2.ONE * breite * 0.27), haut)


## Three uneven, splayed digits grow directly from a narrow palm.
func _greifer(p: Vector2, winkel: float, haut: Color, licht: Color, greift := false) -> void:
	var laengen := [12.0, 15.0, 10.0]
	for i in 3:
		var basis := Vector2(-4 + i * 4, 1).rotated(winkel) + p
		var knick := Vector2(-8 + i * 7, laengen[i] * 0.6).rotated(winkel) + p
		var ende := Vector2(-7 + i * 7, laengen[i]).rotated(winkel) + p
		if greift:
			knick = Vector2(-8 + i * 6, 6).rotated(winkel) + p
			ende = Vector2(-3 + i * 3, 8).rotated(winkel) + p
		draw_polyline(S.kurve(PackedVector2Array([basis, knick, ende])), S.UMRISS, 3.5)
		draw_polyline(S.kurve(PackedVector2Array([basis, knick, ende])), haut, 2.0)
		draw_rect(Rect2(ende - Vector2.ONE, Vector2(2, 2)), licht)
	_form(_oval(p, Vector2(6, 5)), haut)
	draw_line(p + Vector2(-3, -2).rotated(winkel), p + Vector2(2, 1).rotated(winkel), licht, 1.5)


## Fixed, sparse skin marks do not consume the behavioural random-number generator.
func _hautspuren(m: Vector2, r: Vector2, licht: Color, schatten: Color) -> void:
	for i in 24:
		var a := float(i * 43 % 97) / 97.0 * TAU
		var d := sqrt(float(i * 19 % 37) / 37.0) * 0.83
		var p := (m + Vector2(cos(a), sin(a)) * r * d).snapped(Vector2.ONE)
		draw_rect(Rect2(p, Vector2(1 + i % 2, 1)), schatten if i % 3 == 0 else licht)


## A back/three-quarter climbing pose, with alternate hands and feet fixed to real rungs.
func _leiter_pose(s: float, haut: Color, schatten: Color, licht: Color, rot: Color) -> void:
	var basis: float = spiel.welt.HAUS_Y if spiel else 550.0
	var abstand := Leiter.SPROSSENABSTAND
	var index := int(floor((basis - position.y) / abstand))
	var links_oben := posmod(index, 2) == 0
	var reichweite := maxi(2, int(round(52.0 * s / abstand)))
	var links_y := (basis - (index + reichweite + (1 if links_oben else 0)) * abstand - position.y) / s
	var rechts_y := (basis - (index + reichweite + (0 if links_oben else 1)) * abstand - position.y) / s
	var fuss_links_y := (basis - (index + (0 if links_oben else 1)) * abstand - position.y) / s
	var fuss_rechts_y := (basis - (index + (1 if links_oben else 0)) * abstand - position.y) / s
	var holm := Leiter.HOLM_ABSTAND / s
	var links := Vector2(-holm, links_y - 2 / s)
	var rechts := Vector2(holm, rechts_y - 2 / s)
	var bauch := 4.0 if schwanger >= 0.0 else 0.0
	draw_set_transform(Vector2.ZERO, 0, Vector2(s, s))
	# Bent legs brace against alternate rungs as the torso passes between them.
	var fuss_l := Vector2(-9 / s, fuss_links_y)
	var fuss_r := Vector2(9 / s, fuss_rechts_y)
	_sehne(Vector2(-5, -31), Vector2(-13, -19), fuss_l, 8.0, schatten, haut)
	_sehne(Vector2(5, -29), Vector2(14, -18), fuss_r, 9.0, haut, licht)
	for f in [fuss_l, fuss_r]:
		for i in 3:
			var p: Vector2 = f + Vector2(-2 + i * 2, -1)
			draw_line(p, p + Vector2(1, 3 / s), S.UMRISS, 2.5)
			draw_line(p, p + Vector2(1, 2 / s), licht, 1.0)
	# The accepted curved back and lowered head remain recognisable from behind.
	_form(PackedVector2Array([Vector2(-7, -27), Vector2(-13, -38), Vector2(-16, -53), Vector2(-16, -65), Vector2(-11, -74), Vector2(-3, -77), Vector2(4, -71), Vector2(8, -60), Vector2(14 + bauch, -46), Vector2(11 + bauch, -31), Vector2(3, -26)]), haut, 1.5)
	S.lasur(self,S.weich(PackedVector2Array([Vector2(-13, -58), Vector2(-9, -67), Vector2(-5, -57), Vector2(-4, -40), Vector2(1, -28), Vector2(-7, -30), Vector2(-12, -43)])), schatten)
	draw_polyline(S.kurve(PackedVector2Array([Vector2(-12, -68), Vector2(-9, -73), Vector2(-4, -74), Vector2(0, -70)])), licht, 1.5)
	draw_polyline(S.kurve(PackedVector2Array([Vector2(-6, -62), Vector2(-3, -53), Vector2(-2, -43), Vector2(1, -33)])), rot.darkened(0.25), 2.0)
	_hautspuren(Vector2(-7, -55), Vector2(5, 12), licht.darkened(0.2), schatten)
	_form(_oval(Vector2(12, -56), Vector2(6, 9), 12), haut, 1.0)
	draw_line(Vector2(14, -57), Vector2(17, -56), schatten, 1.5)
	draw_line(Vector2(14, -51), Vector2(17, -51), schatten, 1.0)
	# One hand holds while the other advances two rungs; the opposite foot advances with it.
	_sehne(Vector2(-11, -56), Vector2(-22, (-56 + links.y) * 0.5), links, 10.0, haut, licht)
	_sehne(Vector2(9, -49), Vector2(21, (-49 + rechts.y) * 0.5), rechts, 7.0, haut, licht)
	_greifer(links, 0, haut, licht, true)
	_greifer(rechts, 0, haut, licht, true)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var s := groesse()
	var geste := {}
	if not tot and not schwebt and am_ziel and aktion == C.A_SPIELEN and is_instance_valid(ziel) and ziel.has_method("rezept") and ziel.in_reichweite(self) and ziel.verfuegbar() and ziel.frei_fuer(self):
		geste = Arbeitsgesten.pose(ziel.rezept().id, aktion_zeit)
		if geste.id == "filter":
			var mund := (ziel.position - position + Vector2(0, -90)) / Vector2(s * blick, s)
			geste = Arbeitsgesten.am_filter(geste, mund)
	var ruht := aktion == C.A_RUHEN and am_ziel and not tot
	var frisst := (aktion == C.A_ESSEN or aktion == C.A_SPIELEN and ziel_kat in [C.K_ARBEIT + 6, C.K_ARBEIT + 8, C.K_ARBEIT + 13, C.K_ARBEIT + 16]) and am_ziel and not tot
	var leidet := freude < -0.2 or triebe[C.SCHMERZ] > 0.4
	var schreitet := aktion in [C.A_UMHER, C.A_WEG] or not am_ziel
	var tritt := sin(schritt) * 5.0 if schreitet and not (ruht or tot) else 0.0
	var atem := (sin(alter * 1.1) * 1.6 if ruht else sin(alter * 1.9) * 0.8) if not tot else 0.0
	# 13.12.2026 movement: a lift at every step, a slight forward lean and a nodding head when walking;
	# glances, a weight shift and blinking when standing; happy creatures bounce now and then
	var gang := schreitet and not (ruht or tot) and geste.is_empty()
	var steht := not (schreitet or ruht or tot) and geste.is_empty() and not frisst
	var hub := absf(sin(schritt)) * 2.2 if gang else 0.0
	if steht and freude > 0.5:
		hub += pow(maxf(0.0, sin(alter * 2.3 + id)), 6.0) * 5.0
	var lehne := 2.5 if gang else (sin(alter * 0.45 + id * 1.7) * 1.2 if steht else 0.0)
	var nicken := sin(schritt * 2.0 + 0.6) * 1.4 if gang else (sin(alter * 0.37 + id) * 0.9 if steht else 0.0)
	var blinzelt := not tot and fmod(alter + id * 1.37, 4.3) < 0.13
	var senkung := 16.0 if ruht else 5.0 if leidet else -2.0 if freude > 0.3 else 0.0
	if not geste.is_empty(): senkung += geste.beugen
	var haut := Color("a59477").lerp(farbe, 0.21)
	if lebensphase() == "Alt" or tot:
		haut = haut.lerp(Color("79746b"), 0.55)
	var schatten := haut.lerp(Color("44343b"), 0.64)
	var licht := haut.lerp(Color("e2d2ad"), 0.62)
	var rot := Color("70434a").lerp(farbe, 0.12)
	var auge := Color("d0ba86").lerp(farbe, 0.1)
	modulate.a = clampf(1.0 - (tot_seit - 20.0) / 10.0, 0.0, 1.0)
	if spiel and spiel.auswahl == self and not tot:
		for x in [-35.0, 35.0]:
			draw_line(Vector2(x * s, -91 * s), Vector2(x * s, -84 * s), S.AKZENT, 2.0)
			draw_line(Vector2(x * s, -91 * s), Vector2((x - signf(x) * 7) * s, -91 * s), S.AKZENT, 2.0)
	if schwebt and not tot:
		_leiter_pose(s, haut, schatten, licht, rot)
		_ausdruck_zeichnen(s)
		return
	var schatten_form := _oval(Vector2.ZERO, Vector2(35 * s, 4))
	if spiel and spiel.welt and absf(spiel.welt.boden_y(position.x, ebene) - position.y) < 2.0:
		# 12.12.2026: the ground shadow lies on the slope
		for i in schatten_form.size():
			schatten_form[i].y += spiel.welt.boden_y(position.x + schatten_form[i].x, ebene) - position.y
	S.lasur(self, schatten_form, Color(0, 0, 0, 0.24))
	if tot:
		draw_set_transform(Vector2(0, -18 * s), PI / 2 * blick, Vector2(s * blick, s))
	else:
		draw_set_transform(Vector2(0, -hub), 0, Vector2(s * (blick_bild if blick_bild != 0.0 else blick), s))
	# Unequal bent legs advance under the pelvis, with exposed toes instead of broad feet.
	var ferse_hinten := Vector2(-12 - tritt, -3)
	var ferse_vorne := Vector2(9 + tritt, -3)
	# 12.12.2026: on slopes each heel meets the ground under it; the swinging foot lifts a little.
	# Drawing only, the creature's position and reach are unchanged.
	if not tot and spiel and spiel.welt:
		var boden: float = spiel.welt.boden_y(position.x, ebene)
		if absf(boden - position.y) < 2.0:
			for f in 2:
				var fx: float = (ferse_hinten.x if f == 0 else ferse_vorne.x) * s * blick
				var dy := clampf((spiel.welt.boden_y(position.x + fx, ebene) - boden) / s, -9.0, 9.0)
				if f == 0: ferse_hinten.y += dy
				else: ferse_vorne.y += dy
		# the body rises at each step, the feet stay on the ground
		ferse_vorne.y += hub / s
		ferse_hinten.y += hub / s
		if schreitet and not ruht:
			ferse_vorne.y -= maxf(0.0, cos(schritt)) * 3.0
			ferse_hinten.y -= maxf(0.0, -cos(schritt)) * 3.0
	_sehne(Vector2(-4, -35), Vector2(-12, -18), ferse_hinten, 9.0, schatten, haut)
	_sehne(Vector2(5, -33), Vector2(16 + tritt * 0.3, -18), ferse_vorne, 11.0, haut, licht)
	for f in [ferse_hinten, ferse_vorne]:
		for i in 3:
			var p: Vector2 = f + Vector2(-3 + i * 3, 0)
			draw_line(p, p + Vector2(5 + i, 3), S.UMRISS, 3.0)
			draw_line(p, p + Vector2(5 + i, 3), haut, 1.5)
	# The back rises above the lowered head. A curled spine leads to a narrow pelvis.
	var ruecken := Vector2(-12 + lehne * 0.6, -58 + senkung * 0.6)
	var buckel: float = genom.gene["ohren"] * 3.0
	var brust := Vector2(7 + atem + lehne, -47 + senkung * 0.3)
	var bauch := 5.0 if schwanger >= 0.0 else 0.0
	_form(PackedVector2Array([Vector2(-4, -27), Vector2(-14, -34), ruecken + Vector2(-8, 10), ruecken + Vector2(-12, -2), ruecken + Vector2(-8, -15 - buckel), ruecken + Vector2(0, -21 - buckel), ruecken + Vector2(9, -18 - buckel), ruecken + Vector2(16, -9), brust + Vector2(6, -8), brust + Vector2(9 + bauch, 4), Vector2(12 + bauch, -33), Vector2(4, -26)]), haut, 2.0)
	S.lasur(self,S.weich(PackedVector2Array([ruecken + Vector2(-10, -1), ruecken + Vector2(-6, -12), ruecken + Vector2(-2, 1), Vector2(-6, -37), Vector2(2, -28), Vector2(-8, -33)])), schatten)
	draw_polyline(S.kurve(PackedVector2Array([ruecken + Vector2(-8, -10), ruecken + Vector2(-5, -17 - buckel), ruecken + Vector2(0, -19 - buckel), ruecken + Vector2(7, -16)])), licht, 2.0)
	if umhang > 0.0 and not tot:
		_form(PackedVector2Array([ruecken + Vector2(-11, 6), ruecken + Vector2(-8, -16 - buckel), ruecken + Vector2(3, -22 - buckel), ruecken + Vector2(15, -11), brust + Vector2(5, -5), brust + Vector2(1, 7), ruecken + Vector2(3, 4)]), Color("7a5a6e"), 1.5)
	# Irregular fleshy folds follow the curved back, rather than a symmetrical rib pattern.
	for i in 3:
		var p := ruecken + Vector2(-5 + i * 4, -13 + i * 6)
		draw_polyline(S.kurve(PackedVector2Array([p + Vector2(-2, -3), p + Vector2(-4, 3), p + Vector2(-1, 8)])), schatten, 1.5)
		draw_line(p + Vector2(0, -2), p + Vector2(-2, 3), licht, 1.0)
	for i in 3:
		var p := brust + Vector2(3, -3 + i * 5)
		draw_polyline(S.kurve(PackedVector2Array([p + Vector2(-8, 0), p + Vector2(-1, 2), p + Vector2(5, -1)])), rot.darkened(0.3), 2.0)
		draw_line(p + Vector2(-7, -2), p + Vector2(-1, 0), licht, 1.5)
	_hautspuren(ruecken + Vector2(-2, -6), Vector2(8, 9), licht.darkened(0.12), schatten)
	_hautspuren(brust, Vector2(5, 9), licht.darkened(0.18), schatten)
	# A short bowed neck carries a small, bare face below the top of the shoulders.
	var kopf := Vector2(21 + lehne * 1.3, -54 + senkung + nicken)
	_form(PackedVector2Array([ruecken + Vector2(8, -11), Vector2(4, -69 + senkung), kopf + Vector2(-5, -13), kopf + Vector2(-2, -6), kopf + Vector2(-6, -2), Vector2(6, -62 + senkung), ruecken + Vector2(7, -4)]), haut)
	draw_polyline(S.kurve(PackedVector2Array([ruecken + Vector2(9, -9), Vector2(4, -67 + senkung), kopf + Vector2(-5, -11)])), licht, 1.5)
	_form(PackedVector2Array([kopf + Vector2(-8, -7), kopf + Vector2(-4, -14), kopf + Vector2(3, -13), kopf + Vector2(7, -8), kopf + Vector2(7, -2), kopf + Vector2(10, 1), kopf + Vector2(7, 3), kopf + Vector2(8, 8), kopf + Vector2(3, 13), kopf + Vector2(-3, 11), kopf + Vector2(-6, 4)]), haut, 1.5)
	draw_polyline(S.kurve(PackedVector2Array([kopf + Vector2(-5, -9), kopf + Vector2(-2, -12), kopf + Vector2(3, -11)])), licht, 2.0)
	_form(_oval(kopf + Vector2(-6, -1), Vector2(3, 5), 8), schatten, 1.0)
	draw_line(kopf + Vector2(-6, -3), kopf + Vector2(-6, 1), haut, 1.5)
	var oeil := kopf + Vector2(3, -3)
	draw_polyline(S.kurve(PackedVector2Array([oeil + Vector2(-3, -1), oeil + Vector2(0, -2), oeil + Vector2(3, 0)])), schatten, 2.0)
	if not (ruht or tot or blinzelt):
		S.lasur(self,S.weich(PackedVector2Array([oeil + Vector2(-3, -2), oeil + Vector2(4, -1), oeil + Vector2(2, 3), oeil + Vector2(-2, 2)])), Color("281b25"))
		draw_line(oeil + Vector2(-1, 0), oeil + Vector2(3, 1), auge.lerp(Color("dc967b"), 0.4), 2)
		draw_line(oeil + Vector2(1, -1), oeil + Vector2(1, 2), Color("190f19"), 1)
		draw_line(oeil + Vector2(-4, -4), oeil + Vector2(4, -1), schatten, 2.5)
		draw_line(oeil + Vector2(-2, 3), oeil + Vector2(-3, 6), schatten, 1)
	else:
		draw_line(oeil, oeil + Vector2(3, 1), schatten, 1.5)
	# The horizontal jaw opens for real feeding. There is no facial slit or visor.
	var mund := kopf + Vector2(4, 7)
	var kaut := 2.0 + absf(sin(alter * 9.0)) * 3.0 if frisst else 0.0
	S.lasur(self,S.weich(PackedVector2Array([mund + Vector2(-4, -1), mund + Vector2(4, -1), mund + Vector2(3, 1 + kaut), mund + Vector2(-3, 2 + kaut)])), Color("34212b"))
	if frisst:
		draw_line(mund + Vector2(-2, kaut), mund + Vector2(2, kaut), rot.lightened(0.2), 1.5)
		draw_rect(Rect2(mund + Vector2(-2, -1), Vector2(2, 2)), licht)
	# One long supporting arm carries the heavy side of the body with a rolling reach.
	var last_hand := Vector2(-27 - tritt * 0.6, -14)
	if ruht:
		last_hand = Vector2(-25, -13)
	if not geste.is_empty(): last_hand = geste.links
	var ellbogen := Vector2(-25 - tritt * 0.2, -38 + senkung * 0.3) if geste.is_empty() else (ruecken + last_hand) / 2 + Vector2(-8, 4)
	_sehne(ruecken + Vector2(-1, -1), ellbogen, last_hand, 12.0, haut, licht)
	_greifer(last_hand, -0.15, haut, licht)
	# The other, shorter arm folds inward and brings food up to the lowered mouth.
	var hand := Vector2(19 + tritt * 0.5, -31 + senkung * 0.25)  # swings against the long arm
	if frisst:
		hand = mund + Vector2(1, 5)
	elif ruht:
		hand = Vector2(22, -15)
	if not geste.is_empty(): hand = geste.rechts
	if not korb.is_empty(): hand = Vector2(26, -30)
	_sehne(brust + Vector2(4, -8), Vector2(25, -41 + senkung * 0.4), hand, 7.0, haut, licht)
	_greifer(hand, PI * 0.65 if frisst else 0.55, haut, licht, frisst or not geste.is_empty())
	if not geste.is_empty():
		Arbeitsgesten.zeichnen(self, geste, aktion_zeit)
	elif frisst:
		draw_rect(Rect2(mund + Vector2(0, 3), Vector2(3, 3)), S.FRUCHT)
	if not korb.is_empty():
		var k := Vector2(24, -23)
		_form(PackedVector2Array([k + Vector2(-18,-10), k + Vector2(18,-10), k + Vector2(13,10), k + Vector2(-13,10)]), Color("a48659"), 1)
		for i in 5: draw_line(k + Vector2(-13+i*6,-8), k + Vector2(-10+i*5,8), S.UMRISS, 0.6, true)
		for i in korb.size():
			preload("res://skripte/nahrung.gd").frucht(self, k + Vector2(-10 + i % 3 * 10, -10 - int(i/3)*8), 0.55)
	var muster: float = genom.gene.get("flecken", 0.0)
	for i in (4 if muster > 0.66 else 2 if muster > 0.33 else 1):
		var p := ruecken + Vector2(-4 + i * 3, -8 + i * 3)
		S.lasur(self,_oval(p, Vector2(2.5, 1.5), 6), rot)
	if weiblich():
		draw_line(brust + Vector2(-1, 3), brust + Vector2(4, 5), licht, 1.5)
	if krank > 0.0 and not tot:
		draw_line(mund + Vector2(3, 2), mund + Vector2(4, 5 + fmod(alter * 2, 4)), Color("93946b"), 1.5)
	draw_set_transform(Vector2.ZERO)
	_ausdruck_zeichnen(s)


func _ausdruck_zeichnen(s: float) -> void:
	if sprech_zeit > 0.0 and not tot:
		_blase(Vector2(0, -95 * s - 28), sprechblase)
	for e in effekte:
		var p: Vector2 = e[1] + Vector2(0, -e[2] * 30.0)
		var a: float = 1.0 - e[2] / 1.5
		match e[0]:
			"herz":
				draw_polyline(S.kurve(PackedVector2Array([p + Vector2(-6, 3), p + Vector2(-2, 7), p + Vector2(7, -5)])), Color(S.GRAS_HELL, a), 2.0)
			"au":
				draw_line(p + Vector2(-5, -6), p + Vector2(5, 6), Color(S.FRUCHT, a), 2.0)
				draw_line(p + Vector2(5, -6), p + Vector2(-5, 6), Color(S.FRUCHT, a), 2.0)
			_:
				var text := tr(Ausdruck.reaktion(e[0]))
				draw_string_outline(ThemeDB.fallback_font, p, text, HORIZONTAL_ALIGNMENT_CENTER, -1, 16, 4, Color(S.UMRISS, a))
				draw_string(ThemeDB.fallback_font, p, text, HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(S.TEXT, a))


func _blase(p: Vector2, text: String) -> void:
	var font := ThemeDB.fallback_font
	var b := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16.0
	var r := Rect2(p - Vector2(b / 2.0, 14), Vector2(b, 24))
	S.lasur(self,S.weich(PackedVector2Array([p + Vector2(-5, 9), p + Vector2(5, 9), p + Vector2(0, 17)])), S.PANEL)
	draw_rect(r, S.PANEL)
	draw_rect(r, S.AKZENT, false, 2.0)
	draw_line(p + Vector2(-5, 10), p + Vector2(0, 17), S.AKZENT, 2.0)
	draw_line(p + Vector2(5, 10), p + Vector2(0, 17), S.AKZENT, 2.0)
	draw_string(font, r.position + Vector2(8, 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, S.TEXT)


func _moebel_aktion(dt: float) -> void:
	# Recheck after crowd spacing: arriving once does not allow work from a distance.
	if am_ziel and ziel.has_method("in_reichweite") and not ziel.in_reichweite(self):
		am_ziel = false
		angekommen = false
		aktion_zeit = 0
		return
	if not am_ziel:
		var arbeits_x := _ziel_pos().x
		var seite := signf(arbeits_x - position.x + 0.01)
		if ziel_kat >= C.K_ARBEIT: arbeits_x -= seite * 38 * groesse()
		am_ziel = _gehe_zu(arbeits_x, dt, _ziel_ebene(), 6 * groesse() if ziel_kat >= C.K_ARBEIT else -1.0)
		if am_ziel and ziel_kat >= C.K_ARBEIT: blick = seite
		if am_ziel:
			angekommen = true
			aktion_zeit = 0
		return
	if aktion == C.A_ESSEN and aktion_zeit < 1.2:
		return
	var benutzt: bool = ziel.benutzen(self, aktion, dt)
	if not benutzt:
		_effekt("?")
	for t in C.TRIEBE:
		triebe[t] = clampf(triebe[t], 0, 1)
	if not benutzt or aktion == C.A_ESSEN or aktion_zeit > (12.0 if aktion == C.A_RUHEN else (ziel.dauer() + 1.0 if ziel.has_method("dauer") else 4.0)):
		_beenden()


# ---------------------------------------------------------------- care (12.12.2026)
## Care closes chains that used to run by themselves: feed hungry young/sick, carry birth sacs
## to the warming lamp, store fruit in the pantry, water growing beds, refill the wash basin.
## A rule like the division of labour: it only replaces a free choice of production work or of
## nothing in particular, never eating, rest, flight, play with others, commands or orders.
var pflege := {}
var umhang := 0.0  # seconds a cloth cloak still keeps the cold off
const KORB_MAX := 5
var korb: Array = []  # real fruit objects, released on interruption
var traegt: Node2D = null
const PFLEGE_TEXT := {"vertreiben": "Gemeinsam den Grummel vertreiben", "fuettern": "Hungrige füttern", "brut": "Fruchtblase zur Lampe tragen", "einlagern": "Frucht einlagern", "bestatten": "Einen Toten bestatten", "zaun": "Zaun ausbessern", "giessen": "Beet gießen", "becken": "Becken auffüllen"}

## 12.12.2026: how much this creature freezes right now (0 = warm).
func frieren() -> float:
	if spiel == null or spiel.kaelte <= 0.3 or umhang > 0.0 or tot: return 0.0
	return 0.0 if spiel.warm_bei(self) else spiel.kaelte

func _pflege_starten(wahl: Array) -> bool:
	# in frost, put on a cloak from the shared cloth (lasts half an hour)
	if spiel.kaelte > 0.3 and umhang <= 0.0 and int(spiel.vorratslager.get("cloth", 0)) >= 1:
		spiel.vorratslager["cloth"] -= 1
		umhang = 1800.0
		spiel.pflege_zaehler["umhang"] = spiel.pflege_zaehler.get("umhang", 0) + 1
		_sagen(tr("Umhang an"))
	if lebensphase() in ["Baby", "Kind"] or triebe[C.HUNGER] >= 0.7 or triebe[C.MUEDE] >= 0.9: return false
	if _befehl_bonus(wahl[1], wahl[2]) > 0.0: return false
	# driving off the Grummel replaces anything but eating, rest and flight
	if not wahl[2] in [C.A_ESSEN, C.A_RUHEN, C.A_WEG]:
		var g = _grummel_vertreibbar()
		if g != null:
			return _pflege_beginnen({"typ": "vertreiben", "an": g, "phase": "bringen"})
	var frei: bool = wahl[1] == C.K_NICHTS and wahl[2] != C.A_RUHEN
	if not frei and wahl[2] == C.A_SPIELEN and is_instance_valid(wahl[0]) and wahl[0].has_method("rezept"):
		var r: Dictionary = wahl[0].rezept()
		frei = not r.ertrag.is_empty() or r.id == "stoke"
	if not frei: return false
	var p := _pflege_waehlen()
	if p.is_empty(): return false
	return _pflege_beginnen(p)

func _pflege_beginnen(p: Dictionary) -> bool:
	pflege = p
	pflege["t"] = 0.0
	ziel = null
	ziel_kat = C.K_NICHTS
	aktion = C.A_UMHER
	am_ziel = false
	angekommen = false
	aktion_zeit = 0.0
	gesamt_zeit = 0.0
	extern = 0.0
	befolgt = false
	ziel_e = ebene
	ziel_x = position.x
	triebe_vorher = triebe.duplicate()
	gedanke = tr(PFLEGE_TEXT[p.typ])
	return true

## 12.12.2026: together they can drive off the Grummel. Needs three brave, healthy adults that
## see it outside (not hurt, not frightened); the Grummel flees once three stand close to it.
const MUT_GRUPPE := 3
func _mutig() -> bool:
	return not tot and lebensphase() in ["Erwachsen", "Alt"] and gesundheit > 0.5 and triebe[C.SCHMERZ] < 0.5 and stoffe[C.ADRENALIN] < 0.7 and triebe[C.HUNGER] < 0.8

func _grummel_vertreibbar():
	if not _mutig() or ebene != 0: return null
	for g in spiel.grummel:
		if g.flieht or absf(g.position.x - position.x) > SICHT or spiel.welt.im_haus(g.position.x): continue
		var mutige := 0
		for w in spiel.alle_wesen:
			if w.ebene == 0 and w._mutig() and absf(w.position.x - g.position.x) < SICHT: mutige += 1
		if mutige >= MUT_GRUPPE: return g
	return null

func _belegt(o) -> bool:
	for w in spiel.alle_wesen:
		if w != self and not w.tot and not w.pflege.is_empty() and (is_same(w.pflege.get("obj"), o) or is_same(w.pflege.get("an"), o) or w.korb.has(o)): return true
	return false

func _in_sicht(o) -> bool:
	return absf(o.position.x - position.x) < SICHT

func _freie_frucht():
	var beste = null
	var d := INF
	for o in spiel.objekte:
		if o.kat != C.K_FRUCHT or o.getragen or o.is_queued_for_deletion() or not _in_sicht(o) or _belegt(o): continue
		var weg: float = absf(o.position.x - position.x) + absi(o.ebene - ebene) * 300.0
		if weg < d:
			d = weg
			beste = o
	return beste

func _pflege_waehlen() -> Dictionary:
	for w in spiel.alle_wesen:
		if w == self or w.tot or not _in_sicht(w) or _belegt(w): continue
		if (w.lebensphase() in ["Baby", "Kind"] or w.krank > 0.0) and w.triebe[C.HUNGER] >= 0.6:
			var f = _freie_frucht()
			if f != null: return {"typ": "fuettern", "obj": f, "an": w, "phase": "holen"}
	for o in spiel.objekte:
		if o.kat == C.K_EI and not o.getragen and not spiel.unter_brutlampe(o) and _in_sicht(o) and not _belegt(o):
			return {"typ": "brut", "obj": o, "phase": "holen"}
	for w in spiel.alle_wesen:
		if w.tot and w.tot_seit > 8.0 and _in_sicht(w) and not _belegt(w):
			return {"typ": "bestatten", "obj": w, "phase": "holen"}
	for m in spiel.moebel:
		if m.kat == C.K_VORRAT and m.vorrat < m.VORRAT_MAX and _in_sicht(m) and not _belegt(m):
			var f = _freie_frucht()
			if f != null and not (f.ebene == m.ebene and absf(f.position.x - m.position.x) < 40.0):
				return {"typ": "einlagern", "obj": f, "an": m, "phase": "holen"}
	if int(spiel.vorratslager.get("raw_water", 0)) >= 1:
		for m in spiel.moebel:
			if m.has_method("giessbar") and m.giessbar() and _in_sicht(m) and not _belegt(m):
				return {"typ": "giessen", "an": m, "phase": "bringen"}
		for m in spiel.moebel:
			if m.kat == C.K_BECKEN and m.wasser < 0.3 and _in_sicht(m) and not _belegt(m):
				return {"typ": "becken", "an": m, "phase": "bringen"}
	if spiel.zaun < 0.6 and int(spiel.vorratslager.get("wood", 0)) >= 2 and ebene == 0 and absf(spiel.ZAUN_X - position.x) < SICHT:
		var frei := true
		for w in spiel.alle_wesen:
			if w != self and not w.pflege.is_empty() and w.pflege.typ == "zaun": frei = false
		if frei: return {"typ": "zaun", "phase": "bringen"}
	return {}

func _pflege(dt: float) -> void:
	var p := pflege
	p.t += dt
	var obj = p.get("obj")
	var an = p.get("an")
	# a freed object compares equal to null, so test the keys, not the values
	if p.t > 90.0 or p.has("obj") and (not is_instance_valid(obj) or obj.is_queued_for_deletion()) or p.has("an") and (not is_instance_valid(an) or an.is_queued_for_deletion()):
		_pflege_ende()
		return
	if p.typ == "fuettern" and (an.tot or an.triebe[C.HUNGER] < 0.3):
		_pflege_ende()
		return
	if p.typ == "vertreiben":
		_vertreiben(an, dt)
		return
	if p.phase == "holen":
		if obj.get("getragen") == true:
			_pflege_ende()  # someone (or the player) took it first
			return
		if _gehe_zu(obj.position.x, dt, obj.ebene):
			traegt = obj
			if "getragen" in obj: obj.getragen = true
			p.phase = "bringen"
			p.t_an = 0.0
			if p.typ == "einlagern":
				korb = [obj]
				# Gather a local cluster rather than traversing the whole map for a full basket.
				for f in spiel.objekte:
					if korb.size() >= mini(KORB_MAX, an.VORRAT_MAX - an.vorrat): break
					if f == obj or f.kat != C.K_FRUCHT or f.getragen or f.is_queued_for_deletion() or _belegt(f): continue
					if f.ebene == ebene and absf(f.position.x - position.x) <= 65 * groesse():
						f.getragen = true
						korb.append(f)
		return
	if traegt != null:
		traegt.ebene = ebene
		traegt.position = position + Vector2(blick * 14.0, -40.0) * groesse()
	if p.typ == "einlagern":
		korb = korb.filter(func(f): return is_instance_valid(f) and not f.is_queued_for_deletion())
		for f in korb:
			f.ebene = ebene
			f.position = position + Vector2(blick * 22, -32) * groesse()
	var zx: float = spiel.welt.BRUT_X if p.typ == "brut" else spiel.FRIEDHOF_X if p.typ == "bestatten" else spiel.ZAUN_X + 30.0 if p.typ == "zaun" else an.position.x
	var ze: int = 1 if p.typ == "brut" else 0 if p.typ in ["bestatten", "zaun"] else an.ebene
	if not _gehe_zu(zx, dt, ze): return
	p.t_an = p.get("t_an", 0.0) + dt
	if p.t_an < (2.5 if p.typ in ["giessen", "becken", "bestatten", "zaun"] else 0.6): return
	if p.typ == "einlagern" and an.vorrat >= an.VORRAT_MAX:
		_pflege_ende()
		return
	match p.typ:
		"fuettern":
			var beere: bool = traegt.daten.has("beere")
			an.triebe[C.HUNGER] = maxf(0.0, an.triebe[C.HUNGER] - (0.35 if beere else 0.45))
			an._stoff(C.ZUCKER, 0.25 if beere else 0.35)
			an._effekt("mampf")
			_effekt("herz")
			_stoff(C.GLUECK, 0.05)
			_weg_damit()
		"brut":
			pass  # dropped below, under the lamp
		"bestatten":
			var tote = traegt
			traegt = null
			spiel.begraben(tote)
			_stoff(C.GLUECK, 0.05)
			triebe[C.EINSAM] = maxf(0.0, triebe[C.EINSAM] - 0.1)
		"einlagern":
			var platz: int = maxi(0, an.VORRAT_MAX - an.vorrat)
			for f in korb.duplicate():
				if platz <= 0: break
				if not is_instance_valid(f) or f.is_queued_for_deletion() or not f.getragen: continue
				an.vorrat += 1
				platz -= 1
				korb.erase(f)
				if is_same(traegt, f): traegt = null
				f.getragen = false
				spiel.entfernen(f)
			an.queue_redraw()
		"giessen":
			if int(spiel.vorratslager.get("raw_water", 0)) >= 1 and an.giessbar():
				spiel.vorratslager["raw_water"] -= 1
				an.gegossen = true
				an.queue_redraw()
		"zaun":
			if int(spiel.vorratslager.get("wood", 0)) >= 2:
				spiel.vorratslager["wood"] -= 2
				spiel.zaun = minf(1.0, spiel.zaun + 0.5)
				spiel.grab_knoten.queue_redraw()
		"becken":
			if int(spiel.vorratslager.get("raw_water", 0)) >= 1:
				spiel.vorratslager["raw_water"] -= 1
				an.wasser = 1.0
				an.klang = 1.0
				Klang.ton("tropfen", an.position + Vector2(0, -40))
				an.queue_redraw()
	spiel.pflege_zaehler[p.typ] = spiel.pflege_zaehler.get(p.typ, 0) + 1
	_pflege_ende()

func _weg_damit() -> void:
	var o = traegt
	traegt = null
	if is_instance_valid(o):
		o.getragen = false
		spiel.entfernen(o)

## Drop whatever is carried at the feet and forget the care task (no learning: it is a rule).
func _pflege_ende() -> void:
	for i in korb.size():
		var f = korb[i]
		if not is_instance_valid(f) or f.is_queued_for_deletion(): continue
		f.getragen = false
		f.ebene = ebene
		f.geschw = Vector2.ZERO
		f.position = position + Vector2(blick * (18 + i * 12), -12)
	if korb.has(traegt): traegt = null
	korb.clear()
	if traegt != null and is_instance_valid(traegt):
		if "getragen" in traegt: traegt.getragen = false
		traegt.ebene = ebene
		if "geschw" in traegt: traegt.geschw = Vector2.ZERO
		traegt.position = Vector2(position.x + blick * 14.0, spiel.welt.boden_y(position.x, ebene) - 12.0)
	traegt = null
	if pflege.is_empty(): return
	pflege = {}
	aktion = -1
	ziel = null
	ziel_kat = C.K_NICHTS

func _vertreiben(g, dt: float) -> void:
	if g.flieht or not _mutig() or pflege.t > 30.0:
		_pflege_ende()
		return
	# stand on our own side, close enough to be seen as a group
	var seite := signf(position.x - g.position.x + 0.01)
	if not _gehe_zu(g.position.x + seite * 60.0 * groesse(), dt, 0):
		return
	blick = -seite
	if int(pflege.t * 2.0) != int((pflege.t - dt) * 2.0) and rng.randf() < 0.3:
		_sagen(tr("Weg!"))
	var nahe: Array = spiel.alle_wesen.filter(func(w): return not w.tot and not w.pflege.is_empty() and w.pflege.typ == "vertreiben" and is_same(w.pflege.get("an"), g) and absf(w.position.x - g.position.x) < 130.0)
	if nahe.size() >= MUT_GRUPPE:
		g.vertreiben()
		spiel.pflege_zaehler["vertreiben"] = spiel.pflege_zaehler.get("vertreiben", 0) + 1
		for w in nahe:
			w._effekt("herz")
			w._stoff(C.GLUECK, 0.15)
			w._pflege_ende()
