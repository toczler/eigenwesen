extends Node2D
## Backdrop: sky, moon, stars (fixed on screen), three mountain ranges with parallax and haze,
## slow cloud streaks. Everything is drawn once; only the layer positions change.

const S = preload("res://skripte/stimmung.gd")

var kamera: Camera2D
var himmel: Control
var schichten: Array = []  # [node, parallax factor]
var wolken: Node2D


func _ready() -> void:
	var ebene := CanvasLayer.new()
	ebene.layer = -10
	add_child(ebene)
	himmel = Control.new()
	himmel.set_anchors_preset(Control.PRESET_FULL_RECT)
	himmel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	himmel.draw.connect(_himmel_zeichnen)
	himmel.resized.connect(himmel.queue_redraw)
	ebene.add_child(himmel)
	for i in 3:
		var n := Node2D.new()
		n.z_index = -9 + i
		n.draw.connect(_berge_zeichnen.bind(n, i))
		add_child(n)
		schichten.append([n, [0.15, 0.3, 0.5][i]])
	wolken = Node2D.new()
	wolken.z_index = -5
	wolken.draw.connect(_wolken_zeichnen)
	add_child(wolken)


func _process(_delta: float) -> void:
	if kamera == null:
		return
	var cx := kamera.get_screen_center_position().x
	for s in schichten:
		s[0].position.x = cx * s[1]
	wolken.position.x = cx * 0.6 + fmod(Time.get_ticks_msec() / 1000.0 * 4.0, 2400.0) - 1200.0


func _himmel_zeichnen() -> void:
	var g := himmel.size
	var n: int = S.HIMMEL.size()
	for i in n:
		himmel.draw_rect(Rect2(0, g.y * 0.62 * i / n, g.x, g.y * 0.62 / n + 1), S.HIMMEL[i])
	himmel.draw_rect(Rect2(0, g.y * 0.62, g.x, g.y * 0.4), S.HIMMEL[n - 1])
	# stars (fixed pattern)
	var r := RandomNumberGenerator.new()
	r.seed = 42
	for i in 90:
		var p := Vector2(r.randf() * g.x, r.randf() * g.y * 0.45)
		var gr := 1.0 if r.randf() < 0.8 else 2.0
		himmel.draw_rect(Rect2(p, Vector2(gr, gr)), Color(S.STERN, r.randf_range(0.4, 1.0)))
	# A scanline disc with a broken shadow, deliberately free of a soft halo.
	var m := Vector2(g.x * 0.78, g.y * 0.2).snapped(Vector2(4, 4))
	for y in range(-60, 61, 4):
		var w := floorf(sqrt(maxf(0, 62.0 * 62.0 - y * y)) / 4.0) * 4.0
		himmel.draw_rect(Rect2(m + Vector2(-w, y), Vector2(w * 2, 4)), S.MOND)
		if y > -44 and y < 44:
			himmel.draw_rect(Rect2(m + Vector2(w * 0.1, y), Vector2(w * 0.9, 4)), S.MOND_DUNKEL)
	for k in [Rect2(-28, -24, 12, 8), Rect2(-8, 24, 16, 4), Rect2(12, -36, 8, 8)]:
		himmel.draw_rect(Rect2(m + k.position, k.size), S.MOND_DUNKEL)



func _berge_zeichnen(n: Node2D, i: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7 + i
	var basis: float = [430.0, 500.0, 580.0][i]
	var hoehe: float = [170.0, 140.0, 110.0][i]
	var pts := PackedVector2Array()
	var x := -3200.0
	while x < 4200.0:
		pts.append(Vector2(x, basis - r.randf_range(0.2, 1.0) * hoehe))
		x += r.randf_range(80.0, 220.0)
		pts.append(Vector2(x, basis - r.randf_range(0.0, 0.35) * hoehe))
		x += r.randf_range(60.0, 160.0)
	pts.append(Vector2(4200, 1600))
	pts.append(Vector2(-3200, 1600))
	n.draw_colored_polygon(pts, S.BERGE[i])
	# lit edges on the right side of each peak
	for j in range(0, pts.size() - 3, 2):
		n.draw_line(pts[j], pts[j + 1], Color(S.HIMMEL[5], 0.25 + i * 0.1), 2.0)
	# Broken arcades and narrow towers sit in the existing parallax layers.
	for j in 7:
		var px := -2600.0 + j * 1020.0 + i * 190.0
		var h := 105.0 + float((j * 47 + i * 31) % 130)
		var farbe: Color = S.BERGE[i].darkened(0.18)
		for seite in [0.0, 126.0]:
			n.draw_rect(Rect2(px + seite, basis - h, 26, h + 40), farbe)
			n.draw_colored_polygon(PackedVector2Array([Vector2(px + seite - 4, basis - h), Vector2(px + seite + 13, basis - h - 36), Vector2(px + seite + 30, basis - h)]), farbe)
		for k in 3:
			var ax := px + 26 + k * 34
			var ay := basis - h * 0.55
			n.draw_rect(Rect2(ax, ay, 5, h * 0.55 + 40), farbe)
			n.draw_polyline(PackedVector2Array([Vector2(ax + 2, ay + 2), Vector2(ax + 17, ay - 20), Vector2(ax + 34, ay + 2)]), farbe, 7.0)
	# haze in front of the range
	n.draw_rect(Rect2(-3200, basis - 30, 7400, 1700), S.DUNST)


func _wolken_zeichnen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in 16:
		var p := Vector2(r.randf_range(-2800, 3600), r.randf_range(40, 260))
		var b := r.randf_range(120, 320)
		wolken.draw_rect(Rect2(p, Vector2(b, 6)), Color(S.HIMMEL[5], 0.35))
		wolken.draw_rect(Rect2(p + Vector2(b * 0.2, 6), Vector2(b * 0.7, 4)), Color(S.HIMMEL[4], 0.3))
