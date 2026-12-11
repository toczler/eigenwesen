extends RefCounted
## A worn wooden ladder in a recessed stone shaft, with iron ties and candle niches.

const S = preload("res://skripte/stimmung.gd")
const SPROSSENABSTAND := 18.0
const HOLM_ABSTAND := 14.0


static func _form(ci: CanvasItem, p: PackedVector2Array, f: Color, rand := 1.0) -> void:
	ci.draw_colored_polygon(p, f)
	ci.draw_polyline(p + PackedVector2Array([p[0]]), S.UMRISS, rand)


static func zeichnen(ci: CanvasItem, x: float, oben: float, unten: float, boeden: Array, innen: float) -> void:
	var top := oben + 20.0
	var finster := Color("1c1a20")
	var stein := Color("494140")
	var stein_hell := Color("796958")
	var holz := Color("73583f")
	var holz_hell := Color("b39367")
	var eisen := Color("393333")
	var rost := Color("765143")
	# Deep, pointed recess. The clear floor openings keep their previous widths.
	ci.draw_rect(Rect2(x - 25, top + 16, 50, unten - top - 12), finster)
	_form(ci, PackedVector2Array([Vector2(x - 25, top + 18), Vector2(x - 20, top + 3), Vector2(x, top - 13), Vector2(x + 20, top + 3), Vector2(x + 25, top + 18)]), finster)
	ci.draw_polyline(PackedVector2Array([Vector2(x - 28, top + 22), Vector2(x - 23, top + 2), Vector2(x, top - 18), Vector2(x + 23, top + 2), Vector2(x + 28, top + 22)]), stein, 6.0)
	ci.draw_polyline(PackedVector2Array([Vector2(x - 24, top + 17), Vector2(x - 19, top + 4), Vector2(x, top - 10), Vector2(x + 19, top + 4), Vector2(x + 24, top + 17)]), stein_hell.darkened(0.2), 1.5)
	# Alternating, chipped jamb blocks with shallow mortar lines.
	for seite in [-1.0, 1.0]:
		var px := x + (25 if seite > 0 else -35)
		for i in int((unten - top - 15) / 25) + 1:
			var y := top + 19 + i * 25
			var h := minf(24, unten + 3 - y)
			if h < 3:
				continue
			var ton := stein if i % 3 != 1 else stein.darkened(0.16)
			_form(ci, PackedVector2Array([Vector2(px + 1, y + 1), Vector2(px + 9, y), Vector2(px + 11, y + 4), Vector2(px + 10, y + h - 1), Vector2(px + 2, y + h), Vector2(px, y + h - 4)]), ton)
			ci.draw_line(Vector2(px + 2, y + 3), Vector2(px + 8, y + 2), stein_hell, 1.0)
			ci.draw_line(Vector2(px + 2, y + 4), Vector2(px + 2, y + h - 4), stein_hell.darkened(0.2), 1.0)
			if i % 4 == 2:
				ci.draw_polyline(PackedVector2Array([Vector2(px + 6, y + 7), Vector2(px + 4, y + 12), Vector2(px + 7, y + 16)]), finster, 1.0)
	# Stained oak rails; narrow edge wear and iron patches break up the vertical lines.
	for dx in [-HOLM_ABSTAND, HOLM_ABSTAND]:
		ci.draw_rect(Rect2(x + dx - 3, top + 10, 6, unten - top - 8), S.UMRISS)
		ci.draw_rect(Rect2(x + dx - 2, top + 11, 4, unten - top - 10), holz)
		ci.draw_line(Vector2(x + dx - 1, top + 14), Vector2(x + dx - 1, unten - 2), holz_hell.darkened(0.2), 1.0)
		for i in 5:
			var y := top + 36 + i * 77
			if y > unten - 10:
				continue
			ci.draw_rect(Rect2(x + dx - 4, y, 8, 8), eisen)
			ci.draw_rect(Rect2(x + dx - 3, y + 1, 6, 1), rost)
			ci.draw_rect(Rect2(x + dx - 1, y + 4, 2, 2), stein_hell)
	# Rungs are anchored to the ground floor; the climb pose uses this same grid.
	for i in int((unten - top - 12) / SPROSSENABSTAND) + 1:
		var y := unten - i * SPROSSENABSTAND
		ci.draw_rect(Rect2(x - 18, y - 2, 36, 5), S.UMRISS)
		ci.draw_rect(Rect2(x - 16, y - 1, 32, 3), holz.darkened(0.12))
		ci.draw_line(Vector2(x - 12, y - 1), Vector2(x + 12, y - 1), holz_hell, 1.0)
		ci.draw_line(Vector2(x - 5, y), Vector2(x + 5, y), Color("c4ac7f"), 1.0)
		if i % 3 == 1:
			ci.draw_rect(Rect2(x + 5, y, 3, 2), rost)
	# Fixed stone lips and brackets mark each floor, without glowing arrival discs.
	for y in boeden:
		for seite in [-1.0, 1.0]:
			var px: float = x + seite * 26
			ci.draw_rect(Rect2(px - 5, y - 2, 10, 9), S.UMRISS)
			ci.draw_rect(Rect2(px - 4, y - 1, 8, 4), stein)
			ci.draw_line(Vector2(px - 4, y - 1), Vector2(px + 4, y - 1), stein_hell, 1.5)
	# A small wax candle on the inward jamb gives a warm landmark at the middle floor.
	var lampe := Vector2(x + innen * 40, boeden[1] - 49)
	ci.draw_line(lampe + Vector2(0, 10), lampe + Vector2(-innen * 10, 10), eisen, 3.0)
	ci.draw_rect(Rect2(lampe + Vector2(-2, -2), Vector2(4, 11)), Color("b3a17e"))
	ci.draw_rect(Rect2(lampe + Vector2(-1, 0), Vector2(1, 4)), Color("dbca9f"))
	S.glimmen(ci, lampe + Vector2(0, -6), 5, Color("d5a064"))
	ci.draw_colored_polygon(PackedVector2Array([lampe + Vector2(-2, -4), lampe + Vector2(0, -10), lampe + Vector2(2, -4), lampe + Vector2(0, -2)]), Color("dba55f"))
