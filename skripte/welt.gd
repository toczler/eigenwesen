extends Node2D
## Two floating islands joined by a hanging bridge. The main island (right) has the tree, pond and cave;
## the grove (left) is where berry bushes and hoppers live. Drawn once (the backdrop is kulisse.gd).

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")
const Nahrung = preload("res://skripte/nahrung.gd")
const Erweiterung = preload("res://skripte/erweiterung.gd")
const Leiterschacht = preload("res://skripte/leiterschacht.gd")

const links := -1900.0  # left end of the grove
const rechts := 4300.0
const A_LINKS := 120.0  # main island starts here
const B_RECHTS := -280.0  # grove ends here; the hanging bridge is in between
const DURCHHANG := 34.0
const FRUCHTWURZELN := [2680.0, 3730.0]  # replenishing food sites in the eastern landscape
const BAUM_X := 520.0
const TEICH_A := 1880.0
const TEICH_B := 2100.0
const HOEHLE_X := 2225.0  # the Grummel's cave
# The creatures' house: three floors seen in cutaway, joined by two ladder shafts.
# Floor 0 kitchen (pantry), floor 1 bedroom (nests, warming lamp), floor 2 playroom.
const HAUS_A := 760.0
const HAUS_B := 1760.0
const HAUS_Y := 550.0  # ground floor (the ground is flat inside the house)
const STOCK := 150.0  # height of one floor
const EBENEN := 3
const LEITERN := [810.0, 1710.0]
const VORRAT_X := 1010.0  # kitchen pantry
const BRUT_X := 1180.0  # warming lamp in the bedroom
const ZIMMER := ["Herdraum", "Ruhesaal", "Werkstube"]


func _boden_a(x: float) -> float:
	if x >= 2420:
		return lerpf(570.0, 505.0, clampf((x - 3300) / 320.0, 0, 1)) + sin(x * 0.015) * 3.0
	var y := 560.0 + 22.0 * sin(x * 0.0042) + 12.0 * sin(x * 0.011 + 1.3)
	if x > 2320:
		return lerpf(y, 570.0 + sin(x * 0.015) * 3.0, (x - 2320) / 100.0)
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


## Nearest ladder shaft.
func leiter_x(x: float) -> float:
	return LEITERN[0] if absf(x - LEITERN[0]) < absf(x - LEITERN[1]) else LEITERN[1]




## Walls of the upper floors: things there stay between them.
func wand_links(e: int) -> float:
	return HAUS_A + 26.0 if e > 0 else links


func wand_rechts(e: int) -> float:
	return HAUS_B - 26.0 if e > 0 else rechts


## "Hain" (grove), "Bruecke" (bridge) or "Insel" (main island).
func gebiet(x: float) -> String:
	if x > 3320:
		return "Ruinen"
	if x > 2380:
		return "Zisterne"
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
	if absf(x - HOEHLE_X) < 125.0: return false  # the eyes in the cave mouth stay visible
	return absf(x - BAUM_X) > 90.0


func _form(p: PackedVector2Array, f: Color, dicke := 4.0) -> void:
	S.form(self,p,f,1.2)


