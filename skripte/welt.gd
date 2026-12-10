extends Node2D
## Two floating islands joined by a hanging bridge. The main island (right) has the tree, pond and cave;
## the grove (left) is where berry bushes and hoppers live. Drawn once (the backdrop is kulisse.gd).

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")

const links := -1900.0  # left end of the grove
const rechts := 2280.0
const A_LINKS := 120.0  # main island starts here
const B_RECHTS := -280.0  # grove ends here; the hanging bridge is in between
const DURCHHANG := 34.0
const BAUM_X := 520.0
const TEICH_A := 1880.0
const TEICH_B := 2100.0
const HOEHLE_X := 2225.0  # the Grummel's cave
# The creatures' house: three floors seen in cutaway, joined by two light-beam lifts.
# Floor 0 kitchen (pantry), floor 1 bedroom (nests, egg lamp), floor 2 playroom.
const HAUS_A := 760.0
const HAUS_B := 1560.0
const HAUS_Y := 550.0  # ground floor (the ground is flat inside the house)
const STOCK := 150.0  # height of one floor
const EBENEN := 3
const LIFTE := [810.0, 1510.0]
const VORRAT_X := 1010.0  # kitchen pantry
const BRUT_X := 1180.0  # egg lamp in the bedroom
const ZIMMER := ["Küche", "Schlafzimmer", "Spielzimmer"]


func _boden_a(x: float) -> float:
	var y := 560.0 + 22.0 * sin(x * 0.0042) + 12.0 * sin(x * 0.011 + 1.3)
	# level ground under the house, blending in over 100 px on each side
	var d := maxf(HAUS_A - x, x - HAUS_B)
	if d <= 0.0:
		return HAUS_Y
	return lerpf(HAUS_Y, y, clampf(d / 100.0, 0.0, 1.0))


func _boden_b(x: float) -> float:
	return 585.0 + 20.0 * sin(x * 0.0037 + 0.8) + 9.0 * sin(x * 0.013)


## Floor height at x on floor e (0 = the ground; upper floors only exist inside the house).
func boden_y(x: float, e := 0) -> float:
	if e > 0:
		return HAUS_Y - e * STOCK
	if x >= A_LINKS:
		return _boden_a(x)
	if x <= B_RECHTS:
		return _boden_b(x)
	var t := (x - B_RECHTS) / (A_LINKS - B_RECHTS)
	return lerpf(_boden_b(B_RECHTS), _boden_a(A_LINKS), t) + sin(t * PI) * DURCHHANG


func im_haus(x: float) -> bool:
	return x > HAUS_A + 10.0 and x < HAUS_B - 10.0


## The floor just below the point p (things that are dropped land on it).
func ebene_bei(p: Vector2) -> int:
	if not im_haus(p.x):
		return 0
	for e in range(EBENEN - 1, -1, -1):
		if p.y <= boden_y(p.x, e) + 6.0:
			return e
	return 0


## Nearest light lift.
func lift_x(x: float) -> float:
	return LIFTE[0] if absf(x - LIFTE[0]) < absf(x - LIFTE[1]) else LIFTE[1]


## Walls of the upper floors: things there stay between them.
func wand_links(e: int) -> float:
	return HAUS_A + 26.0 if e > 0 else links


func wand_rechts(e: int) -> float:
	return HAUS_B - 26.0 if e > 0 else rechts


## "Hain" (grove), "Bruecke" (bridge) or "Insel" (main island).
func gebiet(x: float) -> String:
	if x < B_RECHTS:
		return "Hain"
	if x < A_LINKS:
		return "Bruecke"
	return "Insel"


## Can a bush grow here? Not on the bridge, in the pond, under the tree, by the cave or at the edges.
func pflanze_erlaubt(x: float) -> bool:
	if x < links + 60.0 or x > rechts - 120.0 or (x > B_RECHTS - 50.0 and x < A_LINKS + 50.0):
		return false
	if x > TEICH_A - 40.0 and x < TEICH_B + 40.0:
		return false
	if x > HAUS_A - 40.0 and x < HAUS_B + 40.0:
		return false
	return absf(x - BAUM_X) > 90.0


