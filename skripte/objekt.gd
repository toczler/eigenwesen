extends Node2D
## A thing in the world: fruit, mushroom, ball or nest. Falls, bounces and can be carried.

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")

var kat := C.K_FRUCHT
var geschw := Vector2.ZERO
var getragen := false
var ebene := 0  # floor (see welt.gd)
var welt: Node2D  # provides boden_y(x), links, rechts
var phase := 0.0
var daten := {}  # eggs: genom, eltern, generation, brut (time incubated); berries: beere, alter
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
			return 13.0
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
			# healing herb: three leaves and a blue flower
			draw_line(Vector2(0, 12), Vector2(0, -8), C.UMRISS, 4.0)
			draw_line(Vector2(0, 12), Vector2(0, -8), S.GRAS_DUNKEL, 2.0)
			for b in [[Vector2(-7, 4), -0.7], [Vector2(7, 2), 0.7], [Vector2(-5, -4), -0.4]]:
				var blatt := PackedVector2Array()
				for i in 12:
					var a := TAU * i / 12.0
					blatt.append(b[0] + Vector2(cos(a) * 7.0, sin(a) * 3.5).rotated(b[1]))
				draw_colored_polygon(blatt, S.GRAS_HELL)
				blatt.append(blatt[0])
				draw_polyline(blatt, C.UMRISS, 2.0)
			S.glimmen(self, Vector2(0, -11), 8.0, Color("6fd3ff"))
			for i in 5:
				draw_circle(Vector2(0, -11) + Vector2(0, -4).rotated(TAU * i / 5.0), 3.6, C.UMRISS)
			for i in 5:
				draw_circle(Vector2(0, -11) + Vector2(0, -4).rotated(TAU * i / 5.0), 2.6, Color("6fd3ff"))
			draw_circle(Vector2(0, -11), 2.2, Color("fff4c2"))
		C.K_EI:
			var brut: float = daten.get("brut", 0.0) / 120.0
			var wackeln := sin(phase * 14.0) * 0.12 * brut if brut > 0.6 else 0.0
			draw_set_transform(Vector2(0, 0), wackeln)
			var ei := PackedVector2Array()
			for i in 20:
				var a := TAU * i / 20.0
				ei.append(Vector2(cos(a) * 11.0, sin(a) * (14.0 if sin(a) < 0 else 11.0)))
			var f: Color = daten["genom"].farbe() if daten.has("genom") else Color.WHITE
			if brut > 0.6:
				S.glimmen(self, Vector2.ZERO, 12.0, f)
			draw_colored_polygon(ei, Color("ded2c0"))
			for p in [Vector2(-4, -6), Vector2(4, 2), Vector2(-2, 6)]:
				draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), f)
			ei.append(ei[0])
			draw_polyline(ei, C.UMRISS, 2.5)
			if brut > 0.8:
				draw_polyline(PackedVector2Array([Vector2(-8, -2), Vector2(-3, 2), Vector2(1, -3), Vector2(6, 1)]), C.UMRISS, 1.5)
			draw_set_transform(Vector2.ZERO)
		C.K_FRUCHT:
			if daten.has("beere"):
				# a cluster of three violet berries, browning before they rot
				var welk := clampf((daten["alter"] - VERROTTET * 0.7) / (VERROTTET * 0.3), 0.0, 1.0)
				var bf := Color("8f7dff").lerp(Color("5a4a46"), welk)
				if welk < 0.5:
					S.glimmen(self, Vector2(0, 2), 9.0, bf)
				for p in [Vector2(-5, 3), Vector2(5, 3), Vector2(0, -4)]:
					draw_circle(p, 6.5, C.UMRISS)
				for p in [Vector2(-5, 3), Vector2(5, 3), Vector2(0, -4)]:
					draw_circle(p, 5.0, bf)
					draw_rect(Rect2(p + Vector2(-2.5, -2.5), Vector2(2, 2)), bf.lightened(0.5))
				draw_line(Vector2(0, -9), Vector2(-2, -14), C.UMRISS, 2.5)
				return
			S.glimmen(self, Vector2.ZERO, 10.0, S.FRUCHT)
			draw_circle(Vector2.ZERO, 11.0, C.UMRISS)
			draw_circle(Vector2.ZERO, 9.0, S.FRUCHT.darkened(0.25))
			draw_circle(Vector2(1, -1), 7.5, S.FRUCHT)
			draw_rect(Rect2(-4, -5, 3, 3), Color("ffd2b8"))
			draw_line(Vector2(0, -9), Vector2(2, -15), C.UMRISS, 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(2, -13), Vector2(10, -17), Vector2(5, -11)]), S.GRAS_HELL)
		C.K_PILZ:
			var stiel := PackedVector2Array([Vector2(-4, 0), Vector2(4, 0), Vector2(5, 11), Vector2(-5, 11)])
			draw_colored_polygon(stiel, Color("cbbfae"))
			draw_polyline(stiel + PackedVector2Array([stiel[0]]), C.UMRISS, 2.0)
			var hut := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				hut.append(Vector2(cos(a) * 13.0, sin(a) * 10.0 + 1.0))
			draw_colored_polygon(hut, Color("6a3192"))
			hut.append(hut[0])
			draw_polyline(hut, C.UMRISS, 2.0)
			for p in [Vector2(-6, -3), Vector2(2, -6), Vector2(7, -2)]:
				S.glimmen(self, p, 2.5, Color("e59cff"))
				draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color("f0c4ff"))
		C.K_BALL:
			draw_circle(Vector2.ZERO, 16.0, C.UMRISS)
			draw_circle(Vector2.ZERO, 14.0, S.AKZENT.darkened(0.2))
			draw_circle(Vector2(1, -1), 12.0, S.AKZENT)
			draw_arc(Vector2.ZERO, 9.0, -0.6, 2.4, 12, Color("3a2650"), 5.0)
			draw_rect(Rect2(-7, -8, 4, 4), Color("ffe0a8"))
		C.K_NEST:
			var schale := PackedVector2Array()
			for i in 15:
				var a := PI * i / 14.0
				schale.append(Vector2(cos(a) * 32.0, sin(a) * 18.0 + 4.0))
			schale.append(Vector2(-32, 4))
			draw_colored_polygon(schale, S.HOLZ)
			draw_polyline(schale, C.UMRISS, 2.5)
			for i in 6:
				var x := -26.0 + i * 10.0
				draw_line(Vector2(x, 6), Vector2(x + 8, 14), S.HOLZ_DUNKEL, 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-26, 4), Vector2(26, 4), Vector2(20, 0), Vector2(-20, 0)]), Color("b08a5c"))
