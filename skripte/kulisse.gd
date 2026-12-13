extends Node2D
## Paper sky, three rolling hill ranges with parallax and haze,
## slow cloud streaks. Everything is drawn once; only the layer positions change.

const S = preload("res://skripte/stimmung.gd")

var nacht := 0.0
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
	# Blend between paper washes instead of visible horizontal colour steps.
	for i in 96:
		var t := float(i)/95.0
		var stufe := t*float(n-1)
		var index := mini(int(stufe),n-2)
		var farbe: Color = S.HIMMEL[index].lerp(S.HIMMEL[index+1],stufe-index)
		var dunkel := Color("202b43").lerp(Color("3b4759"),t)
		himmel.draw_rect(Rect2(0,g.y*i/96.0,g.x,g.y/96.0+1),farbe.lerp(dunkel,nacht))
	if nacht > 0.01:
		# Sparse engraved stars; fixed positions never consume the world's RNG.
		for i in 45:
			var p := Vector2(fmod(i*173.7+43,g.x),fmod(i*97.3+21,g.y*0.52))
			himmel.draw_circle(p,0.7+(i%3)*0.25,Color(0.91,0.88,0.73,nacht*0.7),true,-1,true)
		var mond := Vector2(g.x*0.79,g.y*0.18)
		himmel.draw_circle(mond,19,Color(0.88,0.84,0.68,nacht),true,-1,true)
		himmel.draw_circle(mond+Vector2(7,-4),17,Color(0.17,0.21,0.30,nacht),true,-1,true)
	# Warm paper fibres, fixed to the page rather than crawling across the scene.
	for i in 1100:
		var x := fmod(float(i * 347),maxf(1,g.x))
		var y := fmod(float(i * 173),maxf(1,g.y))
		himmel.draw_line(Vector2(x,y),Vector2(x+2+(i%3),y+0.4),Color(S.UMRISS,0.035),1)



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
	pts = S.kurve(pts)
	pts.append(Vector2(4200, 1600))
	pts.append(Vector2(-3200, 1600))
	S.lasur(n,pts, S.BERGE[i])
	# Broken arcades and narrow towers sit in the existing parallax layers.
	for j in 7:
		var px := -2600.0 + j * 1020.0 + i * 190.0
		var h := 105.0 + float((j * 47 + i * 31) % 130)
		var farbe: Color = S.BERGE[i].lerp(S.HIMMEL[4],0.30).darkened(0.045)
		for turm in 2:
			var tx := px+126.0*turm
			var th := h*(0.76+0.10*((j+turm+i)%3))
			var y := basis-th
			# Tapered shoulders and low cupolas vary the distant silhouette.
			var profil := PackedVector2Array([Vector2(tx,basis+40),Vector2(tx,y+8)])
			for v in 17:
				var a := PI+PI*v/16.0
				profil.append(Vector2(tx+13,y+8)+Vector2(cos(a)*13,sin(a)*(14+float((j+turm)%3)*6)))
			profil.append(Vector2(tx+26,basis+40))
			S.lasur(n,profil,farbe)
		for k in 3:
			var ax := px + 26 + k * 34
			var ay := basis - h * 0.55
			n.draw_rect(Rect2(ax, ay, 5, h * 0.55 + 40), farbe)
			var bogen := PackedVector2Array()
			for v in 25:
				var a := PI + PI * v / 24.0
				bogen.append(Vector2(ax+18,ay+2)+Vector2(cos(a)*16,sin(a)*22))
			n.draw_polyline(bogen,farbe,5.0,true)
	# haze in front of the range
	n.draw_rect(Rect2(-3200, basis - 30, 7400, 1700), S.DUNST)


func _wolken_zeichnen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in 16:
		var p := Vector2(r.randf_range(-2800, 3600), r.randf_range(40, 260))
		var b := r.randf_range(120, 320)
		var rand := PackedVector2Array()
		for j in 40:
			var a := TAU*j/40.0
			rand.append(p+Vector2(b*0.5,4)+Vector2(cos(a)*b*0.5,sin(a)*5))
		S.lasur(wolken,rand,Color(S.HIMMEL[5],0.35))
