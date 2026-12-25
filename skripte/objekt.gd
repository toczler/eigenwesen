extends Node2D
## A thing in the world: food, a birth sac, a ball or a nest. Falls, bounces and can be carried.

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")
const Nahrung = preload("res://skripte/nahrung.gd")
const Geburt = preload("res://skripte/geburt.gd")
const Hausobjekte = preload("res://skripte/hausobjekte.gd")
const Bienen = preload("res://skripte/bienen.gd")
const Klang = preload("res://skripte/klang.gd")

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
	geschw.y += 900.0 * dt
	position += geschw * dt
	if kat == C.K_BALL and ebene > 0 and welt.schacht_offen(position.x, radius()) and position.y >= welt.boden_y(position.x, ebene) - radius() - 1:
		ebene -= 1
	var boden: float = welt.boden_y(position.x, ebene) - radius()
	if position.y >= boden:
		position.y = boden
		if geschw.y > 120.0 and kat == C.K_BALL:
			# the sound ball rings in the scale of the songs, louder the harder it lands
			Klang.ton("kugel", position, pow(2.0, Klang.halbtoene(randi_range(0, 7)) / 12.0) * Klang.D4 / 440.0 * 2.0, clampf(geschw.y / 500.0, 0.15, 0.8))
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
	S.neu_zeichnen(self)  # 13.12.2026 frame rate: no _draw far off screen


func _process(_delta: float) -> void:
	S.nachholen(self)


func _draw() -> void:
	if getragen and spiel != null:
		for w in spiel.alle_wesen:
			if w.korb.has(self): return
	match kat:
		C.K_KRAUT:
			Nahrung.kraut(self)
		C.K_EI:
			var reife: float = daten.get("brut", 0.0) / 120.0
			var f: Color = daten["genom"].farbe() if daten.has("genom") else Color("b2a089")
			Geburt.zeichnen(self, reife, f, phase)
		C.K_FRUCHT:
			if daten.has("honig"):
				Bienen.wabe(self)
			elif daten.has("beere"):
				var welk := clampf((float(daten.get("alter", 0.0)) - VERROTTET * 0.7) / (VERROTTET * 0.3), 0.0, 1.0)
				Nahrung.beeren(self, Vector2.ZERO, welk)
			else:
				Nahrung.frucht(self)
		C.K_PILZ:
			Nahrung.pilz(self)
		C.K_BALL:
			Hausobjekte.kugel(self)
		C.K_NEST:
			draw_set_transform(Vector2(0, radius()))
			welt.sockel(self, position + Vector2(0, radius()), 36.0, ebene)
			draw_set_transform(Vector2.ZERO)
			Hausobjekte.ruhestatt(self)
			if float(daten.get("polster", 0)) > 0:
				draw_rect(Rect2(-18, 8, 24, 6), Color("a98476"))
				for x in [-12, -4, 4]: draw_line(Vector2(x, 8), Vector2(x, 14), S.UMRISS, 1, true)
