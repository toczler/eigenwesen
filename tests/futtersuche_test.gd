extends SceneTree
## With no available meal, a starving upstairs creature must search instead of doing leisure work.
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
	m._neue_welt(3)
	for o in m.objekte.duplicate():
		if o.kat == C.K_FRUCHT: m.entfernen(o)
	for moebel in m.moebel:
		if moebel.kat == C.K_VORRAT: moebel.vorrat = 0
	m.vorratslager.bread = 0
	m.vorratslager.soup = 0
	await process_frame
	var w = m.alle_wesen[0]
	w.alter = 1800
	w.position = Vector2(1300, m.welt.boden_y(1300, 2))
	w.ebene = 2
	w.triebe[C.HUNGER] = 0.95
	w.triebe[C.MUEDE] = 0.99
	pruefe(w._notnahrung().is_empty(), "test world really has no currently available visible meal")
	w._entscheiden()
	pruefe(w.aktion == C.A_UMHER and w.ziel_e == 0, "acute hunger without a meal starts a ground-floor food search")
	for i in 1000:
		w.sim(0.05)
		if i % 200 == 0: await process_frame
		if w.ebene == 0 and absf(w.position.x - m.welt.BAUM_X) < 70: break
	pruefe(w.ebene == 0 and absf(w.position.x - m.welt.BAUM_X) < 70, "search actually descends the ladder and reaches the visible fruit tree")
	pruefe(m._zaehle(C.K_FRUCHT) == 0 and m.vorratslager.bread == 0 and m.vorratslager.soup == 0, "search grants no free food or stock")
	var f = m._objekt(C.K_FRUCHT, w.position + Vector2(30, 0), 0)
	for i in 200:
		w.sim(0.05)
		if i % 20 == 0: await process_frame
		if w.triebe[C.HUNGER] < 0.7: break
	await process_frame
	pruefe(w.triebe[C.HUNGER] < 0.7 and not is_instance_valid(f), "search switches to a real newly available meal and eats it")
	# starving in the ruins, the only fruit lies far west beyond sight
	var fern = m._objekt(C.K_FRUCHT, Vector2(560, m.welt.boden_y(560) - 10), 0)
	w.position = Vector2(3300, m.welt.boden_y(3300))
	w.ebene = 0
	w.triebe[C.HUNGER] = 0.98
	w.gesundheit = 0.95
	pruefe(absf(w._futter_suchziel() - fern.position.x) > 500.0, "while still healthy it searches within sight")
	w.gesundheit = 0.6
	pruefe(absf(w._futter_suchziel() - fern.position.x) < 1.0, "a weakened creature remembers the way to distant food")
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
