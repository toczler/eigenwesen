extends RefCounted
## Tangible replacements for the old glossy toy and nest bowl. Category IDs stay unchanged.

const S = preload("res://skripte/stimmung.gd")


static func _form(ci: CanvasItem, p: PackedVector2Array, f: Color) -> void:
	ci.draw_colored_polygon(p, f)
	ci.draw_polyline(p + PackedVector2Array([p[0]]), S.UMRISS, 1.5)


static func kugel(ci: CanvasItem) -> void:
	var p := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12
		p.append(Vector2(cos(a), sin(a)) * (14.0 if i % 3 else 13.0))
	_form(ci, p, Color("a99a7c"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-11, -7), Vector2(-4, -12), Vector2(5, -10), Vector2(10, -5), Vector2(-1, -3)]), Color("c4b38e"))
	ci.draw_polyline(PackedVector2Array([Vector2(-13, 3), Vector2(-5, 1), Vector2(3, -4), Vector2(9, -11)]), Color("574238"), 4)
	ci.draw_polyline(PackedVector2Array([Vector2(-8, -11), Vector2(-3, -3), Vector2(3, 4), Vector2(11, 6)]), Color("695040"), 3)
	ci.draw_polyline(PackedVector2Array([Vector2(3, -10), Vector2(1, -6), Vector2(4, -2)]), Color("776b58"), 1)
	ci.draw_rect(Rect2(-4, -2, 4, 4), Color("5d5148"))


static func ruhestatt(ci: CanvasItem) -> void:
	var holz := Color("5e493a")
	for x in [-29.0, 29.0]:
		ci.draw_rect(Rect2(x - 3, 6, 6, 24), S.UMRISS)
		ci.draw_rect(Rect2(x - 2, 7, 4, 22), holz)
	_form(ci, PackedVector2Array([Vector2(-35, 14), Vector2(35, 14), Vector2(35, 21), Vector2(-35, 21)]), holz)
	_form(ci, PackedVector2Array([Vector2(-29, 8), Vector2(-21, 3), Vector2(24, 4), Vector2(30, 9), Vector2(28, 15), Vector2(-29, 14)]), Color("8b8163"))
	_form(ci, PackedVector2Array([Vector2(-8, 3), Vector2(22, 4), Vector2(28, 9), Vector2(25, 19), Vector2(19, 17), Vector2(13, 21), Vector2(9, 17), Vector2(-7, 14)]), Color("6e4848"))
	ci.draw_line(Vector2(-3, 6), Vector2(20, 7), Color("a17b65"), 1.5)
	ci.draw_line(Vector2(15, 9), Vector2(14, 17), Color("4d353d"), 2)