func _form(p: PackedVector2Array, f: Color, dicke := 4.0) -> void:
	draw_colored_polygon(p, f)
	var q := p.duplicate()
	q.append(p[0])
	draw_polyline(q, S.UMRISS, dicke)


func _draw() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	# --- island body: rock with strata, hanging stones underneath
	_hain()
	var oben := PackedVector2Array()
	var x := A_LINKS - 60.0
	while x <= rechts + 60.0:
		oben.append(Vector2(x, _boden_a(x)))
		x += 20.0
	var koerper := oben.duplicate()
	for p in [Vector2(rechts + 60, 610), Vector2(rechts - 30, 740), Vector2(1960, 800), Vector2(1700, 930),
			Vector2(1420, 1010), Vector2(1260, 1180), Vector2(1110, 1020), Vector2(820, 950), Vector2(520, 850),
			Vector2(260, 740), Vector2(A_LINKS - 60, 610)]:
		koerper.append(p)
	draw_colored_polygon(koerper, S.FELS)
	# strata: lighter band at the top, darker bands lower down
	for band in [[640.0, S.FELS_HELL, 0.0], [760.0, S.FELS_DUNKEL, 120.0], [900.0, S.FELS_DUNKEL.darkened(0.2), 330.0]]:
		var y: float = band[0]
		var einzug: float = band[2]
		var streifen := PackedVector2Array()
		var sx := A_LINKS + einzug
		while sx <= rechts - einzug:
			streifen.append(Vector2(sx, y + sin(sx * 0.013) * 10.0))
			sx += 40.0
		streifen.append(Vector2(rechts - einzug - 140, y + 80))
		streifen.append(Vector2(A_LINKS + einzug + 160, y + 80))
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
		var gx := r.randf_range(A_LINKS, rechts)
		if gx > TEICH_A - 20 and gx < TEICH_B + 20:
			continue
		var p := Vector2(gx, boden_y(gx))
		draw_polyline(PackedVector2Array([p + Vector2(-4, 1), p + Vector2(-2, -8), p + Vector2(0, 1), p + Vector2(3, -10), p + Vector2(5, 1)]), S.GRAS_HELL, 2.0)
	for gx in [300.0, 1650.0]:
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
	_haus()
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
	_bruecke()


func _ellipse(m: Vector2, r: Vector2, n := 24) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(m + Vector2(cos(a) * r.x, sin(a) * r.y))
	return p


# ---------------------------------------------------------------- the grove (left island)

const MOOS := Color("2d7d86")
const MOOS_HELL := Color("70e0d4")
const MOOS_DUNKEL := Color("1c4f5a")
const GLIMMER := Color("b8a2ff")


