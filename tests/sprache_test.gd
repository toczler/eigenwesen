extends SceneTree
## Headless test: words, commands and passing words on; the sniffles, the healing herb and the Grummel.
## Run: godot --headless --path . -s tests/sprache_test.gd -- --keinspeichern

const C = preload("res://skripte/konst.gd")

var fehler := 0


func _init() -> void:
	_lauf.call_deferred()


func _pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok:
		fehler += 1


func _welt(saat: int):
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.speichern_an = false
	main._neue_welt(saat)
	for i in int(1900.0 / main.SCHRITT):  # grow up first
		main._sim(main.SCHRITT)
	return main


func _lauf() -> void:
	# --- teaching a noun by pointing at the ball
	var main = _welt(1)
	var w = main.auswahl
	var ball = main.objekte.filter(func(o): return o.kat == C.K_BALL)[0]
	w._beenden()
	w.position.x = ball.position.x + 60.0  # words reach only creatures nearby (and awake)
	main.hand_pos = ball.position
	main.hand_zuletzt = main.zeit
	main.sagen("Ball")
	main.sagen("ball")
	_pruefe(w.nomen.get("ball", [-1, 0])[0] == C.K_BALL and w.nomen["ball"][1] >= w.WORT_SICHER, "noun learned by pointing: %s" % str(w.nomen))
	# --- a verb: say a new word while it plays
	w.lernen_verb("spielen", C.A_SPIELEN, 0.7)
	_pruefe(w.woerter() == 2, "knows 2 words (%d)" % w.woerter())
	# --- commands are obeyed (calm creature) in most tries
	var befolgt := 0
	for versuch in 20:
		for t in C.TRIEBE:
			w.triebe[t] = 0.15
		w.befehlen("ball spielen")
		w._beenden()
		w._entscheiden()
		if w.ziel_kat == C.K_BALL and w.aktion == C.A_SPIELEN:
			befolgt += 1
		w._beenden()
	_pruefe(befolgt >= 14, "obeys 'ball spielen' %d/20" % befolgt)
	_pruefe(not w.befehlen("xyz"), "unknown command is not understood")
	# --- creatures pass words on when they speak
	var andere = main.alle_wesen.filter(func(o): return o != w and not o.tot)[0]
	andere.position.x = w.position.x + 50.0
	var vorher: float = andere.nomen.get("ball", [C.K_BALL, 0.0])[1]
	for i in 10:
		w.ziel_kat = C.K_BALL
		w.aktion = C.A_SPIELEN
		w._sprechen()
	w.aktion = -1
	_pruefe(andere.nomen.get("ball", [C.K_BALL, 0.0])[1] > vorher, "the other creature picked up 'ball' (%.2f -> %.2f)" % [vorher, andere.nomen.get("ball", [0, 0.0])[1]])
	main.free()

	# --- the sniffles spread, the herb cures
	main = _welt(2)
	var a = main.alle_wesen[0]
	var b = main.alle_wesen[1]
	b.position.x = a.position.x + 40.0
	b.ebene = a.ebene
	for x in [a, b]:  # start healthy, without immunity or antibodies
		x.krank = 0.0
		x.immun = 0.0
		x.stoffe[C.ABWEHR] = 0.0
	a.anstecken()
	_pruefe(a.krank > 0.0, "infected")
	var angesteckt := false
	for i in int(60.0 / main.SCHRITT):
		b.position.x = a.position.x + 40.0
		a.niesen = 9.0 if i % 40 == 0 else a.niesen
		main._sim(main.SCHRITT)
		if b.krank > 0.0:
			angesteckt = true
	_pruefe(angesteckt, "sneezing infects a creature close by")
	var kraut = main._objekt(C.K_KRAUT, Vector2(a.position.x + 5.0, 0))
	a._beenden()
	a.ziel = kraut
	a.ziel_kat = C.K_KRAUT
	a.aktion = C.A_ESSEN
	a.am_ziel = true
	a.angekommen = true
	a.triebe_vorher = a.triebe.duplicate()
	a.aktion_zeit = 2.0
	a._ausfuehren(main.SCHRITT)
	_pruefe(a.krank == 0.0 and a.immun > 0.0, "the herb cures and gives immunity")
	a.anstecken()
	_pruefe(a.krank == 0.0, "immune creatures do not catch it again")

	# --- the Grummel: three slaps chase it away, then it leaves
	var g = main._neuer_grummel()
	for i in 3:
		g.klapsen()
	_pruefe(g.flieht, "three slaps make the Grummel flee")
	for i in int(120.0 / main.SCHRITT):
		main._sim(main.SCHRITT)
	_pruefe(main.grummel.is_empty(), "the Grummel went back into its cave")
	main.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
