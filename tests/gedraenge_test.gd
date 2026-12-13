extends SceneTree
## Crowding: several creatures want the same station / pantry at once.
const C = preload("res://skripte/konst.gd")
const H = preload("res://skripte/handwerk.gd")
var fehler := 0
func _init() -> void: _lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func _platz(m, id: String):
	for x in m.moebel:
		if x.has_method("rezept") and x.rezept().id == id: return x
	return null
func _lauf() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m._neue_welt(4)
	await process_frame
	var vorlage = m.alle_wesen[0].genom
	while m.alle_wesen.size() < 6:
		m._neues_wesen(vorlage, [-1, -1], 2, 900.0)
	for w in m.alle_wesen: w.alter = w.ERWACHSEN_AB + 10
	# 1) six workers ordered to the same mill
	var muehle = _platz(m, "mill")
	m.vorratslager.grain = 20
	m.vorratslager.flour = 0
	var i := 0
	for w in m.alle_wesen:
		w.ebene = muehle.ebene
		w.position = Vector2(muehle.position.x - 200 + i * 80, m.welt.boden_y(muehle.position.x, muehle.ebene))
		m.auswahl = w
		m.arbeitsauftrag(muehle)
		i += 1
	var max_gleichzeitig := 0
	var schritte := 0
	for s in 600:
		var vor: float = muehle.arbeit
		for w in m.alle_wesen: w.triebe[C.HUNGER] = 0.2; w.triebe[C.MUEDE] = 0.2; w.sim(0.05)
		if muehle.arbeit > vor:
			# workers this step = progress / progress of one worker
			max_gleichzeitig = maxi(max_gleichzeitig, roundi((muehle.arbeit - vor) / (0.05 / muehle.dauer())))
		muehle.sim(0.05)
		m.zeit += 0.05
		if s % 50 == 0: await process_frame
	var mehl: int = m.vorratslager.flour
	var korn: int = m.vorratslager.grain
	print("   mill: max simultaneous workers %d, flour %d, grain %d, uses %d" % [max_gleichzeitig, mehl, korn, muehle.nutzungen])
	pruefe(korn == 20 - muehle.nutzungen and mehl == 2 * muehle.nutzungen, "stock exactly matches completed uses (no double/free yield)")
	pruefe(max_gleichzeitig <= 1, "only one creature works a station at a time (max %d)" % max_gleichzeitig)
	# 2) four hungry creatures, pantry with one fruit
	var vorrat = null
	for x in m.moebel:
		if x.kat == C.K_VORRAT: vorrat = x
	vorrat.vorrat = 1
	for o in m.objekte.duplicate():
		if o.kat == C.K_FRUCHT: m.entfernen(o)
	await process_frame
	for w in m.alle_wesen:
		w._beenden()
		w.ebene = vorrat.ebene
		w.position = Vector2(vorrat.position.x + randf_range(-150, 150), m.welt.boden_y(vorrat.position.x, vorrat.ebene))
		w.triebe[C.HUNGER] = 0.9
		w.aktion = -1
	var gegessen := 0
	for s in 400:
		for w in m.alle_wesen:
			var vor: float = w.triebe[C.HUNGER]
			w.sim(0.05)
			if w.triebe[C.HUNGER] < vor - 0.2: gegessen += 1
		m.zeit += 0.05
		if s % 50 == 0: await process_frame
	pruefe(vorrat.vorrat == 0 and gegessen == 1, "one pantry fruit feeds exactly one creature (fed %d, left %d)" % [gegessen, vorrat.vorrat])
	var bewegt := 0
	for w in m.alle_wesen:
		if w.ziel != vorrat: bewegt += 1
	pruefe(bewegt >= 5, "the others moved on instead of waiting at the empty pantry (%d/6)" % bewegt)
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
