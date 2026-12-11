extends RefCounted
## Walkable eastern cistern and ruined sanctuary, drawn in the existing world coordinates.

const S = preload("res://skripte/stimmung.gd")
const Nahrung = preload("res://skripte/nahrung.gd")


static func _form(ci: CanvasItem, p: PackedVector2Array, f: Color) -> void:
	ci.draw_colored_polygon(p, f)
	ci.draw_polyline(p + PackedVector2Array([p[0]]), S.UMRISS, 2)


static func _bogen(ci: CanvasItem, p: Vector2, breite: float, hoehe: float, farbe: Color, gebrochen := false) -> void:
	var linie := PackedVector2Array([p, p + Vector2(0, -hoehe * 0.62), p + Vector2(breite * 0.18, -hoehe * 0.85), p + Vector2(breite * 0.5, -hoehe), p + Vector2(breite * 0.82, -hoehe * 0.85), p + Vector2(breite, -hoehe * 0.62), p + Vector2(breite, 0)])
	var stuecke := [linie] if not gebrochen else [linie.slice(0, 3), linie.slice(4, 7)]
	for stueck in stuecke:
		ci.draw_polyline(stueck, S.UMRISS, 19)
		ci.draw_polyline(stueck, farbe, 13)
		ci.draw_polyline(stueck, farbe.lightened(0.13), 2)
	for i in 6:
		for dx in [0.0, breite]:
			var q := p + Vector2(dx, -18 - i * hoehe * 0.085)
			ci.draw_line(q - Vector2(6, 1), q + Vector2(6, 1), farbe.darkened(0.4), 2)


static func zeichnen(ci: Node2D) -> void:
	var stein := Color("514845")
	# A long reservoir with a stone crossing. The top follows the real walkable ground.
	var y: float = ci.boden_y(2820)
	ci.draw_rect(Rect2(2550, y - 25, 600, 60), S.FELS_DUNKEL)
	ci.draw_rect(Rect2(2570, y - 17, 560, 39), S.WASSER.darkened(0.4))
	for i in 12:
		var x := 2580.0 + i * 44
		ci.draw_line(Vector2(x, y - 12 + i % 3 * 7), Vector2(x + 24, y - 12 + i % 3 * 7), S.WASSER.lightened(0.1), 1)
	_bogen(ci, Vector2(2545, y), 250, 210, stein)
	_bogen(ci, Vector2(2895, y), 230, 190, stein.darkened(0.15))
	for i in 27:
		var x := 2530.0 + i * 24
		var by: float = ci.boden_y(x)
		ci.draw_rect(Rect2(x, by - 3, 23, 12), S.UMRISS)
		ci.draw_rect(Rect2(x + 1, by - 2, 21, 7), stein.lightened(0.1) if i % 4 else stein.darkened(0.2))
		ci.draw_line(Vector2(x + 2, by - 2), Vector2(x + 18, by - 2), Color("89755e"), 1)
	# Ruined sanctuary: broken masonry, open arches, a raised but continuously walkable terrace.
	var ry: float = ci.boden_y(3730)
	for i in 4:
		var x := 3410.0 + i * 190
		_bogen(ci, Vector2(x, ry), 160, 190 + i % 2 * 22, stein.darkened(0.12), i >= 2)
		for j in 6:
			ci.draw_line(Vector2(x - 5, ry - 20 - j * 24), Vector2(x + 5, ry - 20 - j * 24), S.FELS_DUNKEL, 2)
	for x in [3400.0, 3600.0, 3850.0, 4130.0]:
		var by: float = ci.boden_y(x)
		_form(ci, PackedVector2Array([Vector2(x - 28, by + 1), Vector2(x - 24, by - 13), Vector2(x - 8, by - 9), Vector2(x + 2, by - 20), Vector2(x + 24, by - 10), Vector2(x + 28, by + 1)]), stein)
	# Two fruit-bearing roots match the extra food source used by the simulation.
	for x in [2680.0, 3650.0]:
		var by: float = ci.boden_y(x)
		ci.draw_polyline(PackedVector2Array([Vector2(x - 26, by), Vector2(x - 7, by - 24), Vector2(x + 1, by - 69), Vector2(x + 17, by - 113)]), S.UMRISS, 12)
		ci.draw_polyline(PackedVector2Array([Vector2(x - 26, by), Vector2(x - 7, by - 24), Vector2(x + 1, by - 69), Vector2(x + 17, by - 113)]), S.STAMM.lightened(0.13), 7)
		ci.draw_line(Vector2(x, by - 58), Vector2(x - 26, by - 90), S.STAMM, 5)
		Nahrung.frucht(ci, Vector2(x + 15, by - 98), 0.7)
		Nahrung.frucht(ci, Vector2(x - 23, by - 85), 0.65)