func _draw() -> void:
	if gebacken and not ist_druck:
		return  # the baked plate (child sprites) shows the island; see _backen()
	if not ist_druck:
		_backen_spaeter()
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
	koerper.append_array(_rau(PackedVector2Array([Vector2(rechts + 60, 610), Vector2(rechts - 30, 740), Vector2(1960, 800), Vector2(1700, 930),
			Vector2(1420, 1010), Vector2(1260, 1180), Vector2(1110, 1020), Vector2(820, 950), Vector2(520, 850),
			Vector2(260, 740), Vector2(A_LINKS - 60, 610)])))
	S.lasur(self, koerper, S.FELS.lerp(Color("e9ddbd"), 0.12))
	# strata: lighter band at the top, darker bands lower down
	_schichten(koerper, oben, [[75.0, 64.0, S.FELS_HELL], [195.0, 64.0, S.FELS_DUNKEL], [335.0, 64.0, S.FELS_DUNKEL.darkened(0.2)]], 1.0)
	_erdkoerper(koerper, oben, 1.0)
	# cracks
	for i in 14:
		var p := Vector2(r.randf_range(300, 2000), r.randf_range(620, 820))
		draw_polyline(S.kurve(PackedVector2Array([p,p+Vector2(8,14),p+Vector2(2,28)])),Color(S.FELS_DUNKEL,0.65),1.0,true)
	S.feder(self, koerper, S.UMRISS, 1.4, true)
	# boulders in the underside. 13.12.2026: set into the rock face at its real lower edge; they used
	# to hang 30-45 px below the island, held only by thin roots
	for h in [[700.0, 26.0], [1260.0, 18.0], [1650.0, 22.0], [420.0, 16.0]]:
		var hx: float = h[0]
		var g: float = h[1]
		var unterkante := 0.0
		for stueck in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(hx, 0), Vector2(hx, 1400)]), koerper):
			for q in stueck: unterkante = maxf(unterkante, q.y)
		S.stein(self, Vector2(hx, unterkante - g * 0.45), Vector2(g * 0.95, g * 1.05), S.FELS_DUNKEL, hx)
	# --- grass: a thick band with a bright lit edge
	var gras := oben.duplicate()
	for i in range(oben.size() - 1, -1, -1):
		gras.append(oben[i] + Vector2(0, 22))
	S.form(self,gras,S.GRAS,1.0)
	var unterkante := PackedVector2Array()
	for i in oben.size():
		unterkante.append(oben[i] + Vector2(0, 22 + (6.0 if i % 3 == 0 else 0.0)))
	draw_polyline(S.kurve(unterkante), S.GRAS_DUNKEL, 1.6,true)
	draw_polyline(oben, S.UMRISS, 1.5,true)
	var licht := PackedVector2Array()
	for p in oben:
		licht.append(p + Vector2(0, 4))
	draw_polyline(licht, S.GRAS_HELL, 1.5,true)
	# Grass and dry branching seed stems.
	for i in 60:
		var gx := r.randf_range(A_LINKS, rechts)
		if gx > TEICH_A - 20 and gx < TEICH_B + 20:
			continue
		var p := Vector2(gx, boden_y(gx))
		for k in 3:
			var neig := (k - 1.0) * 2.5 + (S.rausch(gx + k) - 0.5) * 3.0
			var hoch := 7.0 + S.rausch(gx * 0.5 + k) * 5.0
			draw_polyline(S.kurve(PackedVector2Array([p + Vector2(k * 2.0 - 2.0, 1), p + Vector2(k * 2.0 - 2.0 + neig * 0.3, -hoch * 0.6), p + Vector2(k * 2.0 - 2.0 + neig, -hoch)]), 2), Color(S.GRAS_DUNKEL, 0.75), 0.9, true)
	_wiese(A_LINKS - 40.0, rechts + 40.0, 1.0)
	for gx in [300.0, 1650.0]:
		var p := Vector2(gx, boden_y(gx))
		S.feder(self, S.kurve(PackedVector2Array([p, p + Vector2(1, -9), p + Vector2(-1, -17)]), 2), S.GRAS_DUNKEL, 1.4)
		for i in 3:
			var q := p + Vector2(-7 + i * 7, -15 - i % 2 * 8)
			S.feder(self, S.kurve(PackedVector2Array([p + Vector2(0, -10), (p + Vector2(0, -10)).lerp(q, 0.5) + Vector2(0, -2), q]), 2), S.STAMM, 0.9)
			var kopf := S.weich(PackedVector2Array([q + Vector2(0, -5), q + Vector2(2, -1), q + Vector2(0, 4), q + Vector2(-2, -1)]), 2)
			S.lasur(self, kopf, Color("a69570"))
			S.feder(self, kopf, S.UMRISS, 0.6, true)
	# --- pond (glowing water) and bridge
	var teich := PackedVector2Array()
	for i in 49:
		var t := i / 48.0
		var tx := lerpf(TEICH_A, TEICH_B, t)
		teich.append(Vector2(tx, boden_y(tx) + 4.0 + sin(t * PI) * 34.0))
	S.wasser(self, teich)
	# reeds explain the bank (13.12.2026: the small loose edge stones were removed)
	for ende in [[TEICH_A, 1.0], [TEICH_B, -1.0]]:
		var ex: float = ende[0]
		var sg: float = ende[1]
		for k in 4:
			var rx: float = ex - sg * (6.0 + k * 6.0)
			var fuss := Vector2(rx, boden_y(rx) + 2.0)
			var spitze := fuss + Vector2(sg * (2.0 + k), -24.0 - S.rausch(rx) * 14.0)
			S.feder(self, S.kurve(PackedVector2Array([fuss, fuss.lerp(spitze, 0.5) + Vector2(-sg * 2.0, 0), spitze]), 2), S.GRAS_DUNKEL, 1.0)
			if k % 2 == 0:
				var kolben := S.weich(PackedVector2Array([spitze + Vector2(0, 3), spitze + Vector2(2.2, 8), spitze + Vector2(0, 13), spitze + Vector2(-2.2, 8)]), 2)
				S.lasur(self, kolben, S.HOLZ_DUNKEL)
				S.feder(self, kolben, S.UMRISS, 0.6, true)
	var brett := PackedVector2Array()
	for i in 12:
		var tx := lerpf(TEICH_A - 10, TEICH_B + 10, i / 11.0)
		brett.append(Vector2(tx, boden_y(tx) + 1))
	for i in range(brett.size() - 1, -1, -1):
		brett.append(brett[i] + Vector2(0, 10))
	for tx in [TEICH_A + 20, (TEICH_A + TEICH_B) / 2.0, TEICH_B - 20]:
		var pfosten := S.weich(PackedVector2Array([Vector2(tx - 3.5, boden_y(tx) + 8), Vector2(tx + 3.5, boden_y(tx) + 8), Vector2(tx + 3, boden_y(tx) + 33), Vector2(tx - 3, boden_y(tx) + 33)]), 1)
		S.lasur(self, pfosten, S.HOLZ_DUNKEL)
		S.schraffur(self, pfosten, 1.45, 2.2, 0.3)
		S.feder(self, pfosten, S.UMRISS, 0.9, true)
	_form(brett, S.HOLZ, 3.0)
	for i in range(1, 22):
		var tx := lerpf(TEICH_A - 10, TEICH_B + 10, i / 22.0)
		draw_line(Vector2(tx, boden_y(tx) + 2), Vector2(tx, boden_y(tx) + 10), S.HOLZ_DUNKEL, 2.0, true)
	# --- the Grummel's cave: a rock mound with a dark mouth and a faint red glow
	var h := Vector2(HOEHLE_X, boden_y(HOEHLE_X) + 4)
	# 13.12.2026: an earth mound with a turf cap and a masonry portal. The boulder heap was dropped
	# (stones stuck out of the mound into the air; loose stones belong in the deep earth only)
	var huegel := PackedVector2Array()
	for i in 65:
		var a := PI + PI * i / 64.0
		var rr := 1.0 + 0.06 * sin(a * 5.0 + 0.7) + 0.035 * sin(a * 11.0)
		huegel.append(h + Vector2(cos(a) * 74.0 * rr, sin(a) * 66.0 * rr))
	S.lasur(self, huegel, S.FELS.lerp(Color("e9ddbd"), 0.12))
	var kappe := huegel.duplicate()
	for i in range(huegel.size() - 1, -1, -1):
		kappe.append(h + (huegel[i] - h) * 0.86)
	S.lasur(self, kappe, S.GRAS)
	var halb := PackedVector2Array()
	for p in huegel:
		if p.x >= h.x - 10.0: halb.append(p)
	halb.append(h + Vector2(-10, 0))
	S.schraffur(self, halb, 1.1, 3.2, 0.2)
	S.schraffur(self, halb, -0.5, 4.5, 0.12, 0.4)
	var innen := PackedVector2Array()
	for p in huegel: innen.append(h + (p - h) * 0.86)
	S.feder(self, innen, Color(S.GRAS_DUNKEL, 0.7), 0.9)
	S.steinbogen(self, h + Vector2(-31, 0), 62, 46, 11.0, S.FELS_DUNKEL.lightened(0.05))
	# 13.12.2026: deep sepia with hatching instead of a near-black hole, like the ladder recesses
	var loch := S.bogen(h + Vector2(-31, 0), 62, 46)
	S.lasur(self, loch, Color("4f4034"))
	var tiefer := PackedVector2Array()
	for p in loch: tiefer.append(h + (p - h) * Vector2(0.72, 0.8))
	S.lasur(self, tiefer, Color("3a2f26"))
	S.schraffur(self, loch, 1.05, 2.6, 0.35)
	S.schraffur(self, tiefer, -0.5, 3.4, 0.25)
	S.feder(self, huegel, S.UMRISS, 1.3)
	# a few tufts growing between the boulders
	for tx in [-48.0, 6.0, 47.0]:
		var q := h + Vector2(tx, -58.0 + absf(tx) * 0.45)
		for k in 3:
			draw_polyline(S.kurve(PackedVector2Array([q, q + Vector2((k - 1) * 2.0, -4), q + Vector2((k - 1) * 4.5, -8)]), 2), Color(S.GRAS_DUNKEL, 0.8), 0.9, true)
	_haus()
	# Curving boughs beneath rounded, uneven botanical foliage.
	var b := Vector2(BAUM_X, boden_y(BAUM_X))
	S.stamm(self,b,163.0,12.0)
	var kronen := [[Vector2(-63, -184), Vector2(61, 45)], [Vector2(53, -187), Vector2(66, 49)], [Vector2(-34, -222), Vector2(65, 52)], [Vector2(28, -235), Vector2(59, 49)], [Vector2(-2, -168), Vector2(67, 35)]]
	for i in kronen.size():
		var k: Array = kronen[i]
		S.laub(self,b+k[0],k[1],S.LAUB[0].lerp(S.LAUB[1],0.13*i),float(i))
	for p in [Vector2(-40, -200), Vector2(30, -165), Vector2(-85, -160), Vector2(85, -175), Vector2(10, -250), Vector2(-20, -140)]:
		Nahrung.frucht(self, b + p, 0.55)
	_bruecke()
	Erweiterung.zeichnen(self)
	if dynamik: dynamik.queue_redraw()


## 12.12.2026 field-book cross-section of an island: soil strokes and roots under the turf,
## embedded stones in the rock, hatching that deepens toward the bottom. Drawing only.
func _erdkoerper(koerper: PackedVector2Array, oben: PackedVector2Array, saat: float) -> void:
	var box := Rect2(koerper[0], Vector2.ZERO)
	for p in koerper: box = box.expand(p)
	# soil: short strokes following the surface, a few hanging roots
	for i in range(0, oben.size(), 1):
		var p: Vector2 = oben[i]
		for k in 2:
			var q := p + Vector2(k * 10.0 + S.rausch(p.x + k) * 6.0, 28.0 + S.rausch(p.x * 0.3 + k) * 26.0)
			if not Geometry2D.is_point_in_polygon(q, koerper): continue
			draw_polyline(S.kurve(PackedVector2Array([q, q + Vector2(1.5, 4), q + Vector2(0.5, 8 + S.rausch(q.x) * 5)]), 1), Color(S.UMRISS, 0.22), 0.6, true)
	for i in range(3, oben.size() - 3, 9):
		var p: Vector2 = oben[i] + Vector2(S.rausch(oben[i].x + saat) * 12.0, 22.0)
		var tief := 30.0 + S.rausch(p.x * 0.7) * 45.0
		var wurzel := S.kurve(PackedVector2Array([p, p + Vector2(-5, tief * 0.35), p + Vector2(4, tief * 0.7), p + Vector2(-2, tief)]), 2)
		S.feder(self, wurzel, Color(S.STAMM.darkened(0.25), 0.7), 0.9)
		S.feder(self, S.kurve(PackedVector2Array([wurzel[wurzel.size() / 2], wurzel[wurzel.size() / 2] + Vector2(9, 8), wurzel[wurzel.size() / 2] + Vector2(13, 17)]), 1), Color(S.STAMM.darkened(0.25), 0.5), 0.6)
	# embedded stones
	var y := box.position.y + 80.0
	var reihe := 0
	while y < box.end.y:
		var x := box.position.x + (reihe % 2) * 23.0
		while x < box.end.x:
			var n := S.rausch(x * 0.13 + y * 0.07 + saat)
			var q := Vector2(x + (S.rausch(x + y) - 0.5) * 30.0, y + (S.rausch(y - x) - 0.5) * 24.0)
			var g := 4.0 + S.rausch(q.x * 0.5) * 10.0
			# 13.12.2026: only in the deep earth, never just under the turf (was measured from the
			# island's highest point, so low ground had stones right below the grass)
			var fi := clampf((q.x - oben[0].x) / (oben[1].x - oben[0].x), 0.0, oben.size() - 1.001)
			var flaeche := lerpf(oben[int(fi)].y, oben[int(fi) + 1].y, fi - int(fi))
			if n > 0.5 and q.y - g > flaeche + 60.0 and Geometry2D.is_point_in_polygon(q, koerper):
				var tiefe := clampf((q.y - box.position.y) / box.size.y, 0.0, 1.0)
				S.stein(self, q, Vector2(g * 1.4, g), S.FELS.lerp(S.FELS_DUNKEL, 0.2 + tiefe * 0.5), q.x + saat)
			x += 46.0
		y += 52.0
		reihe += 1
	# shading deepens toward the hanging underside
	S.schraffur(self, koerper, 1.05, 5.5, 0.13, 0.5)
	S.schraffur(self, koerper, -0.45, 7.0, 0.1, 0.68)


