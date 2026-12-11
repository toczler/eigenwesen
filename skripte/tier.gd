extends Node2D
## A burrower: a small animal of the grove. It eats fruit and berries, carries their seeds away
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
	var h := absf(sin(hupf)) * 2.5
	draw_colored_polygon(_oval(Vector2(0, 0), Vector2(17, 3) * jung), Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2(0, -h), 0.0, Vector2(blick * jung, jung))
	var f := farbe.lerp(Color("766257"), 0.78).darkened(0.12)
	# A low, blind digging mammal: folded hide, blunt snout, broad foreclaws.
	_form(PackedVector2Array([Vector2(-20, -2), Vector2(-21, -12), Vector2(-14, -23), Vector2(-3, -27), Vector2(9, -23), Vector2(16, -14), Vector2(24, -10), Vector2(23, -5), Vector2(10, -2)]), f, 2)
	_form(_oval(Vector2(-11, -9), Vector2(9, 7)), f.darkened(0.18), 1.5)
	for i in 4:
		var x := -14.0 + i * 7
		draw_line(Vector2(x, -19 - sin(i) * 4), Vector2(x - 3, -8), f.darkened(0.32), 1.5)
	draw_line(Vector2(14, -13), Vector2(19, -12), S.UMRISS, 2)
	draw_circle(Vector2(24, -8), 2.5, S.UMRISS)
	var pas := sin(hupf * 2) * 3
	draw_line(Vector2(7, -9), Vector2(10 + pas, -1), f.darkened(0.3), 5)
	for i in 3:
		draw_line(Vector2(8 + i * 3 + pas, -2), Vector2(11 + i * 3 + pas, 1), Color("b7a58a"), 2)
	draw_line(Vector2(-15, -3), Vector2(-10 - pas, 0), f.darkened(0.3), 4)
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
