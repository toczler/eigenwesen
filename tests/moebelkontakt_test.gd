extends SceneTree
## Original furniture must obey the same physical contact rules as craft workplaces.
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
	w.triebe[C.HUNGER] = 0.1
	w.triebe[C.MUEDE] = 0.6
	var pantry = m.moebel.filter(func(o): return o.kat == C.K_VORRAT)[0]
	var herd = m.moebel.filter(func(o): return o.kat == C.K_HERD)[0]
	for o in m.moebel:
		if o.kat >= C.K_ARBEIT: continue
		w.position = o.position + Vector2(200, 0)
		w.ebene = o.ebene
		var a := C.A_ESSEN if o.kat == C.K_VORRAT else C.A_RUHEN if o.kat == C.K_HERD else C.A_SPIELEN
		pruefe(not o.benutzen(w, a, 1), "original fixture category %d rejects remote creature use" % o.kat)
	w.position = pantry.position + Vector2(200, 0)
	w.ebene = pantry.ebene
	w.ziel = pantry
	w.ziel_kat = pantry.kat
	w.aktion = C.A_ESSEN
	w.am_ziel = true
	w.angekommen = true
	w.aktion_zeit = 1.3
	w.gesamt_zeit = 1.3
	w.triebe_vorher = w.triebe.duplicate()
	var stock: int = pantry.vorrat
	w._ausfuehren(0.1)
	pruefe(pantry.vorrat == stock and not w.am_ziel, "displaced pantry visitor stops eating and approaches again")
	w.position = herd.position
	w.ebene = 1 if herd.ebene == 0 else 0
	pruefe(not herd.benutzen(w, C.A_RUHEN, 1), "a hearth on another floor cannot grant warmth")
	w.ebene = herd.ebene
	w.schwebt = true
	pruefe(not herd.benutzen(w, C.A_RUHEN, 1), "a climbing creature cannot use furniture")
	w.schwebt = false
	w.triebe[C.MUEDE] = 0.6
	pruefe(herd.benutzen(w, C.A_RUHEN, 1) and w.triebe[C.MUEDE] < 0.6, "physical contact with a lit hearth still restores tiredness")
	herd.brennstoff = 0
	herd.aktiv = true
	pruefe(not herd.benutzen(w, C.A_RUHEN, 1), "a saved empty hearth cannot grant warmth before the next simulation tick")
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
