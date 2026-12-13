extends SceneTree
## Player regressions: bridge-edge burrower oscillation and displaced workers.
const C = preload("res://skripte/konst.gd")
const H = preload("res://skripte/handwerk.gd")
var fehler := 0
func _init() -> void: _lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func _lauf() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m._neue_welt(27)
	for o in m.objekte: o.getragen = true
	# The old wander target points away from home, across the forbidden digging boundary.
	for d in [[171.0, -800.0, 250.0, -1.0], [-331.0, 400.0, -450.0, 1.0]]:
		m.welt.hoehlen.clear()
		var t = m._neues_tier(d[0], 600)
		t.hunger = 0.1
		t.heim = d[1]
		t.ziel_x = d[2]
		t.blick = d[3]
		m.welt.hoehle_fuer(t.heim)
		var wechsel := 0
		for i in 200:
			var vorher: float = t.blick
			t.sim(0.05)
			if t.blick != vorher: wechsel += 1
		pruefe(wechsel == 0, "burrower keeps its home direction at bridge edge %.0f (%d flips)" % [d[0], wechsel])
		pruefe((t.position.x - float(d[0])) * float(d[3]) > 200, "burrower makes progress across the bridge instead of bouncing at the digging boundary")
		m.tiere.erase(t)
		t.free()
	for o in m.objekte: o.getragen = false
	var w = m.alle_wesen[0]
	var andere = m.alle_wesen[1]
	w.alter = 1800
	andere.alter = 1800
	var baum = m.moebel.filter(func(o): return o.kat == H.kategorie("woodcut"))[0]
	w.ebene = baum.ebene
	w.position = baum.position - Vector2(38 * w.groesse(), 0)
	m.auswahl = w
	m.arbeitsauftrag(baum)
	for i in 20:
		baum.sim(0.05)
		w._ausfuehren(0.05)
	pruefe(baum.arbeit > 0 and w.am_ziel, "woodcutting starts within reach")
	var arbeit: float = baum.arbeit
	var holz: int = m.vorratslager.wood
	# Passers no longer push active workers. Still verify recovery from external displacement.
	andere.position = w.position + Vector2(1, 0)
	andere.ebene = w.ebene
	w._abstand(2.0)
	w.position.x -= 100
	w._ausfuehren(0.05)
	pruefe(is_equal_approx(baum.arbeit, arbeit) and m.vorratslager.wood == holz, "being pushed away stops work progress and produces no timber")
	pruefe(not w.am_ziel and not w.angekommen, "displaced worker switches back to approaching the workplace")
	pruefe(not baum.benutzen(w, C.A_SPIELEN, 1), "workplace also rejects direct use from outside reach")
	for i in 400:
		baum.sim(0.05)
		w._ausfuehren(0.05)
		if baum.nutzungen > 0: break
	pruefe(baum.nutzungen == 1 and m.vorratslager.wood == holz + 3, "worker returns and finishes once, keeping the previous progress")
	var mill = m.moebel.filter(func(o): return o.kat == H.kategorie("mill"))[0]
	m.vorratslager.grain = 1
	w.position = mill.position
	w.ebene = 0  # mill is on floor 2
	pruefe(not mill.benutzen(w, C.A_SPIELEN, 1) and m.vorratslager.grain == 1, "same x coordinate on the wrong floor does not permit work")
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
