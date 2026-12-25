extends SceneTree
## Wild animals: owl and falcon keep their own perches through night, rain and day.
var fehler := 0
func _init() -> void: lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func lauf() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.speichern_an = false
	m.pause = true
	m._neue_welt(27)
	var w = m.waldtiere
	var stand: int = m.rng.state
	var genutzt := {}
	var nah := INF
	var falke_sass := false
	m.zeit = 1260.0
	for i in 60000:
		w.sim(0.05)
		if i == 50000: m.zeit = 400.0
		if w.eule.flug >= 0.0: continue
		genutzt[w.eule.platz] = true
		if w.falke.ort.distance_to(w.plaetze()[3]) < 1.0: falke_sass = true
		nah = minf(nah, w.falke.ort.distance_to(w.eule_ort()) if falke_sass and w.falke.ort.distance_to(w.plaetze()[3]) < 1.0 else INF)
	pruefe(falke_sass and genutzt.size() == 4, "the falcon roosts and the owl visits its four perches")
	pruefe(nah > 150.0, "they never share a perch (nearest %.0f px)" % nah)
	var innen := 0
	w.falke.merge({"x": 600.0, "ort": Vector2(600, 118), "ziel": 1900.0, "sitzt": 0.0, "stoss": -1.0}, true)
	for i in 700:
		w.falke.ziel = 1900.0
		w.sim(0.05)
		var o: Vector2 = w.falke.ort
		if o.x > m.welt.HAUS_A and o.x < m.welt.HAUS_B and o.y > m.welt.HAUS_Y - m.welt.EBENEN * m.welt.STOCK: innen += 1
	pruefe(w.falke.x > 1800.0 and innen == 0, "the falcon crosses above the house, not through the rooms (%d)" % innen)
	pruefe(m.rng.state == stand, "the animals leave the random numbers of the world alone")
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
