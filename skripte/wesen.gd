extends Node2D
## A creature: body chemistry (drives), behaviour and drawing. Decisions come from the brain (gehirn.gd).

const Arbeitsgesten = preload("res://skripte/arbeitsgesten.gd")
const Sinne = preload("res://skripte/sinne.gd")
const C = preload("res://skripte/konst.gd")
const Gehirn = preload("res://skripte/gehirn.gd")
const Genom = preload("res://skripte/genom.gd")
const S = preload("res://skripte/stimmung.gd")
const Ausdruck = preload("res://skripte/ausdruck.gd")
const Leiter = preload("res://skripte/leiterschacht.gd")
const Klang = preload("res://skripte/klang.gd")
const Wortschatz = preload("res://skripte/wortschatz.gd")
const Tageslicht = preload("res://skripte/tageslicht.gd")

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
var sternkunde := 0  # discoveries made at the telescope
var erfahrung := {}  # category * 10 + action -> [times, average reward, what it changed]
var tagebuch: Array = []  # the last few things it did and how they felt
var abgeschaut := {}  # the same key -> [who, what it changed], seen in others
var orte := {}  # category -> [x, floor] where it last saw such a thing
var eindruecke: Array = []  # [text, age] of things heard and felt lately (sinne.gd)
var reise := false  # on a longer walk of its own choice
var vorsatz := {}  # intention from the local model (geist.gd) {"k", "a", "bis"}
var innere_stimme := ""
var innere_zeit := -99.0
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
	# 25.12.2026: tired sooner at night, livelier by day; the average over a day is unchanged
	triebe[C.MUEDE] += dt * 0.004 * lerpf(0.8, 1.3, Tageslicht.nacht(spiel.zeit))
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
	if _befehl_bonus(wahl[1], wahl[2]) + _vorsatz_bonus(wahl[1], wahl[2]) > 0.0: return wahl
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
## 25.12.2026: once hunger wears its health down, it remembers the way to food beyond sight. Before,
## creatures could starve while pacing between the two bare fruit roots of the ruins.
func _futter_suchziel() -> float:
	if gesundheit < 0.9:
		var nah := INF
		var x := 0.0
		for o in spiel.objekte:
			if o.kat != C.K_FRUCHT or o.getragen: continue
			if absf(o.position.x - position.x) < nah:
				nah = absf(o.position.x - position.x)
				x = o.position.x
		if nah < INF: return x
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
			s += _befehl_bonus(k, a) + _vorsatz_bonus(k, a)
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
	var plan := vorsatz
	vorsatz = {}
	reise = false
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
		elif plan.has("x") and plan.a == aktion:
			reise = true
			ziel_e = plan.e
			ziel_x = plan.x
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
			if _gehe_zu(ziel_x, dt, ziel_e) or aktion_zeit > (65.0 if futtersuche else (30.0 if reise else 12.0)):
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
					if ziel.daten.has("honig"):  # sweet and comforting; soothes aches as well
						triebe[C.HUNGER] -= 0.4
						triebe[C.SCHMERZ] -= 0.15
						_stoff(C.ZUCKER, 0.45)
						_stoff(C.GLUECK, 0.3)
					elif ziel.daten.has("beere"):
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
	_erfahren(belohnung)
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
	Sinne.eindruck(self, tr("Die dunkle Gestalt hat dich geschlagen. Das tut weh."))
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
		var schl := Wortschatz.schluessel("trommel" if wort == "hauttrommel" else wort, Wortschatz.kat_konzept(konz) if nomen_art else Wortschatz.akt_konzept(konz), "n" if nomen_art else "v")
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
	if k >= C.SCHAU_AB:  # it knows the fox or the moon, but there is nothing to do with them
		if a < 0:
			_sagen(Wortschatz.zeige(_wort_fuer(nomen, k)) + "!")
			return true
		k = -1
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


## What it made up its mind to do (geist.gd): stronger than habit, weaker than hunger or exhaustion,
## which are settled after the choice.
func _vorsatz_bonus(k: int, a: int) -> float:
	if vorsatz.is_empty() or vorsatz.k != k or vorsatz.a != a or alter > vorsatz.bis: return 0.0
	return 1.6


