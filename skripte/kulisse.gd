extends Node2D
## Paper sky, three rolling hill ranges with parallax and haze,
## slow cloud streaks. Everything is drawn once; only the layer positions change.

const S = preload("res://skripte/stimmung.gd")

const TAG := 1800.0  # Tageslicht.DAUER
const BASIS: Array[float] = [430.0, 500.0, 580.0]

var nacht := 0.0
var roete := 0.0  # glow of sunset and sunrise
var zeit := 0.0
const DRIFT := 110.0  # how far sun, moon and stars shift from one end of the islands to the other
var gestirne: Control  # sun and moon wander over the sky on their own canvas item
var _gestirn_phase := -1.0
var frost := 0.0  # cools the sky (the world itself is tinted by the canvas colour)
var regen := 0.0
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
	gestirne = Control.new()
	gestirne.set_anchors_preset(Control.PRESET_FULL_RECT)
	gestirne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gestirne.draw.connect(_gestirne_zeichnen)
	ebene.add_child(gestirne)
	for i in 3:
		var n := Node2D.new()
		n.z_index = -9 + i
		n.light_mask = 2  # room lamps and hearths do not shine on distant hills
		n.draw.connect(_berge_zeichnen.bind(n, i))
		add_child(n)
		for j in 7: _teil(n, _ruine_zeichnen.bind(i, j))
		_teil(n, _dunst_zeichnen.bind(i))
		schichten.append([n, [0.15, 0.3, 0.5][i]])
	wolken = Node2D.new()
	wolken.z_index = -5
	add_child(wolken)
	for i in 14: _teil(wolken, _wolke_zeichnen.bind(i))


## A child canvas item with its own drawing, culled by the renderer when it is off screen.
func _teil(eltern: Node2D, malen: Callable) -> void:
	var n := Node2D.new()
	n.light_mask = 2
	n.draw.connect(func(): malen.call(n))
	eltern.add_child(n)


func _process(_delta: float) -> void:
	var phase := fposmod(zeit, TAG) / TAG
	if absf(phase - _gestirn_phase) > 0.0002:
		_gestirn_phase = phase
		gestirne.queue_redraw()
	if kamera == null:
		return
	var cx := kamera.get_screen_center_position().x
	# 25.12.2026: the sky has its own depth. Glued to the screen, sun and moon seemed to be pushed
	# along by the creature panel whenever the camera moved.
	gestirne.position.x = -DRIFT * clampf((cx - (kamera.limit_left + kamera.limit_right) * 0.5) / maxf(1.0, (kamera.limit_right - kamera.limit_left) * 0.5), -1.0, 1.0)
	for s in schichten:
		s[0].position.x = cx * s[1]
	wolken.position.x = cx * 0.6 + fmod(Time.get_ticks_msec() / 1000.0 * 4.0, 2400.0) - 1200.0


func _himmel_zeichnen() -> void:
	var g := himmel.size
	var n: int = S.HIMMEL.size()
	# Blend between paper washes instead of visible horizontal colour steps.
	for i in 96:
		var t := float(i)/95.0
		var stufe := t*float(n-1)
		var index := mini(int(stufe),n-2)
		var farbe: Color = S.HIMMEL[index].lerp(S.HIMMEL[index+1],stufe-index)
		var dunkel := Color("202b43").lerp(Color("3b4759"),t)
		farbe = farbe.lerp(Color("cfdbe2").lerp(Color("e9ecea"),t),frost*0.85).lerp(Color("b9bdb4").lerp(Color("d6d2c1"),t),regen*0.75)
		# dusk: dull violet above, apricot over the hills
		farbe = farbe.lerp(Color("a598a8").lerp(Color("f0ab78"),smoothstep(0.05,0.62,t)),roete*0.85*(1.0-regen*0.6))
		dunkel = dunkel.lerp(Color("8a6470"),roete*0.7*smoothstep(0.25,0.65,t))
		himmel.draw_rect(Rect2(0,g.y*i/96.0,g.x,g.y/96.0+1),farbe.lerp(dunkel,nacht))
	# Warm paper fibres, fixed to the page rather than crawling across the scene.
	var fasern := PackedVector2Array()
	for i in 1100:
		var von := Vector2(fmod(float(i * 347),maxf(1,g.x)),fmod(float(i * 173),maxf(1,g.y)))
		fasern.append_array([von,von+Vector2(2+(i%3),0.4)])
	himmel.draw_multiline(fasern,Color(S.UMRISS,0.035),1)


