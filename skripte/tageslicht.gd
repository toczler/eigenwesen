extends Node2D
## A visual cycle on the saved simulation clock, independent of frame rate and RNG.
const C = preload("res://skripte/konst.gd")
const DAUER := 1800.0  # thirty game minutes; starts in daylight
var spiel: Node
var kulisse: Node
var lampen: Array[PointLight2D] = []
var herdlichter := {}
var textur: GradientTexture2D

static func nacht(zeit: float) -> float:
	var phase := fposmod(zeit,DAUER)/DAUER
	return smoothstep(0.42,0.58,phase)-smoothstep(0.82,1.0,phase)

static func phase_name(zeit: float) -> String:
	var phase := fposmod(zeit,DAUER)/DAUER
	if phase>=0.82: return "Morgen"
	if phase>=0.58: return "Nacht"
	if phase>=0.42: return "Abend"
	return "Tag"

static func weltfarbe(zeit: float, kaelte: float) -> Color:
	return Color.WHITE.lerp(Color(0.43,0.50,0.66),nacht(zeit))*Color.WHITE.lerp(Color(0.74,0.84,1.0),clampf(kaelte,0,1)*0.8)

func _ready() -> void:
	textur = GradientTexture2D.new()
	textur.width = 256
	textur.height = 256
	textur.fill = GradientTexture2D.FILL_RADIAL
	textur.fill_from = Vector2(0.5,0.5)
	textur.fill_to = Vector2(1.0,0.5)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.25,0.65,1.0])
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.8),Color(1,1,1,0.25),Color(1,1,1,0)])
	textur.gradient = gradient
	# The three room lamps and the original warming lamp retain their world anchors.
	for p in [Vector2(1260,434),Vector2(1490,284),Vector2(1300,134),Vector2(1180,311)]:
		var licht := _licht()
		licht.position = p
		lampen.append(licht)

func _licht() -> PointLight2D:
	var licht := PointLight2D.new()
	licht.texture = textur
	licht.texture_scale = 1.25
	licht.color = Color("ffd9a1")
	licht.energy = 0
	add_child(licht)
	return licht

func aktualisieren() -> void:
	if not is_instance_valid(spiel): return
	var dunkel := nacht(spiel.zeit)
	spiel.frost_farbe.color = weltfarbe(spiel.zeit,spiel.kaelte)
	if is_instance_valid(kulisse):
		if absf(kulisse.nacht-dunkel)>0.001:
			kulisse.nacht = dunkel
			kulisse.himmel.queue_redraw()
	for licht in lampen: licht.energy = dunkel*0.9
	for m in herdlichter.keys():
		if not is_instance_valid(m):
			herdlichter[m].queue_free()
			herdlichter.erase(m)
	for m in spiel.moebel:
		if m.kat != C.K_HERD: continue
		if not herdlichter.has(m): herdlichter[m] = _licht()
		var licht: PointLight2D = herdlichter[m]
		licht.position = m.position+Vector2(0,-25)
		licht.color = Color("ffc48c")
		licht.energy = dunkel*0.8 if m.aktiv and m.brennstoff>0 else 0.0

func _process(_delta: float) -> void:
	aktualisieren()
