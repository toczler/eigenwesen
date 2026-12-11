extends Node2D
## A berry bush: sprouts from a seed, grows, drops berries, gets old and withers.
## Berries that nobody eats rot and may become new bushes; hoppers carry seeds further.

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")
const Nahrung = preload("res://skripte/nahrung.gd")

const WACHSEN := 240.0  # game seconds until fully grown
const WELKEN := 60.0

var spiel: Node  # main.gd: objekte, beere(x), welt
var alter := 0.0
var lebensdauer := 4000.0
var frucht_timer := 0.0
var naechste := 60.0  # seconds until the next berry
var welk := false  # main removes it when true


func gross() -> float:
	return clampf(alter / WACHSEN, 0.15, 1.0)


func reif() -> bool:
	return alter >= WACHSEN and alter < lebensdauer


func sim(dt: float) -> void:
	alter += dt
	if alter > lebensdauer + WELKEN:
		welk = true
		return
	if not reif():
		return
	frucht_timer += dt
	if frucht_timer >= naechste:
		frucht_timer = 0.0
		naechste = spiel.rng.randf_range(50.0, 85.0)
		var nah := 0
		for o in spiel.objekte:
			if o.kat == C.K_FRUCHT and absf(o.position.x - position.x) < 70.0:
				nah += 1
		if nah < 2:
			spiel.beere(position + Vector2(spiel.rng.randf_range(-18, 18), -30.0 * gross()))
	queue_redraw()


func speichern() -> Array:
	return [position.x, alter, lebensdauer, frucht_timer, naechste]


func laden(d: Array) -> void:
	position.x = d[0]
	alter = d[1]
	lebensdauer = d[2]
	frucht_timer = d[3]
	naechste = d[4]


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	var g := gross()
	var welkt := clampf((alter - lebensdauer) / WELKEN, 0.0, 1.0)
	var laub := S.LAUB[2].lerp(Color("6b5a4a"), welkt)
	var dunkel := S.LAUB[0].lerp(Color("4a3d33"), welkt)
	draw_line(Vector2(0, 2), Vector2(0, -14 * g), C.UMRISS, 5.0)
	draw_line(Vector2(0, 2), Vector2(0, -14 * g), S.STAMM, 3.0)
	var blaetter := [[Vector2(-14, -22), 15.0], [Vector2(13, -24), 14.0], [Vector2(0, -36), 17.0], [Vector2(0, -16), 13.0]]
	for b in blaetter:
		var p: Vector2 = b[0] * g
		var r: float = b[1] * g
		var leaf := PackedVector2Array([p + Vector2(-r, r * 0.4), p + Vector2(-r * 0.6, -r * 0.5), p + Vector2(0, -r), p + Vector2(r, -r * 0.4), p + Vector2(r * 0.6, r * 0.6)])
		draw_colored_polygon(leaf, dunkel)
		draw_polyline(leaf + PackedVector2Array([leaf[0]]), C.UMRISS, 2.0)
		draw_line(p + Vector2(-r * 0.6, -r * 0.5), p + Vector2(0, -r), laub, 3.0)
	if reif() and welkt == 0.0:
		# small berries hanging in the leaves, more as the next drop comes closer
		var n := int(frucht_timer / naechste * 4.0)
		for i in n:
			var p: Vector2 = [Vector2(-10, -18), Vector2(9, -28), Vector2(-3, -40), Vector2(14, -14)][i] * g
			Nahrung.beeren(self, p, 0.0, 0.4 * g)
