extends RefCounted
## A living youngster curled inside a translucent birth sac. No shell, yolk or cracking.

const S = preload("res://skripte/stimmung.gd")


static func _oval(m: Vector2, r: Vector2, n := 32) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(m + Vector2(cos(a), sin(a)) * r)
	return p


static func _form(ci: CanvasItem, p: PackedVector2Array, f: Color, rand: Color, breite := 1.0) -> void:
	ci.draw_colored_polygon(S.weich(p,1), f)
	var kontur := S.weich(p,1)
	ci.draw_polyline(kontur + PackedVector2Array([kontur[0]]), rand, breite,true)


static func zeichnen(ci: CanvasItem, fortschritt: float, farbe: Color, zeit: float) -> void:
	var reife := clampf(fortschritt, 0.0, 1.0)
	var puls := sin(zeit * 1.8) * (0.25 + reife * 0.3)
	var haut := Color("b2a089").lerp(farbe, 0.22)
	var schatten := haut.lerp(Color("6b4c53"), 0.48)
	var licht := haut.lerp(Color("e4d3b3"), 0.5)
	var huelle := _oval(Vector2(-1, 0), Vector2(18 + puls, 21), 24)
	ci.draw_colored_polygon(_oval(Vector2(0, 21), Vector2(18, 3)), Color(0, 0, 0, 0.2))
	_form(ci, huelle, Color(0.46, 0.32, 0.35, 0.32), Color(0.57, 0.43, 0.43, 0.58), 1.2)
	ci.draw_colored_polygon(_oval(Vector2(0, 9), Vector2(15, 9)), Color(0.55, 0.36, 0.35, 0.12))
	var g := lerpf(0.82, 1.0, reife)
	ci.draw_set_transform(Vector2(0, 1 + sin(zeit * 1.2) * 0.4 * reife), sin(zeit * 0.9) * 0.015, Vector2(g, g))
	# Soft skin on a curled back; folded unequal arms and knees match the adult species.
	_form(ci, PackedVector2Array([Vector2(-10, 5), Vector2(-12, -1), Vector2(-10, -8), Vector2(-5, -13), Vector2(1, -12), Vector2(5, -8), Vector2(4, -2), Vector2(0, 3), Vector2(3, 8), Vector2(0, 12), Vector2(-6, 11)]), haut, schatten)
	ci.draw_polyline(PackedVector2Array([Vector2(-9, -5), Vector2(-6, -10), Vector2(-2, -11)]), licht, 1.5, true)
	ci.draw_colored_polygon(_oval(Vector2(7, -6), Vector2(5, 7), 12), haut)
	ci.draw_polyline(PackedVector2Array([Vector2(4, -10), Vector2(7, -12), Vector2(10, -9)]), licht, 1.2, true)
	ci.draw_line(Vector2(9, -6), Vector2(12, -5), schatten, 1.3, true)
	ci.draw_line(Vector2(10, -2), Vector2(12, -2), schatten, 1.0, true)
	# Near knee folds towards the face, rather than forming an animal tail.
	_form(ci, _oval(Vector2(5, 8), Vector2(6, 5), 12), haut, schatten)
	ci.draw_polyline(PackedVector2Array([Vector2(7, 8), Vector2(7, 13), Vector2(0, 13), Vector2(-2, 11)]), schatten, 3.5, true)
	ci.draw_line(Vector2(6, 12), Vector2(0, 12), licht, 1.5, true)
	ci.draw_polyline(PackedVector2Array([Vector2(-5, -6), Vector2(-3, 2), Vector2(5, 5)]), schatten, 4.0, true)
	ci.draw_polyline(PackedVector2Array([Vector2(-5, -6), Vector2(-3, 1), Vector2(5, 4)]), licht, 1.5, true)
	ci.draw_polyline(PackedVector2Array([Vector2(4, -1), Vector2(8, 2), Vector2(5, 5)]), haut.darkened(0.15), 2.0, true)
	for i in 3:
		ci.draw_line(Vector2(4 + i, 4), Vector2(4 + i, 7), schatten, 0.8, true)
	# A thin cord curves towards the membrane; it is not an exposed wound.
	ci.draw_polyline(PackedVector2Array([Vector2(0, 4), Vector2(-5, 9), Vector2(-11, 8), Vector2(-13, 3)]), Color("997274"), 1.2, true)
	ci.draw_set_transform(Vector2.ZERO)
	# Glossy membrane in front of the youngster. Broad transparency keeps its skin visible.
	ci.draw_colored_polygon(huelle, Color(0.76, 0.56, 0.54, 0.08))
	ci.draw_arc(Vector2(-1, 0), 17.5, PI * 0.96, PI * 1.56, 13, Color(0.86, 0.77, 0.67, 0.72), 1.5, true)
	ci.draw_colored_polygon(_oval(Vector2(-13, -5), Vector2(1.5, 6), 10), Color(0.92, 0.85, 0.75, 0.25))
	ci.draw_polyline(PackedVector2Array([Vector2(-15, 9), Vector2(-10, 17), Vector2(-2, 19), Vector2(7, 17)]), Color(0.73, 0.57, 0.54, 0.55), 1.0, true)
	ci.draw_polyline(PackedVector2Array([Vector2(12, -13), Vector2(15, -5), Vector2(14, 4), Vector2(10, 14)]), Color(0.73, 0.55, 0.54, 0.35 + reife * 0.3), 1.0, true)
	if reife > 0.86:
		ci.draw_polyline(PackedVector2Array([Vector2(14, -3), Vector2(15 + puls, 4), Vector2(13, 11)]), Color(0.88, 0.72, 0.66, 0.7), 1.5, true)
