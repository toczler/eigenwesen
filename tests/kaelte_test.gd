extends SceneTree
## Frost: spells come and go; outside without fire/cloak a creature freezes; house, hearth and cloak protect.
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
	m._neue_welt(9)
	await process_frame
	# spell cycle
	pruefe(m.kaelte == 0.0, "no frost at the start")
	m.frost_timer = m.frost_naechster + 1
	m._frost(0.1)
	pruefe(m.frost_rest > 0.0, "frost spell starts")
	for i in 120: m._frost(1.0)
	pruefe(m.kaelte > 0.99, "cold ramps up to full")
	m.frost_rest = 1.0
	for i in 130: m._frost(1.0)
	pruefe(m.kaelte == 0.0 and m.frost_rest <= 0.0, "spell ends, cold fades")
	pruefe(m.frost_naechster >= 1200.0, "next spell is at least 20 min away")
	# freezing
	m.kaelte = 1.0
	var w = m.alle_wesen[0]
	w.ebene = 0
	w.position = Vector2(2600, m.welt.boden_y(2600))
	for x in m.moebel: if x.kat == C.K_HERD: x.aktiv = false
	pruefe(w.frieren() == 1.0, "outside, no fire, no cloak: freezing")
	var s0: float = w.triebe[C.SCHMERZ]
	w.triebe[C.SCHMERZ] = 0.0
	for i in 1000: w._chemie(0.1)
	pruefe(w.triebe[C.SCHMERZ] > 0.1 and w.triebe[C.SCHMERZ] <= 0.46, "freezing aches, but not dangerously (%.2f)" % w.triebe[C.SCHMERZ])
	w.position = Vector2(1200, m.welt.boden_y(1200, 0))
	pruefe(w.frieren() == 0.0, "inside the house: warm")
	var herd = m.moebel.filter(func(x): return x.kat == C.K_HERD and x.position.x > 3000)[0]
	herd.aktiv = true
	herd.brennstoff = 100
	w.position = Vector2(herd.position.x + 150, m.welt.boden_y(herd.position.x + 150))
	pruefe(w.frieren() == 0.0, "near a burning hearth: warm")
	herd.aktiv = false
	pruefe(w.frieren() > 0.0, "hearth out: cold again")
	# cloak
	m.vorratslager.cloth = 1
	w.triebe[C.HUNGER] = 0.9
	w._pflege_starten([null, C.K_NICHTS, C.A_UMHER])
	pruefe(w.umhang > 0.0 and m.vorratslager.cloth == 0 and w.frieren() == 0.0, "in frost a cloak from 1 cloth keeps it warm (even when hungry)")
	w.umhang = 0.0
	w._pflege_starten([null, C.K_NICHTS, C.A_UMHER])
	pruefe(w.umhang == 0.0, "no cloth left: no cloak")
	m.kaelte = 0.0
	m.vorratslager.cloth = 3
	w._pflege_starten([null, C.K_NICHTS, C.A_UMHER])
	pruefe(m.vorratslager.cloth == 3, "no cloth used when it is not cold")
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
