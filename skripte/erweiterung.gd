extends RefCounted
## Walkable eastern cistern and ruined sanctuary, drawn in the existing world coordinates.

const S = preload("res://skripte/stimmung.gd")
const Nahrung = preload("res://skripte/nahrung.gd")


static func _bogen(ci: CanvasItem, p: Vector2, breite: float, hoehe: float, farbe: Color, gebrochen := false) -> void:
	# 12.12.2026 field-book pass: separate wedge stones instead of one thick dark band
	# 13.12.2026: each leg reaches down to the real ground at its own x (they ended in mid-air on slopes)
	var tief_l := maxf(0.0, ci.boden_y(p.x - 9.5) - p.y + 3.0)
	var tief_r := maxf(0.0, ci.boden_y(p.x + breite + 9.5) - p.y + 3.0)
	S.steinbogen(ci, p, breite, hoehe, 19.0, farbe, gebrochen, tief_l, tief_r)


static func zeichnen(ci: Node2D) -> void:
	var stein := Color("8f8273")
	# A long reservoir with a stone crossing. The top follows the real walkable ground.
	var y: float = ci.boden_y(2820)
	var trog := S.weich(PackedVector2Array([Vector2(2548, y - 22), Vector2(3152, y - 22), Vector2(3148, y + 30), Vector2(3120, y + 40), Vector2(2580, y + 40), Vector2(2552, y + 30)]), 2)
	S.lasur(ci, trog, S.FELS_DUNKEL.lerp(Color("e9ddbd"), 0.1))
	# masonry courses on the visible front of the trough (13.12.2026: dressed stones, not ovals)
	S.mauerwerk(ci, trog, 12.0, 26.0, stein.darkened(0.08), 11.0)
	var wasser := S.weich(PackedVector2Array([Vector2(2572, y - 16), Vector2(3128, y - 16), Vector2(3124, y - 2), Vector2(2576, y - 2)]), 2)
	S.wasser(ci, wasser)
	S.feder(ci, trog, S.UMRISS, 1.2, true)
	_bogen(ci, Vector2(2545, y), 250, 210, stein)
	_bogen(ci, Vector2(2895, y), 230, 190, stein.darkened(0.12))
	# flat stepping stones; the walkable top line is unchanged
	for i in 27:
		var x := 2530.0 + i * 24
		var by: float = ci.boden_y(x)
		# 13.12.2026: flat slabs with straight joints instead of oval pebbles
		var platte := S.quader(Rect2(x + 0.8, by - 1.0, 22.4, 6.5))
		S.lasur(ci, platte, stein.lightened(0.08) if i % 4 else stein.darkened(0.1))
		ci.draw_polyline(platte + PackedVector2Array([platte[0]]), S.UMRISS, 0.9, true)
	# Ruined sanctuary: broken masonry, open arches, a raised but continuously walkable terrace.
	var ry: float = ci.boden_y(3730)
	for i in 4:
		var x := 3410.0 + i * 190
		_bogen(ci, Vector2(x, ry), 160, 190 + i % 2 * 22, stein.darkened(0.08), i >= 2)
	# 13.12.2026: the loose rubble heaps at the arch feet were removed; small stones belong in the
	# deep earth only.
	# Two fruit-bearing roots match the extra food source used by the simulation.
	for x in ci.FRUCHTWURZELN:
		var by: float = ci.boden_y(x)
		# 25.12.2026: a leaning old fruit bough with bark, side shoots and leaves (was a bare cut pole)
		S.ast(ci, PackedVector2Array([Vector2(x - 4, by - 52), Vector2(x - 14, by - 68), Vector2(x - 25, by - 92)]), 3.2, 1.4)
		S.ast(ci, PackedVector2Array([Vector2(x - 28, by + 3), Vector2(x - 8, by - 24), Vector2(x + 1, by - 69), Vector2(x + 19, by - 122)]), 6.5, 2.2)
		for b in [[-25, -92, -40, -100], [-25, -92, -24, -109], [-15, -70, -32, -72], [19, -122, 33, -131], [19, -122, 14, -139], [19, -122, 2, -130], [9, -92, 25, -99], [0, -60, 17, -64]]:
			S.blatt(ci, Vector2(x + b[0], by + b[1]), Vector2(x + b[2], by + b[3]), 4.4, S.LAUB[0].lerp(S.LAUB[1], S.rausch(b[2] + x)), Color(S.UMRISS, 0.4))
		Nahrung.frucht(ci, Vector2(x + 15, by - 98), 0.7)
		Nahrung.frucht(ci, Vector2(x - 23, by - 85), 0.65)
