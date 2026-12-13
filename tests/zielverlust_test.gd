extends SceneTree
## Real frames matter: queue_free must execute before a creature revisits a lost target.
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
	m._neue_welt(27)
	var w = m.alle_wesen[0]
	w.alter = 1800
	w.triebe[C.MUEDE] = 0.1
	for fall in [[C.A_ESSEN, C.K_FRUCHT, 0.2], [C.A_ESSEN, C.K_FRUCHT, 0.9], [C.A_SPIELEN, C.K_BALL, 0.9], [C.A_WEG, C.K_BALL, 0.9]]:
		var o = m._objekt(fall[1], w.position + Vector2(30, 0), 0)
		w.ziel = o
		w.ziel_kat = fall[1]
		w.aktion = fall[0]
		w.am_ziel = false
		w.angekommen = false
		w.aktion_zeit = 0
		w.gesamt_zeit = 0
		w.triebe[C.HUNGER] = fall[2]
		w.triebe_vorher = w.triebe.duplicate()
		m.entfernen(o)
		await process_frame
		pruefe(not is_instance_valid(o), "target deletion really happened between frames")
		w._ausfuehren(0.05)
		pruefe(w.aktion == -1 and w.ziel == null, "lost target ends action safely (action %d, hunger %.1f)" % [fall[0], fall[2]])
		var frucht = m._objekt(C.K_FRUCHT, w.position + Vector2(30, 0), 0)
		w.triebe[C.HUNGER] = 0.9
		var essen_gewaehlt := false
		# Advance the real creature clock; chemistry and movement must both continue.
		for i in 200:
			w.sim(0.05)
			if w.aktion == C.A_ESSEN and is_instance_valid(w.ziel): essen_gewaehlt = true
			await process_frame
			if w.triebe[C.HUNGER] < 0.6: break
		pruefe(essen_gewaehlt, "creature autonomously chooses food again after losing a target")
		pruefe(w.triebe[C.HUNGER] < 0.6, "creature actually eats after target loss instead of starving in an error loop")
		if is_instance_valid(frucht): m.entfernen(frucht)
	# Two creatures must not both eat one fruit before the queued deletion is flushed.
	var a = m.alle_wesen[1]
	a.alter = 1800
	var geteilt = m._objekt(C.K_FRUCHT, w.position, w.ebene)
	for tier in [w, a]:
		tier.position = geteilt.position
		tier.ebene = geteilt.ebene
		tier.triebe[C.HUNGER] = 0.9
		tier.ziel = geteilt
		tier.ziel_kat = C.K_FRUCHT
		tier.aktion = C.A_ESSEN
		tier.am_ziel = true
		tier.angekommen = true
		tier.aktion_zeit = 1.3
		tier.gesamt_zeit = 1.3
		tier.triebe_vorher = tier.triebe.duplicate()
	w._ausfuehren(0.05)
	pruefe(geteilt.is_queued_for_deletion() and w.triebe[C.HUNGER] < 0.6, "first creature consumes and queues the shared fruit for deletion")
	a._ausfuehren(0.05)
	pruefe(is_equal_approx(a.triebe[C.HUNGER], 0.9) and a.aktion == -1, "second creature cannot consume the same queued fruit")
	pruefe(not w._mahlzeit(geteilt, C.K_FRUCHT, C.A_ESSEN), "queued food is no longer an available meal")
	await process_frame
	pruefe(not w._mahlzeit(geteilt, C.K_FRUCHT, C.A_ESSEN), "meal helper accepts a freed reference and safely rejects it")
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
