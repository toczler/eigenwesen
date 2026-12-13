extends SceneTree
## Breeding cap counts only the young/unborn; a missing sex is refilled by the next child.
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
	m._neue_welt(12)
	await process_frame
	var vorlage = m.alle_wesen[0].genom
	while m.lebende() < 8:
		m._neues_wesen(vorlage.kopie() if vorlage.has_method("kopie") else vorlage, [-1, -1], 2, 900.0 + m.lebende() * 40)
	for w in m.alle_wesen: w.alter = w.ERWACHSEN_AB + 10
	pruefe(m.platz_frei(), "eight adults (seed 12 cohort) no longer block births")
	var n := 0
	for w in m.alle_wesen:
		if n < 4: w.alter = 100; n += 1
	pruefe(not m.platz_frei(), "four young at once: nursery full")
	for w in m.alle_wesen: w.alter = w.ERWACHSEN_AB + 10
	while m.lebende() < 12:
		m._neues_wesen(vorlage, [-1, -1], 2, 1500.0)
	for w in m.alle_wesen: w.alter = w.ERWACHSEN_AB + 10
	pruefe(not m.platz_frei(), "hard total of 12 still holds")
	# birth spacing: a full island waits longer between conceptions than a small one
	m.zeit = 10000.0
	m.letzte_empfaengnis = 10000.0 - 400.0
	for w in m.alle_wesen.slice(4): m.alle_wesen.erase(w); w.queue_free()
	await process_frame
	for w in m.alle_wesen: w.alter = w.ERWACHSEN_AB + 10
	pruefe(m.empfaengnis_erlaubt(), "4 alive: 400 s after the last conception a new one is allowed")
	while m.lebende() < 10:
		m._neues_wesen(vorlage, [-1, -1], 2, 1500.0)
	for w in m.alle_wesen: w.alter = w.ERWACHSEN_AB + 10
	pruefe(not m.empfaengnis_erlaubt(), "10 alive: 400 s is too soon (needs 750 s)")
	m.letzte_empfaengnis = 10000.0 - 760.0
	pruefe(m.empfaengnis_erlaubt(), "10 alive: after 760 s allowed again")
	# sex balance
	for w in m.alle_wesen.slice(3): m.alle_wesen.erase(w); w.queue_free()
	await process_frame
	for w in m.alle_wesen: w.genom.gene["geschlecht"] = 0.0
	var mann := 0
	for i in 20:
		var g = m.Genom.kreuzen(m.alle_wesen[0].genom, m.alle_wesen[1].genom, m.rng)
		m._geschlecht_ausgleich(g)
		if not g.weiblich(): mann += 1
	pruefe(mann == 20, "only females left: every new child is male")
	var gemischt := 0
	for i in 40:
		var g = m.Genom.kreuzen(m.alle_wesen[0].genom, m.alle_wesen[1].genom, m.rng)
		m.alle_wesen[0].genom.gene["geschlecht"] = 1.0
		m._geschlecht_ausgleich(g)
		if g.weiblich(): gemischt += 1
	pruefe(gemischt > 5 and gemischt < 35, "balanced enough (1 diff): sex stays random")
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