## 13.12.2026 rock strata, each band [depth below the turf, thickness, colour]. Bands run
## parallel to the surface and flatten with depth, waver only slightly, and are cut to the island
## body: the former horizontal sine bands ended in rounded caps and stuck out where it narrows.
func _schichten(koerper: PackedVector2Array, oben: PackedVector2Array, baender: Array, saat: float) -> void:
	var mitte := 0.0
	for q in oben: mitte += q.y
	mitte /= oben.size()
	for band in baender:
		var tief: float = band[0]
		var dicke: float = band[1]
		var flach := clampf(tief / 380.0, 0.0, 0.85)  # deep layers care less about the surface
		var kante := PackedVector2Array()
		var unterkante := PackedVector2Array()
		for i in oben.size():
			var glatt := 0.0
			var n := 0
			for j in range(maxi(0, i - 4), mini(oben.size(), i + 5)):
				glatt += oben[j].y
				n += 1
			var x := oben[i].x
			var y := lerpf(glatt / n, mitte, flach) + tief + (S.rausch(x * 0.011 + saat + tief) - 0.5) * 6.0
			kante.append(Vector2(x, y))
			unterkante.append(Vector2(x, y + dicke + (S.rausch(x * 0.017 + saat * 3.0 + tief) - 0.5) * 10.0))
		kante = S.kurve(kante, 2)
		unterkante = S.kurve(unterkante, 2)
		var flaeche := kante.duplicate()
		for i in range(unterkante.size() - 1, -1, -1): flaeche.append(unterkante[i])
		for teil in Geometry2D.intersect_polygons(flaeche, koerper):
			S.lasur(self, teil, band[2])
		for stueck in Geometry2D.intersect_polyline_with_polygon(kante, koerper):
			S.feder(self, stueck, Color(S.UMRISS, 0.45), 0.8)


## The island's flanks and underside as broken rock: ledges and notches along the smooth curve.
func _rau(punkte: PackedVector2Array) -> PackedVector2Array:
	var glatt := S.kurve(punkte)
	var aus := PackedVector2Array([glatt[0]])
	var weg := 0.0
	for i in range(1, glatt.size()):
		var a := glatt[i - 1]
		var b := glatt[i]
		var n := (b - a).normalized().orthogonal()
		var teile := maxi(1, int(a.distance_to(b) / 26.0))
		for k in range(1, teile + 1):
			var p := a.lerp(b, float(k) / teile)
			weg += a.distance_to(b) / teile
			if i == glatt.size() - 1 and k == teile: aus.append(p)
			else: aus.append(p + n * (S.rausch(weg * 0.173) - 0.5) * 17.0)
	return S.kurve(aus, 1)


## 25.12.2026: small meadow plants along an island, denser in patches, none in the house or the pond.
## Where meadow plants stand: [x, noise, height, lean, kind 0..5]. Drawing and insects share it.
static func wiesenpflanzen(von: float, bis: float, saat: float) -> Array:
	var liste := []
	var x := von
	while x < bis:
		var n := S.rausch(x * 0.71 + saat)
		var dicht := 0.5 + 0.5 * sin(x * 0.013 + saat) * sin(x * 0.0047)
		x += 6.0 + n * 17.0
		if (x > HAUS_A - 22 and x < HAUS_B + 22) or (x > TEICH_A - 24 and x < TEICH_B + 24) or absf(x - HOEHLE_X) < 80: continue
		if S.rausch(x * 1.9) > dicht: continue
		liste.append([x, n, 6.0 + S.rausch(x * 0.37) * 8.0, (S.rausch(x * 2.3) - 0.5) * 6.0, int(S.rausch(x * 3.1) * 6.0)])
	return liste


## Blossoms of the meadow, for bees and butterflies.
func wiesenblumen() -> Array:
	var liste := []
	for w in wiesenpflanzen(A_LINKS - 40.0, rechts + 40.0, 1.0):
		if w[4] in [3, 4]: liste.append(Vector2(w[0] + w[3], boden_y(w[0]) - w[2] - 4.0))
	return liste


func fenster_mitten() -> Array:
	var liste := []
	for e in EBENEN:
		for wx in [HAUS_A + 300.0, HAUS_B - 300.0]: liste.append(Vector2(wx, HAUS_Y - e * STOCK - 80.0))
	return liste


## Firm open ground: not in the house, on a bridge, in the pond or in front of the cave.
func landeplatz(x: float) -> bool:
	if x < links + 40.0 or x > rechts - 40.0 or (x > B_RECHTS - 20.0 and x < A_LINKS + 20.0): return false
	return not (x > HAUS_A - 24.0 and x < HAUS_B + 24.0) and not (x > TEICH_A - 20.0 and x < TEICH_B + 20.0) and absf(x - HOEHLE_X) > 70.0


func _wiese(von: float, bis: float, saat: float) -> void:
	for w in wiesenpflanzen(von, bis, saat):
		var x: float = w[0]
		var n: float = w[1]
		var h: float = w[2]
		var neig: float = w[3]
		var art: int = w[4]
		var p := Vector2(x, boden_y(x) + 1.0)
		if art <= 2:  # grass tuft
			for k in 5:
				var dx := (k - 2) * 1.6
				draw_polyline(S.kurve(PackedVector2Array([p + Vector2(dx, 0), p + Vector2(dx * 1.4 + neig * 0.3, -h * 0.6), p + Vector2(dx * 2.6 + neig, -h * (1.1 - absf(k - 2) * 0.18))]), 1), Color(S.GRAS_DUNKEL.lerp(S.GRAS, S.rausch(x + k) * 0.6), 0.95), 1.1, true)
			continue
		var spitze := p + Vector2(neig, -h - 5.0)
		draw_polyline(S.kurve(PackedVector2Array([p, p + Vector2(neig * 0.2, -h * 0.6), spitze]), 1), S.GRAS_DUNKEL, 1.0, true)
		S.blatt(self, p + Vector2(0, -2), p + Vector2(6, -5.5), 1.6, S.LAUB[0], Color(S.UMRISS, 0.3))
		S.blatt(self, p + Vector2(0, -3), p + Vector2(-5.5, -7), 1.6, S.LAUB[0].lightened(0.1), Color(S.UMRISS, 0.3))
		if art == 5:  # seed head
			for k in 4: draw_line(spitze + Vector2(0, k * 2.0), spitze + Vector2(2.6 if k % 2 == 0 else -2.6, k * 2.0 - 2.4), Color("b99a5f"), 1.2, true)
		else:  # daisy or bellflower
			var farbe: Color = [Color("f4ecd8"), Color("8f8fb4")][art - 3]
			for k in 6:
				var a := TAU * k / 6.0 + n
				draw_circle(spitze + Vector2(cos(a), sin(a)) * 2.1, 1.35, farbe, true, -1.0, true)
			draw_arc(spitze, 3.5, 0, TAU, 14, Color(S.UMRISS, 0.55), 0.7, true)
			draw_circle(spitze, 1.2, Color("d9a441"), true, -1.0, true)