func _hain() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var oben := PackedVector2Array()
	var x := links - 50.0
	while x <= B_RECHTS + 50.0:
		oben.append(Vector2(x, _boden_b(x)))
		x += 20.0
	var koerper := oben.duplicate()
	for p in [Vector2(B_RECHTS + 50, 640), Vector2(B_RECHTS - 60, 760), Vector2(-560, 860), Vector2(-820, 1040),
			Vector2(-1000, 900), Vector2(-1300, 960), Vector2(-1560, 820), Vector2(links - 50, 650)]:
		koerper.append(p)
	draw_colored_polygon(koerper, S.FELS)
	for band in [[660.0, S.FELS_HELL, 0.0], [780.0, S.FELS_DUNKEL, 160.0]]:
		var streifen := PackedVector2Array()
		var sx: float = links + band[2]
		while sx <= B_RECHTS - band[2]:
			streifen.append(Vector2(sx, band[0] + sin(sx * 0.011) * 9.0))
			sx += 40.0
		streifen.append(Vector2(B_RECHTS - band[2] - 120, band[0] + 70))
		streifen.append(Vector2(links + band[2] + 140, band[0] + 70))
		draw_colored_polygon(streifen, band[1])
	# glowing crystals growing out of the rock
	for i in 7:
		var p := Vector2(r.randf_range(-1700, -450), r.randf_range(680, 840))
		var h := r.randf_range(10, 22)
		S.glimmen(self, p, h * 0.7, GLIMMER)
		_form(PackedVector2Array([p + Vector2(-5, 0), p + Vector2(0, -h), p + Vector2(5, 0), p + Vector2(0, 6)]), GLIMMER, 2.0)
	koerper.append(koerper[0])
	draw_polyline(koerper, S.UMRISS, 5.0)
	# moss instead of grass
	var gras := oben.duplicate()
	for i in range(oben.size() - 1, -1, -1):
		gras.append(oben[i] + Vector2(0, 20))
	draw_colored_polygon(gras, MOOS)
	var unterkante := PackedVector2Array()
	for i in oben.size():
		unterkante.append(oben[i] + Vector2(0, 20 + (7.0 if i % 2 == 0 else 0.0)))
	draw_polyline(unterkante, MOOS_DUNKEL, 4.0)
	draw_polyline(oben, S.UMRISS, 5.0)
	var licht := PackedVector2Array()
	for p in oben:
		licht.append(p + Vector2(0, 4))
	draw_polyline(licht, MOOS_HELL, 3.0)
	# tall glow stalks in the background of the grove
	for gx in [-1750.0, -1420.0, -1080.0, -700.0, -420.0]:
		var p := Vector2(gx, _boden_b(gx))
		var h := r.randf_range(90, 150)
		var spitze := p + Vector2(r.randf_range(-20, 20), -h)
		draw_line(p, spitze, S.UMRISS, 7.0)
		draw_line(p, spitze, MOOS_DUNKEL, 4.0)
		S.glimmen(self, spitze, 14.0, GLIMMER)
		draw_colored_polygon(_ellipse(spitze, Vector2(13, 10)), S.UMRISS)
		draw_colored_polygon(_ellipse(spitze, Vector2(10, 7)), GLIMMER)
		draw_circle(spitze + Vector2(-3, -2), 2.5, Color("f1ebff"))
	for i in 40:
		var gx := r.randf_range(links, B_RECHTS)
		var p := Vector2(gx, _boden_b(gx))
		draw_circle(p + Vector2(0, -2), r.randf_range(2.0, 4.0), MOOS_HELL)


## Hanging bridge: planks on a sagging rope between two posts.
func _bruecke() -> void:
	var von := B_RECHTS - 30.0
	var bis := A_LINKS + 30.0
	var n := 26
	var punkte := PackedVector2Array()
	for i in n + 1:
		var bx := lerpf(von, bis, float(i) / n)
		punkte.append(Vector2(bx, boden_y(bx)))
	for i in n:
		var a := punkte[i]
		var b := punkte[i + 1]
		var m := (a + b) / 2.0
		var d := (b - a).normalized()
		var q := Vector2(-d.y, d.x)
		var brett := PackedVector2Array([m - d * 6 - q * 1, m + d * 6 - q * 1, m + d * 6 + q * 8, m - d * 6 + q * 8])
		_form(brett, S.HOLZ if i % 2 == 0 else S.HOLZ_DUNKEL.lightened(0.1), 2.0)
	for seite in [Vector2(von, _boden_b(von)), Vector2(bis, _boden_a(bis))]:
		draw_rect(Rect2(seite + Vector2(-5, -52), Vector2(10, 56)), S.UMRISS)
		draw_rect(Rect2(seite + Vector2(-3, -50), Vector2(6, 52)), S.HOLZ)
	var seil := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		var oben := lerpf(_boden_b(von), _boden_a(bis), t) - 48.0 + sin(t * PI) * 22.0
		seil.append(Vector2(punkte[i].x, oben))
	draw_polyline(seil, S.UMRISS, 4.0)
	draw_polyline(seil, Color("b08a5c"), 2.0)
	for i in range(2, n - 1, 3):
		draw_line(seil[i], punkte[i], Color("8a6a48"), 1.5)


