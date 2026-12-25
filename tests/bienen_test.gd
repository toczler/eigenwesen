extends SceneTree
## Bees: collecting, staying home in bad weather, delivering honey, saving.
const C = preload("res://skripte/konst.gd")
var fehler := 0
func _init() -> void: lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ")+text)
	if not ok: fehler += 1
func lauf() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.speichern_an = false
	m.pause = true
	m._neue_welt(27)
	var b = m.bienen
	pruefe(b.stoecke.size() == 2 and m.moebel.all(func(o): return o.ebene != 0 or b.frei(o.position.x, 60.0)), "both skeps stand clear of the fixtures")
	pruefe(m.pflanzen.all(func(p): return b.frei(p.position.x, 60.0)), "no bush grows into a skep")
	var stand: int = m.rng.state
	for i in 6000: b.sim(0.05)
	pruefe(b.stoecke.all(func(s): return s.nektar > 20 or s.waben > 0), "five minutes of daylight bring nectar to both skeps")
	pruefe(m.rng.state == stand, "bees leave the random numbers of the world alone")
	for z in [["night", 1260.0, 0.0], ["frost", 0.0, 1.0]]:
		m.zeit = z[1]
		m.kaelte = z[2]
		for i in 1200: b.sim(0.05)
		pruefe(b.stoecke.all(func(s): return s.bienen.all(func(x): return x.art == b.KORB)), "all bees are home: " + z[0])
	m.zeit = 0.0
	m.kaelte = 0.0
	var s: Dictionary = b.stoecke[1]
	s.waben = 1
	s.warten = 0.0
	s.bote = {}
	var w = m.alle_wesen[0]
	w.ebene = 0
	w.position = Vector2(2450, m.welt.boden_y(2450))
	w.triebe[C.HUNGER] = 0.7
	for i in 40: b.sim(0.05)
	pruefe(s.waben == 0 and s.bote.get("wer") == w, "a ready comb goes to the hungry creature outdoors")
	var o = s.bote.get("wabe")
	pruefe(o != null and o.getragen, "the comb is held while it flies")
	for i in 400: b.sim(0.05)
	pruefe(not o.getragen and absf(o.position.x - w.position.x) < 60.0, "it is set down beside the creature")
	w.ziel = o
	w.ziel_kat = C.K_FRUCHT
	w.aktion = C.A_ESSEN
	w.am_ziel = true
	w.angekommen = true
	w.aktion_zeit = 2.0
	w.pflege = {}
	w.triebe_vorher = w.triebe.duplicate()
	w.triebe[C.HUNGER] = 0.7
	w.stoffe[C.GLUECK] = 0.0
	w._ausfuehren(0.05)
	pruefe(w.triebe[C.HUNGER] < 0.4 and w.stoffe[C.GLUECK] > 0.2 and not m.objekte.has(o), "honey feeds and comforts")
	s.waben = 1
	w.position = Vector2(1200, m.welt.boden_y(1200))
	for i in 1500: b.sim(0.05)
	var honig: Array = m.objekte.filter(func(x): return x.daten.has("honig") and not x.getragen)
	pruefe(honig.size() >= 1 and honig.all(func(x): return m.welt.landeplatz(x.position.x)), "without anyone outdoors it goes to the doorstep")
	s.waben = 2
	s.nektar = 17
	m.speicher_pfad = "user://test_bienen.dat"
	m.speichern_an = true
	m._speichern()
	m._neue_welt(3)
	pruefe(m._laden() and m.bienen.stoecke[1].waben == 2 and m.bienen.stoecke[1].nektar == 17, "stores survive saving and loading")
	m.speichern_an = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.speicher_pfad))
	m.queue_free()
	await process_frame
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
