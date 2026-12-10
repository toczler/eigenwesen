extends Node2D
## The Grummel: a grumpy rival that comes out of the cave, steals fruit, hits creatures and
## spreads the sniffles. It does not learn. Three slaps from the player chase it away.

const C = preload("res://skripte/konst.gd")

const TEMPO := 85.0
const BLEIBT := 600.0  # game seconds until it goes home by itself

var spiel: Node
var rng := RandomNumberGenerator.new()
var zeit := 0.0
var schlaege := 0
var flieht := false
var ziel: Node2D = null
var ziel_x := 0.0
var plan := "umher"  # umher, frucht, aergern, jagen
var plan_zeit := 0.0
var blick := -1.0
var schritt := 0.0
var wut := 0.0  # shows teeth after hitting / being slapped
var ruhe := 0.0  # after a hit it leaves the creatures alone for a while
var satt := 0.0  # after eating it leaves the fruit alone for a while
var effekte: Array = []
var weg := false  # reached the cave while fleeing: main removes it


func sim(dt: float) -> void:
	zeit += dt
	plan_zeit += dt
	wut = move_toward(wut, 0.0, dt * 0.5)
	ruhe = maxf(0.0, ruhe - dt)
	satt = maxf(0.0, satt - dt)
	for e in effekte:
		e[2] += dt
	effekte = effekte.filter(func(e): return e[2] < 1.5)
	if zeit > BLEIBT:
		flieht = true
	if flieht:
		if _gehe_zu(spiel.welt.HOEHLE_X, dt, 2.0):
			weg = true
		position.y = spiel.welt.boden_y(position.x)
		return
	if ziel != null and not is_instance_valid(ziel):
		ziel = null
	match plan:
		"frucht":
			if ziel == null or ziel.getragen:
				_neuer_plan()
			elif _gehe_zu(ziel.position.x, dt):
				if plan_zeit > 1.5:
					spiel.entfernen(ziel)
					_effekt("mampf")
					satt = 45.0
					_neuer_plan()
			else:
				plan_zeit = 0.0
		"jagen":
			if ziel == null or ziel.tot or plan_zeit > 14.0:
				_neuer_plan()
			elif _gehe_zu(ziel.position.x, dt, 1.3):
				ziel.tot = true  # caught a hopper
				_effekt("mampf")
				satt = 60.0
				_neuer_plan()
		"aergern":
			if ziel == null or ziel.tot or plan_zeit > 15.0 or spiel.welt.im_haus(ziel.position.x) or ziel.ebene > 0:
				_neuer_plan()
			elif _gehe_zu(ziel.position.x, dt):
				ziel.geschlagen(self)
				wut = 1.0
				ruhe = 30.0
				_neuer_plan()
		_:
			if _gehe_zu(ziel_x, dt) or plan_zeit > 6.0:
				_neuer_plan()
	position.y = spiel.welt.boden_y(position.x)


func _neuer_plan() -> void:
	plan_zeit = 0.0
	ziel = null
	var r := rng.randf()
	if r < 0.2 and satt <= 0.0:
		for t in spiel.tiere:
			if not t.tot and absf(t.position.x - position.x) < 500.0:
				ziel = t
				plan = "jagen"
				return
	if r < 0.35 and satt <= 0.0:
		for o in spiel.objekte:
			if o.kat == C.K_FRUCHT and not o.getragen and o.ebene == 0 and absf(o.position.x - position.x) < 700.0:
				if ziel == null or absf(o.position.x - position.x) < absf(ziel.position.x - position.x):
					ziel = o
		if ziel:
			plan = "frucht"
			return
	if r < 0.65 and ruhe <= 0.0:
		var opfer: Array = spiel.alle_wesen.filter(func(w): return not w.tot and w.ebene == 0 and absf(w.position.x - position.x) < 600.0 and not spiel.welt.im_haus(w.position.x))
		if not opfer.is_empty():
			ziel = opfer[rng.randi() % opfer.size()]
			plan = "aergern"
			return
	plan = "umher"
	ziel_x = clampf(position.x + rng.randf_range(-350, 350), spiel.welt.links + 30, spiel.welt.rechts - 30)


func _gehe_zu(x: float, dt: float, faktor := 1.0) -> bool:
	var dx := x - position.x
	if absf(dx) < 24.0:
		return true
	blick = signf(dx)
	position.x += signf(dx) * minf(absf(dx), TEMPO * faktor * dt)
	schritt += dt * 11.0 * faktor
	return false


## The player slaps it (right click).
func klapsen() -> void:
	schlaege += 1
	wut = 1.0
	_effekt("au")
	if schlaege >= 3:
		flieht = true


func treffer(p: Vector2) -> bool:
	return p.distance_to(position + Vector2(0, -34)) < 40.0


func _effekt(art: String) -> void:
	effekte.append([art, Vector2(rng.randf_range(-8, 8), -85), 0.0])


func speichern() -> Dictionary:
	return {"x": position.x, "zeit": zeit, "schlaege": schlaege, "flieht": flieht}


