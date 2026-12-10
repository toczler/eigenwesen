extends Node2D
## The floating island: ground shape, sky, tree, pond. Drawn once with _draw.

const C = preload("res://skripte/konst.gd")

const links := 120.0
const rechts := 2280.0
const BAUM_X := 520.0
const TEICH_A := 1880.0
const TEICH_B := 2100.0
const HOEHLE_X := 2225.0  # the Grummel's cave

var zeit := 0.0


func boden_y(x: float) -> float:
	return 560.0 + 22.0 * sin(x * 0.0042) + 12.0 * sin(x * 0.011 + 1.3)


func _process(delta: float) -> void:
	zeit += delta
	queue_redraw()


func _wolke(p: Vector2, s: float, farbe: Color) -> void:
	for o in [Vector2(0, 0), Vector2(30, -14), Vector2(62, -4), Vector2(36, 6)]:
		draw_circle(p + o * s, 26.0 * s, farbe)


func _draw() -> void:
	# sky with bands (no smooth gradients)
	draw_rect(Rect2(-2000, -1500, 6400, 1100), Color("6aa9d9"))
	draw_rect(Rect2(-2000, -400, 6400, 500), Color("86bde3"))
	draw_rect(Rect2(-2000, 100, 6400, 500), Color("a5d0ec"))
	draw_rect(Rect2(-2000, 600, 6400, 1400), Color("c4e2f3"))
	# far islands
	for f in [[Vector2(-300, 300), 0.6], [Vector2(2700, 200), 0.8], [Vector2(1200, 90), 0.4]]:
		var p: Vector2 = f[0]
		var s: float = f[1]
		var poly := PackedVector2Array([p + Vector2(-140, 0) * s, p + Vector2(140, 0) * s, p + Vector2(60, 90) * s, p + Vector2(0, 160) * s, p + Vector2(-70, 80) * s])
		draw_colored_polygon(poly, Color("9fb7c9"))
		draw_rect(Rect2(p + Vector2(-140, -10) * s, Vector2(280, 12) * s), Color("8fbf9a"))
	# drifting clouds
	for i in 5:
		var x := fmod(zeit * (6.0 + i) + i * 700.0, 3600.0) - 800.0
		_wolke(Vector2(x, 60.0 + 70.0 * (i % 3)), 1.0 + 0.3 * (i % 2), Color(1, 1, 1, 0.85))
	# island body
	var oben := PackedVector2Array()
	var x := links - 60.0
	while x <= rechts + 60.0:
		oben.append(Vector2(x, boden_y(x)))
		x += 20.0
	var koerper := oben.duplicate()
	var unten := [Vector2(rechts + 60, 620), Vector2(rechts - 40, 760), Vector2(1900, 820), Vector2(1600, 980),
		Vector2(1300, 1060), Vector2(1150, 1220), Vector2(980, 1050), Vector2(700, 960), Vector2(420, 840),
		Vector2(200, 740), Vector2(links - 60, 620)]
	for p in unten:
		koerper.append(p)
	draw_colored_polygon(koerper, Color("8a6248"))
	# rock layers
	draw_colored_polygon(PackedVector2Array([Vector2(420, 700), Vector2(1900, 700), Vector2(1600, 900), Vector2(1300, 980), Vector2(700, 900)]), Color("745039"))
	draw_colored_polygon(PackedVector2Array([Vector2(900, 900), Vector2(1450, 900), Vector2(1150, 1150)]), Color("5f412e"))
	koerper.append(koerper[0])
	draw_polyline(koerper, C.UMRISS, 4.0)
	# grass strip
	var gras := oben.duplicate()
	for i in range(oben.size() - 1, -1, -1):
		gras.append(oben[i] + Vector2(0, 26))
	draw_colored_polygon(gras, Color("6fbf4a"))
	draw_polyline(oben, C.UMRISS, 4.0)
	for i in range(0, oben.size(), 2):
		var g := oben[i]
		draw_line(g, g + Vector2(4, -9), Color("4f9a34"), 3.0)
	# pond
	var teich := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var tx := lerpf(TEICH_A, TEICH_B, t)
		teich.append(Vector2(tx, boden_y(tx) + 2.0 + sin(t * PI) * 34.0))
	draw_colored_polygon(teich, Color("4aa3d9"))
	draw_polyline(teich, C.UMRISS, 3.0)
	draw_line(Vector2(TEICH_A + 30, boden_y(TEICH_A + 30) + 8), Vector2(TEICH_A + 80, boden_y(TEICH_A + 80) + 8), Color("bfe6fb"), 3.0)
	# bridge over the pond
	var brett := PackedVector2Array()
	for i in 12:
		var tx := lerpf(TEICH_A - 10, TEICH_B + 10, i / 11.0)
		brett.append(Vector2(tx, boden_y(tx) + 1))
	for i in range(brett.size() - 1, -1, -1):
		brett.append(brett[i] + Vector2(0, 9))
	draw_colored_polygon(brett, Color("b07c4a"))
	brett.append(brett[0])
	draw_polyline(brett, C.UMRISS, 3.0)
	for i in range(1, 22):
		var tx := lerpf(TEICH_A - 10, TEICH_B + 10, i / 22.0)
		draw_line(Vector2(tx, boden_y(tx) + 1), Vector2(tx, boden_y(tx) + 10), Color("80552e"), 2.0)
	for tx in [TEICH_A + 20, (TEICH_A + TEICH_B) / 2.0, TEICH_B - 20]:
		draw_line(Vector2(tx, boden_y(tx) + 9), Vector2(tx, boden_y(tx) + 30), C.UMRISS, 5.0)
		draw_line(Vector2(tx, boden_y(tx) + 9), Vector2(tx, boden_y(tx) + 30), Color("80552e"), 3.0)
	# the cave of the Grummel
	var h := Vector2(HOEHLE_X, boden_y(HOEHLE_X) + 4)
	var huegel := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		huegel.append(h + Vector2(cos(a) * 70.0, sin(a) * 62.0))
	draw_colored_polygon(huegel, Color("8a8478"))
	huegel.append(huegel[0])
	draw_polyline(huegel, C.UMRISS, 4.0)
	var loch := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		loch.append(h + Vector2(cos(a) * 30.0, sin(a) * 38.0))
	draw_colored_polygon(loch, Color("2b2530"))
	draw_polyline(loch, C.UMRISS, 3.0)
	for p in [Vector2(-50, -20), Vector2(42, -34), Vector2(-28, -50)]:
		draw_circle(h + p, 5.0, Color("9f998c"))
	# tree
	var b := Vector2(BAUM_X, boden_y(BAUM_X))
	var stamm := PackedVector2Array([b + Vector2(-16, 4), b + Vector2(16, 4), b + Vector2(10, -150), b + Vector2(-10, -150)])
	draw_colored_polygon(stamm, Color("7b5233"))
	stamm.append(stamm[0])
	draw_polyline(stamm, C.UMRISS, 3.0)
	for k in [[Vector2(0, -210), 90.0], [Vector2(-70, -170), 60.0], [Vector2(70, -175), 62.0], [Vector2(0, -150), 58.0]]:
		draw_circle(b + k[0], k[1] + 4.0, C.UMRISS)
	for k in [[Vector2(0, -210), 90.0, "3f9a46"], [Vector2(-70, -170), 60.0, "4aa650"], [Vector2(70, -175), 62.0, "4aa650"], [Vector2(0, -150), 58.0, "55b55a"]]:
		draw_circle(b + k[0], k[1], Color(k[2]))
	for p in [Vector2(-40, -230), Vector2(30, -190), Vector2(-80, -160), Vector2(80, -150), Vector2(10, -250)]:
		draw_circle(b + p, 7.0, Color("e2503f"))
	# small rocks and flowers
	for fx in [300.0, 860.0, 1240.0, 1650.0, 2200.0]:
		var p := Vector2(fx, boden_y(fx) + 2)
		draw_circle(p, 6.0, C.UMRISS)
		draw_circle(p, 4.5, Color("f5f0e0") if int(fx) % 3 == 0 else Color("f2a7c3"))
