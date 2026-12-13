extends SceneTree
## Care tasks: feed hungry young, carry birth sacs to the lamp, store fruit, water beds, refill basin.
## Nothing refills by itself any more; each task consumes/moves real things exactly once.
const C = preload("res://skripte/konst.gd")
const H = preload("res://skripte/handwerk.gd")
var fehler := 0
var m
func _init() -> void: _lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func _hin(w, x: float, e: int) -> void:
	w._beenden()
	w.ebene = e
	w.schwebt = false
	w.position = Vector2(x, m.welt.boden_y(x, e))
	w.triebe[C.HUNGER] = 0.2
	w.triebe[C.MUEDE] = 0.2
func _laufen(w, sek: float, fertig: Callable) -> bool:
	for i in int(sek / 0.05):
		w.triebe[C.HUNGER] = minf(w.triebe[C.HUNGER], 0.3)
		w.sim(0.05)
		if i % 40 == 0: await process_frame
		if fertig.call(): return true
	return fertig.call()
func _start(w) -> bool:
	return w._pflege_starten([null, C.K_NICHTS, C.A_UMHER])
func _lauf() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m._neue_welt(6)
	for o in m.objekte.duplicate():
		if o.kat in [C.K_FRUCHT, C.K_EI]: m.entfernen(o)
	await process_frame
	var helfer = m.alle_wesen[0]
	helfer.alter = helfer.ERWACHSEN_AB + 10
	var kind = m.alle_wesen[1]
	var vorrat = m.moebel.filter(func(x): return x.kat == C.K_VORRAT)[0]
	var becken = m.moebel.filter(func(x): return x.kat == C.K_BECKEN)[0]
	var beet = m.moebel.filter(func(x): return x.has_method("rezept") and x.rezept().id == "grain")[0]
	vorrat.vorrat = vorrat.VORRAT_MAX
	becken.wasser = 1.0
	# 0) nothing refills by itself
	vorrat.vorrat = 0
	becken.wasser = 0.0
	for i in 400: vorrat.sim(1.0); becken.sim(1.0)
	pruefe(vorrat.vorrat == 0 and becken.wasser == 0.0, "pantry and basin no longer refill by themselves (400 s)")
	vorrat.vorrat = vorrat.VORRAT_MAX
	becken.wasser = 1.0
	# 1) feed a hungry child
	kind.alter = 400
	_hin(kind, 1300, 0)
	_hin(helfer, 1200, 0)
	kind.triebe[C.HUNGER] = 0.75
	var f = m._objekt(C.K_FRUCHT, Vector2(1100, m.welt.boden_y(1100) - 10), 0)
	pruefe(_start(helfer) and helfer.pflege.typ == "fuettern", "adult sees hungry child + fruit: starts feeding")
	var ok = await _laufen(helfer, 30, func(): return helfer.pflege.is_empty())
	await process_frame
	pruefe(ok and not is_instance_valid(f) and kind.triebe[C.HUNGER] < 0.4, "fruit carried to the child and eaten by it (hunger %.2f)" % kind.triebe[C.HUNGER])
	kind.alter = kind.ERWACHSEN_AB + 10
	_hin(kind, 3000, 0)
	# 2) birth sac to the lamp
	var ei = m._objekt(C.K_EI, Vector2(1500, 0), 1)
	ei.daten = {"genom": helfer.genom, "eltern": [-1, -1], "generation": 2, "brut": 0.0}
	await process_frame
	_hin(helfer, 1450, 1)
	pruefe(not m.unter_brutlampe(ei) and _start(helfer) and helfer.pflege.typ == "brut", "birth sac away from the lamp: carry task")
	ok = await _laufen(helfer, 40, func(): return helfer.pflege.is_empty())
	pruefe(ok and is_instance_valid(ei) and not ei.getragen and m.unter_brutlampe(ei), "birth sac now lies under the warming lamp")
	m.entfernen(ei)
	await process_frame
	# 3) store fruit
	vorrat.vorrat = 1
	_hin(helfer, 900, 0)
	f = m._objekt(C.K_FRUCHT, Vector2(700, m.welt.boden_y(700) - 10), 0)
	pruefe(_start(helfer) and helfer.pflege.typ == "einlagern", "pantry not full + fruit in sight: store task")
	ok = await _laufen(helfer, 40, func(): return helfer.pflege.is_empty())
	await process_frame
	pruefe(ok and vorrat.vorrat == 2 and not is_instance_valid(f), "fruit moved into the pantry exactly once (%d)" % vorrat.vorrat)
	# 4) water a bed
	beet.bestand = 0
	beet.wachstum = 0
	m.vorratslager.raw_water = 2
	_hin(helfer, beet.position.x + 120, beet.ebene)
	pruefe(beet.giessbar() and _start(helfer) and helfer.pflege.typ == "giessen", "empty bed + raw water: watering task")
	ok = await _laufen(helfer, 40, func(): return helfer.pflege.is_empty())
	pruefe(ok and beet.gegossen and m.vorratslager.raw_water == 1, "bed watered, one raw water used")
	pruefe(not beet.giessbar(), "a bed is watered only once per cycle")
	var t := 0.0
	while beet.bestand == 0 and t < 400: beet.sim(1.0); t += 1.0
	pruefe(t < float(beet.rezept().erneuern), "watered bed regrows faster (%.0f s of %d)" % [t, beet.rezept().erneuern])
	beet.bestand = 0
	beet.wachstum = 0
	t = 0.0
	while beet.bestand == 0 and t < 400: beet.sim(1.0); t += 1.0
	pruefe(t > float(beet.rezept().erneuern), "unwatered bed regrows slower (%.0f s)" % t)
	# 5) refill the basin
	becken.wasser = 0.1
	m.vorratslager.raw_water = 1
	for x in m.moebel: if x.has_method("giessbar"): x.gegossen = true
	_hin(helfer, becken.position.x - 100, becken.ebene)
	pruefe(_start(helfer) and helfer.pflege.typ == "becken", "low basin + raw water: refill task")
	ok = await _laufen(helfer, 40, func(): return helfer.pflege.is_empty())
	pruefe(ok and becken.wasser == 1.0 and m.vorratslager.raw_water == 0, "basin full again, one raw water used")
	# rules: no care when hungry, for children, or instead of eating
	becken.wasser = 0.1
	m.vorratslager.raw_water = 1
	helfer.triebe[C.HUNGER] = 0.8
	pruefe(not _start(helfer), "hungry creature does not start care")
	helfer.triebe[C.HUNGER] = 0.2
	pruefe(not helfer._pflege_starten([vorrat, C.K_VORRAT, C.A_ESSEN]), "eating is never replaced by care")
	# carrier interrupted: item dropped, not stuck as carried
	vorrat.vorrat = 0
	f = m._objekt(C.K_FRUCHT, Vector2(helfer.position.x + 20, m.welt.boden_y(helfer.position.x + 20, helfer.ebene) - 10), helfer.ebene)
	m.vorratslager.raw_water = 0
	_start(helfer)
	await _laufen(helfer, 3, func(): return helfer.traegt != null)
	var hatte: bool = helfer.traegt == f
	helfer._beenden()
	pruefe(hatte and is_instance_valid(f) and not f.getragen and helfer.traegt == null, "interrupted carrier drops the fruit")
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
