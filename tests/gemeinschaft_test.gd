extends SceneTree
## Community: three brave adults drive off the Grummel together; two are not enough.
const C = preload("res://skripte/konst.gd")
var fehler := 0
var m
func _init() -> void: _lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func _erwachsene(n: int) -> Array:
	var vorlage = m.alle_wesen[0].genom
	while m.alle_wesen.size() < n: m._neues_wesen(vorlage, [-1, -1], 2, 2000.0)
	var i := 0
	for w in m.alle_wesen:
		w._beenden()
		w.alter = w.ERWACHSEN_AB + 10
		w.ebene = 0
		w.schwebt = false
		w.position = Vector2(1880 + i * 30, m.welt.boden_y(1880 + i * 30))
		w.triebe[C.HUNGER] = 0.2
		w.triebe[C.SCHMERZ] = 0.0
		w.stoffe[C.ADRENALIN] = 0.0
		i += 1
	return m.alle_wesen
func _lauf() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m._neue_welt(8)
	await process_frame
	# two adults: not enough
	var ws := _erwachsene(2)
	var g = m._neuer_grummel()
	g.position = Vector2(2050, m.welt.boden_y(2050))
	pruefe(m.alle_wesen[0]._grummel_vertreibbar() == null, "two creatures do not dare to drive it off")
	# three adults: together
	ws = _erwachsene(3)
	var gestartet := 0
	for w in ws:
		if w._pflege_starten([null, C.K_NICHTS, C.A_UMHER]) and w.pflege.typ == "vertreiben": gestartet += 1
	pruefe(gestartet == 3, "three brave adults all join the drive-off (%d)" % gestartet)
	for i in 600:
		for w in ws:
			w.triebe[C.HUNGER] = 0.2
			w.sim(0.05)
		g.plan = "umher"; g.ziel_x = g.position.x
		if g.flieht: break
		if i % 50 == 0: await process_frame
	pruefe(g.flieht, "the Grummel flees once three stand close to it")
	pruefe(ws.all(func(w): return w.pflege.is_empty()), "all helpers end the task")
	# a frightened creature does not join
	g.queue_free(); m.grummel.clear()
	await process_frame
	g = m._neuer_grummel()
	g.position = Vector2(2050, m.welt.boden_y(2050))
	ws = _erwachsene(3)
	ws[0].stoffe[C.ADRENALIN] = 0.9
	pruefe(ws[1]._grummel_vertreibbar() == null, "with one frightened creature only two are brave: nobody starts")
	# burying the dead
	g.queue_free(); m.grummel.clear()
	await process_frame
	ws = _erwachsene(3)
	var toter = ws[2]
	toter.tot = true
	toter.tot_seit = 10.0
	toter.ursache = "Alter"
	m.gestorben(toter)
	var toter_id: int = toter.id
	var helfer = ws[0]
	pruefe(helfer._pflege_starten([null, C.K_NICHTS, C.A_UMHER]) and helfer.pflege.typ == "bestatten", "a body in sight: burial task")
	pruefe(not ws[1]._pflege_waehlen().get("typ", "") == "bestatten", "only one creature carries the same body")
	var ok := false
	for i in 2400:
		helfer.triebe[C.HUNGER] = 0.2
		helfer.sim(0.05)
		if helfer.pflege.is_empty(): ok = true; break
		if i % 50 == 0: await process_frame
	await process_frame
	pruefe(ok and not is_instance_valid(toter) and m.graeber.size() == 1, "body carried to the graveyard and buried (%d graves)" % m.graeber.size())
	pruefe(absf(helfer.position.x - m.FRIEDHOF_X) < 60 and helfer.ebene == 0, "burial happened at the graveyard")
	pruefe(m.stammbaum.any(func(e): return e["id"] == toter_id and e["gestorben"] >= 0.0), "family tree keeps the dead creature")
	# fence against burrowers
	var tier = m.tiere[0]
	tier.versteckt = false
	tier.angst = 0.0
	tier.position = Vector2(m.ZAUN_X - 60, m.welt.boden_y(m.ZAUN_X - 60))
	m.zaun = 0.0
	var start: float = tier.position.x
	tier._gehe_zu(m.ZAUN_X + 200, 3.0, 80.0)
	pruefe(tier.position.x > m.ZAUN_X, "no fence: burrower crosses to the main island")
	tier.position.x = start
	m.zaun = 1.0
	for i in 20: tier._gehe_zu(m.ZAUN_X + 200, 0.2, 80.0)
	pruefe(tier.position.x < m.ZAUN_X, "intact fence blocks the burrower")
	m.zaun = 0.35
	m.vorratslager.wood = 0
	for i in 400:
		m.vorratslager.wood = 0
		m._sim(0.5)
	pruefe(not m.zaun_dicht(), "fence wears out over time (%.2f)" % m.zaun)
	m.zaun = 0.2
	m.vorratslager.wood = 4
	ws = m.alle_wesen.filter(func(x): return not x.tot)
	helfer = ws[0]
	helfer._beenden()
	helfer.ebene = 0
	helfer.position = Vector2(400, m.welt.boden_y(400))
	for x in m.moebel: if x.has_method("giessbar"): x.gegossen = true
	for x in m.moebel: if x.kat == C.K_VORRAT: x.vorrat = x.VORRAT_MAX
	for x in m.moebel: if x.kat == C.K_BECKEN: x.wasser = 1.0
	pruefe(helfer._pflege_starten([null, C.K_NICHTS, C.A_UMHER]) and helfer.pflege.typ == "zaun", "worn fence + timber: repair task")
	ok = false
	for i in 1200:
		helfer.triebe[C.HUNGER] = 0.2
		helfer.sim(0.05)
		if helfer.pflege.is_empty(): ok = true; break
		if i % 50 == 0: await process_frame
	pruefe(ok and absf(m.zaun - 0.7) < 0.01 and m.vorratslager.wood == 2, "repair uses 2 timber, fence 0.2 → 0.7 (%.2f)" % m.zaun)
	m.speicher_pfad = "user://gemeinschaft_test.sav"
	m.speichern_an = true
	m._speichern()
	m.graeber = []
	m.zaun = 0.0
	m._laden()
	pruefe(m.graeber.size() == 1 and absf(m.zaun - 0.7) < 0.01, "graves and fence are saved and loaded")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gemeinschaft_test.sav"))
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