## The big house in cutaway: back walls of the three rooms, floors, outer walls with doors,
## a mossy roof, room furniture and the two light lifts.
func _haus() -> void:
	var a := HAUS_A
	var b := HAUS_B
	var oben := HAUS_Y - EBENEN * STOCK
	var waende := [Color("4a3040"), Color("2f3352"), Color("2e4a48")]  # kitchen, bedroom, playroom
	var waende_hell := [Color("5a3a4c"), Color("3a3f63"), Color("375a55")]
	for e in EBENEN:
		var y := HAUS_Y - (e + 1) * STOCK
		draw_rect(Rect2(a, y, b - a, STOCK), waende[e])
		# wall panels
		for i in 8:
			var px := a + 40.0 + i * (b - a - 80.0) / 7.0
			draw_line(Vector2(px, y + 14), Vector2(px, y + STOCK - 6), waende_hell[e], 3.0)
		draw_rect(Rect2(a, y + STOCK - 26, b - a, 4), waende_hell[e])
	# back windows with the night outside
	for e in EBENEN:
		for wx in [a + 300.0, b - 300.0]:
			var m := Vector2(wx, HAUS_Y - e * STOCK - 92)
			draw_rect(Rect2(m - Vector2(30, 24), Vector2(60, 48)), S.UMRISS)
			draw_rect(Rect2(m - Vector2(26, 20), Vector2(52, 40)), S.HIMMEL[2])
			draw_circle(m + Vector2(10, -6), 6.0, S.MOND)
			draw_line(m - Vector2(0, 20), m + Vector2(0, 20), S.UMRISS, 3.0)
			draw_line(m - Vector2(26, 0), m + Vector2(26, 0), S.UMRISS, 3.0)
	_kueche()
	_schlafzimmer()
	_spielzimmer()
	# light lifts: a soft beam with rings, through every floor
	for lx in LIFTE:
		draw_rect(Rect2(lx - 22, oben + 8, 44, HAUS_Y - oben - 8), Color(0.56, 0.94, 1.0, 0.10))
		draw_rect(Rect2(lx - 12, oben + 8, 24, HAUS_Y - oben - 8), Color(0.56, 0.94, 1.0, 0.10))
		for i in 12:
			var y := HAUS_Y - 10.0 - i * (HAUS_Y - oben - 30.0) / 11.0
			draw_arc(Vector2(lx, y), 20.0, 0, TAU, 20, Color(0.56, 0.94, 1.0, 0.25), 2.0)
		for e in EBENEN:
			var y := boden_y(lx, e)
			draw_colored_polygon(_ellipse(Vector2(lx, y + 2), Vector2(26, 6)), Color("8ff0ff"))
			draw_polyline(_ellipse(Vector2(lx, y + 2), Vector2(26, 6)) + PackedVector2Array([Vector2(lx + 26, y + 2)]), S.UMRISS, 2.0)
	# floors (slabs) for floor 1 and 2, with a gap where the beams go through
	for e in range(1, EBENEN):
		var y := boden_y(a, e)
		var stuecke := [[a, LIFTE[0] - 28.0], [LIFTE[0] + 28.0, LIFTE[1] - 28.0], [LIFTE[1] + 28.0, b]]
		for st in stuecke:
			_form(PackedVector2Array([Vector2(st[0], y), Vector2(st[1], y), Vector2(st[1], y + 14), Vector2(st[0], y + 14)]), S.HOLZ, 3.0)
			draw_line(Vector2(st[0] + 4, y + 4), Vector2(st[1] - 4, y + 4), Color("9a6a52"), 2.0)
	# outer walls with a door on the ground floor
	for wx in [a, b]:
		var aussen := -1.0 if wx == a else 1.0
		var x0: float = wx - 14.0 if aussen < 0 else wx - 10.0
		_form(PackedVector2Array([Vector2(x0, oben), Vector2(x0 + 24, oben), Vector2(x0 + 24, HAUS_Y - 96), Vector2(x0, HAUS_Y - 96)]), S.FELS_HELL, 3.0)
		for i in 9:
			var y := oben + 18.0 + i * 38.0
			if y < HAUS_Y - 100.0:
				draw_line(Vector2(x0 + 3, y), Vector2(x0 + 21, y), S.FELS, 2.0)
		# door frame
		draw_arc(Vector2(wx, HAUS_Y - 72), 26.0, PI, TAU, 14, S.UMRISS, 6.0)
		draw_arc(Vector2(wx, HAUS_Y - 72), 26.0, PI, TAU, 14, S.HOLZ, 3.0)
	# roof: a thick mossy dome with a chimney
	var dach := PackedVector2Array()
	var m := Vector2((a + b) / 2.0, oben + 4)
	_form(PackedVector2Array([m + Vector2(250, -60), m + Vector2(286, -60), m + Vector2(286, -8), m + Vector2(250, -8)]), S.FELS_HELL, 3.0)
	for i in 3:
		draw_circle(m + Vector2(272 + i * 10, -80 - i * 16), 7.0 + i * 3.0, Color(S.MOND, 0.18 - i * 0.05))
	for i in 25:
		var w := PI + PI * i / 24.0
		dach.append(m + Vector2(cos(w) * ((b - a) / 2.0 + 30.0), sin(w) * 70.0))
	_form(dach, LAUB_DACH, 5.0)
	var hell := PackedVector2Array()
	for i in 17:
		var w := PI * 1.12 + PI * 0.6 * i / 16.0
		hell.append(m + Vector2(-20, -6) + Vector2(cos(w) * ((b - a) / 2.0 - 10.0), sin(w) * 52.0))
	draw_polyline(hell, S.GRAS_HELL, 4.0)
	for i in 9:
		var p := m + Vector2(-340 + i * 85, -30 - absf(sin(i * 1.7)) * 20.0)
		S.glimmen(self, p, 4.0, Color("ffd36b"))
		draw_circle(p, 3.0, Color("ffd36b"))