func _ellipse(m: Vector2, r: Vector2, n := 40) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(m + Vector2(cos(a) * r.x, sin(a) * r.y))
	return p


# ---------------------------------------------------------------- the grove (left island)

const MOOS := Color("66755a")
const MOOS_HELL := Color("a9b087")
const MOOS_DUNKEL := Color("4a5741")
const GLIMMER := Color("aba18a")


func _hain() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var oben := PackedVector2Array()
	var x := links - 50.0
	while x <= B_RECHTS + 50.0:
		oben.append(Vector2(x, _boden_b(x)))
		x += 20.0
	var koerper := oben.duplicate()
	koerper.append_array(_rau(PackedVector2Array([Vector2(B_RECHTS + 50, 640), Vector2(B_RECHTS - 60, 760), Vector2(-560, 860), Vector2(-820, 1040),
			Vector2(-1000, 900), Vector2(-1300, 960), Vector2(-1560, 820), Vector2(links - 50, 650)])))
	S.lasur(self, koerper, S.FELS.lerp(Color("e9ddbd"), 0.12))
	_schichten(koerper, oben, [[80.0, 58.0, S.FELS_HELL], [200.0, 58.0, S.FELS_DUNKEL]], 2.0)
	_erdkoerper(koerper, oben, 2.0)
	# glowing crystals growing out of the rock
	for i in 7:
		var p := Vector2(r.randf_range(-1700, -450), r.randf_range(680, 840))
		var h := r.randf_range(10, 22)
		# 13.12.2026: a small druse, prisms fanning out of a host stone (were lone floating diamonds)
		var kristall := Color("c9d8cf")
		for k in 3:
			var winkel := (k - 1) * 0.45 + (S.rausch(p.x + k) - 0.5) * 0.2
			var laenge := h * (1.0 if k == 1 else 0.65)
			var d := Vector2(sin(winkel), -cos(winkel))
			var n := d.orthogonal()
			var fuss := p + n * (k - 1) * 3.0
			var prisma := PackedVector2Array([fuss - n * 2.6, fuss - n * 2.6 + d * laenge * 0.78, fuss + d * laenge, fuss + n * 2.6 + d * laenge * 0.78, fuss + n * 2.6])
			S.lasur(self, prisma, kristall)
			draw_line(fuss + d * 1.0, fuss + d * laenge * 0.95, Color(S.UMRISS, 0.3), 0.6, true)
			draw_polyline(prisma + PackedVector2Array([prisma[0]]), Color(S.UMRISS, 0.85), 0.9, true)
		S.stein(self, p + Vector2(0, 3), Vector2(8, 4.5), S.FELS_DUNKEL, p.x)
	S.feder(self, koerper, S.UMRISS, 1.4, true)
	# moss instead of grass
	# 12.12.2026 field book: a lighter moss wash with a soft wavy lower edge (was a dark zigzag band)
	var gras := oben.duplicate()
	for i in range(oben.size() - 1, -1, -1):
		gras.append(oben[i] + Vector2(0, 15 + sin(oben[i].x * 0.05) * 3.0))
	S.lasur(self, gras, MOOS.lerp(MOOS_HELL, 0.45))
	S.schraffur(self, gras, 0.25, 3.5, 0.16, 0.45)
	var unterkante := PackedVector2Array()
	for i in oben.size():
		unterkante.append(oben[i] + Vector2(0, 15 + sin(oben[i].x * 0.05) * 3.0))
	S.feder(self, unterkante, Color(MOOS_DUNKEL, 0.7), 1.0)
	for i in range(0, oben.size(), 2):
		var q: Vector2 = oben[i] + Vector2(S.rausch(oben[i].x) * 8.0, 1.0)
		draw_arc(q, 3.0 + S.rausch(q.x * 0.3) * 2.0, PI, TAU, 6, Color(MOOS_DUNKEL, 0.6), 0.8, true)
	draw_polyline(oben, S.UMRISS, 1.5,true)
	var licht := PackedVector2Array()
	for p in oben:
		licht.append(p + Vector2(0, 4))
	draw_polyline(licht, MOOS_HELL, 1.5,true)
	# tall glow stalks in the background of the grove
	for gx in [-1750.0, -1420.0, -1080.0, -700.0, -420.0]:
		var p := Vector2(gx, _boden_b(gx))
		var h := r.randf_range(90, 150)
		var spitze := p + Vector2(r.randf_range(-20, 20), -h)
		# curved, tapering stalk with two budding side shoots (was a straight stake with diamonds)
		var mitte := p.lerp(spitze, 0.5) + Vector2((S.rausch(gx) - 0.5) * 14.0, 0)
		var halm := S.kurve(PackedVector2Array([p + Vector2(-6, 1), mitte + Vector2(-3, 0), spitze + Vector2(-1, 0), spitze + Vector2(1, 0), mitte + Vector2(3, 0), p + Vector2(6, 1)]), 2)
		S.lasur(self, halm, S.LAUB[0].lerp(S.LAUB[1], 0.35))
		S.feder(self, halm, S.UMRISS, 0.9)
		for seite in [-1.0, 1.0]:
			var ab := spitze.lerp(p, 0.15)
			var ende := spitze + Vector2(seite * 16, -10)
			S.feder(self, S.kurve(PackedVector2Array([ab, ab.lerp(ende, 0.5) + Vector2(0, -5), ende]), 2), S.STAMM.lightened(0.12), 1.2)
			var knospe := S.weich(PackedVector2Array([ende + Vector2(-4, -1), ende + Vector2(0, -8), ende + Vector2(4, -1), ende + Vector2(0, 3)]), 2)
			S.lasur(self, knospe, Color("9a9878"))
			S.feder(self, knospe, S.UMRISS, 0.7, true)
	for i in 40:
		var gx := r.randf_range(links, B_RECHTS)
		var p := Vector2(gx, _boden_b(gx))
		draw_circle(p + Vector2(0, -2), r.randf_range(2.0, 4.0), MOOS_HELL, true, -1.0, true)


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
	_bruecke_gelaender(self, -7.0)


func _bruecke_gelaender(ci: CanvasItem, versatz := 0.0) -> void:
	var von := B_RECHTS - 30.0
	var bis := A_LINKS + 30.0
	var n := 26
	for seite in [Vector2(von, _boden_b(von)), Vector2(bis, _boden_a(bis))]:
		ci.draw_rect(Rect2(seite + Vector2(0, versatz) + Vector2(-5, -52), Vector2(10, 56)), S.UMRISS)
		ci.draw_rect(Rect2(seite + Vector2(0, versatz) + Vector2(-3, -50), Vector2(6, 52)), S.HOLZ)
	var seil := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		var oben := lerpf(_boden_b(von), _boden_a(bis), t) - 48.0 + sin(t * PI) * 22.0
		seil.append(Vector2(lerpf(von, bis, t), oben + versatz))
	ci.draw_polyline(seil, S.UMRISS, 4.0, true)
	ci.draw_polyline(seil, Color("b08a5c"), 2.0, true)
	for i in range(2, n - 1, 3):
		ci.draw_line(seil[i], Vector2(lerpf(von, bis, float(i) / n), boden_y(lerpf(von, bis, float(i) / n)) + versatz), Color("8a6a48"), 1.5, true)


