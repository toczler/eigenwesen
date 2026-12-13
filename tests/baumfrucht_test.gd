extends SceneTree
## Far-away fruit (eastern food roots, grove berries) must not stop the house tree from dropping fruit.
const C = preload("res://skripte/konst.gd")
var fehler := 0
func _init() -> void: _lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func _nah_am_baum(m) -> int:
	var n := 0
	for o in m.objekte:
		if o.kat == C.K_FRUCHT and o.ebene == 0 and absf(o.position.x - m.welt.BAUM_X) < 300: n += 1
	return n
func _lauf() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m._neue_welt(3)
	for o in m.objekte.duplicate():
		if o.kat == C.K_FRUCHT: m.entfernen(o)
	await process_frame
	# one lonely survivor far from the tree
	for w in m.alle_wesen.slice(1): m.alle_wesen.erase(w); w.queue_free()
	await process_frame
	for x in m.welt.FRUCHTWURZELN:
		for i in 2: m._objekt(C.K_FRUCHT, Vector2(x + i * 20, m.welt.boden_y(x) - 20))
	for i in 3: m.beere(Vector2(m.welt.links + 150 + i * 30, 300))
	var vorher := _nah_am_baum(m)
	m.frucht_timer = 19.99
	m.feld_timer = 0
	m._sim(0.05)
	pruefe(_nah_am_baum(m) == vorher + 1, "tree still drops fruit while 7 fruits lie far away (lonely survivor)")
	for i in 30:
		m.frucht_timer = 19.99
		m.feld_timer = 0
		m._sim(0.05)
	pruefe(_nah_am_baum(m) <= 3 + m.lebende(), "fruit under the tree stays limited")
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
