extends Node2D
## The floating island: ground shape, tree, pond, bridge, cave. Drawn once (the backdrop is kulisse.gd).

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")

const links := 120.0
const rechts := 2280.0
const BAUM_X := 520.0
const TEICH_A := 1880.0
const TEICH_B := 2100.0
const HOEHLE_X := 2225.0  # the Grummel's cave


func boden_y(x: float) -> float:
	return 560.0 + 22.0 * sin(x * 0.0042) + 12.0 * sin(x * 0.011 + 1.3)


func _form(p: PackedVector2Array, f: Color, dicke := 4.0) -> void:
	draw_colored_polygon(p, f)
	var q := p.duplicate()
	q.append(p[0])
	draw_polyline(q, S.UMRISS, dicke)


func _draw() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	# --- island body: rock with strata, hanging stones underneath
	var oben := PackedVector2Array()
	var x := links - 60.0
	while x <= rechts + 60.0:
		oben.append(Vector2(x, boden_y(x)))
		x += 20.0
	var koerper := oben.duplicate()
	for p in [Vector2(rechts + 60, 610), Vector2(rechts - 30, 740), Vector2(1960, 800), Vector2(1700, 930),
			Vector2(1420, 1010), Vector2(1260, 1180), Vector2(1110, 1020), Vector2(820, 950), Vector2(520, 850),
			Vector2(260, 740), Vector2(links - 60, 610)]:
		koerper.append(p)
	draw_colored_polygon(koerper, S.FELS)
	# strata: lighter band at the top, darker bands lower down
	for band in [[640.0, S.FELS_HELL, 0.0], [760.0, S.FELS_DUNKEL, 120.0], [900.0, S.FELS_DUNKEL.darkened(0.2), 330.0]]:
		var y: float = band[0]
		var einzug: float = band[2]
		var streifen := PackedVector2Array()
		var sx := links + einzug
		while sx <= rechts - einzug:
			streifen.append(Vector2(sx, y + sin(sx * 0.013) * 10.0))
			sx += 40.0
		streifen.append(Vector2(rechts - einzug - 140, y + 80))
		streifen.append(Vector2(links + einzug + 160, y + 80))
		draw_colored_polygon(streifen, band[1])
	# cracks
	for i in 14:
		var p := Vector2(r.randf_range(300, 2000), r.randf_range(620, 820))
		draw_polyline(PackedVector2Array([p, p + Vector2(8, 14), p + Vector2(2, 28)]), S.FELS_DUNKEL, 3.0)
	koerper.append(koerper[0])
	draw_polyline(koerper, S.UMRISS, 5.0)
	# hanging stones below the island
	for h in [[Vector2(700, 960), 26.0], [Vector2(1260, 1190), 18.0], [Vector2(1650, 950), 22.0], [Vector2(420, 840), 16.0]]:
		var p: Vector2 = h[0]
		var g: float = h[1]
		_form(PackedVector2Array([p + Vector2(-g, -8), p + Vector2(g, -8), p + Vector2(g * 0.4, g * 1.6), p + Vector2(-g * 0.3, g * 1.2)]), S.FELS_DUNKEL, 3.0)
		draw_line(p + Vector2(0, -8), p + Vector2(0, -40), S.GRAS_DUNKEL, 3.0)  # roots
	# --- grass: a thick band with a bright lit edge
	var gras := oben.duplicate()
	for i in range(oben.size() - 1, -1, -1):
		gras.append(oben[i] + Vector2(0, 22))
	draw_colored_polygon(gras, S.GRAS)
	var unterkante := PackedVector2Array()
	for i in oben.size():
		unterkante.append(oben[i] + Vector2(0, 22 + (6.0 if i % 3 == 0 else 0.0)))
	draw_polyline(unterkante, S.GRAS_DUNKEL, 4.0)
	draw_polyline(oben, S.UMRISS, 5.0)
	var licht := PackedVector2Array()
	for p in oben:
		licht.append(p + Vector2(0, 4))
	draw_polyline(licht, S.GRAS_HELL, 3.0)
	# tufts and small glowing plants
	for i in 60:
		var gx := r.randf_range(links, rechts)
		if gx > TEICH_A - 20 and gx < TEICH_B + 20:
			continue
		var p := Vector2(gx, boden_y(gx))
		draw_polyline(PackedVector2Array([p + Vector2(-4, 1), p + Vector2(-2, -8), p + Vector2(0, 1), p + Vector2(3, -10), p + Vector2(5, 1)]), S.GRAS_HELL, 2.0)
	for gx in [300.0, 860.0, 1240.0, 1650.0]:
		var p := Vector2(gx, boden_y(gx))
		draw_line(p, p + Vector2(0, -16), S.UMRISS, 4.0)
		draw_line(p, p + Vector2(0, -16), S.GRAS_DUNKEL, 2.0)
		S.glimmen(self, p + Vector2(0, -18), 5.0, Color("ffd36b"))
		draw_circle(p + Vector2(0, -18), 4.5, S.UMRISS)
		draw_circle(p + Vector2(0, -18), 3.0, Color("ffd36b"))
	# --- pond (glowing water) and bridge
	var teich := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var tx := lerpf(TEICH_A, TEICH_B, t)
		teich.append(Vector2(tx, boden_y(tx) + 4.0 + sin(t * PI) * 34.0))
	draw_colored_polygon(teich, S.WASSER)
	draw_polyline(teich, S.UMRISS, 4.0)
	for i in 3:
		var tx := TEICH_A + 40.0 + i * 55.0
		draw_line(Vector2(tx, boden_y(tx) + 12 + i * 4), Vector2(tx + 30, boden_y(tx) + 12 + i * 4), S.WASSER_HELL, 3.0)
	var brett := PackedVector2Array()
	for i in 12:
		var tx := lerpf(TEICH_A - 10, TEICH_B + 10, i / 11.0)
		brett.append(Vector2(tx, boden_y(tx) + 1))
	for i in range(brett.size() - 1, -1, -1):
		brett.append(brett[i] + Vector2(0, 10))
	for tx in [TEICH_A + 20, (TEICH_A + TEICH_B) / 2.0, TEICH_B - 20]:
		draw_rect(Rect2(Vector2(tx - 4, boden_y(tx) + 8), Vector2(8, 26)), S.UMRISS)
		draw_rect(Rect2(Vector2(tx - 2, boden_y(tx) + 8), Vector2(4, 24)), S.HOLZ_DUNKEL)
	_form(brett, S.HOLZ, 3.0)
	for i in range(1, 22):
		var tx := lerpf(TEICH_A - 10, TEICH_B + 10, i / 22.0)
		draw_line(Vector2(tx, boden_y(tx) + 2), Vector2(tx, boden_y(tx) + 10), S.HOLZ_DUNKEL, 2.0)
	# --- the Grummel's cave: a rock mound with a dark mouth and a faint red glow
	var h := Vector2(HOEHLE_X, boden_y(HOEHLE_X) + 4)
	var huegel := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		var rr := 68.0 + (6.0 if i % 2 == 0 else 0.0)
		huegel.append(h + Vector2(cos(a) * rr, sin(a) * rr * 0.9))
	_form(huegel, S.FELS_HELL)
	var loch := PackedVector2Array()
	for i in 11:
		var a := PI + PI * i / 10.0
		loch.append(h + Vector2(cos(a) * 30.0, sin(a) * 38.0))
	draw_colored_polygon(loch, Color("120c18"))
	draw_polyline(loch, S.UMRISS, 3.0)
	for p in [Vector2(-10, -14), Vector2(8, -14)]:
		draw_circle(h + p, 2.5, Color("ff4a4a"))  # eyes in the dark
	draw_line(h + Vector2(-60, -12), h + Vector2(-40, -36), S.FELS_DUNKEL, 3.0)
	draw_line(h + Vector2(44, -40), h + Vector2(58, -16), S.FELS_DUNKEL, 3.0)
	# --- the tree: dark trunk, layered teal canopy, glowing fruit
	var b := Vector2(BAUM_X, boden_y(BAUM_X))
	_form(PackedVector2Array([b + Vector2(-18, 4), b + Vector2(18, 4), b + Vector2(9, -90), b + Vector2(30, -150),
		b + Vector2(18, -156), b + Vector2(0, -110), b + Vector2(-20, -160), b + Vector2(-30, -152), b + Vector2(-9, -90)]), S.STAMM)
	draw_line(b + Vector2(4, -10), b + Vector2(2, -70), S.STAMM.lightened(0.15), 3.0)
	var kronen := [[Vector2(-60, -175), Vector2(70, 40)], [Vector2(55, -180), Vector2(75, 42)], [Vector2(0, -225), Vector2(95, 50)], [Vector2(-10, -150), Vector2(60, 26)]]
	for k in kronen:
		_form(_ellipse(b + k[0], k[1]), S.LAUB[0])
	for k in kronen:
		draw_colored_polygon(_ellipse(b + k[0] + Vector2(6, -8), k[1] * Vector2(0.85, 0.7)), S.LAUB[1])
	for k in kronen:
		draw_colored_polygon(_ellipse(b + k[0] + Vector2(14, -16), k[1] * Vector2(0.45, 0.35)), S.LAUB[2])
	for p in [Vector2(-40, -200), Vector2(30, -165), Vector2(-85, -160), Vector2(85, -175), Vector2(10, -250), Vector2(-20, -140)]:
		S.glimmen(self, b + p, 7.0, S.FRUCHT)
		draw_circle(b + p, 7.0, S.UMRISS)
		draw_circle(b + p, 5.0, S.FRUCHT)


func _ellipse(m: Vector2, r: Vector2, n := 24) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(m + Vector2(cos(a) * r.x, sin(a) * r.y))
	return p