## The big house in cutaway: back walls of the three rooms, floors, outer walls with doors,
## a weathered roof, room furniture and the two ladder shafts.
func _haus() -> void:
	var a := HAUS_A
	var b := HAUS_B
	var oben := HAUS_Y - EBENEN * STOCK
	var waende := [Color("d4c3a0"), Color("bdc5bd"), Color("c4c6a9")]  # kitchen, bedroom, playroom
	var waende_hell := [Color("bca782"), Color("9caaa8"), Color("a2ab8d")]
	for e in EBENEN:
		var y := HAUS_Y - (e + 1) * STOCK
		draw_rect(Rect2(a, y, b - a, STOCK), waende[e])
		# wall panels
		for i in 8:
			var px := a + 40.0 + i * (b - a - 80.0) / 7.0
			draw_line(Vector2(px, y + 14), Vector2(px, y + STOCK - 6), waende_hell[e], 3.0, true)
		draw_rect(Rect2(a, y + STOCK - 26, b - a, 4), waende_hell[e])
	# Round-headed recessed windows behind each room. 13.12.2026: the old masonry-joint marks
	# (short bars with a stub) were removed: on the plastered walls they hung in mid-air.
	for e in EBENEN:
		var fy := HAUS_Y - e * STOCK
		for wx in [a + 300.0, b - 300.0]:  # the same places as fenster_mitten()
			var m := Vector2(wx, fy - 80)
			# 13.12.2026 field book: glass with a faint sheen, outlined wooden mullion/transom and a
			# projecting sill board (the cross was two bare light lines, the sill a flat strip)
			_form(S.bogen(m+Vector2(-28,22),56,65), S.FELS_DUNKEL, 1.2)
			var glas := S.bogen(m+Vector2(-23,18),46,54)
			S.lasur(self, glas, Color("c9d3c8"))
			S.schraffur(self, glas, 0.75, 7.0, 0.12)
			draw_polyline(glas, S.HOLZ, 2.2, true)
			for sprosse in [S.quader(Rect2(m.x - 1.8, m.y - 34, 3.6, 54)), S.quader(Rect2(m.x - 23, m.y - 4.8, 46, 3.6))]:
				S.lasur(self, sprosse, S.HOLZ)
				draw_polyline(sprosse + PackedVector2Array([sprosse[0]]), S.UMRISS, 0.8, true)
			var bank := S.quader(Rect2(m.x - 28, m.y + 19, 56, 5))
			S.lasur(self, bank, S.HOLZ_DUNKEL.lightened(0.1))
			draw_polyline(bank + PackedVector2Array([bank[0]]), S.UMRISS, 1.0, true)
	_kueche()
	_schlafzimmer()
	_spielzimmer()
	var boeden := [HAUS_Y, HAUS_Y - STOCK, HAUS_Y - 2 * STOCK]
	for lx in LEITERN:
		Leiterschacht.zeichnen(self, lx, oben, HAUS_Y, boeden, 1.0 if lx < (a + b) / 2 else -1.0)
	# Floors retain the ladder openings and their existing walkable floor heights.
	for e in range(1, EBENEN):
		var y := boden_y(a, e)
		var stuecke := [[a, LEITERN[0] - 28.0], [LEITERN[0] + 28.0, LEITERN[1] - 28.0], [LEITERN[1] + 28.0, b]]
		for st in stuecke:
			_form(PackedVector2Array([Vector2(st[0], y), Vector2(st[1], y), Vector2(st[1], y + 14), Vector2(st[0], y + 14)]), S.HOLZ, 3.0)
			draw_line(Vector2(st[0] + 4, y + 4), Vector2(st[1] - 4, y + 4), Color("9a6a52"), 2.0, true)
	# outer walls with a door on the ground floor
	for wx in [a, b]:
		var aussen := -1.0 if wx == a else 1.0
		var x0: float = wx - 14.0 if aussen < 0 else wx - 10.0
		_form(PackedVector2Array([Vector2(x0, oben), Vector2(x0 + 24, oben), Vector2(x0 + 24, HAUS_Y - 96), Vector2(x0, HAUS_Y - 96)]), S.FELS_HELL, 3.0)
		for i in 9:
			var y := oben + 18.0 + i * 38.0
			if y < HAUS_Y - 100.0:
				draw_line(Vector2(x0 + 3, y), Vector2(x0 + 21, y), S.FELS, 2.0, true)
		# door: wooden lintel under the wall end and a flush wooden threshold. 13.12.2026: was a half ring
		# floating beside the wall, with no posts and nothing to rest on
		_form(S.weich(PackedVector2Array([Vector2(x0 - 5, HAUS_Y - 96), Vector2(x0 + 29, HAUS_Y - 96), Vector2(x0 + 29, HAUS_Y - 87), Vector2(x0 - 5, HAUS_Y - 87)]), 1), S.HOLZ, 1.2)
		draw_line(Vector2(x0 - 2, HAUS_Y - 92), Vector2(x0 + 26, HAUS_Y - 92), Color(S.HOLZ_DUNKEL, 0.6), 1.0, true)
		# 13.12.2026: the sill reaches down to the ground at every point; its outer end used to hang
		# as a plank over the slope beside the house
		var schwelle := PackedVector2Array([Vector2(x0 - 3, HAUS_Y - 3), Vector2(x0 + 27, HAUS_Y - 3)])
		for i in range(6, -1, -1):
			var sx := x0 - 3.0 + i * 5.0
			schwelle.append(Vector2(sx, maxf(boden_y(sx), HAUS_Y) + 1.5))
		_form(schwelle, S.HOLZ_DUNKEL, 1.0)
	# Weathered shelter: flat roof slabs, vents and a sparse amber beacon.
	var m := Vector2((a + b) / 2.0, oben)
	_form(PackedVector2Array([Vector2(a - 24, oben + 4), Vector2(a - 24, oben - 16), Vector2(a + 60, oben - 28), Vector2(b - 100, oben - 28), Vector2(b + 24, oben - 16), Vector2(b + 24, oben + 4)]), S.FELS_HELL, 3.0)
	draw_rect(Rect2(a + 58, oben - 28, b - a - 156, 4), S.GRAS_DUNKEL)
	# Two old masonry chimneys and broken stone roof finials.
	for dx in [-260.0, 110.0]:
		var p := m + Vector2(dx, -28)
		draw_rect(Rect2(p + Vector2(-16, -42), Vector2(32, 42)), S.UMRISS)
		draw_rect(Rect2(p + Vector2(-12, -38), Vector2(24, 36)), S.FELS)
		for i in 3:
			draw_line(p + Vector2(-12, -10 - i * 11), p + Vector2(12, -10 - i * 11), S.FELS_DUNKEL, 2, true)
		draw_rect(Rect2(p + Vector2(-21, -45), Vector2(42, 7)), S.FELS_HELL)
	for dx in [-410.0, 400.0]:
		var p := m + Vector2(dx, -28)
		_form(PackedVector2Array([p + Vector2(-13, 0), p + Vector2(-8, -20), p + Vector2(0, -30), p + Vector2(8, -20), p + Vector2(13, 0)]), S.FELS, 2)




func _schild(p: Vector2, text: String) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	# 13.12.2026 field book: a board with grain, pen outline and two nails (were two flat rectangles)
	var brett := S.quader(Rect2(p.x - w / 2 - 8, p.y - 14, w + 16, 20))
	S.lasur(self, brett, S.HOLZ)
	for k in 3:
		var gy := p.y - 9.0 + k * 5.0
		draw_polyline(S.kurve(PackedVector2Array([Vector2(p.x - w / 2 - 5, gy), Vector2(p.x, gy + (S.rausch(p.x + k) - 0.5) * 2.0), Vector2(p.x + w / 2 + 5, gy)]), 2), Color(S.HOLZ_DUNKEL, 0.35), 0.6, true)
	draw_polyline(brett + PackedVector2Array([brett[0]]), S.UMRISS, 1.1, true)
	for nx in [p.x - w / 2 - 4, p.x + w / 2 + 4]:
		draw_circle(Vector2(nx, p.y - 4), 1.4, S.UMRISS, true, -1.0, true)
	draw_string(f, p + Vector2(-w / 2, 1), tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("3b2c22"))  # burnt-in


func _kueche() -> void:
	_schild(Vector2(HAUS_A + 160, HAUS_Y - 112), ZIMMER[0])
	_lampe(Vector2(1260, HAUS_Y - STOCK))