## Remember what this action was like, in words the creature could think.
func _erfahren(belohnung: float) -> void:
	if ziel_kat == C.K_NICHTS or not angekommen or triebe_vorher.size() != C.TRIEBE: return
	var teile := PackedStringArray()
	for t in C.TRIEBE:
		var d := triebe[t] - triebe_vorher[t]
		if absf(d) >= 0.08: teile.append(tr(C.TRIEB_NAMEN[t]) + tr(" stieg" if d > 0.0 else " sank"))
	var schl := ziel_kat * 10 + aktion
	var e: Array = erfahrung.get(schl, [0, 0.0, ""])
	var n: int = e[0] + 1
	erfahrung[schl] = [n, lerpf(e[1], belohnung, 1.0 / mini(n, 8)), ", ".join(teile)]
	Sinne.vorgemacht(self, schl, ", ".join(teile))
	if aktion == C.A_ESSEN and Sinne.GESCHMACK.has(ziel_kat): Sinne.eindruck(self, tr("Es schmeckte %s.") % tr(Sinne.GESCHMACK[ziel_kat]))
	if teile.is_empty(): return
	var wort := _wort_fuer(nomen, ziel_kat)
	tagebuch.append("%s: %s" % [Wortschatz.zeige(wort) if wort != "" else tr(C.AKT_NAMEN[aktion]), ", ".join(teile)])
	if tagebuch.size() > 4: tagebuch.pop_front()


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
	Sinne.rede(self, text)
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
	Sinne.eindruck(self, tr("Eine große Hand streicht dir sanft über den Kopf."))
	_bestaerken(0.12)


func klapsen() -> void:
	if tot:
		return
	extern -= 0.5
	_stoff(C.ADRENALIN, 0.3)
	triebe[C.SCHMERZ] = minf(1.0, triebe[C.SCHMERZ] + 0.25)
	freude = -1.0
	_effekt("au")
	Sinne.eindruck(self, tr("Eine große Hand gibt dir einen Klaps. Das tut weh."))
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
	return Rect2(-42, -98, 84, 102).has_point((p - position) / groesse())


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
		"stoffe": stoffe, "ebene": ebene, "sternkunde": sternkunde, "erfahrung": erfahrung, "tagebuch": tagebuch, "abgeschaut": abgeschaut, "orte": orte}


func laden(d: Dictionary) -> void:
	var alte_kat: int = d.get("kategorien", 7)  # v0.2 had 7 categories
	genom = Genom.aus(d["genom"], alte_kat)
	gehirn.lernrate = genom.gene["lernrate"]
	gehirn.neugier = genom.gene["neugier"]
	gehirn.w = C.umbauen(d["w"], alte_kat)
	for n in ["krank", "immun", "nomen", "verben", "gehorsam", "stoffe", "ebene", "sternkunde", "erfahrung", "tagebuch", "abgeschaut", "orte"]:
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


## 25.12.2026: one continuous limb silhouette with an open root (was two capsules and a disc).
func _sehne(a: Vector2, b: Vector2, c: Vector2, breite: float, haut: Color, licht: Color) -> void:
	S.glied(self, a, b, c, breite * 0.46, breite * 0.31, breite * 0.21, haut, haut.lerp(Color("34252d"), 0.56), licht)


## Three uneven, splayed digits grow from a narrow palm; `arm` points back along the forearm.
func _greifer(p: Vector2, winkel: float, haut: Color, licht: Color, greift := false, arm := Vector2.ZERO) -> void:
	var laengen := [8.0, 9.5, 7.0]
	var finger := []
	for i in 3:
		var basis := Vector2(-3.2 + i * 3.2, 1).rotated(winkel) + p
		var knick := Vector2(-4.5 + i * 4.2, laengen[i] * 0.6).rotated(winkel) + p
		var ende := Vector2(-4.2 + i * 4.2, laengen[i]).rotated(winkel) + p
		if greift:
			knick = Vector2(-5 + i * 4.5, 5).rotated(winkel) + p
			ende = Vector2(-2.6 + i * 2.6, 6.5).rotated(winkel) + p
		finger.append(S.kurve(PackedVector2Array([basis, knick, ende]), 1))
	var ballen := PackedVector2Array()
	for v in _oval(Vector2.ZERO, Vector2(4.0, 4.4), 16): ballen.append(v.rotated(winkel) + p)
	S.pfote(self, ballen, finger, 2.7, haut, haut.lerp(licht, 0.45), arm.normalized() * 5.5 if arm != Vector2.ZERO else Vector2(0, -4).rotated(winkel), 3.2)


