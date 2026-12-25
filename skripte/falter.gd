extends Node2D
## Butterflies by day and fireflies at night: drawing only, placed by the clock alone.
const S = preload("res://skripte/stimmung.gd")
const Tageslicht = preload("res://skripte/tageslicht.gd")
const ETAPPE := 9.0  # seconds from one flower to the next
const FARBEN: Array[Color] = [Color("d98f4e"), Color("e9dfc0"), Color("8d97b8"), Color("c9705d"), Color("dcbf62")]

var spiel: Node
var _uhr := 0.0
var _blumen: Array = []
var gesehen: Array = []  # [position, index into C.SCHAU] of what was drawn last


func _ready() -> void:
	z_index = 8


func _process(delta: float) -> void:
	if not spiel.pause: _uhr += delta
	queue_redraw()


func bei(p: Vector2) -> int:
	for g in gesehen:
		if g[0].distance_to(p) < 15.0: return g[1]
	return -1


func _draw() -> void:
	gesehen.clear()
	if _blumen.is_empty(): _blumen = spiel.welt.wiesenblumen()
	var sicht: Rect2 = (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(20.0)
	var nacht := Tageslicht.nacht(spiel.zeit)
	var mild: float = clampf(1.0 - spiel.kaelte * 4.0, 0.0, 1.0) * (1.0 - spiel.wetter.staerke())
	if nacht < 0.5 and mild > 0.5:
		for i in 9: _falter(i, sicht)
	if nacht > 0.3 and mild > 0.3: _leuchtkaefer((nacht - 0.3) / 0.7 * mild, sicht)


func _falter(i: int, sicht: Rect2) -> void:
	if _blumen.size() < 9: return
	var t := _uhr / ETAPPE + i * 0.37
	var k := floori(t)
	var von := _blume(i, k)
	var nach := _blume(i, k + 1)
	var u := smoothstep(0.35, 1.0, t - k)  # rests on the flower first
	var flug := sin(PI * u)
	var p := von.lerp(nach, u) + Vector2(sin(_uhr * 2.3 + i) * 9.0, -34.0 + sin(_uhr * 3.7 + i * 2.0) * 9.0) * flug + Vector2(0, -3)
	if not sicht.has_point(p): return
	gesehen.append([p, 6])
	var offen := absf(sin(_uhr * (9.0 if flug > 0.02 else 1.6) + i)) * 0.85 + 0.15
	var f := FARBEN[i % FARBEN.size()]
	for seite in [-1.0, 1.0]:
		var oben := PackedVector2Array([p, p + Vector2(seite * 6.5 * offen, -6.5), p + Vector2(seite * 7.5 * offen, -2.0), p + Vector2(seite * 1.5 * offen, 0.8)])
		var unten := PackedVector2Array([p, p + Vector2(seite * 5.5 * offen, 1.0), p + Vector2(seite * 4.0 * offen, 5.0), p + Vector2(seite * 0.8 * offen, 2.4)])
		for fluegel in [unten, oben]:
			S.lasur(self, fluegel, f if fluegel == oben else f.darkened(0.12))
			draw_polyline(fluegel + PackedVector2Array([p]), Color(S.UMRISS, 0.75), 0.7, true)
	draw_line(p + Vector2(0, -3), p + Vector2(0, 3.4), S.UMRISS, 1.3, true)


func _blume(i: int, k: int) -> Vector2:
	# each butterfly keeps to its own stretch of the meadow
	var bereich := _blumen.size() / 9
	return _blumen[i * bereich + int(S.rausch(i * 13.7 + k * 1.9) * bereich) % bereich]


func _leuchtkaefer(staerke: float, sicht: Rect2) -> void:
	for i in 64:
		var x := lerpf(-1800.0, 4200.0, fmod(i * 0.618034, 1.0))
		if not spiel.welt.landeplatz(x) or x < sicht.position.x or x > sicht.end.x: continue
		var p := Vector2(x + sin(_uhr * 0.31 + i * 2.1) * 34.0, spiel.welt.boden_y(x) - 26.0 - S.rausch(i) * 46.0 + sin(_uhr * 0.47 + i) * 13.0)
		var hell := smoothstep(0.1, 0.9, sin(_uhr * 1.1 + i * 1.7)) * staerke
		if hell < 0.02: continue
		gesehen.append([p, 7])
		# brighter than white on purpose: the night colour of the canvas multiplies it down again
		for r in 3: draw_circle(p, 7.0 - r * 2.2, Color(2.0, 1.9, 0.9, hell * (0.10 + r * 0.09)), true, -1.0, true)
		draw_circle(p, 1.3, Color(2.2, 2.1, 1.3, hell), true, -1.0, true)