func _schlafzimmer() -> void:
	var y := HAUS_Y - STOCK
	_schild(Vector2(HAUS_A + 160, y - 112), ZIMMER[1])
	# the large warming lamp over a woven rug
	var p := Vector2(BRUT_X, y - STOCK)
	draw_polygon(PackedVector2Array([p + Vector2(-20, 70), p + Vector2(20, 70), p + Vector2(64, STOCK), p + Vector2(-64, STOCK)]),
		PackedColorArray([Color(1.0, 0.80, 0.45, 0.20), Color(1.0, 0.80, 0.45, 0.20), Color(1.0, 0.80, 0.45, 0.03), Color(1.0, 0.80, 0.45, 0.03)]))
	_lampe(p, 42.0, 1.6)
	var teppich := S.quader(Rect2(BRUT_X - 58, y - 5, 116, 6))
	S.lasur(self, teppich, Color("8c4f46"))
	for i in 14:
		var tx := BRUT_X - 52.0 + i * 8.0
		S.lasur(self, PackedVector2Array([Vector2(tx - 3, y - 2), Vector2(tx, y - 4.4), Vector2(tx + 3, y - 2), Vector2(tx, y + 0.4)]), Color("d2ac72") if i % 2 == 0 else Color("5f7272"))
	draw_polyline(teppich + PackedVector2Array([teppich[0]]), S.UMRISS, 1.0, true)
	for seite in [-1.0, 1.0]:
		for i in 4: draw_line(Vector2(BRUT_X + seite * 58, y - 4 + i * 1.5), Vector2(BRUT_X + seite * 63, y - 3.6 + i * 1.5), Color("d2ac72"), 0.9, true)
	_lampe(Vector2(1490, y - STOCK))


func _spielzimmer() -> void:
	var y := HAUS_Y - 2 * STOCK
	_schild(Vector2(HAUS_A + 160, y - 112), ZIMMER[2])
	# A battered archive shelf replaces the monitor-style decorations.
	# 13.12.2026 field book: outlined frame and boards, books of varied width and height with
	# spine bands, one leaning (were flat rectangles without outline)
	var rahmen := S.quader(Rect2(1530, y - 105, 75, 105))
	S.lasur(self, rahmen, S.HOLZ_DUNKEL)
	var rueck := Rect2(1535, y - 100, 65, 96)
	S.lasur(self, S.quader(rueck), S.HOLZ_DUNKEL.darkened(0.25))
	S.schraffur(self, S.quader(rueck), PI * 0.5, 5.0, 0.18)
	var farben := [Color("714a47"), Color("99876b"), Color("5f6b5a"), Color("8a6a49"), Color("6d5a6e")]
	for i in 3:
		var boden := y - 8.0 - i * 30.0
		var bx := 1537.0
		var k := 0
		while bx < 1594.0:
			var bw := 6.0 + S.rausch(bx + i * 13.0) * 5.0
			var bh := 16.0 + S.rausch(bx * 0.7 + i) * 7.0
			if bx + bw > 1598.0: break
			var buch := PackedVector2Array([Vector2(bx, boden), Vector2(bx + bw, boden), Vector2(bx + bw, boden - bh), Vector2(bx, boden - bh)])
			if k == 3 and i != 1:  # one book leans on its neighbour
				buch = PackedVector2Array([Vector2(bx, boden), Vector2(bx + bw, boden), Vector2(bx + bw + 5, boden - bh + 1), Vector2(bx + 5 - bw * 0.1, boden - bh + 1)])
			var fb: Color = farben[(k + i * 2) % farben.size()]
			S.lasur(self, buch, fb)
			draw_line(buch[0].lerp(buch[3], 0.2), buch[1].lerp(buch[2], 0.2), Color(S.FELS_HELL, 0.6), 1.0, true)
			draw_line(buch[0].lerp(buch[3], 0.8), buch[1].lerp(buch[2], 0.8), Color(S.FELS_HELL, 0.6), 1.0, true)
			draw_polyline(buch + PackedVector2Array([buch[0]]), S.UMRISS, 0.8, true)
			bx += bw + (6.0 if k == 3 and i != 1 else 0.6)
			k += 1
		var brett := S.quader(Rect2(1533, boden, 69, 4))
		S.lasur(self, brett, S.HOLZ)
		draw_polyline(brett + PackedVector2Array([brett[0]]), S.UMRISS, 0.9, true)
	draw_polyline(rahmen + PackedVector2Array([rahmen[0]]), S.UMRISS, 1.3, true)
	_lampe(Vector2(1300, y - STOCK))


## Hanging lamp: cord, brass cap, curved enamel shade and a glowing bulb below its rim.
func _lampe(p: Vector2, kabel := 20.0, g := 1.0) -> void:
	draw_line(p, p + Vector2(0, kabel), S.UMRISS, 1.6, true)
	var m := p + Vector2(0, kabel)
	S.glimmen(self, m + Vector2(0, 15) * g, 11.0 * g, Color("ffd36b"))
	draw_circle(m + Vector2(0, 13.5) * g, 4.2 * g, Color("ffe09a"), true, -1.0, true)
	draw_arc(m + Vector2(0, 13.5) * g, 4.2 * g, 0, PI, 12, S.UMRISS, 0.9, true)
	var schirm := PackedVector2Array()
	for v in S.kurve(PackedVector2Array([Vector2(-14, 13), Vector2(-12, 7), Vector2(-5, 3), Vector2(-3, 0), Vector2(3, 0), Vector2(5, 3), Vector2(12, 7), Vector2(14, 13)]), 2): schirm.append(m + v * g)
	S.lasur(self, schirm, Color("8d6a48"))
	S.schraffur(self, schirm, 1.2, 2.6, 0.28)
	draw_polyline(schirm + PackedVector2Array([schirm[0]]), S.UMRISS, 1.2, true)
	draw_line(m + Vector2(-12, 11.6) * g, m + Vector2(12, 11.6) * g, Color("e0bd86"), 1.0, true)


## Persistent entrances are shared by nearby animals; terrain remains walkable.
var hoehlen: Array = []

func hoehle_fuer(x: float) -> Dictionary:
	for h in hoehlen:
		if absf(h.x - x) < 180:
			return h
	if hoehlen.size() >= 12 or not pflanze_erlaubt(x):
		return {}
	var h := {"x": x, "bau": 0.0}
	hoehlen.append(h)
	return h

var dynamik: Node2D

# ---------------------------------------------------------------- baked plate (12.12.2026)
# The field-book island is tens of thousands of antialiased pen strokes; submitting them every
# frame cost ~30 ms. After each redraw a hidden copy of this world is rendered once, tile by tile,
# into textures at the window's stretch scale; the island then shows as sprites and _draw is empty.
# Headless runs (tests) and the copy itself keep drawing live. Pixels look the same either way.
const PLATTE := Rect2(-2200, -400, 6800, 1400)  # camera limits
const KACHEL := 2048
var ist_druck := false  # true for the copy inside the bake viewport
var gebacken := false
var _platte: Node2D
var _back_nummer := 0
var _back_massstab := 0.0
var _back_vp: SubViewport


func _exit_tree() -> void:
	# a bake still running at quit must not leave its render target behind
	_back_nummer += 1
	if is_instance_valid(_back_vp):
		_back_vp.free()


func _ready() -> void:
	if ist_druck:
		return
	_platte = Node2D.new()
	add_child(_platte)
	dynamik = preload("res://skripte/welt_dynamik.gd").new()
	dynamik.welt = self
	add_child(dynamik)
	get_viewport().size_changed.connect(func():
		if gebacken and absf(_massstab() - _back_massstab) > 0.01:
			gebacken = false
			queue_redraw())


func _massstab() -> float:
	return clampf(get_tree().root.get_final_transform().get_scale().x, 1.0, 2.0)


func _backen_spaeter() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	_back_nummer += 1
	_backen.call_deferred(_back_nummer)


