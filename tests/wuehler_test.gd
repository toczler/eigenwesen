extends SceneTree
## Burrowers: staged burrows, hoarding only from plenty, eating from the store, save/load.
const C = preload("res://skripte/konst.gd")
var fehler := 0
func _init() -> void: _lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func _lauf() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m.speichern_an = false
	m._neue_welt(27)
	var t = m.tiere[0]
	var h: Dictionary = m.welt.hoehle_fuer(-1150.0)
	pruefe(not h.is_empty(), "a burrow can be started in the grove")
	pruefe(m.welt.hoehle_bei(-1150.0) == h and m.welt.hoehle_bei(400.0).is_empty(), "hoehle_bei finds it and never creates one")
	h["bau"] = 1.0
	var form: Dictionary = m.welt.bau_form(h)
	var weg: PackedVector2Array = form.weg
	pruefe(absf(weg[0].x - h.x) < 0.1 and form.nest.y > m.welt.boden_y(form.nest.x) + 30.0, "tunnel starts at the mouth and the nest lies deep in the earth")
	pruefe(form.lager.y > m.welt.boden_y(form.lager.x) + 25.0, "the store chamber lies below ground")
	# digging on inside, in stages
	t.position.x = h.x
	t.heim = h.x
	t.versteckt = true
	t.im_bau = 1.0
	t.hunger = 0.1
	t.ruhezeit = -400.0  # stays inside for the test
	for i in int(240.0 / 0.05):
		t.hunger = 0.1  # stays fed, so it stays inside
		t.ruhezeit = -400.0
		t.sim(0.05)
	pruefe(float(h.get("tief", 0.0)) >= 1.9, "a resting burrower digs the burrow on (tief %.2f)" % float(h.get("tief", 0.0)))
	# eating from the store when hungry
	h["vorrat"] = 2
	t.versteckt = true
	t.im_bau = 1.0
	t.hunger = 0.5
	t.sim(0.05)
	pruefe(int(h.vorrat) == 1 and t.hunger < 0.1, "a hungry burrower eats a stored fruit")
	# hoarding only from plenty
	t.versteckt = false
	t.im_bau = 0.0
	t.hunger = 0.1
	t.horte_pause = 0.0
	for o in m.objekte.duplicate():
		if o.kat == C.K_FRUCHT: m.entfernen(o)
	await process_frame
	var einzeln = m._objekt(C.K_FRUCHT, Vector2(h.x + 60.0, 0), 0)
	t._horten_suchen()
	pruefe(t.horten == null, "no hoarding while fruit is scarce")
	for i in m.alle_wesen.size() * 2 + 3: m._objekt(C.K_FRUCHT, Vector2(h.x + 40.0 + i * 6.0, 0), 0)
	t.horte_pause = 0.0
	t._horten_suchen()
	pruefe(t.horten != null, "hoarding when fruit is plentiful")
	var w = m.alle_wesen[0]
	w.ziel = t.horten
	var gemerkt = t.horten
	t.horten = null
	t.horte_pause = 0.0
	t._horten_suchen()
	pruefe(t.horten != gemerkt, "never takes a fruit a creature is going for")
	w.ziel = null
	pruefe(is_instance_valid(einzeln), "setup fruit still there")
	# save and load keep the stages and the store
	h["vorrat"] = 3
	t.traegt = true
	var d: Array = t.speichern()
	var u = m.tiere[1]
	u.laden(d)
	pruefe(u.traegt and u.heim == t.heim, "a burrower keeps its load and home across saves")
	var alt := [{"x": 10.0, "bau": 1.0}]
	m.welt.hoehlen = alt
	var f2: Dictionary = m.welt.bau_form(alt[0])
	pruefe(f2.tief == 0.0, "old saves without stages load as fresh burrows")
	print("RESULT %d failed" % fehler)
	quit()