## A long bare foot: heel and three toes in one outline, flat on the ground.
func _fuss(f: Vector2, haut: Color, licht: Color) -> void:
	var zehen := []
	for i in 3:
		zehen.append(S.kurve(PackedVector2Array([f + Vector2(0, 0.6), f + Vector2(3 + i * 2.2, 0.4 + i * 0.3), f + Vector2(5.0 + i * 3.0, 2.6)]), 1))
	var ferse := PackedVector2Array()
	for v in _oval(Vector2(-0.2, 0.6), Vector2(3.4, 2.4), 14): ferse.append(f + v)
	S.pfote(self, ferse, zehen, 2.3, haut, haut.lerp(licht, 0.45), Vector2(0.4, -3.6), 3.0)


## A sprout of two or three small leaves on the crown; it droops when the creature suffers.
func _trieb(p: Vector2, g: float, leidet: bool) -> void:
	var gruen := S.LAUB[0].lerp(S.LAUB[1], 0.5)
	if lebensphase() == "Alt": gruen = gruen.lerp(Color("b98f55"), 0.6)  # autumn leaves
	if tot: gruen = Color("8a7a60")
	var wehen := sin(alter * 1.3 + id) * 0.8
	var kopfpunkt := p + Vector2(-2.0 + wehen, -5.0 if leidet else -7.0) * g
	draw_polyline(S.kurve(PackedVector2Array([p + Vector2(0, 1.5), p + Vector2(0.8, -3) * g, kopfpunkt]), 2), gruen.darkened(0.35), 1.8, true)
	var tief := 5.0 if leidet else 0.0
	S.blatt(self, kopfpunkt, kopfpunkt + Vector2(-9 + wehen, -5 + tief) * g, 2.7 * g, gruen, Color(S.UMRISS, 0.45))
	S.blatt(self, kopfpunkt, kopfpunkt + Vector2(8 + wehen, -7 + tief) * g, 2.7 * g, gruen.lightened(0.12), Color(S.UMRISS, 0.45))
	if lebensphase() in ["Erwachsen", "Alt"]:
		S.blatt(self, kopfpunkt, kopfpunkt + Vector2(-1.5 + wehen, -10 + tief * 0.6) * g, 2.4 * g, gruen.lightened(0.05), Color(S.UMRISS, 0.45))