func _backen(nummer: int) -> void:
	var k := _massstab()
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.size = Vector2i(KACHEL, KACHEL)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var druck: Node2D = get_script().new()
	druck.ist_druck = true
	vp.add_child(druck)
	add_child(vp)
	_back_vp = vp
	var schritt := KACHEL / k
	var neu := Node2D.new()  # in the tree but hidden, so an unfinished bake is freed with the world
	neu.visible = false
	add_child(neu)
	var y := PLATTE.position.y
	while y < PLATTE.end.y:
		var x := PLATTE.position.x
		while x < PLATTE.end.x:
			vp.canvas_transform = Transform2D(0.0, Vector2(k, k), 0.0, -Vector2(x, y) * k)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			if nummer != _back_nummer:
				if is_instance_valid(vp): vp.queue_free()
				neu.queue_free()
				return
			var bild := vp.get_texture().get_image()
			if not bild.is_invisible():
				var kachel := Sprite2D.new()
				kachel.centered = false
				kachel.position = Vector2(x, y)
				kachel.scale = Vector2.ONE / k
				kachel.texture = ImageTexture.create_from_image(bild)
				var mat := CanvasItemMaterial.new()
				mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
				kachel.material = mat
				neu.add_child(kachel)
			x += schritt
		y += schritt
	vp.queue_free()
	for alt in _platte.get_children(): alt.queue_free()
	for kachel in neu.get_children():
		kachel.reparent(_platte, false)
	neu.queue_free()
	_back_massstab = k
	gebacken = true
	queue_redraw()


## Redraw only the changing layer (burrows, eyes); the island itself stays cached.
func dynamik_neu() -> void:
	if dynamik: dynamik.queue_redraw()


## 13.12.2026: a burrow is dug in stages and drawn as a field-book cutaway: the mouth with its spoil
## heap (bau 0..1), a slanting tunnel down to the nest chamber (tief 0..1), then a side passage to a
## store chamber with hoarded fruit and finally a back exit (tief 1..2). Was a dark disc half in the
## air with pebbles on the turf. Everything is cut to the earth below the surface line.
const BAU_HOHL := Color("5c493a")
const BAU_RAND := Color("44372c")
const BAU_ERDE := Color("8b7460")

## The burrow near x without creating one (hoehle_fuer() digs a new one).
func hoehle_bei(x: float) -> Dictionary:
	for h in hoehlen:
		if absf(h.x - x) < 180:
			return h
	return {}


## Shape of a burrow, fixed by its entrance position, so it keeps its form across saves.
func bau_form(h: Dictionary) -> Dictionary:
	var x: float = h.x
	var d := -1.0 if S.rausch(x * 0.37) < 0.5 else 1.0
	if not (pflanze_erlaubt(x + d * 90.0)): d = -d
	var mund := Vector2(x, boden_y(x))
	var nest := Vector2(x + d * 46.0, boden_y(x + d * 46.0) + 52.0)
	var weg := PackedVector2Array()  # mouth -> nest, also the animals' path
	for i in 11:
		var t := i / 10.0
		var px := x + d * 46.0 * t
		weg.append(Vector2(px, lerpf(mund.y - 4.0, nest.y + 4.0, t * t * (3.0 - 2.0 * t))))  # starts above the turf: a clean cut mouth
	var lager := Vector2(x + d * 88.0, boden_y(x + d * 88.0) + 44.0)
	var seiten := S.kurve(PackedVector2Array([nest + Vector2(d * 14.0, 5.0), (nest + lager) * 0.5 + Vector2(0, 8.0), lager + Vector2(-d * 8.0, 3.0)]), 2)
	var aus_x := x + d * 122.0
	var ausgang := PackedVector2Array()
	if pflanze_erlaubt(aus_x):
		ausgang = S.kurve(PackedVector2Array([lager + Vector2(d * 8.0, -2.0), Vector2(x + d * 108.0, boden_y(x + d * 108.0) + 22.0), Vector2(aus_x, boden_y(aus_x) + 1.0)]), 2)
	return {"d": d, "mund": mund, "weg": weg, "nest": nest, "lager": lager, "seiten": seiten, "ausgang": ausgang,
		"tief": clampf(float(h.get("tief", 0.0)), 0.0, 2.0)}


## Point and direction at fraction t along a path.
static func auf_weg(weg: PackedVector2Array, t: float) -> Array:
	var f := clampf(t, 0.0, 1.0) * (weg.size() - 1)
	var i := mini(int(f), weg.size() - 2)
	return [weg[i].lerp(weg[i + 1], f - i), (weg[i + 1] - weg[i]).normalized()]


## A tunnel as a band around a path, tapering a little towards its rounded digging face.
static func _band(weg: PackedVector2Array, breite: float, bis := 1.0) -> PackedVector2Array:
	var n := maxi(2, int(ceil((weg.size() - 1) * clampf(bis, 0.0, 1.0))) + 1)
	var links := PackedVector2Array()
	var rechts := PackedVector2Array()
	for i in n:
		var a := weg[maxi(i - 1, 0)]
		var b := weg[mini(i + 1, weg.size() - 1)]
		var q := (b - a).normalized().orthogonal() * breite * (1.0 - 0.15 * float(i) / n)
		links.append(weg[i] + q)
		rechts.append(weg[i] - q)
	var ende := weg[n - 1]
	var vor := (weg[n - 1] - weg[n - 2]).normalized()
	var r := breite * 0.85
	for k in range(1, 8):  # round cap at the end
		var a := PI * k / 8.0
		links.append(ende + vor.orthogonal() * r * cos(a) + vor * r * sin(a))
	rechts.reverse()
	links.append_array(rechts)
	return links


func _hohlraum(ci: CanvasItem, form: PackedVector2Array, erde: PackedVector2Array) -> void:
	for teil in Geometry2D.intersect_polygons(form, erde):
		var t: PackedVector2Array = teil
		if t.size() < 3: continue
		S.lasur(ci, t, BAU_HOHL)
		S.schraffur(ci, t, 0.9, 3.0, 0.3)
		S.feder(ci, t, BAU_RAND, 0.9, true)


func _hoehlen_zeichnen(ci: CanvasItem) -> void:
	for h in hoehlen:
		var f := bau_form(h)
		var bau: float = h.bau
		var tief: float = f.tief
		var d: float = f.d
		var mund: Vector2 = f.mund
		# the earth below the surface line: nothing of the burrow may show in the air
		var erde := PackedVector2Array()
		for i in 33:
			var ex: float = h.x - 170.0 + i * 340.0 / 32.0
			erde.append(Vector2(ex, boden_y(ex) + 0.5))
		erde.append(Vector2(h.x + 170.0, mund.y + 260.0))
		erde.append(Vector2(h.x - 170.0, mund.y + 260.0))
		# spoil heap on the far side of the mouth, growing with all the digging
		var aushub := clampf(bau * 0.45 + tief * 0.3, 0.08, 1.0)
		var breit := 12.0 + 26.0 * aushub
		var hoch := 3.0 + 8.0 * aushub
		var haufen := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			var hx: float = mund.x - d * (5.0 + breit * t)
			haufen.append(Vector2(hx, boden_y(hx) + 1.5 - hoch * sin(t * PI) * (1.0 - 0.35 * t)))
		haufen = S.kurve(haufen, 2)
		ci.draw_colored_polygon(haufen, BAU_ERDE.lightened(0.08))
		S.schraffur(ci, haufen, 0.9, 3.2, 0.25)
		S.feder(ci, haufen, S.UMRISS, 1.0)
		for i in int(3 + aushub * 5):
			var kx: float = mund.x - d * (9.0 + S.rausch(h.x + i * 3.7) * breit * 0.8)
			ci.draw_circle(Vector2(kx, boden_y(kx) - 1.0 - S.rausch(h.x * 1.3 + i) * hoch * 0.6), 1.1, BAU_ERDE.darkened(0.35), true, -1.0, true)
		# mouth hollow, then the tunnel growing towards the nest
		var weg: PackedVector2Array = f.weg
		if bau < 1.0 or tief <= 0.0:  # just the scraped mouth
			_hohlraum(ci, _band(PackedVector2Array([weg[0], weg[0].lerp(weg[2], 0.3 + 0.7 * bau)]), 8.0), erde)
		else:
			_hohlraum(ci, _band(weg, 9.5, minf(tief * 1.4, 1.0)), erde)
			if tief >= 0.55:
				var g := clampf((tief - 0.55) / 0.45, 0.3, 1.0)
				var nest: Vector2 = f.nest
				_hohlraum(ci, _ellipse(nest, Vector2(24, 14) * g), erde)
				# bedding of dry grass on the chamber floor
				for i in int(9 * g) + 3:  # loose straw, single stalks at varied angles
					var bx: float = nest.x - 18.0 * g + i * 36.0 * g / (int(9 * g) + 3)
					var by: float = nest.y + 12.5 * g * sqrt(maxf(0.0, 1.0 - pow((bx - nest.x) / (24.0 * g), 2.0))) - 1.0
					var kipp := (S.rausch(h.x + i * 1.7) - 0.5) * 1.4
					ci.draw_line(Vector2(bx, by), Vector2(bx + 6.0 * cos(kipp), by - 2.2 - 2.0 * sin(kipp)), Color("a89466"), 0.9, true)
			if tief >= 1.15:
				var g2 := clampf((tief - 1.15) / 0.45, 0.25, 1.0)
				var seiten: PackedVector2Array = f.seiten
				_hohlraum(ci, _band(seiten, 5.6, g2), erde)
				if tief >= 1.45:
					var lager: Vector2 = f.lager
					_hohlraum(ci, _ellipse(lager, Vector2(13, 8.5) * g2), erde)
					for i in mini(int(h.get("vorrat", 0)), 4):  # plain pods: the seed pattern looked like eyes in the dark
						var fp := lager + Vector2(-7.5 + i * 5.0, 4.5 - (i % 2) * 2.5)
						var schote := _ellipse(fp, Vector2(3.2, 2.6), 14)
						ci.draw_colored_polygon(schote, Color("8f5b43"))
						S.feder(ci, schote, S.UMRISS, 0.8, true)
						ci.draw_line(fp + Vector2(-1.2, -1.2), fp + Vector2(0.4, -1.6), Color("c4a774"), 0.8, true)
			var ausgang: PackedVector2Array = f.ausgang
			if tief >= 1.7 and ausgang.size() > 1:
				_hohlraum(ci, _band(ausgang, 7.0, clampf((tief - 1.7) / 0.3, 0.15, 1.0)), erde)
			# fine roots hanging into the tunnel roof
			for i in 2:
				var w := auf_weg(weg, 0.45 + i * 0.3)
				if tief * 1.4 < 0.45 + i * 0.3: continue
				var r: Vector2 = w[0] + Vector2(0, -6.0)
				ci.draw_polyline(S.kurve(PackedVector2Array([r + Vector2(0, -3), r + Vector2(1.5, 2), r + Vector2(-0.5, 5)]), 1), Color("6b5040"), 0.8, true)


