extends Node2D
## A thing in the world: food, a birth sac, a ball or a nest. Falls, bounces and can be carried.

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")
const Nahrung = preload("res://skripte/nahrung.gd")
const Geburt = preload("res://skripte/geburt.gd")
const Hausobjekte = preload("res://skripte/hausobjekte.gd")

var kat := C.K_FRUCHT
var geschw := Vector2.ZERO
var getragen := false
var ebene := 0  # floor (see welt.gd)
var welt: Node2D  # provides boden_y(x), links, rechts
var phase := 0.0
var daten := {}  # birth sacs: genom, eltern, generation, brut (time developing); berries: beere, alter
var spiel: Node  # main.gd (berries rot: spiel.verrottet(o))

const VERROTTET := 420.0  # an uneaten berry rots after this many game seconds


func radius() -> float:
	match kat:
		C.K_BALL:
			return 16.0
		C.K_NEST:
			return 30.0
		C.K_PILZ:
			return 11.0
		C.K_EI:
			return 22.0
		C.K_KRAUT:
			return 12.0
	return 10.0


func sim(dt: float) -> void:
	phase += dt
	if getragen:
		return
	if daten.has("beere"):
		daten["alter"] += dt
		if daten["alter"] > VERROTTET and spiel:
			spiel.verrottet(self)
			return
	var boden: float = welt.boden_y(position.x, ebene) - radius()
	geschw.y += 900.0 * dt
	position += geschw * dt
	if position.y >= boden:
		position.y = boden
		if geschw.y > 120.0 and kat == C.K_BALL:
			geschw.y = -geschw.y * 0.55
		else:
			geschw.y = 0.0
		geschw.x *= pow(0.25 if kat != C.K_BALL else 0.6, dt)
		# roll down slopes a little
		if kat == C.K_BALL:
			var steig: float = welt.boden_y(position.x + 4.0, ebene) - welt.boden_y(position.x - 4.0, ebene)
			geschw.x += steig * 12.0 * dt
	if position.x < welt.wand_links(ebene) + radius():
		position.x = welt.wand_links(ebene) + radius()
		geschw.x = absf(geschw.x) * 0.5
	elif position.x > welt.wand_rechts(ebene) - radius():
		position.x = welt.wand_rechts(ebene) - radius()
		geschw.x = -absf(geschw.x) * 0.5
	if kat == C.K_BALL and absf(geschw.x) > 1.0:
		rotation += geschw.x * dt / radius()
	queue_redraw()


func _draw() -> void:
	match kat:
		C.K_KRAUT:
			Nahrung.kraut(self)
		C.K_EI:
			var reife: float = daten.get("brut", 0.0) / 120.0
			var f: Color = daten["genom"].farbe() if daten.has("genom") else Color("b2a089")
			Geburt.zeichnen(self, reife, f, phase)
		C.K_FRUCHT:
			if daten.has("beere"):
				var welk := clampf((float(daten.get("alter", 0.0)) - VERROTTET * 0.7) / (VERROTTET * 0.3), 0.0, 1.0)
				Nahrung.beeren(self, Vector2.ZERO, welk)
			else:
				Nahrung.frucht(self)
		C.K_PILZ:
			Nahrung.pilz(self)
		C.K_BALL:
			Hausobjekte.kugel(self)
		C.K_NEST:
			Hausobjekte.ruhestatt(self)
