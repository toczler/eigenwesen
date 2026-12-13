extends SceneTree
## Regression checks for burrows, shaft physics, directed passes and delayed predators.
const C = preload("res://skripte/konst.gd")
var fehler := 0
func _init() -> void:
	_lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func _lauf() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m._neue_welt(27)
	m.grummel_naechster = 2000
	m._neue_welt(27)
	pruefe(m.grummel.is_empty() and m.grummel_naechster == 900, "new worlds reset the full predator grace period")
	pruefe(not m.welt.hoehlenaugen, "the cave has no eyes during the initial grace period")
	m.grummel_timer = 860
	m._hoehlenblick()
	pruefe(m.welt.hoehlenaugen and m.grummel.is_empty(), "cave eyes warn just before the first emergence")
	m.grummel_timer = 0
	m._hoehlenblick()
	var t = m.tiere[0]
	t.position.x = -1500
	t.hunger = 0.1
	for i in 270: t.sim(0.05)
	pruefe(m.welt.hoehlen.size() == 1 and m.welt.hoehlen[0].bau == 1, "well-fed burrowers dig a complete entrance")
	pruefe(t.versteckt and not t.treffer(t.position), "burrowers rest inside and cannot be clicked underground")
	var g = m._neuer_grummel()
	pruefe(not m.welt.hoehlenaugen, "cave eyes disappear when the Grummel leaves the cave")
	g.position = t.position
	g.ziel = t
	g.plan = "jagen"
	g.sim(0.05)
	pruefe(not t.tot and g.plan != "jagen", "shelter prevents capture")
	g.position.x += 500
	t.angst = 0
	t.hunger = 0.8
	t.sim(0.05)
	pruefe(not t.versteckt, "hungry animals emerge to forage")
	t.angst = 0
	g.plan = "jagen"
	g.ziel = t
	g.position = t.position
	g.sim(0.05)
	var x: float = g.position.x
	g.sim(0.5)
	pruefe(t.tot and g.fresszeit > 2 and g.position.x == x, "capture starts a stationary three-second feeding animation")
	for lx in m.welt.LEITERN:
		var ball = m._objekt(C.K_BALL, Vector2(lx, 0), 2)
		for i in 90: ball.sim(0.05)
		pruefe(ball.ebene == 0 and ball.position.y > m.welt.boden_y(lx, 1), "orbs fall through both floors at shaft %.0f" % lx)
	var ball = m._objekt(C.K_BALL, Vector2(1100, 0), 2)
	for i in 30: ball.sim(0.05)
	pruefe(ball.ebene == 2, "solid upper flooring still holds an orb")
	var w = m.alle_wesen[0]
	w.position = Vector2(1400, m.welt.boden_y(1400))
	w.ebene = 0
	ball.ebene = 0
	ball.position = Vector2(1100, 450)
	ball.getragen = true
	m.getragen = ball
	m.auswahl = w
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	m._unhandled_input(click)
	var v: Vector2 = ball.geschw
	var flug := 300.0 / 420.0
	var landung: Vector2 = ball.position + v * flug + Vector2(0, 450 * flug * flug)
	pruefe(landung.distance_to(w.position - Vector2(0, 24)) < 0.01 and w.ziel == ball and not ball.getragen, "directed toss reaches the creature and starts play")
	ball.getragen = true
	m.getragen = ball
	ball.position = Vector2(1100, 300)
	m._zuwerfen(w)
	pruefe(m.getragen == ball and ball.getragen, "cross-floor passes retain the orb and explain the floor restriction")
	ball.getragen = false
	m.getragen = null
	m.speicher_pfad = "user://test_interaktion.dat"
	m.speichern_an = true
	m._speichern()
	var hoehlen: Array = m.welt.hoehlen.duplicate(true)
	pruefe(m._laden() and m.welt.hoehlen == hoehlen and m.tiere[0].heim == -1500, "burrows and animal home positions survive save/load")
	m.speichern_an = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.speicher_pfad))
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
