extends SceneTree
## End-to-end resource chains through creature movement/actions, atomic work and v5 migration.
const C = preload("res://skripte/konst.gd")
const H = preload("res://skripte/handwerk.gd")
const G = preload("res://skripte/genom.gd")
var fehler := 0
var main: Node
var w: Node
var erledigt := {}
func _init() -> void: _lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func platz(id: String) -> Node:
	return main.moebel.filter(func(m): return m.kat == H.kategorie(id))[0]
func arbeit(id: String) -> void:
	var m = platz(id)
	w.position = m.position
	w.ebene = m.ebene
	w.schwebt = false
	main.auswahl = w
	m.pause = 0
	var vorher: int = m.nutzungen
	main.arbeitsauftrag(m)
	for i in int((m.dauer() + 1) / 0.05):
		m.sim(0.05)
		w._ausfuehren(0.05)
		if m.nutzungen > vorher: break
	pruefe(m.nutzungen == vorher + 1, "%s completes through the real creature action" % id)
	if m.nutzungen > vorher: erledigt[id] = true
func alt(v: PackedFloat32Array) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(C.TRIEBE * 15 * C.AKTIONEN)
	for t in C.TRIEBE:
		for k in 15:
			for h in C.AKTIONEN: a[(t * 15 + k) * C.AKTIONEN + h] = v[G.idx(t, k, h)]
	return a
