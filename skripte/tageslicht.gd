extends Node2D
## A visual cycle on the saved simulation clock, independent of frame rate and RNG.
const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")
const DAUER := 1800.0  # thirty game minutes; starts in daylight
var spiel: Node
var kulisse: Node
var lampen: Array[PointLight2D] = []
var herdlichter := {}
var fenster: Node2D
var _fenster_stand := Vector2.ZERO
var textur: GradientTexture2D

static func nacht(zeit: float) -> float:
	var phase := fposmod(zeit,DAUER)/DAUER
	return smoothstep(0.42,0.58,phase)-smoothstep(0.82,1.0,phase)

## Warm glow of sunset and sunrise, 0..1; fades out in the middle of the night and by day.
static func roete(zeit: float) -> float:
	var phase := fposmod(zeit,DAUER)/DAUER
	return maxf(smoothstep(0.38,0.49,phase)-smoothstep(0.49,0.60,phase), smoothstep(0.82,0.91,phase)-smoothstep(0.91,1.0,phase))

## The clock on the wall: midnight falls into the middle of the dark hours, a new world starts
## in the morning. Steps of ten minutes keep the label calm.
static func uhrzeit(zeit: float) -> String:
	var minuten := int(fposmod(fposmod(zeit,DAUER)/DAUER*1440.0+495.0,1440.0)/10.0+0.001)*10
	return "%02d:%02d" % [minuten/60,minuten%60]

static func phase_name(zeit: float) -> String:
	var phase := fposmod(zeit,DAUER)/DAUER
	if phase>=0.82: return "Morgen"
	if phase>=0.58: return "Nacht"
	if phase>=0.42: return "Abend"
	return "Tag"

static func weltfarbe(zeit: float, kaelte: float) -> Color:
	return Color.WHITE.lerp(Color(0.46,0.52,0.68),nacht(zeit))*Color.WHITE.lerp(Color(1.0,0.88,0.78),roete(zeit)*0.8*(1.0-nacht(zeit)*0.85))*Color.WHITE.lerp(Color(0.74,0.84,1.0),clampf(kaelte,0,1)*0.8)

func _ready() -> void:
	textur = GradientTexture2D.new()
	textur.width = 256
	textur.height = 256
	textur.fill = GradientTexture2D.FILL_RADIAL
	textur.fill_from = Vector2(0.5,0.5)
	textur.fill_to = Vector2(1.0,0.5)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.25,0.65,1.0])
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.72),Color(1,1,1,0.2),Color(1,1,1,0)])
	textur.gradient = gradient
	# The three room lamps and the original warming lamp retain their world anchors.
	for p in [Vector2(1260,434),Vector2(1490,284),Vector2(1300,134),Vector2(1180,311)]:
		var licht := _licht()
		licht.position = p
		lampen.append(licht)

## The windows show the sky outside: dusk in the glass, then night with a few stars. The panes are
## painted over the fixed picture of the house, below furniture and creatures, and take no lamp light.
func _fenster(dunkel: float) -> void:
	if fenster == null:
		if spiel.welt == null: return
		fenster = Node2D.new()
		fenster.light_mask = 2
		fenster.draw.connect(_fenster_zeichnen)
		spiel.welt.add_child(fenster)
	var rot := roete(spiel.zeit)
	if absf(dunkel-_fenster_stand.x)+absf(rot-_fenster_stand.y) < 0.01 and (dunkel > 0.0 or _fenster_stand.x == 0.0): return
	_fenster_stand = Vector2(dunkel,rot)
	fenster.queue_redraw()

func _fenster_zeichnen() -> void:
	var d := _fenster_stand.x
	var staerke := maxf(d,_fenster_stand.y*0.8)
	if staerke < 0.01: return
	var himmel := Color("e8b184").lerp(Color("5f6c86"),d)
	for m in spiel.welt.fenster_mitten():
		var glas := S.bogen(m+Vector2(-22,17),44,52)
		S.lasur(fenster,glas,Color(himmel,staerke*0.92))
		for i in 6:
			var p: Vector2 = m+Vector2(-15+S.rausch(m.x+i*3.1)*30,-26+S.rausch(m.y+i*5.7)*38)
			fenster.draw_circle(p,0.9,Color(1.9,1.8,1.4,d*0.8),true,-1,true)
		# the wooden cross stays in front of the glass
		fenster.draw_line(m+Vector2(0,-34),m+Vector2(0,18),S.HOLZ,3.2,true)
		fenster.draw_line(m+Vector2(-22,-3),m+Vector2(22,-3),S.HOLZ,3.2,true)

func _licht() -> PointLight2D:
	var licht := PointLight2D.new()
	licht.texture = textur
	licht.texture_scale = 2.3
	licht.color = Color("ffd9a1")
	licht.energy = 0
	add_child(licht)
	return licht

func aktualisieren() -> void:
	if not is_instance_valid(spiel): return
	var dunkel := nacht(spiel.zeit)
	spiel.frost_farbe.color = weltfarbe(spiel.zeit,spiel.kaelte)
	_fenster(dunkel)
	if is_instance_valid(kulisse):
		var rot := roete(spiel.zeit)
		kulisse.zeit = spiel.zeit
		var regnet: float = spiel.wetter.staerke() if spiel.wetter else 0.0
		if absf(kulisse.nacht-dunkel)>0.001 or absf(kulisse.roete-rot)>0.004 or absf(kulisse.frost-spiel.kaelte)>0.01 or absf(kulisse.regen-regnet)>0.01:
			kulisse.nacht = dunkel
			kulisse.roete = rot
			kulisse.frost = spiel.kaelte
			kulisse.regen = regnet
			kulisse.himmel.queue_redraw()
	for licht in lampen: licht.energy = dunkel*0.42  # 25.12.2026: 0.9 burnt the rooms out to white
	for m in herdlichter.keys():
		if not is_instance_valid(m):
			herdlichter[m].queue_free()
			herdlichter.erase(m)
	for m in spiel.moebel:
		if m.kat != C.K_HERD: continue
		if not herdlichter.has(m):
			herdlichter[m] = _licht()
			herdlichter[m].texture_scale = 1.7
		var licht: PointLight2D = herdlichter[m]
		licht.position = m.position+Vector2(0,-25)
		licht.color = Color("ffc48c")
		# a hearth flickers a little; real time, drawing only
		var flackern := 0.5+0.04*sin(Time.get_ticks_msec()*0.007+m.position.x)+0.03*sin(Time.get_ticks_msec()*0.0173)
		licht.energy = dunkel*flackern if m.aktiv and m.brennstoff>0 else 0.0

func _process(_delta: float) -> void:
	aktualisieren()
