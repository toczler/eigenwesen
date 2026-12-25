extends RefCounted
## A worn wooden ladder in a recessed stone shaft, with iron ties and candle niches.

const S = preload("res://skripte/stimmung.gd")
const SPROSSENABSTAND := 18.0
const HOLM_ABSTAND := 14.0


static func _form(ci: CanvasItem, p: PackedVector2Array, f: Color, rand := 1.0) -> void:
	ci.draw_colored_polygon(p, f)
	ci.draw_polyline(p + PackedVector2Array([p[0]]), S.UMRISS, rand, true)


static func zeichnen(ci: CanvasItem, x: float, oben: float, unten: float, boeden: Array, innen: float) -> void:
	# 12.12.2026 field-book pass: a washed recess instead of a black slot, stones from S.stein,
	# round rails with grain. The rung grid and rail spacing are unchanged (climb pose uses them).
	var top := oben + 20.0
	var nische := Color("6e5d4c")
	var holz := Color("8a6a49")
	var holz_hell := Color("c4a476")
	var eisen := Color("5a5560")
	# Recess: soft wash darkening toward the back, a round head and fine vertical hatching.
	var schacht := PackedVector2Array([Vector2(x - 25, unten + 4), Vector2(x - 25, top + 34)])
	schacht.append_array(S.bogen(Vector2(x - 25, top + 18), 50, 31))
	schacht.append_array(PackedVector2Array([Vector2(x + 25, top + 34), Vector2(x + 25, unten + 4)]))
	S.lasur(ci, schacht, nische)
	S.schraffur(ci, schacht, PI * 0.5, 4.0, 0.22)
	S.schraffur(ci, schacht, 0.9, 6.0, 0.12, 0.0)
	# 13.12.2026: dressed stones instead of standing ovals, which looked
	# odd. Wedge voussoirs around the head; squared jamb stones below,
	# alternately long and short, joint to joint down to the floor, each resting on the one below.
	var mitte := Vector2(x, top + 34)
	var n_keil := 9
	for k in n_keil:
		var a0 := PI + PI * k / n_keil
		var a1 := PI + PI * (k + 1) / n_keil
		var keil := PackedVector2Array([
			mitte + Vector2(cos(a0) * 25.0, sin(a0) * 31.0), mitte + Vector2(cos(a1) * 25.0, sin(a1) * 31.0),
			mitte + Vector2(cos(a1) * 36.0, sin(a1) * 42.0), mitte + Vector2(cos(a0) * 36.0, sin(a0) * 42.0)])
		var km := (keil[0] + keil[1] + keil[2] + keil[3]) * 0.25
		for j in 4: keil[j] = km + (keil[j] - km) * 0.93
		S.lasur(ci, keil, S.FELS.lerp(S.FELS_HELL, S.rausch(x + k * 1.7) * 0.4))
		ci.draw_polyline(keil + PackedVector2Array([keil[0]]), S.UMRISS, 0.9, true)
	for seite in [-1.0, 1.0]:
		var kante: float = x + seite * 25.0  # inner face of the jamb = edge of the recess
		var y := unten
		var i := 0
		while y > mitte.y + 1.0:
			var h := minf(17.0, y - mitte.y)
			var breite: float = 13.0 if i % 2 == 0 else 8.0
			var aussen: float = kante + seite * breite
			var block := PackedVector2Array([Vector2(kante, y - 0.7), Vector2(aussen, y - 0.7), Vector2(aussen, y - h + 0.7), Vector2(kante, y - h + 0.7)])
			S.lasur(ci, block, S.FELS.lerp(S.FELS_HELL, S.rausch(kante + y * 0.3) * 0.4))
			S.schraffur(ci, block, 1.0, 2.4, 0.22, 0.55)
			ci.draw_polyline(block + PackedVector2Array([block[0]]), S.UMRISS, 0.9, true)
			y -= h
			i += 1
	# Rails: tapered round poles with grain and a few iron bands.
	for dx in [-HOLM_ABSTAND, HOLM_ABSTAND]:
		var hx: float = x + dx
		var holm := PackedVector2Array([Vector2(hx - 2.6, top + 11), Vector2(hx + 2.6, top + 11), Vector2(hx + 3, unten - 1), Vector2(hx - 3, unten - 1)])
		ci.draw_colored_polygon(holm, holz)
		ci.draw_line(Vector2(hx - 1.2, top + 14), Vector2(hx - 1.4, unten - 3), Color(holz_hell, 0.7), 1.0, true)
		for k in 6:
			var y0 := top + 20 + k * (unten - top) / 6.0 + S.rausch(hx + k) * 20.0
			ci.draw_line(Vector2(hx + 1.2, y0), Vector2(hx + 1.0, y0 + 14), Color(S.UMRISS, 0.35), 0.6, true)
		S.feder(ci, PackedVector2Array([Vector2(hx - 2.6, top + 11), Vector2(hx - 3, unten - 1)]), S.UMRISS, 1.0)
		S.feder(ci, PackedVector2Array([Vector2(hx + 2.6, top + 11), Vector2(hx + 3, unten - 1)]), S.UMRISS, 1.0)
		for i in 5:
			var y := top + 36 + i * 77
			if y > unten - 10:
				continue
			ci.draw_line(Vector2(hx - 3.5, y), Vector2(hx + 3.5, y + 1), eisen, 2.0, true)
	# Rungs on the ground-floor grid: slightly bowed round staves.
	for i in int((unten - top - 12) / SPROSSENABSTAND) + 1:
		var y := unten - i * SPROSSENABSTAND
		var sprosse := S.kurve(PackedVector2Array([Vector2(x - 17, y), Vector2(x, y + 1.2), Vector2(x + 17, y)]), 2)
		ci.draw_polyline(sprosse, S.UMRISS, 4.2, true)
		ci.draw_polyline(sprosse, holz.darkened(0.05), 2.6, true)
		ci.draw_line(Vector2(x - 11, y - 0.6), Vector2(x + 9, y - 0.4), Color(holz_hell, 0.8), 0.8, true)
	# 13.12.2026: the small loose stone lips at each floor were removed (looked like scattered pebbles)
	# A small wax candle on the inward jamb gives a warm landmark at the middle floor.
	var lampe := Vector2(x + innen * 40, boeden[1] - 49)
	ci.draw_line(lampe + Vector2(0, 10), lampe + Vector2(-innen * 10, 10), eisen, 2.0, true)
	ci.draw_colored_polygon(S.weich(PackedVector2Array([lampe + Vector2(-2, -2), lampe + Vector2(2, -2), lampe + Vector2(2, 9), lampe + Vector2(-2, 9)]), 1), Color("d8c9a2"))
	S.glimmen(ci, lampe + Vector2(0, -6), 5, Color("d5a064"))
	ci.draw_colored_polygon(PackedVector2Array([lampe + Vector2(-2, -4), lampe + Vector2(0, -10), lampe + Vector2(2, -4), lampe + Vector2(0, -2)]), Color("dba55f"))
