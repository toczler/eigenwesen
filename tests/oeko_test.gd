extends SceneTree
## Headless test for v0.4: grove ecosystem (bushes, berries, hoppers), body chemistry and the house.
## Run: godot --headless --path . -s tests/oeko_test.gd -- --keinspeichern

const C = preload("res://skripte/konst.gd")

var fehler := 0


func _init() -> void:
	_lauf.call_deferred()


func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok:
		fehler += 1


func _lauf() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.pause = true
	main.speichern_an = false
	main._neue_welt(5)
	var w = main.alle_wesen[0]

	# --- chemistry
	w.triebe[C.SCHMERZ] = 0.0
	w._stoff(C.GIFT, 0.5)
	for i in 100:
		w._stoffe(0.05)
	pruefe(w.triebe[C.SCHMERZ] > 0.0, "poison causes pain")
	for i in 3000:
		w._stoffe(0.05)
	pruefe(w.stoffe[C.GIFT] < 0.05, "poison is broken down (%.2f left)" % w.stoffe[C.GIFT])
	w.triebe[C.HUNGER] = 0.6
	w._stoff(C.ZUCKER, 0.4)
	for i in 400:
		w._stoffe(0.05)
	pruefe(w.triebe[C.HUNGER] < 0.6, "sugar keeps hunger down")
	w.krank = 0.0
	w.immun = 0.0
	w.stoffe[C.ABWEHR] = 0.0
	w.anstecken()
	var t := 0.0
	while w.krank > 0.0 and t < 400.0:
		w._chemie(0.05)
		t += 0.05
	pruefe(t < w.KRANK_DAUER, "antibodies end the cold early (%.0f s)" % t)

	# --- the house
	var g = main._neuer_grummel()
	w.position.x = 1200.0
	for x in main.alle_wesen:
		if x != w:
			x.position.x = 1800.0
	g.position.x = 1400.0
	var geaergert := false
	for i in 30:
		g._neuer_plan()
		if g.plan == "aergern" and g.ziel == w:
			geaergert = true
	pruefe(not geaergert, "the Grummel leaves creatures in the house alone")
	g.queue_free()
	main.grummel.clear()
	var ei_drin = main._objekt(C.K_EI, Vector2(main.welt.BRUT_X, 0), 1)
	var ei_draussen = main._objekt(C.K_EI, Vector2(1700.0, 0))
	for e in [ei_drin, ei_draussen]:
		e.daten = {"genom": w.genom, "eltern": [-1, -1], "generation": 1, "brut": 0.0}
	for i in 200:
		main._sim(0.05)
	pruefe(ei_drin.daten["brut"] > ei_draussen.daten["brut"] * 1.3, "birth sacs develop faster under the warming lamp")

	# --- floors: use the right ladder to reach the playroom, then descend the left ladder
	var ball = null
	for o in main.objekte:
		if o.kat == C.K_BALL and o.ebene == 2:
			ball = o
	w.position.x = 1300.0
	w.ebene = 0
	var oben := false
	for i in 1200:
		w._gehe_zu(ball.position.x, 0.05, 2)
		if w.schwebt:
			w._schweben(0.05)
		if w.ebene == 2 and not w.schwebt:
			oben = true
			break
	pruefe(oben, "a creature climbs the right ladder to the playroom")
	pruefe(is_equal_approx(w.position.x, main.welt.LEITERN[1]) and is_equal_approx(w.position.y, main.welt.boden_y(w.position.x, 2)), "climbing exits on the requested floor at the ladder")
	w.position = Vector2(main.welt.LEITERN[0] + 7, main.welt.boden_y(main.welt.LEITERN[0], 2))
	var unten := false
	var verankert := true
	for i in 1200:
		w._gehe_zu(1000, 0.05, 0)
		if w.schwebt:
			w._klettern(0.05)
			verankert = verankert and is_equal_approx(w.position.x, main.welt.LEITERN[0])
		if w.ebene == 0 and not w.schwebt:
			unten = true
			break
	pruefe(unten and verankert and is_equal_approx(w.position.y, main.welt.boden_y(w.position.x, 0)), "descending stays on the left ladder and exits on the ground")
	pruefe(main.welt.ebene_bei(Vector2(1200, main.welt.HAUS_Y - 160)) == 1, "a thing dropped in the bedroom lands on floor 1")
	pruefe(main.welt.ebene_bei(Vector2(main.welt.HAUS_B + 140, 300)) == 0, "outside the house there is only the ground")

	# --- ecosystem over 3 game hours
	main._neue_welt(7)
	var max_tiere := 0
	var max_pflanzen := 0
	var min_tiere := 99
	var pflanzen_ids := {}
	for i in int(3 * 3600.0 / main.SCHRITT):
		main._sim(main.SCHRITT)
		if i % 200 == 0: await process_frame
		if i % 100 == 0:
			max_tiere = maxi(max_tiere, main.tiere.size())
			min_tiere = mini(min_tiere, main.tiere.size())
			max_pflanzen = maxi(max_pflanzen, main.pflanzen.size())
			for p in main.pflanzen:
				pflanzen_ids[p.get_instance_id()] = true
	print("bushes ever %d, now %d, max %d; hoppers now %d, min %d, max %d; creatures %d" % [
		pflanzen_ids.size(), main.pflanzen.size(), max_pflanzen, main.tiere.size(), min_tiere, max_tiere, main.lebende()])
	pruefe(pflanzen_ids.size() > 5, "new bushes grew from seeds")
	pruefe(max_pflanzen <= C.MAX_PFLANZEN and max_tiere <= C.MAX_TIERE, "bushes and hoppers stay within their limits")
	pruefe(max_tiere > 4, "hoppers had young")
	pruefe(main.pflanzen.size() > 0 and main.tiere.size() > 0, "grove still alive after 3 h")
	pruefe(main.verlauf.size() >= 239, "population history is recorded")

	# --- save and load v4
	main.speicher_pfad = "user://test_oeko.dat"
	main.speichern_an = true
	main._speichern()
	var n_pf: int = main.pflanzen.size()
	var n_ti: int = main.tiere.size()
	main._laden()
	pruefe(main.pflanzen.size() == n_pf and main.tiere.size() == n_ti, "bushes and hoppers survive save/load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_oeko.dat"))
	main.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