func _schild(p: Vector2, text: String) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_rect(Rect2(p - Vector2(w / 2 + 8, 14), Vector2(w + 16, 20)), S.UMRISS)
	draw_rect(Rect2(p - Vector2(w / 2 + 6, 12), Vector2(w + 12, 16)), S.HOLZ)
	draw_string(f, p + Vector2(-w / 2, 1), tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("f3e3c8"))


func _kueche() -> void:
	var y := HAUS_Y
	_schild(Vector2(HAUS_A + 160, y - 112), ZIMMER[0])
	# pantry: a cupboard with a glowing fruit sign
	var v := Vector2(VORRAT_X, y)
	_form(PackedVector2Array([v + Vector2(-38, 0), v + Vector2(38, 0), v + Vector2(38, -104), v + Vector2(-38, -104)]), S.HOLZ)
	draw_line(v + Vector2(0, -100), v + Vector2(0, -4), S.UMRISS, 3.0)
	draw_rect(Rect2(v + Vector2(-38, -108), Vector2(76, 8)), S.UMRISS)
	S.glimmen(self, v + Vector2(0, -122), 10.0, S.FRUCHT)
	draw_circle(v + Vector2(0, -122), 9.0, S.UMRISS)
	draw_circle(v + Vector2(0, -122), 7.0, S.FRUCHT)
	draw_circle(v + Vector2(-8, -52), 3.0, Color("e8c15a"))
	draw_circle(v + Vector2(8, -52), 3.0, Color("e8c15a"))
	# table and a hanging lamp
	var t := Vector2(1320, y)
	_form(PackedVector2Array([t + Vector2(-60, -44), t + Vector2(60, -44), t + Vector2(60, -36), t + Vector2(-60, -36)]), S.HOLZ, 3.0)
	for dx in [-48.0, 48.0]:
		draw_line(t + Vector2(dx, -36), t + Vector2(dx, 0), S.UMRISS, 6.0)
		draw_line(t + Vector2(dx, -36), t + Vector2(dx, 0), S.HOLZ_DUNKEL, 3.0)
	_lampe(Vector2(1320, y - STOCK))