## Sun by day and moon by night rise and set behind the hills on the same wide arc. The moon goes
## through its phases in eight nights, from crescent to full and back.
func _gestirne_zeichnen() -> void:
	var phase := fposmod(zeit, TAG) / TAG
	var g := gestirne.size
	if nacht > 0.01:
		# Sparse engraved stars; fixed positions never consume the world's RNG.
		for i in 105:
			var p := Vector2(fmod(i*173.7+43,g.x+2.0*DRIFT)-DRIFT,fmod(i*97.3+21,g.y*0.52))
			gestirne.draw_circle(p,0.55+(i%4)*0.25,Color(0.91,0.88,0.73,nacht*nacht*(0.35+0.15*(i%4))),true,-1,true)
	var klar := (1.0 - regen * 0.85)
	var u := fposmod(phase - 0.90, 1.0) / 0.60
	if u < 1.0:
		var p := _bahn(u, g)
		var f := Color("f6e3ad").lerp(Color("ee9a5c"), roete)
		for i in 5: gestirne.draw_circle(p, 74.0 - i * 11.0, Color(f, 0.055 * klar), true, -1.0, true)
		var strahlen := PackedVector2Array()
		for i in 24:
			var r := Vector2.from_angle(TAU * i / 24.0 + 0.05)
			strahlen.append_array([p + r * 31.0, p + r * (39.0 if i % 2 else 46.0)])
		gestirne.draw_multiline(strahlen, Color("b98a4d", 0.45 * klar), 1.1, true)
		gestirne.draw_circle(p, 25.0, Color(f, klar), true, -1.0, true)
		gestirne.draw_arc(p, 25.0, 0, TAU, 48, Color("a8743f", 0.6 * klar), 1.1, true)
	u = fposmod(phase - 0.50, 1.0) / 0.44
	if u < 1.0 and nacht > 0.05:
		var p := _bahn(u, g)
		var tag := (int(zeit / TAG) + 1) % 8  # never quite empty: a new moon would have no area to paint
		var voll := 0.5 - 0.5 * cos(TAU * (tag + 1.0) / 9.0)  # lit part of the disc
		var rechts := tag < 4
		var a := nacht * klar
		for i in 4: gestirne.draw_circle(p, 58.0 - i * 10.0, Color(0.88, 0.86, 0.74, 0.035 * a * (0.5 + voll)), true, -1.0, true)
		gestirne.draw_circle(p, 20.0, Color(0.42, 0.47, 0.58, 0.55 * a), true, -1.0, true)
		var hell := PackedVector2Array()
		for i in 25:  # the lit limb, then back along the terminator
			var w := -PI / 2 + PI * i / 24.0
			hell.append(p + Vector2(cos(w) * (1.0 if rechts else -1.0), sin(w)) * 20.0)
		for i in range(23, 0, -1):
			var w := -PI / 2 + PI * i / 24.0
			hell.append(p + Vector2(cos(w) * (1.0 - 2.0 * voll) * (1.0 if rechts else -1.0), sin(w)) * 20.0)
		gestirne.draw_colored_polygon(hell, Color(0.93, 0.89, 0.74, a))
		hell.append(hell[0])
		gestirne.draw_polyline(hell, Color(0.93, 0.89, 0.74, a), 1.0, true)
		for k in [Vector2(-6, -5), Vector2(4, 3), Vector2(-3, 8), Vector2(8, -8)]:
			if Geometry2D.is_point_in_polygon(p + k, hell): gestirne.draw_arc(p + k, 2.6, 0.4, 3.6, 10, Color(0.62, 0.58, 0.47, 0.8 * a), 0.9, true)


