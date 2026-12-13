extends SceneTree
## Survival regressions use an isolated paused world and real work completion.
const C = preload("res://skripte/konst.gd")
const H = preload("res://skripte/handwerk.gd")
var fehler := 0
func _init() -> void: _lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func platz(m: Node, id: String) -> Node:
	return m.moebel.filter(func(o): return o.kat == H.kategorie(id))[0]
func _lauf() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m._neue_welt(27)
	var w = m.alle_wesen[0]
	w.alter = 1800
	var baum = platz(m, "woodcut")
	w.ebene = baum.ebene
	w.position = baum.position - Vector2(38 * w.groesse(), 0)
	m.auswahl = w
	m.arbeitsauftrag(baum)
	w._ausfuehren(0.1)
	w._ausfuehren(0.5)
	var arbeit: float = baum.arbeit
	var holz: int = m.vorratslager.wood
	var frucht = m._objekt(C.K_FRUCHT, w.position + Vector2(80, 0), 0)
	w.triebe[C.HUNGER] = 0.9
	w.triebe[C.MUEDE] = 0.99
	w._ausfuehren(0.1)
	pruefe(w.aktion == -1 and not w.arbeitsauftrag, "acute hunger interrupts a long explicit work order")
	pruefe(is_equal_approx(baum.arbeit, arbeit) and m.vorratslager.wood == holz, "emergency interruption preserves partial work without granting output")
	w._entscheiden()
	pruefe(w.ziel == frucht and w.aktion == C.A_ESSEN, "nearby safe food takes precedence over exhausted sleep")
	for i in 200:
		w._ausfuehren(0.05)
		if w.aktion < 0: break
	pruefe(w.triebe[C.HUNGER] < 0.6, "emergency food is reached and actually eaten")
	w.triebe[C.HUNGER] = 0.1
	m.arbeitsauftrag(baum)
	w._ausfuehren(0.1)
	pruefe(w.aktion == -1 and not w.arbeitsauftrag, "exhaustion interrupts nonessential work when hunger is low")
	var tee = platz(m, "tea")
	w.position = tee.position
	w.ebene = tee.ebene
	m.vorratslager.tea = 2
	w.krank = 90
	w.immun = 0
	tee.benutzen(w, C.A_SPIELEN, tee.dauer())
	pruefe(w.krank == 30 and w.immun == 0, "tea shortens an ongoing illness without granting immunity early")
	tee.sim(2)
	tee.benutzen(w, C.A_SPIELEN, tee.dauer())
	pruefe(w.krank == 0 and w.immun == w.IMMUN_DAUER, "tea completing an illness grants normal recovery immunity")
	tee._wirkung(w, {"cold": -60})
	w.immun = 17
	tee._wirkung(w, {"cold": -60})
	pruefe(w.immun == 17, "tea does not refresh immunity in a healthy creature")
	var kessel = platz(m, "boil")
	var feuer = kessel.herd()
	feuer.aktiv = true
	feuer.brennstoff = 100
	w.position = kessel.position
	w.ebene = kessel.ebene
	m.vorratslager.filtered_water = 0
	m.vorratslager.raw_water = 1
	m.vorratslager.clean_water = 0
	var roh_dauer: float = kessel.dauer()
	kessel.benutzen(w, C.A_SPIELEN, roh_dauer)
	pruefe(m.vorratslager.raw_water == 0 and m.vorratslager.clean_water == 1, "raw water still needs a complete boil")
	kessel.sim(2)
	m.vorratslager.filtered_water = 1
	pruefe(kessel.dauer() < roh_dauer and kessel.dauer() > 0, "filtered water requires less time on the fire")
	kessel.benutzen(w, C.A_SPIELEN, kessel.dauer())
	pruefe(m.vorratslager.filtered_water == 0 and m.vorratslager.clean_water == 2, "short filtered boil consumes its real ingredient once")
	# Rendering state follows real contact, ingredients and living workers, not its tail timer.
	w.triebe[C.HUNGER] = 0.1
	w.triebe[C.MUEDE] = 0.1
	m.auswahl = w
	w.position = kessel.position - Vector2(38 * w.groesse(), 0)
	w.ebene = kessel.ebene
	m.vorratslager.raw_water = 1
	kessel.sim(2)
	m.arbeitsauftrag(kessel)
	w._ausfuehren(0.1)
	w._ausfuehren(0.1)
	pruefe(kessel.arbeitet(), "workplace animation starts with a real worker")
	feuer.aktiv = false
	pruefe(not kessel.arbeitet(), "steam and workplace motion stop immediately when the fire goes out")
	feuer.aktiv = true
	m.vorratslager.raw_water = 0
	pruefe(not kessel.arbeitet(), "missing water stops the activity despite its remaining tail timer")
	m.vorratslager.raw_water = 1
	w.position.x -= 200
	pruefe(not kessel.arbeitet(), "pushing the only worker away stops workplace motion immediately")
	w.position = kessel.position
	w._beenden()
	pruefe(not kessel.arbeitet(), "cancellation stops activity without discarding partial progress")
	var Gesten = load("res://skripte/arbeitsgesten.gd")
	var aufrecht: Dictionary = Gesten.pose("filter", 0)
	var giessen: Dictionary = Gesten.pose("filter", PI / 2)
	pruefe(is_zero_approx(aufrecht.neigung) and giessen.neigung > 0.55, "pouring alternates between upright handling and a tilted jug")
	# Panic must still finish its escape rather than eating beside the predator.
	w.triebe[C.HUNGER] = 0.9
	w.aktion = C.A_WEG
	w.gesamt_zeit = 0
	w.aktion_zeit = 0
	w.ziel = null
	w.ziel_kat = C.K_NICHTS
	w.ziel_x = w.position.x + 200
	w._ausfuehren(0.1)
	pruefe(w.aktion == C.A_WEG, "urgent hunger does not interrupt an ongoing escape")
	# The usual 16 s exploration deadline must not repeatedly abort a floor-to-floor meal trip.
	var fernfrucht = m._objekt(C.K_FRUCHT, Vector2(700, m.welt.boden_y(700, 0)), 0)
	w.position = Vector2(1500, m.welt.boden_y(1500, 2))
	w.ebene = 2
	w.schwebt = false
	w.aktion = C.A_ESSEN
	w.ziel = fernfrucht
	w.ziel_kat = C.K_FRUCHT
	w.am_ziel = false
	w.angekommen = false
	w.aktion_zeit = 17
	w.gesamt_zeit = 17
	w._ausfuehren(0.1)
	pruefe(w.aktion == C.A_ESSEN and w.ziel == fernfrucht, "urgent meal trips are not reset by the short exploration deadline")
	for groesse in [0.7, 1.0, 1.5]:
		for seite in [-1.0, 1.0]:
			var p: Dictionary = Gesten.am_filter(Gesten.pose("filter", PI / 2), Vector2(38, -90 / groesse))
			var ausguss: Vector2 = p.rechts + Vector2(10, -12).rotated(p.neigung)
			var welt := Vector2(-38 * groesse * seite, 0) + ausguss * Vector2(groesse * seite, groesse)
			pruefe(absf(welt.x) < 0.001 and is_equal_approx(welt.y, -90), "pouring reaches the funnel from side %.0f at body size %.1f" % [seite, groesse])
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
