extends Node2D
## Weather you can see: falling snow and a snow cover during frost, and passing rain showers.
## Purely derived from the saved game clock and the frost value; it never touches the simulation RNG.
const S = preload("res://skripte/stimmung.gd")
const SCHAUER := 1100.0  # one possible shower per this many game seconds
const DAUER := 170.0

var spiel: Node
var welt: Node2D
var decke: Node2D  # snow lying on the ground, below the inhabitants
var _decke_stand := -1
var _t := 0.0


## Rain strength 0..1 at a game time; every second or third slot stays dry.
static func regen(zeit: float) -> float:
	var nr := floori(zeit / SCHAUER)
	if nr < 1 or S.rausch(nr * 7.31) < 0.45: return 0.0
	var t := zeit - nr * SCHAUER - 200.0 - S.rausch(nr * 3.7) * 500.0
	if t < 0.0 or t > DAUER: return 0.0
	return smoothstep(0.0, 25.0, t) * (1.0 - smoothstep(DAUER - 35.0, DAUER, t))


## Rain as it falls right now: frost turns showers into snow.
func staerke() -> float:
	return regen(spiel.zeit) * (1.0 - clampf(spiel.kaelte * 3.0, 0.0, 1.0))


func _ready() -> void:
	z_index = 9
	decke = Node2D.new()
	decke.draw.connect(_decke_zeichnen)
	welt.add_child(decke)


func _process(delta: float) -> void:
	if not spiel.pause: _t += delta
	var stand := int(clampf(spiel.kaelte, 0.0, 1.0) * 14.0)
	if stand != _decke_stand:
		_decke_stand = stand
		decke.queue_redraw()
	var aktiv: bool = spiel.kaelte > 0.03 or staerke() > 0.02
	if aktiv or visible: queue_redraw()
	visible = aktiv


func _draussen(p: Vector2) -> bool:
	return p.x < welt.HAUS_A - 26.0 or p.x > welt.HAUS_B + 26.0 or p.y < welt.HAUS_Y - welt.EBENEN * welt.STOCK - 28.0


func _boden(x: float) -> float:
	return welt.boden_y(x) if x > welt.links - 50.0 and x < welt.rechts + 60.0 else 2000.0


func _draw() -> void:
	var sicht: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	var frost := clampf(spiel.kaelte, 0.0, 1.0)
	if frost > 0.03:
		# three sizes of flakes, each batch one command
		for schicht in 3:
			var punkte := PackedVector2Array()
			for i in int(70 * frost):
				var k := i + schicht * 101
				var tempo := 26.0 + schicht * 13.0 + S.rausch(k) * 9.0
				var p := sicht.position + Vector2(
					fposmod(S.rausch(k * 1.7) * 2400.0 + sin(_t * 0.7 + k) * 14.0 + _t * 9.0 - sicht.position.x, sicht.size.x),
					fposmod(S.rausch(k * 2.9) * 1500.0 + _t * tempo - sicht.position.y, sicht.size.y))
				if _draussen(p) and p.y < _boden(p.x): punkte.append_array([p, p + Vector2(0.8, 1.2)])
			if punkte.size() > 1: draw_multiline(punkte, Color(1.0, 0.99, 0.96, 0.9), 1.6 + schicht * 0.8, true)
	var regnet := staerke()
	if regnet > 0.02:
		var striche := PackedVector2Array()
		var tropfen := PackedVector2Array()
		for i in int(230 * regnet):
			var p := sicht.position + Vector2(
				fposmod(S.rausch(i * 1.7) * 2400.0 - _t * 130.0 - sicht.position.x, sicht.size.x),
				fposmod(S.rausch(i * 2.9) * 1500.0 + _t * (520.0 + S.rausch(i) * 160.0) - sicht.position.y, sicht.size.y))
			var boden := _boden(p.x)
			if _draussen(p) and p.y < boden: striche.append_array([p, p + Vector2(-3.2, 13.0)])
			# little crowns where drops hit the ground
			var x := sicht.position.x + fposmod(S.rausch(i * 5.3 + floorf(_t * 4.0 + S.rausch(i))) * 2400.0, sicht.size.x)
			if i % 4 == 0 and _draussen(Vector2(x, 500.0)):
				var b := _boden(x)
				tropfen.append_array([Vector2(x - 1, b - 1), Vector2(x - 3.5, b - 4.5), Vector2(x + 1, b - 1), Vector2(x + 3.5, b - 4.5)])
		if striche.size() > 1: draw_multiline(striche, Color(0.40, 0.49, 0.53, 0.5), 1.0, true)
		if tropfen.size() > 1: draw_multiline(tropfen, Color(0.40, 0.49, 0.53, 0.55), 0.9, true)


func _decke_zeichnen() -> void:
	var f := _decke_stand / 14.0
	if f <= 0.0: return
	var weiss := Color(0.97, 0.97, 0.95, minf(1.0, f * 2.0))
	for strecke in [[welt.links - 48.0, welt.B_RECHTS + 48.0], [welt.A_LINKS - 58.0, welt.HAUS_A - 16.0], [welt.HAUS_B + 18.0, welt.TEICH_A - 12.0], [welt.TEICH_A - 8.0, welt.TEICH_B + 8.0], [welt.TEICH_B + 12.0, welt.HOEHLE_X - 66.0], [welt.HOEHLE_X + 66.0, welt.rechts + 58.0]]:
		_schneeband(strecke[0], strecke[1], func(x: float) -> float: return welt.boden_y(x), 6.5 * f, weiss)
	# the cave mound and the roof
	_schneeband(welt.HOEHLE_X - 58.0, welt.HOEHLE_X + 58.0, func(x: float) -> float:
		return welt.boden_y(welt.HOEHLE_X) + 3.0 - 66.0 * sqrt(maxf(0.0, 1.0 - pow((x - welt.HOEHLE_X) / 76.0, 2.0))), 8.0 * f, weiss)
	var dach: float = welt.HAUS_Y - welt.EBENEN * welt.STOCK
	_schneeband(welt.HAUS_A - 24.0, welt.HAUS_B + 24.0, func(x: float) -> float:
		return dach - lerpf(16.0, 28.0, minf(clampf((x - welt.HAUS_A + 24.0) / 84.0, 0, 1), clampf((welt.HAUS_B + 24.0 - x) / 124.0, 0, 1))), 9.0 * f, weiss)


## Snow lying on a line: uneven top, a soft blue underside and a broken pen edge.
func _schneeband(von: float, bis: float, hoehe: Callable, dicke: float, farbe: Color) -> void:
	var oben := PackedVector2Array()
	var unten := PackedVector2Array()
	var n := maxi(3, int((bis - von) / 12.0))
	for i in n + 1:
		var x := lerpf(von, bis, float(i) / n)
		var y: float = hoehe.call(x)
		var rand := minf(1.0, minf(i, n - i) * 0.5)
		oben.append(Vector2(x, y - dicke * rand * (0.55 + S.rausch(x * 0.013) * 0.45)))
		unten.append(Vector2(x, y + 1.5 + dicke * 0.35 * rand * S.rausch(x * 0.31)))
	oben = S.kurve(oben, 2)
	unten = S.kurve(unten, 2)
	S._streifen(decke, oben, unten, farbe)
	decke.draw_polyline(unten, Color(0.62, 0.70, 0.78, farbe.a * 0.6), 1.2, true)
	decke.draw_polyline(oben, Color(S.UMRISS, farbe.a * 0.6), 0.9, true)