## Index into C.SCHAU of the light at a point of the screen: 8 sun, 9 moon, -1 none.
func gestirn_bei(p: Vector2) -> int:
	var phase := fposmod(zeit, TAG) / TAG
	p -= gestirne.position
	var u := fposmod(phase - 0.90, 1.0) / 0.60
	if u < 1.0 and regen < 0.5 and p.distance_to(_bahn(u, gestirne.size)) < 34.0: return 8
	u = fposmod(phase - 0.50, 1.0) / 0.44
	if u < 1.0 and nacht > 0.3 and p.distance_to(_bahn(u, gestirne.size)) < 30.0: return 9
	return -1


static func _bahn(u: float, g: Vector2) -> Vector2:
	var links := minf(345.0 + 50.0 + DRIFT, g.x * 0.42)  # clear of the creature panel, wherever the camera is
	return Vector2(lerpf(links, g.x - 50.0 - DRIFT, u), g.y * (0.45 - 0.31 * sin(PI * u)))


func _berge_zeichnen(n: Node2D, i: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7 + i
	var basis := BASIS[i]
	var hoehe: float = [170.0, 140.0, 110.0][i]
	var pts := PackedVector2Array()
	var x := -3200.0
	while x < 4200.0:
		pts.append(Vector2(x, basis - r.randf_range(0.2, 1.0) * hoehe))
		x += r.randf_range(80.0, 220.0)
		pts.append(Vector2(x, basis - r.randf_range(0.0, 0.35) * hoehe))
		x += r.randf_range(60.0, 160.0)
	pts = S.kurve(pts)
	pts.append(Vector2(4200, 1600))
	pts.append(Vector2(-3200, 1600))
	S.lasur(n,pts, S.BERGE[i])
	# a few pen strokes follow the slopes, fading into the distance with each range
	var hang := PackedVector2Array()
	for k in range(6, pts.size() - 8, 3):
		var p: Vector2 = pts[k]
		var d := (pts[k + 1] - pts[k - 1]).normalized()
		if absf(d.y) < 0.12: continue
		var los := p + Vector2(0, 7.0 + S.rausch(p.x) * 16.0)
		hang.append_array([los, los + d * (9.0 + S.rausch(p.y) * 14.0)])
	n.draw_multiline(hang, Color(S.UMRISS, 0.05 + i * 0.035), 0.9, true)


func _dunst_zeichnen(n: Node2D, i: int) -> void:
	var basis := BASIS[i]
	# haze in front of the range, rising softly (a plain rectangle showed a straight edge)
	n.draw_polygon(PackedVector2Array([Vector2(-3200, basis - 130), Vector2(4200, basis - 130), Vector2(4200, basis + 90), Vector2(-3200, basis + 90)]),
		PackedColorArray([Color(S.HIMMEL[2], 0.0), Color(S.HIMMEL[2], 0.0), Color(S.HIMMEL[2], 0.34), Color(S.HIMMEL[2], 0.34)]))
	n.draw_rect(Rect2(-3200, basis + 90, 7400, 1500), Color(S.HIMMEL[2], 0.34))


## Ruined towers and arcades. 25.12.2026: spires, broken walls and window slits; the plain
## round-headed shafts looked like capsules. Each group is its own canvas item, so groups outside
## the camera cost nothing.
func _ruine_zeichnen(n: Node2D, i: int, j: int) -> void:
	var basis := BASIS[i]
	var px := -2600.0 + j * 1020.0 + i * 190.0
	var h := 105.0 + float((j * 47 + i * 31) % 130)
	var farbe: Color = S.BERGE[i].lerp(S.HIMMEL[4],0.30).darkened(0.045)
	var tinte := Color(S.UMRISS, 0.10 + i * 0.05)
	for k in 3:
		var ax := px + 26 + k * 34
		var ay := basis - h * 0.55
		if k > 0: n.draw_colored_polygon(PackedVector2Array([Vector2(ax - 1, ay), Vector2(ax + 6, ay), Vector2(ax + 7, basis + 60), Vector2(ax - 2, basis + 60)]), farbe)
		if (j + k + i) % 5 == 4: continue  # a fallen arch
		var bogen := PackedVector2Array()
		for v in 25:
			var a := PI + PI * v / 24.0
			bogen.append(Vector2(ax+18,ay+2)+Vector2(cos(a)*16,sin(a)*22))
		n.draw_polyline(bogen,farbe,6.0,true)
	for turm in 2:
		_turm(n, px + 126.0 * turm, basis + 60.0, h * (0.80 + 0.12 * ((j + turm + i) % 3)) + 60.0, (j * 2 + turm + i) % 3, farbe, tinte)


## One distant tower on its foot line: 0 = pointed roof, 1 = broken wall, 2 = open belfry.
func _turm(n: Node2D, x: float, fuss: float, h: float, art: int, farbe: Color, tinte: Color) -> void:
	var oben := fuss - h
	var b := 15.0
	var umriss := PackedVector2Array([Vector2(x - b - 3, fuss), Vector2(x - b, oben + 34)])
	match art:
		0: umriss.append_array([Vector2(x - b, oben + 26), Vector2(x - b - 4, oben + 24), Vector2(x - 2, oben - 16), Vector2(x, oben - 24), Vector2(x + 2, oben - 16), Vector2(x + b + 4, oben + 24), Vector2(x + b, oben + 26)])
		1: umriss.append_array([Vector2(x - b, oben + 6), Vector2(x - 9, oben + 3), Vector2(x - 6, oben + 13), Vector2(x, oben + 16), Vector2(x + 3, oben + 28), Vector2(x + 9, oben + 31), Vector2(x + b, oben + 44)])
		2: umriss.append_array([Vector2(x - b, oben + 8), Vector2(x - b - 3, oben + 8), Vector2(x - b - 3, oben), Vector2(x - 8, oben), Vector2(x - 8, oben + 4), Vector2(x - 3, oben + 4), Vector2(x - 3, oben), Vector2(x + 3, oben), Vector2(x + 3, oben + 4), Vector2(x + 8, oben + 4), Vector2(x + 8, oben), Vector2(x + b + 3, oben), Vector2(x + b + 3, oben + 8), Vector2(x + b, oben + 8)])
	umriss.append_array([Vector2(x + b, oben + 46), Vector2(x + b + 3, fuss)])
	S.lasur(n, umriss, farbe)
	n.draw_polyline(umriss, tinte, 0.9, true)
	# window slits and a little shade on one side
	for k in 2:
		var y := oben + 44.0 + k * 38.0
		if y < fuss - 60.0:
			S.lasur(n, S.bogen(Vector2(x - 3, y + 13), 6, 13), farbe.darkened(0.16))
	var schatten := PackedVector2Array()
	var y := oben + 50.0
	while y < fuss - 60.0:
		schatten.append_array([Vector2(x + 6, y + 5), Vector2(x + b, y)])
		y += 6.0
	if schatten.size() > 1: n.draw_multiline(schatten, tinte, 0.7, true)


## Clouds: a billowed top over a flat base with a few engraved strokes (were plain flat ovals).
func _wolke_zeichnen(n: Node2D, i: int) -> void:
	var p := Vector2(-2800.0 + i * 460.0 + S.rausch(i) * 260.0, 40.0 + S.rausch(i * 3.3) * 190.0)
	var b := 90.0 + S.rausch(i * 5.1) * 130.0
	var ballen := 4 + int(S.rausch(i * 2.2) * 3.0)
	var rand := PackedVector2Array([p + Vector2(4, 0)])
	for k in ballen:
		var r := b / ballen * 0.5
		var hoch := r * (0.8 + 1.0 * sin(PI * (k + 0.5) / ballen)) * (0.8 + S.rausch(i * 9.0 + k) * 0.4)
		for v in 9:
			var a := PI * 1.12 + PI * 0.76 * v / 8.0  # neighbouring billows meet above the base
			rand.append(p + Vector2((k * 2 + 1) * r + cos(a) * r, sin(a) * hoch - 1.0))
	rand.append(p + Vector2(b - 4, 0))
	S.lasur(n, rand, Color(S.HIMMEL[0].lightened(0.35), 0.55))
	n.draw_polyline(rand, Color(S.UMRISS, 0.22), 1.0, true)
	var striche := PackedVector2Array()
	for k in 4:
		var x0 := b * (0.1 + S.rausch(i + k * 1.3) * 0.35)
		striche.append_array([p + Vector2(x0, -2.5 - k * 3.0), p + Vector2(x0 + b * (0.5 - k * 0.09), -2.5 - k * 3.0)])
	n.draw_multiline(striche, Color(S.UMRISS, 0.13), 0.8, true)