## Friendly three-quarter face (25.12.2026): the lids and the mouth carry the mood.
func _gesicht(k: Vector2, g: float, haut: Color, schatten: Color, licht: Color, rot: Color, auge: Color, zu: bool, frisst: bool, leidet: bool) -> void:
	var froh := freude > 0.3 and not leidet
	var ohr: float = genom.gene["ohren"]
	var form := func(liste: Array) -> PackedVector2Array:
		var p := PackedVector2Array()
		for v in liste: p.append(k + v * g)
		return p
	# far ear behind the head, then the skull with cheek and short muzzle
	var hang := 5.0 if leidet else -3.0 if froh else 0.0
	S.blatt(self, k + Vector2(5, -13) * g, k + Vector2(13 + ohr * 2, -29 - ohr * 3 + hang * 1.4) * g, 4.6 * g, schatten, Color(S.UMRISS, 0.4))
	_form(form.call([Vector2(-13, -3), Vector2(-11, -13), Vector2(-2, -18.5), Vector2(8, -16.5), Vector2(14, -9), Vector2(15, -2), Vector2(19.5, 2), Vector2(18, 8), Vector2(10, 12), Vector2(-3, 12), Vector2(-11, 7)]), haut, 1.6)
	S.lasur(self, S.weich(form.call([Vector2(4, 4), Vector2(12, 0), Vector2(18, 2.5), Vector2(17, 7.5), Vector2(10, 10.5), Vector2(3, 9)])), Color(licht, 0.7))
	S.lasur(self, _oval(k + Vector2(0.5, 5) * g, Vector2(3.6, 2.4) * g, 18), Color(rot, 0.28))
	# near ear: a pointed leaf with midrib and side veins, set at the back of the head
	var stiel := k + Vector2(-8, -7) * g
	var spitze := k + Vector2(-25 - ohr * 7, -17 + hang * 2.2) * g
	S.blatt(self, stiel, spitze, 6.6 * g, haut.lerp(schatten, 0.22), Color(rot.lerp(schatten, 0.3), 0.75))
	_trieb(k + Vector2(-1, -17.5) * g, g, leidet)
	# eyes: far one slightly smaller at the edge of the face
	for e in [[Vector2(12.2, -4.6), Vector2(3.0, 4.3)], [Vector2(3.6, -4.2), Vector2(4.4, 5.0)]]:
		var m: Vector2 = k + e[0] * g
		var r: Vector2 = e[1] * g
		if zu:
			var lid := PackedVector2Array()
			for i in 9: lid.append(m + Vector2(cos(PI * i / 8.0) * r.x, sin(PI * i / 8.0) * r.y * 0.45 + 0.6))
			draw_polyline(lid, S.UMRISS, 1.4, true)
			continue
		var weiss := _oval(m, r, 24)
		draw_colored_polygon(weiss, Color("fbf4e2"))
		var blickpunkt := m + Vector2(0.9 + sin(alter * 0.31 + id) * 0.5, 0.5 if not leidet else 1.1) * g
		draw_circle(blickpunkt, r.x * 0.74, auge, true, -1.0, true)
		draw_circle(blickpunkt, r.x * 0.46, Color("2a1d1a"), true, -1.0, true)
		draw_circle(blickpunkt + Vector2(-0.9, -1.2) * g, r.x * 0.24, Color("fffaf0"), true, -1.0, true)
		# upper lid: level when calm, drooping outward when it suffers, raised when happy
		var senk := 0.46 if leidet else 0.08 if froh else 0.24
		var kante := m.y - r.y * (1.0 - maxf(0.0, senk) * 1.3)
		if senk > 0.0:
			var deckel := PackedVector2Array()
			for v in weiss:
				if v.y <= kante + 0.01: deckel.append(v)
			if deckel.size() > 2: draw_colored_polygon(deckel, haut.lerp(schatten, 0.2))
		draw_polyline(weiss + PackedVector2Array([weiss[0]]), S.UMRISS, 1.0, true)
		if r.x > 4.0 * g or leidet:  # the far brow would stand out beyond the face
			var bx := r.x * (0.8 if r.x > 4.0 * g else 0.5)
			var braue := PackedVector2Array([m + Vector2(-bx, -r.y - (0.6 if leidet else 1.6) * g), m + Vector2(0, -r.y - (2.0 if leidet else 2.6) * g), m + Vector2(bx, -r.y - (2.8 if leidet else 1.6) * g)])
			draw_polyline(S.kurve(braue, 2), Color(S.UMRISS, 0.5), 1.1, true)
	if weiblich() and not zu:
		for i in 2: draw_line(k + Vector2(-0.4 - i * 0.6, -6.6 + i * 2.0) * g, k + Vector2(-2.6 - i * 0.7, -8.4 + i * 1.9) * g, S.UMRISS, 1.0, true)
	# nose and mouth
	S.lasur(self, _oval(k + Vector2(17.6, 1.6) * g, Vector2(2.2, 1.6) * g, 14), S.UMRISS.lerp(rot, 0.35))
	if frisst:
		var auf := 1.4 + absf(sin(alter * 9.0)) * 2.2
		S.lasur(self, _oval(k + Vector2(11.5, 7) * g, Vector2(3.4, auf) * g, 16), Color("5a2f2c"))
	else:
		var zug := 2.0 if froh else -1.6 if leidet else 0.9
		draw_polyline(S.kurve(form.call([Vector2(6.0, 6.8 - zug * 0.4), Vector2(11, 7.0 + zug), Vector2(16, 5.6 - zug * 0.3)]), 2), S.UMRISS, 1.3, true)
	if lebensphase() == "Alt":  # pale whiskers and a wrinkle
		for i in 3: draw_line(k + Vector2(9 + i * 2.2, 9.5) * g, k + Vector2(8 + i * 2.4, 14.5 - i % 2) * g, Color("e6dfcf"), 1.3, true)
		draw_polyline(S.kurve(form.call([Vector2(-2.5, -1), Vector2(-3.5, 1.5), Vector2(-2.5, 4)]), 1), Color(S.UMRISS, 0.45), 0.8, true)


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
		var zehen := []
		for i in 3:
			var p: Vector2 = f + Vector2(-2.4 + i * 2.4, -1.5)
			zehen.append(PackedVector2Array([p, p + Vector2(0.3 * (i - 1), 3.2)]))
		var ballen := PackedVector2Array()
		for v in _oval(Vector2(0, -2.2), Vector2(3.6, 2.2), 12): ballen.append(f + v)
		S.pfote(self, ballen, zehen, 1.7, haut, licht, Vector2(0, -3), 2.8)
	# 25.12.2026: seen from behind, the same round body, leaf ears and hair tuft
	_form(PackedVector2Array([Vector2(-7, -24), Vector2(-15, -30), Vector2(-17, -42), Vector2(-13, -56), Vector2(-5, -63), Vector2(6, -63), Vector2(13, -55), Vector2(16 + bauch, -42), Vector2(14 + bauch, -30), Vector2(6, -24)]), haut, 1.5)
	S.lasur(self, S.weich(PackedVector2Array([Vector2(-12, -50), Vector2(-8, -57), Vector2(-7, -42), Vector2(-2, -28), Vector2(-9, -28), Vector2(-14, -38)])), Color(schatten, 0.45))
	var muster: float = genom.gene.get("flecken", 0.0)
	for i in (6 if muster > 0.66 else 4 if muster > 0.33 else 2):
		S.lasur(self, _oval(Vector2(-3 + i % 2 * 6, -56 + i * 4.2), Vector2(2.4, 1.9), 14), Color(schatten, 0.6))
	var ohr: float = genom.gene["ohren"]
	for seite in [-1.0, 1.0]:
		S.blatt(self, Vector2(1 + seite * 9, -76), Vector2(1 + seite * (25 + ohr * 6), -86), 6.2, haut.lerp(schatten, 0.3), Color(S.UMRISS, 0.4))
	_form(_oval(Vector2(1, -72), Vector2(13.5, 14.0), 28), haut, 1.5)
	_trieb(Vector2(1, -84.5), 1.0, false)
	# One hand holds while the other advances two rungs; the opposite foot advances with it.
	_sehne(Vector2(-11, -56), Vector2(-22, (-56 + links.y) * 0.5), links, 10.0, haut, licht)
	_sehne(Vector2(9, -49), Vector2(21, (-49 + rechts.y) * 0.5), rechts, 7.0, haut, licht)
	_greifer(links, 0, haut, licht, true, Vector2(-22, (-56 + links.y) * 0.5) - links)
	_greifer(rechts, 0, haut, licht, true, Vector2(21, (-49 + rechts.y) * 0.5) - rechts)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var s := groesse()
	var geste := {}
	if not tot and not schwebt and am_ziel and aktion == C.A_SPIELEN and is_instance_valid(ziel) and ziel.has_method("rezept") and ziel.in_reichweite(self) and ziel.verfuegbar() and ziel.frei_fuer(self):
		geste = Arbeitsgesten.pose(ziel.rezept().id, aktion_zeit)
		if geste.id == "filter":
			var mund := (ziel.position - position + Vector2(0, -90)) / Vector2(s * blick, s)
			geste = Arbeitsgesten.am_filter(geste, mund)
		else:
			geste = Arbeitsgesten.am_platz(geste, aktion_zeit, func(v: Vector2) -> Vector2:
				return (ziel.position - position + v) / Vector2(s * blick, s))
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
	# 25.12.2026 friendlier creatures: warmer, clearer skin tones; age greys them only a little
	var phase := lebensphase()
	var haut := Color("c0ab85").lerp(farbe, 0.34)
	if tot: haut = haut.lerp(Color("79746b"), 0.6)
	elif phase == "Alt": haut = haut.lerp(Color("aaa396"), 0.45)
	var schatten := haut.lerp(Color("5a4238"), 0.42)
	var licht := haut.lerp(Color("fbf0d2"), 0.6)
	var rot := Color("b5604f").lerp(farbe, 0.10)
	var auge := Color("7a5a34").lerp(farbe.darkened(0.25), 0.45)
	modulate.a = clampf(1.0 - (tot_seit - 20.0) / 10.0, 0.0, 1.0)
	if spiel and spiel.auswahl == self and not tot:
		for x in [-35.0, 35.0]:
			draw_line(Vector2(x * s, -103 * s), Vector2(x * s, -96 * s), S.AKZENT, 2.0, true)
			draw_line(Vector2(x * s, -103 * s), Vector2((x - signf(x) * 7) * s, -103 * s), S.AKZENT, 2.0, true)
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
	_sehne(Vector2(-5, -32), Vector2(-11, -18), ferse_hinten, 12.0, schatten, haut)
	_fuss(ferse_hinten, schatten, haut)
	_sehne(Vector2(5, -31), Vector2(13 + tritt * 0.3, -18), ferse_vorne, 13.0, haut, licht)
	_fuss(ferse_vorne, haut, licht)
	# A pear-shaped body with an open light belly; the back is a gentle curve, no hump or ribs.
	var ruecken := Vector2(-9 + lehne * 0.6, -55 + senkung * 0.6)
	var brust := Vector2(7 + atem + lehne, -47 + senkung * 0.3)
	var bauch := 6.0 if schwanger >= 0.0 else 0.0
	var kopf := Vector2(15 + lehne * 1.3, -69 + senkung + nicken)
	var kg := 1.18 if phase == "Baby" else 1.08 if phase == "Kind" else 1.0
	var mund := kopf + Vector2(11, 7) * kg
	# The near arm hangs at the side of the body; at work both hands follow the tool.
	var schulter := ruecken + Vector2(6, 0)
	var last_hand := Vector2(-7 - tritt * 0.8, -24)
	if ruht: last_hand = Vector2(-3, -19)
	if not geste.is_empty(): last_hand = geste.links
	var ellbogen := Vector2(-10 - tritt * 0.4, -39 + senkung * 0.3) if geste.is_empty() else (schulter + last_hand) / 2 + Vector2(-5, 6)
	# The far arm reaches out from behind the chest and brings food up to the mouth.
	var fern_haut := haut.lerp(schatten, 0.32)
	var hand := Vector2(22 + tritt * 0.7, -27 + senkung * 0.25)  # swings against the near arm
	if frisst: hand = mund + Vector2(3, 5)
	elif ruht: hand = Vector2(20, -17)
	if not geste.is_empty(): hand = geste.rechts
	if not korb.is_empty(): hand = Vector2(26, -30)
	var ansatz := brust + Vector2(4, -4)
	var beuge := Vector2(21, -39 + senkung * 0.4) if geste.is_empty() and not frisst else (ansatz + hand) / 2 + Vector2(3, 7)
	_sehne(ansatz, beuge, hand, 9.0, fern_haut, licht)
	_form(PackedVector2Array([Vector2(-4, -24), Vector2(-15, -28), Vector2(-19, -39), ruecken + Vector2(-8, 1), ruecken + Vector2(-3, -11), ruecken + Vector2(8, -15), ruecken + Vector2(18, -11), brust + Vector2(8, -3), Vector2(17 + bauch + atem, -38), Vector2(16 + bauch, -28), Vector2(6, -23)]), haut, 2.0)
	var bauchform := S.weich(PackedVector2Array([brust + Vector2(1, -9), brust + Vector2(6, -3), Vector2(15 + bauch + atem, -38), Vector2(14 + bauch, -29), Vector2(5, -26), Vector2(0, -32), Vector2(1, -42)]))
	S.lasur(self, bauchform, Color(licht, 0.75))
	# soft shade along the back
	S.lasur(self, S.weich(PackedVector2Array([ruecken + Vector2(-6, -2), ruecken + Vector2(-2, -8), ruecken + Vector2(-4, 6), Vector2(-11, -34), Vector2(-3, -26), Vector2(-14, -30), Vector2(-17, -39)])), Color(schatten, 0.45))
	# dappled coat on the back, more spots with the gene
	var muster: float = genom.gene.get("flecken", 0.0)
	for i in (6 if muster > 0.66 else 4 if muster > 0.33 else 2):
		var p := ruecken + Vector2(-0.5 + i % 2 * 5.5 - i * 1.5, -7.0 + i * 4.4)
		S.lasur(self, _oval(p, Vector2(2.6 - i % 3 * 0.5, 2.0 - i % 3 * 0.35), 14), Color(schatten, 0.6))
	if umhang > 0.0 and not tot:
		_form(PackedVector2Array([ruecken + Vector2(-13, 19), ruecken + Vector2(-11, 0), ruecken + Vector2(-4, -13), ruecken + Vector2(9, -17), ruecken + Vector2(20, -10), ruecken + Vector2(12, -4), ruecken + Vector2(5, 6), ruecken + Vector2(3, 21), ruecken + Vector2(-5, 18)]), Color("9a6b74"), 1.5)
		draw_circle(ruecken + Vector2(17, -8), 1.8, S.AKZENT, true, -1.0, true)  # clasp
	# The face: large eyes, a soft muzzle, leaf ears.
	_gesicht(kopf, kg, haut, schatten, licht, rot, auge, ruht or tot or blinzelt, frisst, leidet)
	# 25.12.2026: the far hand and its tool come in front of the face, its arm stays behind the body
	_greifer(hand, PI * 0.65 if frisst else 0.25, fern_haut, licht, frisst or not geste.is_empty(), beuge - hand)
	if not geste.is_empty():
		Arbeitsgesten.zeichnen(self, geste, aktion_zeit)
	elif frisst:
		S.lasur(self, _oval(mund + Vector2(3, 3.0), Vector2(3.4, 3.0), 14), S.FRUCHT)
		draw_arc(mund + Vector2(3, 3.0), 3.3, 0, TAU, 16, S.UMRISS, 0.9, true)
	_sehne(schulter, ellbogen, last_hand, 10.5, haut, licht)
	_greifer(last_hand, 0.05, haut, licht, not geste.is_empty(), ellbogen - last_hand)
	if not korb.is_empty():
		var k := Vector2(24, -23)
		_form(PackedVector2Array([k + Vector2(-18,-10), k + Vector2(18,-10), k + Vector2(13,10), k + Vector2(-13,10)]), Color("a48659"), 1)
		for i in 5: draw_line(k + Vector2(-13+i*6,-8), k + Vector2(-10+i*5,8), S.UMRISS, 0.6, true)
		for i in korb.size():
			preload("res://skripte/nahrung.gd").frucht(self, k + Vector2(-10 + i % 3 * 10, -10 - int(i/3)*8), 0.55)
	if krank > 0.0 and not tot:
		draw_line(kopf + Vector2(17, 5) * kg, kopf + Vector2(17, 7 + fmod(alter * 2, 4)) * kg, Color("a9b98f"), 1.6, true)
	draw_set_transform(Vector2.ZERO)
	_ausdruck_zeichnen(s)