func _schlafzimmer() -> void:
	var y := HAUS_Y - STOCK
	_schild(Vector2(HAUS_A + 160, y - 112), ZIMMER[1])
	# egg lamp: a warm glowing bulb over the hatching place
	var l := Vector2(BRUT_X, y - STOCK)
	draw_line(l, l + Vector2(0, 50), S.UMRISS, 3.0)
	for i in 3:
		draw_colored_polygon(PackedVector2Array([l + Vector2(-10 - i * 14, 62), l + Vector2(10 + i * 14, 62), l + Vector2(46 + i * 18, STOCK), l + Vector2(-46 - i * 18, STOCK)]), Color(1.0, 0.6, 0.25, 0.06))
	_form(PackedVector2Array([l + Vector2(-16, 50), l + Vector2(16, 50), l + Vector2(22, 64), l + Vector2(-22, 64)]), S.HOLZ_DUNKEL, 2.0)
	S.glimmen(self, l + Vector2(0, 66), 9.0, Color("ffb35c"))
	draw_circle(l + Vector2(0, 66), 6.0, Color("ffcf8a"))
	# a little rug
	draw_colored_polygon(_ellipse(Vector2(BRUT_X, y - 2), Vector2(70, 7)), Color("6b3f6b"))
	_lampe(Vector2(1400, y - STOCK))


func _spielzimmer() -> void:
	var y := HAUS_Y - 2 * STOCK
	_schild(Vector2(HAUS_A + 160, y - 112), ZIMMER[2])
	# bunting garland
	var punkte := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		punkte.append(Vector2(lerpf(HAUS_A + 270, HAUS_B - 60, t), y - STOCK + 22 + 18.0 * sin(t * PI)))
	draw_polyline(punkte, S.UMRISS, 2.0)
	var farben := [S.AKZENT, Color("ff7a8a"), Color("6fd3ff"), S.GRAS_HELL]
	for i in 20:
		var p := (punkte[i] + punkte[i + 1]) / 2.0
		draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 0), p + Vector2(8, 0), p + Vector2(0, 14)]), farben[i % 4])
	# pictures on the wall
	for px in [1000.0, 1360.0]:
		var p := Vector2(px, y - 92)
		draw_rect(Rect2(p - Vector2(26, 20), Vector2(52, 40)), S.UMRISS)
		draw_rect(Rect2(p - Vector2(22, 16), Vector2(44, 32)), Color("f3e3c8"))
		draw_circle(p + Vector2(-6, 4), 8.0, Color("7c8fd6") if px < 1200 else Color("e8a33d"))
		draw_rect(Rect2(p + Vector2(2, -6), Vector2(12, 4)), Color("2b2438"))


func _lampe(p: Vector2) -> void:
	draw_line(p, p + Vector2(0, 26), S.UMRISS, 3.0)
	S.glimmen(self, p + Vector2(0, 32), 10.0, Color("ffd36b"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 26), p + Vector2(12, 26), p + Vector2(7, 36), p + Vector2(-7, 36)]), S.UMRISS)
	draw_circle(p + Vector2(0, 34), 4.0, Color("ffd36b"))


const LAUB_DACH := Color("2f8f75")
