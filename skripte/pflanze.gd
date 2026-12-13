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
	# 13.12.2026 frame rate: a bush drawing costs about 2 ms; redraw only when it looks different
	var bild := _bild()
	if bild != _gezeichnet:
		_gezeichnet = bild
		S.neu_zeichnen(self)


var _gezeichnet := Vector4i(-1, -1, -1, -1)

## What the drawing depends on, in steps finer than the eye can tell apart.
func _bild() -> Vector4i:
	var welkt := clampf((alter - lebensdauer) / WELKEN, 0.0, 1.0)
	var beeren := int(frucht_timer / naechste * 4.0) if reif() and welkt == 0.0 else -1
	return Vector4i(int(gross() * 200.0), int(welkt * 100.0), beeren, 0)


func _process(_delta: float) -> void:
	S.nachholen(self)


func speichern() -> Array:
	return [position.x, alter, lebensdauer, frucht_timer, naechste]


func laden(d: Array) -> void:
	position.x = d[0]
	alter = d[1]
	lebensdauer = d[2]
	frucht_timer = d[3]
	naechste = d[4]
	queue_redraw()


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	var g := gross()
	var welkt := clampf((alter - lebensdauer) / WELKEN, 0.0, 1.0)
	var laub := S.LAUB[2].lerp(Color("6b5a4a"), welkt)
	var dunkel := S.LAUB[0].lerp(Color("4a3d33"), welkt)
	# 13.12.2026: tapered trunk with a root flare set into the turf, sepia pen like everything else
	# (was a straight stub with a near-black outline that stopped flat at the ground)
	var stamm := S.kurve(PackedVector2Array([Vector2(-5.5 * g, 3), Vector2(-2.4 * g, -2 * g), Vector2(-1.8 * g, -16 * g),
		Vector2(1.8 * g, -16 * g), Vector2(2.4 * g, -2 * g), Vector2(5.5 * g, 3)]), 2)
	draw_colored_polygon(stamm, S.STAMM)
	S.feder(self, stamm, S.UMRISS, 1.0, true)
	var blaetter := [[Vector2(-14, -22), 15.0], [Vector2(13, -24), 14.0], [Vector2(0, -36), 17.0], [Vector2(0, -16), 13.0]]
	for b in blaetter:
		var p: Vector2 = b[0] * g
		var r: float = b[1] * g
		S.laub(self,p,Vector2(r,r*0.8),dunkel.lerp(laub,0.18),b[0].x)
	if reif() and welkt == 0.0:
		# small berries hanging in the leaves, more as the next drop comes closer
		var n := int(frucht_timer / naechste * 4.0)
		for i in n:
			var p: Vector2 = [Vector2(-10, -18), Vector2(9, -28), Vector2(-3, -40), Vector2(14, -14)][i] * g
			Nahrung.beeren(self, p, 0.0, 0.4 * g)
