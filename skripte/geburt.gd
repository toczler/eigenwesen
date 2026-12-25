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
	var haut := Color("b2a089").lerp(farbe, 0.65)
	var schatten := haut.lerp(Color("6b4c53"), 0.48)
	var licht := haut.lerp(Color("e4d3b3"), 0.5)
	var huelle := _oval(Vector2(-1, 0), Vector2(18 + puls, 21), 24)
	ci.draw_colored_polygon(_oval(Vector2(0, 21), Vector2(18, 3)), Color(0, 0, 0, 0.2))
	_form(ci, huelle, Color(0.46, 0.32, 0.35, 0.32), Color(0.57, 0.43, 0.43, 0.58), 1.2)
	ci.draw_colored_polygon(_oval(Vector2(0, 9), Vector2(15, 9)), Color(0.55, 0.36, 0.35, 0.12))
	var g := lerpf(0.82, 1.0, reife)
	ci.draw_set_transform(Vector2(0, 1 + sin(zeit * 1.2) * 0.4 * reife), sin(zeit * 0.9) * 0.015, Vector2(g, g))
	# 25.12.2026: the same friendly being as outside, curled up asleep: pear body with a light belly,
	# big head with leaf ears, a closed smiling eye and one paw at the cheek.
	S.blatt(ci, Vector2(-5, -9), Vector2(-13, -12), 5.0, haut.darkened(0.08), Color(schatten, 0.7))
	_form(ci, _oval(Vector2(-2, 7), Vector2(10.5, 9.0), 20), haut, schatten)
	ci.draw_colored_polygon(_oval(Vector2(1.5, 8), Vector2(6.0, 6.0), 18), Color(licht, 0.75))
	_form(ci, _oval(Vector2(2, -5), Vector2(9.5, 8.6), 22), haut, schatten)
	ci.draw_colored_polygon(_oval(Vector2(7.5, -2.5), Vector2(4.2, 3.2), 14), licht)
	ci.draw_circle(Vector2(10.8, -3.6), 1.1, schatten, true, -1.0, true)
	ci.draw_arc(Vector2(4.2, -5.6), 2.4, 0.35, PI - 0.35, 10, S.UMRISS, 1.1, true)
	ci.draw_arc(Vector2(7.6, -1.8), 2.0, 0.5, 2.0, 8, schatten, 0.9, true)
	ci.draw_circle(Vector2(2.6, -2.0), 1.8, Color(0.85, 0.50, 0.44, 0.30), true, -1.0, true)
	S.blatt(ci, Vector2(-3, -10), Vector2(-9, -16), 5.0, haut, Color(schatten, 0.8))
	S.blatt(ci, Vector2(2, -13), Vector2(5, -17), 2.6, S.LAUB[1], Color(S.UMRISS, 0.4))
	_form(ci, _oval(Vector2(6, 13), Vector2(5.0, 2.8), 14), haut, schatten)  # foot
	ci.draw_polyline(S.kurve(PackedVector2Array([Vector2(-3, 3), Vector2(1, 7), Vector2(6, 3)]), 2), schatten, 5.0, true)
	ci.draw_polyline(S.kurve(PackedVector2Array([Vector2(-3, 3), Vector2(1, 7), Vector2(6, 3)]), 2), haut, 3.6, true)
	ci.draw_circle(Vector2(6.2, 2.6), 2.3, haut, true, -1.0, true)
	ci.draw_arc(Vector2(6.2, 2.6), 2.3, -1.2, 2.6, 10, schatten, 0.8, true)
	# A thin cord curves towards the membrane; it is not an exposed wound.
	ci.draw_polyline(PackedVector2Array([Vector2(-11, 10), Vector2(-14, 8), Vector2(-14, 2), Vector2(-16, -2)]), Color("997274"), 1.2, true)
	ci.draw_set_transform(Vector2.ZERO)
	# Glossy membrane in front of the youngster. Broad transparency keeps its skin visible.
	ci.draw_colored_polygon(huelle, Color(0.76, 0.56, 0.54, 0.08))
	ci.draw_arc(Vector2(-1, 0), 17.5, PI * 0.96, PI * 1.56, 13, Color(0.86, 0.77, 0.67, 0.72), 1.5, true)
	ci.draw_colored_polygon(_oval(Vector2(-13, -5), Vector2(1.5, 6), 10), Color(0.92, 0.85, 0.75, 0.25))
	ci.draw_polyline(PackedVector2Array([Vector2(-15, 9), Vector2(-10, 17), Vector2(-2, 19), Vector2(7, 17)]), Color(0.73, 0.57, 0.54, 0.55), 1.0, true)
	ci.draw_polyline(PackedVector2Array([Vector2(12, -13), Vector2(15, -5), Vector2(14, 4), Vector2(10, 14)]), Color(0.73, 0.55, 0.54, 0.35 + reife * 0.3), 1.0, true)
	if reife > 0.86:
		ci.draw_polyline(PackedVector2Array([Vector2(14, -3), Vector2(15 + puls, 4), Vector2(13, 11)]), Color(0.88, 0.72, 0.66, 0.7), 1.5, true)