func _ausdruck_zeichnen(s: float) -> void:
	if sprech_zeit > 0.0 and not tot:
		_blase(Vector2(0, -100 * s - 26), sprechblase)
	for e in effekte:
		var p: Vector2 = e[1] + Vector2(0, -e[2] * 30.0)
		var a: float = 1.0 - e[2] / 1.5
		match e[0]:
			"herz":
				draw_polyline(S.kurve(PackedVector2Array([p + Vector2(-6, 3), p + Vector2(-2, 7), p + Vector2(7, -5)])), Color(S.GRAS_HELL, a), 2.0, true)
			"au":
				draw_line(p + Vector2(-5, -6), p + Vector2(5, 6), Color(S.FRUCHT, a), 2.0, true)
				draw_line(p + Vector2(5, -6), p + Vector2(-5, 6), Color(S.FRUCHT, a), 2.0, true)
			_:
				var text := tr(Ausdruck.reaktion(e[0]))
				draw_string_outline(ThemeDB.fallback_font, p, text, HORIZONTAL_ALIGNMENT_CENTER, -1, 16, 4, Color(S.UMRISS, a))
				draw_string(ThemeDB.fallback_font, p, text, HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(S.TEXT, a))


func _blase(p: Vector2, text: String) -> void:
	S.blase(self, p, text)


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
			if traegt.daten.has("honig"): an._stoff(C.GLUECK, 0.3)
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
