extends RefCounted
## Shared botanical drawings for loose food, its parent plants and the pantry sign.

const S = preload("res://skripte/stimmung.gd")


static func _punkte(p: Vector2, g: float, liste: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for v in liste:
		result.append(p + v * g)
	return result


static func _form(ci: CanvasItem, p: PackedVector2Array, f: Color, breite := 1.5) -> void:
	S.form(ci, S.weich(p), f, breite)


static func _oval(p: Vector2, r: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32
		result.append(p + Vector2(cos(a), sin(a)) * r)
	return result


static func frucht(ci: CanvasItem, p := Vector2.ZERO, g := 1.0) -> void:
	# A fibrous pod with a split rind, warm pulp and small embedded seeds.
	_form(ci, _punkte(p, g, [Vector2(-10, -5), Vector2(-4, -10), Vector2(4, -9), Vector2(10, -3), Vector2(11, 3), Vector2(5, 9), Vector2(-4, 8), Vector2(-10, 3)]), Color("71513f"), 1.5 * g)
	S.lasur(ci,S.weich(_punkte(p, g, [Vector2(-5, -6), Vector2(1, -8), Vector2(6, -3), Vector2(7, 4), Vector2(2, 7), Vector2(-3, 5)])), Color("a96a4d"))
	S.lasur(ci,S.weich(_punkte(p, g, [Vector2(-1, -6), Vector2(3, -3), Vector2(2, 4), Vector2(-1, 5), Vector2(-3, 0)])), Color("563238"))
	for i in 4:
		ci.draw_circle(p + Vector2(i % 2 * 3, -3 + i * 2.5) * g, g, Color("c4a774"),true,-1,true)
	ci.draw_polyline(S.kurve(_punkte(p, g, [Vector2(-7, -4), Vector2(-6, 2), Vector2(-2, 6)])), Color("b28b60"), 1.5 * g, true)
	ci.draw_polyline(S.kurve(_punkte(p, g, [Vector2(6, -5), Vector2(9, 0), Vector2(7, 5)])), Color("49363a"), 1.5 * g, true)
	ci.draw_polyline(S.kurve(_punkte(p, g, [Vector2(-3, -8), Vector2(-4, -13), Vector2(-1, -16)])), Color("554b3b"), 2 * g, true)
	ci.draw_line(p + Vector2(-4, -12) * g, p + Vector2(2, -13) * g, S.GRAS_DUNKEL, 1.5 * g, true)


static func beeren(ci: CanvasItem, p := Vector2.ZERO, welk := 0.0, g := 1.0) -> void:
	# Dull waxy skins shrink and brown before the existing seed/rot event.
	var reife := clampf(welk, 0.0, 1.0)
	var haut := Color("6f414e").lerp(Color("514537"), reife)
	var licht := Color("ab7c79").lerp(Color("79624a"), reife)
	var groesse := g * lerpf(1.0, 0.72, reife)
	ci.draw_polyline(S.kurve(_punkte(p, g, [Vector2(-5, -3), Vector2(-2, -12), Vector2(3, -15)])), S.STAMM, 2.0 * g, true)
	for off in [Vector2(-6, 3), Vector2(5, 4), Vector2(0, -4)]:
		var m: Vector2 = p + off * groesse
		_form(ci, _oval(m, Vector2(5, 5.5) * groesse), haut, 1.3 * g)
		ci.draw_polyline(S.kurve(_punkte(m, groesse, [Vector2(-2, -2), Vector2(0, -3), Vector2(2, -1)])), licht, 1.2 * g, true)
		ci.draw_line(m + Vector2(1, 1) * groesse, m + Vector2(-1, 3) * groesse, haut.darkened(0.35), 1.2 * g, true)


static func pilz(ci: CanvasItem, p := Vector2.ZERO, g := 1.0) -> void:
	# A leathery, asymmetrical cap with visible gills; no luminous candy spots.
	_form(ci, _punkte(p, g, [Vector2(-3, -3), Vector2(3, -3), Vector2(6, 10), Vector2(-4, 11)]), Color("9b8871"), 1.5 * g)
	ci.draw_line(p + Vector2(0, 0) * g, p + Vector2(2, 8) * g, Color("645449"), 1.5 * g, true)
	_form(ci, _punkte(p, g, [Vector2(-14, 0), Vector2(-12, -6), Vector2(-6, -10), Vector2(2, -12), Vector2(11, -7), Vector2(15, -1), Vector2(10, 3), Vector2(2, 1), Vector2(-6, 3)]), Color("785852"), 1.5 * g)
	ci.draw_polyline(S.kurve(_punkte(p, g, [Vector2(-11, -5), Vector2(-4, -9), Vector2(2, -10), Vector2(9, -6)])), Color("ba9b7c"), 1.5 * g, true)
	for i in 7:
		var x := -10.0 + i * 3.5
		ci.draw_line(p + Vector2(x, 0) * g, p + Vector2(x * 0.5, 3) * g, Color("46343b"), 1.2 * g, true)


static func kraut(ci: CanvasItem, p := Vector2.ZERO, g := 1.0) -> void:
	ci.draw_line(p + Vector2(0, 12) * g, p + Vector2(-1, -12) * g, S.UMRISS, 3.0 * g, true)
	ci.draw_line(p + Vector2(0, 12) * g, p + Vector2(-1, -12) * g, Color("69725a"), 1.5 * g, true)
	for i in 3:
		var basis := Vector2(0, 7 - i * 6)
		var richtung := -1.0 if i % 2 == 0 else 1.0
		_form(ci, _punkte(p, g, [basis, basis + Vector2(richtung * 11, -7), basis + Vector2(richtung * 8, 0), basis + Vector2(richtung * 5, -1), basis + Vector2(richtung * 3, 2)]), Color("69765a"), 1.0 * g)
		ci.draw_line(p + basis * g, p + (basis + Vector2(richtung * 8, -4)) * g, Color("b1b38c"), 1.0 * g, true)
	for off in [Vector2(-3, -11), Vector2(2, -14), Vector2(-1, -17)]:
		_form(ci, _oval(p + off * g, Vector2(2, 3) * g), Color("c3ba95"), 1.0 * g)
