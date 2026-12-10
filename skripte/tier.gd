extends Node2D
## A hopper: a small animal of the grove. It eats fruit and berries, carries their seeds away
## (new bushes grow where it drops them), has young when well fed and dies of age or hunger.
## Creatures can play with it or cuddle it; the Grummel hunts it.

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")

const TEMPO := 55.0
const FLUCHT := 130.0

var spiel: Node  # main.gd: objekte, entfernen(o), samen(x), tier_geboren(x), welt, rng
var alter := 0.0
var lebensdauer := 2400.0
var hunger := 0.2
var hungern := 0.0  # time spent starving
var mahlzeiten := 0
var samen := -1.0  # seconds until it drops a seed (< 0: none)
var angst := 0.0  # fleeing time left
var angst_von := 0.0
var zahm := 0.0  # being cuddled: stays put
var tot := false
var ziel: Node2D = null
var ziel_x := 0.0
var plan_zeit := 0.0
var blick := 1.0
var hupf := 0.0  # hop phase
var farbe := Color("e8c15a")


func sim(dt: float) -> void:
	alter += dt
	plan_zeit += dt
	hunger = minf(1.0, hunger + dt * 0.0025)
	angst = maxf(0.0, angst - dt)
	zahm = maxf(0.0, zahm - dt)
	if hunger >= 1.0:
		hungern += dt
	else:
		hungern = 0.0
	if alter > lebensdauer or hungern > 150.0:
		tot = true
		return
	if samen >= 0.0:
		samen -= dt
		if samen < 0.0:
			spiel.samen(position.x)
	for g in spiel.grummel:
		if not g.flieht and absf(g.position.x - position.x) < 120.0:
			erschrecken(g.position.x)
	if ziel != null and (not is_instance_valid(ziel) or ziel.getragen):
		ziel = null
	if zahm > 0.0:
		hupf = 0.0
	elif angst > 0.0:
		_gehe_zu(position.x + signf(position.x - angst_von + 0.01) * 100.0, dt, FLUCHT)
	elif ziel != null:
		if _gehe_zu(ziel.position.x, dt, TEMPO):
			hunger = maxf(0.0, hunger - (0.5 if ziel.daten.get("beere", false) else 0.7))
			mahlzeiten += 1
			samen = spiel.rng.randf_range(40.0, 90.0)
			spiel.entfernen(ziel)
			ziel = null
			if mahlzeiten >= 4 and alter > 600.0:
				mahlzeiten = 0
				spiel.tier_geboren(self)
	else:
		if hunger > 0.35:
			_futter_suchen()
		if ziel == null and (_gehe_zu(ziel_x, dt, TEMPO * 0.6) or plan_zeit > 8.0):
			plan_zeit = 0.0
			ziel_x = clampf(position.x + spiel.rng.randf_range(-220, 220), spiel.welt.links + 20, spiel.welt.rechts - 20)
	position.y = spiel.welt.boden_y(position.x)


func _futter_suchen() -> void:
	var beste := 450.0
	for o in spiel.objekte:
		if o.kat == C.K_FRUCHT and not o.getragen and o.ebene == 0 and absf(o.position.x - position.x) < beste:
			beste = absf(o.position.x - position.x)
			ziel = o


func _gehe_zu(x: float, dt: float, tempo: float) -> bool:
	x = clampf(x, spiel.welt.links + 20, spiel.welt.rechts - 20)
	var dx := x - position.x
	if absf(dx) < 8.0:
		return true
	blick = signf(dx)
	position.x += signf(dx) * minf(absf(dx), tempo * dt)
	hupf += dt * tempo / 18.0
	return false


## Something big comes too close: hop away from x.
func erschrecken(x: float) -> void:
	if zahm > 0.0:
		return
	angst = 2.5
	angst_von = x


func kuscheln() -> void:
	zahm = 1.0
	angst = 0.0


func treffer(p: Vector2) -> bool:
	return p.distance_to(position + Vector2(0, -10)) < 18.0


func speichern() -> Array:
	return [position.x, alter, lebensdauer, hunger, mahlzeiten, samen]


func laden(d: Array) -> void:
	position.x = d[0]
	alter = d[1]
	lebensdauer = d[2]
	hunger = d[3]
	mahlzeiten = d[4]
	samen = d[5]


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var jung := clampf(alter / 300.0, 0.6, 1.0)
	var h := absf(sin(hupf)) * 9.0
	draw_colored_polygon(_oval(Vector2(0, 0), Vector2(10, 3) * jung), Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2(0, -h), 0.0, Vector2(blick * jung, jung))
	var f := farbe.lerp(Color("8a7f6a"), clampf((alter - lebensdauer * 0.8) / (lebensdauer * 0.2), 0.0, 0.6))
	# long ears, round body, big hind foot
	for o in [[Vector2(-2, -20), -0.5], [Vector2(3, -21), -0.15]]:
		var ohr := _oval(Vector2.ZERO, Vector2(3, 9))
		for i in ohr.size():
			ohr[i] = o[0] + ohr[i].rotated(o[1]) + Vector2(0, -6).rotated(o[1])
		_form(ohr, f.darkened(0.15))
	_form(_oval(Vector2(-6, -2), Vector2(7, 3.5)), f.darkened(0.25))
	_form(_oval(Vector2(0, -10), Vector2(11, 9)), f)
	draw_colored_polygon(_oval(Vector2(2, -7), Vector2(6, 4)), f.lightened(0.3))
	_form(_oval(Vector2(-11, -12), Vector2(3, 3)), Color("fff1d0"), 2.0)  # tail
	draw_circle(Vector2(6, -13), 2.6, C.UMRISS)
	draw_circle(Vector2(6.8, -13.8), 0.9, Color.WHITE)
	draw_circle(Vector2(10.5, -9.5), 1.5, Color("ff8fa3"))
	if hunger > 0.8:
		draw_line(Vector2(3, -17), Vector2(8, -16), C.UMRISS, 1.5)  # worried brow
	draw_set_transform(Vector2.ZERO)


func _form(p: PackedVector2Array, f: Color, dicke := 2.5) -> void:
	draw_colored_polygon(p, f)
	var q := p.duplicate()
	q.append(p[0])
	draw_polyline(q, C.UMRISS, dicke)


func _oval(m: Vector2, r: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		p.append(m + Vector2(cos(a) * r.x, sin(a) * r.y))
	return p