## Inward-slanting ember eyes signal the imminent emergence, not a second inhabitant.
func _hoehlenaugen_zeichnen(ci: CanvasItem) -> void:
	var h := Vector2(HOEHLE_X, boden_y(HOEHLE_X) + 4)
	for seite in [-1.0, 1.0]:
		var auge := h + Vector2(seite * 12, -18)
		var form := PackedVector2Array([auge + Vector2(seite * 6, -4), auge + Vector2(-seite * 5, 0), auge + Vector2(-seite * 3, 4), auge + Vector2(seite * 5, 2)])
		S.lasur(ci,form, Color("a32935"))
		ci.draw_line(auge + Vector2(seite * 4, -1), auge + Vector2(-seite * 3, 1), Color("ff7352"), 3, true)
		ci.draw_rect(Rect2(auge + Vector2(-1, -1), Vector2(2, 3)), Color("ffe5a0"))

## Shared visible shaft width; creatures still use their explicit climbing route.
func schacht_offen(x: float, radius: float) -> bool:
	return absf(x - leiter_x(x)) + radius < 28.0

## A level sill bridges bumps; its masonry follows the actual terrain at every sample.
## The footing on its own child canvas item, redrawn only when the fixture moves (12.12.2026):
## workplaces redraw every frame for their animation, the stone footing does not need to.
func sockel_gepuffert(ci: Node2D, breite: float) -> void:
	var k: Node2D = ci.get_node_or_null("Sockel")
	if k == null:
		k = Node2D.new()
		k.name = "Sockel"
		k.show_behind_parent = true
		k.draw.connect(func(): sockel(k, ci.position, breite, ci.ebene))
		ci.add_child.call_deferred(k)
	var lage := Vector3(ci.position.x, ci.position.y, ci.ebene)
	if k.get_meta("lage", Vector3.INF) != lage:
		k.set_meta("lage", lage)
		k.queue_redraw()


func sockel(ci: CanvasItem, p: Vector2, breite: float, e: int) -> void:
	# 13.12.2026: the footing carries the fixture at its foot level (y = 0) and fills only where the
	# slope drops away below it; before, its top sat at the highest ground point, above the feet
	var top := 0.0
	var poly := PackedVector2Array([Vector2(-breite, top), Vector2(breite, top)])
	for i in range(16, -1, -1):
		var dx := -breite + i * breite / 8.0
		# ends 1.5 px into the turf; 13.12.2026: zero height where the ground rises above the feet, so
		# no sliver of stone shows through the grass on the uphill side
		poly.append(Vector2(dx, maxf(boden_y(p.x + dx, e) - p.y + 1.5, 0.0)))
	# 12.12.2026 field book: a dry-stone footing that follows the slope instead of a dark wedge.
	var unten := 0.0
	for q in poly: unten = maxf(unten, q.y)
	# 13.12.2026: from 4 px on (was 9): on gentle slopes the downhill legs of tables hung 4-8 px in the air
	if unten - top < 4.0:
		# level floor: only a soft contact shadow, no visible footing
		var schatten := PackedVector2Array()
		for i in 25:
			var a := TAU * i / 24.0
			schatten.append(Vector2(cos(a) * breite * 0.95, -1.0 + sin(a) * 3.0))
		ci.draw_colored_polygon(schatten, Color(S.UMRISS, 0.14))
		return
	# 13.12.2026: real courses of fitted stones, each cut to the footing, instead of a grid of
	# pebbles that spilled over the edges onto the grass
	# joints; 13.12.2026: only the parts with height (cut by a box), the zero-height uphill edge drew a hairline
	var kasten_fuss := PackedVector2Array([Vector2(-breite - 1, top - 1), Vector2(breite + 1, top - 1), Vector2(breite + 1, unten + 1), Vector2(-breite - 1, unten + 1)])
	for teil in Geometry2D.intersect_polygons(poly, kasten_fuss):
		var t: PackedVector2Array = teil
		if t.size() >= 3: ci.draw_colored_polygon(t, S.FELS.darkened(0.22))
	var hoehe := unten - top
	var lagen := maxi(1, int(round(hoehe / 9.0)))
	var lage_h := hoehe / lagen
	for r in lagen:
		var y0 := top + r * lage_h
		var x := -breite - (r % 2) * 9.0
		var k := 0
		while x < breite:
			var w := 15.0 + S.rausch(p.x + r * 7.0 + k * 3.1) * 9.0
			var stein := S.quader(Rect2(x + 0.8, y0 + 0.8, w - 1.6, lage_h - 1.6))
			for teil in Geometry2D.intersect_polygons(stein, poly):
				var t: PackedVector2Array = teil
				if t.size() < 3: continue
				var kasten := Rect2(t[0], Vector2.ZERO)
				for q in t: kasten = kasten.expand(q)
				if kasten.size.y < 1.2 or kasten.size.x < 1.5: continue  # slivers at the thin end of the wedge
				var farbe := S.FELS.lerp(S.FELS_HELL, S.rausch(p.x + x * 0.37 + y0) * 0.45)
				S.lasur(ci, t, farbe)
				ci.draw_polyline(t + PackedVector2Array([t[0]]), Color(S.UMRISS, 0.55), 0.7, true)
			x += w
			k += 1
	# the coping line only where masonry lies below it; otherwise it stuck out sideways in the air
	for stueck in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(-breite, top + 4.0), Vector2(breite, top + 4.0)]), poly):
		var a: Vector2 = stueck[0]
		var b: Vector2 = stueck[stueck.size() - 1]
		if absf(b.x - a.x) < 4.0: continue
		S.feder(ci, PackedVector2Array([Vector2(a.x, top), Vector2(b.x, top)]), S.UMRISS, 1.2)
		ci.draw_line(Vector2(a.x + 1, top + 1.2), Vector2(b.x - 1, top + 1.2), Color(S.FELS_HELL, 0.8), 1.0, true)


var hoehlenaugen := false

const LAUB_DACH := Color("53695e")
