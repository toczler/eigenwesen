extends SceneTree
## Passing must not shove an active worker or turn a walk into a pushing contest.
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
	var w = m.alle_wesen[0]
	var a = m.alle_wesen[1]
	w.alter = 1800
	a.alter = 1800
	w.triebe[C.HUNGER] = 0.1
	w.triebe[C.MUEDE] = 0.1
	var baum = m.moebel.filter(func(o): return o.kat == H.kategorie("woodcut"))[0]
	w.position = baum.position - Vector2(38 * w.groesse(), 0)
	w.ebene = baum.ebene
	m.auswahl = w
	m.arbeitsauftrag(baum)
	w._ausfuehren(0.1)
	var stand: float = w.position.x
	a.position = w.position + Vector2(1, 0)
	a.ebene = w.ebene
	a.aktion = C.A_UMHER
	a.am_ziel = false
	w._abstand(2)
	pruefe(is_equal_approx(w.position.x, stand), "a passing creature does not push a worker off its tool contact")
	w._ausfuehren(0.1)
	pruefe(baum.arbeit > 0, "work continues while someone passes")
	w.aktion = C.A_RUHEN
	w.am_ziel = true
	w.ziel = null
	w.ziel_kat = C.K_NICHTS
	w._abstand(2)
	pruefe(is_equal_approx(w.position.x, stand), "a resting creature holds its place")
	# Opposing walks: keep exactly the speed and direction requested by movement.
	w.aktion = C.A_UMHER
	w.am_ziel = false
	w.position.x = 400
	a.position = w.position + Vector2(30, 0)
	var start: float = w.position.x
	w._laufen(start + 300, 0.05, 1)
	var erwartet: float = w.position.x
	w._abstand(0.05)
	pruefe(is_equal_approx(w.position.x, erwartet), "opposing traffic does not subtract walking progress")
	# Repeated meetings must not cause jitter as the two centres cross.
	for i in 200:
		w._laufen(start + 350, 0.05, 1)
		a._laufen(start - 350, 0.05, 1)
		w._abstand(0.05)
		a._abstand(0.05)
	pruefe(w.position.x > start + 300 and a.position.x < start - 300, "both walkers pass and reach the opposite sides")
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