func laden(d: Dictionary) -> void:
	position.x = d["x"]
	zeit = d["zeit"]
	schlaege = d["schlaege"]
	flieht = d["flieht"]


# ---------------------------------------------------------------- drawing

func _process(_delta: float) -> void:
	queue_redraw()


func _form(p: PackedVector2Array, f: Color, dicke := 3.0) -> void:
	draw_colored_polygon(p, f)
	var q := p.duplicate()
	q.append(p[0])
	draw_polyline(q, C.UMRISS, dicke)


func _draw() -> void:
	var hops := absf(sin(schritt)) * 3.0
	var s := 1.25
	draw_colored_polygon(_kreis(Vector2.ZERO, Vector2(32, 6)), Color(0, 0, 0, 0.16))
	draw_set_transform(Vector2(0, -hops), 0.0, Vector2(blick * s, s))
	var haut := Color("3d2f4a")
	var dunkel := Color("281e33")
	var fuss := sin(schritt) * 5.0
	_form(_kreis(Vector2(-9 + fuss, -3), Vector2(8, 4.5)), dunkel)
	# thin tail with a spike
	draw_line(Vector2(-22, -18), Vector2(-36, -26), C.UMRISS, 5.0)
	draw_line(Vector2(-22, -18), Vector2(-36, -26), dunkel, 2.5)
	_form(PackedVector2Array([Vector2(-34, -31), Vector2(-44, -27), Vector2(-35, -21)]), Color("c9475b"), 2.0)
	# spiky body
	var koerper := PackedVector2Array()
	for i in 22:
		var a := TAU * i / 22.0
		var r := 24.0 if i % 2 == 0 else 19.0
		if sin(a) > 0.3:
			r = 21.0  # smooth belly
		koerper.append(Vector2(0, -26) + Vector2(cos(a) * r, sin(a) * r * 0.95))
	_form(koerper, haut)
	draw_colored_polygon(_kreis(Vector2(6, -16), Vector2(11, 8)), Color("54425f"))
	# horns
	_form(PackedVector2Array([Vector2(-8, -44), Vector2(-14, -58), Vector2(-2, -46)]), Color("e8dcc0"), 2.0)
	_form(PackedVector2Array([Vector2(6, -46), Vector2(10, -60), Vector2(14, -43)]), Color("e8dcc0"), 2.0)
	_form(_kreis(Vector2(10 - fuss, -3), Vector2(8, 4.5)), dunkel)
	# angry eyes
	for o in [Vector2(3, -30), Vector2(15, -29)]:
		for i in 3:
			draw_circle(o, 5.0 * (1.0 + i * 0.6), Color(1.0, 0.25, 0.2, 0.16 - i * 0.045))
		draw_circle(o, 5.0, C.UMRISS)
		draw_rect(Rect2(o - Vector2(2.5, 2), Vector2(5, 4)), Color("ff4a3d"))
		draw_rect(Rect2(o - Vector2(2.5, 2), Vector2(2, 2)), Color("ffd0c0"))
	draw_line(Vector2(-3, -38), Vector2(7, -35), C.UMRISS, 3.0)
	draw_line(Vector2(21, -37), Vector2(12, -34), C.UMRISS, 3.0)
	# grin with teeth
	var mund := Vector2(11, -20)
	if wut > 0.3:
		_form(PackedVector2Array([mund + Vector2(-7, -2), mund + Vector2(7, -2), mund + Vector2(5, 4), mund + Vector2(-5, 4)]), C.UMRISS, 1.0)
		for i in 3:
			draw_colored_polygon(PackedVector2Array([mund + Vector2(-5 + i * 4, -2), mund + Vector2(-3 + i * 4, -2), mund + Vector2(-4 + i * 4, 1)]), Color.WHITE)
	else:
		draw_polyline(PackedVector2Array([mund + Vector2(-6, -1), mund + Vector2(-2, 1), mund + Vector2(2, -1), mund + Vector2(6, 1)]), C.UMRISS, 2.5)
	draw_set_transform(Vector2.ZERO)
	for e in effekte:
		var p: Vector2 = e[1] + Vector2(0, -e[2] * 30.0)
		var a: float = 1.0 - e[2] / 1.5
		if e[0] == "au":
			var pts := PackedVector2Array()
			for i in 10:
				var r := 12.0 if i % 2 == 0 else 5.0
				var w := -PI / 2 + TAU * i / 10.0
				pts.append(p + Vector2(cos(w), sin(w)) * r)
			draw_colored_polygon(pts, Color(1, 0.85, 0.2, a))
		else:
			draw_string_outline(ThemeDB.fallback_font, p, tr(e[0]), HORIZONTAL_ALIGNMENT_CENTER, -1, 16, 4, Color(C.UMRISS, a))
			draw_string(ThemeDB.fallback_font, p, tr(e[0]), HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color("efe6d8", a))


func _kreis(m: Vector2, r: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		p.append(m + Vector2(cos(a) * r.x, sin(a) * r.y))
	return p