func _lauf() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.pause = true
	main._neue_welt(27)
	w = main.alle_wesen[0]
	w.alter = 1800
	w.triebe[C.LANGEWEILE] = 0.95
	main.speicher_pfad = "user://test_handwerk.dat"
	pruefe(H.REZEPTE.size() >= 22 and main.moebel.size() == 36, "24 new activities and additional house-side timber, splitting and firewood sites exist")
	arbeit("woodcut")
	pruefe(main.vorratslager.wood == 3 and not platz("woodcut").verfuegbar(), "felling creates timber and depletes the tree")
	platz("woodcut").sim(120 / platz("woodcut").wachstempo())
	pruefe(platz("woodcut").bestand == 1, "coppiced timber regrows")
	arbeit("split")
	pruefe(main.vorratslager.wood == 2 and main.vorratslager.firewood == 3, "splitting converts timber into firewood")
	var fire = platz("stoke").herd()
	fire.brennstoff = 0
	fire.aktiv = false
	pruefe(not platz("boil").verfuegbar(), "cold kettles cannot boil")
	arbeit("stoke")
	pruefe(fire.aktiv and fire.brennstoff == 240 and main.vorratslager.firewood == 2, "stoking spends fuel and relights the hearth")
	fire.sim(241)
	pruefe(not fire.aktiv and fire.brennstoff == 0, "fire burns out when fuel runs out")
	platz("stoke").pause = 0
	arbeit("stoke")
	arbeit("water")
	arbeit("filter")
	var raw: int = main.vorratslager.raw_water
	var clean: int = main.vorratslager.clean_water
	arbeit("boil")
	pruefe(main.vorratslager.filtered_water == 0 and main.vorratslager.raw_water == raw and main.vorratslager.clean_water == clean + 1, "boiling upgrades filtered water without also consuming raw water")
	platz("boil").pause = 0
	arbeit("boil")
	pruefe(main.vorratslager.raw_water == raw - 1, "raw water can also be boiled directly")
	w.triebe[C.SCHMERZ] = 0.7
	arbeit("drink")
	pruefe(w.triebe[C.SCHMERZ] < 0.7, "clean drinking water soothes the creature")
	arbeit("herbs")
	arbeit("salve")
	w.triebe[C.SCHMERZ] = 0.8
	arbeit("heal")
	pruefe(w.triebe[C.SCHMERZ] < 0.6, "applying crafted salve actually reduces pain")
	platz("herbs").sim(76 / platz("herbs").wachstempo())
	arbeit("herbs")
	arbeit("brew")
	w.krank = 100
	arbeit("tea")
	pruefe(w.krank == 40, "brewed tea shortens the cold")
	arbeit("grain")
	arbeit("mill")
	arbeit("knead")
	arbeit("bake")
	w.triebe[C.HUNGER] = 0.8
	arbeit("bread")
	pruefe(w.triebe[C.HUNGER] < 0.4, "baked bread feeds creatures")
	arbeit("vegetables")
	arbeit("soup")
	w.triebe[C.HUNGER] = 0.8
	arbeit("eat_soup")
	pruefe(w.triebe[C.HUNGER] < 0.5, "cooked soup feeds creatures")
	arbeit("reeds")
	arbeit("weave")
	var bett = platz("mend").liege()
	arbeit("mend")
	pruefe(float(bett.daten.get("polster", 0)) > 0, "woven cloth improves a real nearby cot")
	var partner = main.alle_wesen[1]
	partner.position = platz("drum").position
	partner.ebene = 0
	partner.triebe[C.EINSAM] = 0.8
	arbeit("drum")
	pruefe(partner.triebe[C.EINSAM] < 0.8, "drumming also affects a nearby companion")
	pruefe(erledigt.size() == 24, "all 24 distinct activities have been completed")
	var mill = platz("mill")
	mill.pause = 0
	mill.arbeit = 0.9
	main.vorratslager.grain = 0
	var flour: int = main.vorratslager.flour
	pruefe(not mill.benutzen(w, C.A_SPIELEN, 1) and main.vorratslager.flour == flour, "missing ingredients cannot finish partial work or create free outputs")
	main.vorratslager.grain = 1
	main.vorratslager.flour = 40
	pruefe(not mill.verfuegbar(), "full output stores prevent wasting ingredients")
	main.vorratslager.flour = 0
	var stock: Dictionary = main.vorratslager.duplicate()
	var states: Array = main.moebel.map(func(m): return m.speichern())
	main.speichern_an = true
	main._speichern()
	pruefe(main._laden() and main.vorratslager == stock and main.moebel.map(func(m): return m.speichern()) == states, "all supplies, partial work, fuel and regrowth survive save/load")
	# Rebuild a v5 payload with the exact old fifteen-category layout, including birth sacs.
	main.neues_ei()
	main._speichern()
	var f := FileAccess.open_compressed(main.speicher_pfad, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var d: Dictionary = f.get_var()
	f.close()
	d.version = 5
	d.erase("kategorien")
	d.erase("vorratslager")
	d.moebel = d.moebel.filter(func(m): return m.kat < C.K_ARBEIT)
	for wd in d.wesen:
		wd.kategorien = 15
		wd.w = alt(wd.w)
		wd.genom.instinkte = alt(wd.genom.instinkte)
		if wd.vater_genom != null: wd.vater_genom.instinkte = alt(wd.vater_genom.instinkte)
	for od in d.objekte:
		if od[0] == C.K_EI: od[3].genom.instinkte = alt(od[3].genom.instinkte)
	var gewicht: float = d.wesen[0].w[(C.HUNGER * 15 + C.K_FRUCHT) * C.AKTIONEN + C.A_ESSEN]
	f = FileAccess.open_compressed(main.speicher_pfad, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var(d)
	f.close()
	pruefe(main._laden() and main.moebel.size() == 36, "v5 worlds receive the missing workplaces once")
	pruefe(is_equal_approx(main.alle_wesen[0].gehirn.gewicht(C.HUNGER, C.K_FRUCHT, C.A_ESSEN), gewicht), "v5 learned weights keep their old meaning")
	pruefe(main.alle_wesen[0].gehirn.gewicht(C.HUNGER, H.kategorie("bread"), C.A_SPIELEN) == 0, "v5 creatures get no invented learned work skills")
	var sac = main.objekte.filter(func(o): return o.kat == C.K_EI)[0]
	pruefe(sac.daten.genom.instinkte.size() == C.TRIEBE * C.KATEGORIEN * C.AKTIONEN, "v5 birth-sac genomes expand correctly")
	# A real ordered trip from the ground floor up a ladder, then work and learning.
	w = main.alle_wesen[0]
	main.auswahl = w
	w.position = Vector2(1100, main.welt.boden_y(1100))
	w.ebene = 0
	w.schwebt = false
	w.triebe.fill(0.2)
	w.triebe[C.LANGEWEILE] = 0.9
	main.vorratslager.reeds = 2
	main.vorratslager.cloth = 0
	var loom = platz("weave")
	loom.pause = 0
	loom.arbeit = 0
	var usages: int = loom.nutzungen
	var learned: float = w.gehirn.gewicht(C.LANGEWEILE, loom.kat, C.A_SPIELEN)
	main.arbeitsauftrag(loom)
	for i in 3000:
		loom.sim(0.05)
		w.sim(0.05)
		if loom.nutzungen > usages: break
	pruefe(w.ebene == 2 and loom.nutzungen == usages + 1 and main.vorratslager.cloth == 1, "ordered creature walks, climbs and weaves on the upper floor")
	w._beenden()
	pruefe(not is_equal_approx(w.gehirn.gewicht(C.LANGEWEILE, loom.kat, C.A_SPIELEN), learned), "completed work updates the creature's learned brain weights")
	main._arbeit_wechsel()
	pruefe(main.pause and main.arbeitsfenster.visible, "work catalogue opens paused")
	main._arbeit_wechsel()
	pruefe(main.pause, "catalogue closure preserves an existing pause")
	main.speichern_an = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.speicher_pfad))
	main.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
