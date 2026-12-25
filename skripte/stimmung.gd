extends RefCounted
## Field-book washes, sepia pen strokes and organic silhouettes.

const UMRISS := Color("49382b")

const HIMMEL := [Color("f3ead2"), Color("f0e5ca"), Color("eddfbf"), Color("e9d8b5"), Color("e5d4af"), Color("e0cba3"), Color("dbc49a")]
const STERN := Color("caba91")
const MOND := Color("c8b58c")
const MOND_DUNKEL := Color("8b7660")
const BERGE := [Color("c8c3ad"), Color("afb29c"), Color("929a87")]  # far, middle, near
const DUNST := Color(0.55, 0.38, 0.31, 0.045)

const FELS := Color("b7a488")
const FELS_HELL := Color("d7c6a5")
const FELS_DUNKEL := Color("897b68")
const GRAS := Color("939475")
const GRAS_HELL := Color("d1c697")
const GRAS_DUNKEL := Color("68765d")

const STAMM := Color("856b4b")
const LAUB := [Color("66775b"), Color("99a17b"), Color("c9c798")]
const FRUCHT := Color("b8754e")
const WASSER := Color("809c9a")
const WASSER_HELL := Color("c4d2bf")
const HOLZ := Color("a68961")
const HOLZ_DUNKEL := Color("6c573f")

# user interface
const PANEL := Color(0.94, 0.90, 0.80, 0.99)
const PANEL_RAND := Color("927452")
const AKZENT := Color("986140")
const TEXT := Color("443529")
const TEXT_DUNKEL := Color("77674f")
const BALKEN_LEER := Color("c9bb9e")


## Soft oval washes behind the small candle cores.
static func glimmen(ci: CanvasItem, p: Vector2, r: float, farbe: Color) -> void:
	for i in 3:
		var extent := Vector2(r * (1.0+i*0.5),r*0.8)
		var wash := PackedVector2Array()
		for j in 40:
			var a := TAU*j/40.0
			wash.append(p+Vector2(cos(a),sin(a))*extent)
		lasur(ci,wash,Color(farbe,0.045-i*0.01))


static var _schraffur_vorrat := {}

## Original pen strokes clipped to the silhouette; never perturb the simulation RNG.
static func form(ci: CanvasItem, poly: PackedVector2Array, farbe: Color, breite := 1.0) -> void:
	if poly.size() < 3: return
	# 13.12.2026 frame rate: fill only; the pen outline below covers the soft wash edge anyway,
	# and that antialiased edge was the most expensive part of every creature drawing
	ci.draw_colored_polygon(poly, farbe.lerp(Color("e9ddbd"), 0.10))
	var box := Rect2(poly[0],Vector2.ZERO)
	for p in poly: box = box.expand(p)
	# 13.12.2026 frame rate: figures redraw every frame, but most of their parts keep exactly the
	# same outline from one frame to the next; the clipped strokes are looked up, not recomputed.
	# The bounding box is stored as well, so a rare hash collision can never draw foreign strokes.
	var schluessel := hash(poly)
	var eintrag: Array = _schraffur_vorrat.get(schluessel, [])
	var striche := PackedVector2Array()
	if not eintrag.is_empty() and eintrag[0] == box:
		striche = eintrag[1]
	else:
		# small anatomy receives a few fine strokes; larger objects retain an open paper wash
		var schritt := maxf(4.0, (box.size.x + box.size.y) / 34.0)
		var x := box.position.x - box.size.y
		while x < box.end.x:
			var linie := PackedVector2Array([Vector2(x,box.end.y+1),Vector2(x+box.size.y+2,box.position.y-1)])
			for teil in Geometry2D.intersect_polyline_with_polygon(linie,poly):
				striche.append(teil[0]); striche.append(teil[teil.size()-1])
			x += schritt
		if _schraffur_vorrat.size() >= 6000: _schraffur_vorrat.clear()
		_schraffur_vorrat[schluessel] = [box, striche]
	# one batched command instead of one per stroke (12.12.2026, frame rate)
	if striche.size() > 1: ci.draw_multiline(striche,Color(UMRISS,0.22),0.65,true)
	ci.draw_polyline(poly + PackedVector2Array([poly[0]]),UMRISS,minf(breite,1.35),true)

static var _titel: SystemFont
static func titelschrift() -> Font:
	if _titel == null:
		_titel = SystemFont.new()
		_titel.font_names = PackedStringArray(["Georgia", "DejaVu Serif", "Liberation Serif"])
	return _titel


## Corner cutting stays inside the original silhouette and never changes hitboxes.
static func weich(poly: PackedVector2Array, schritte := 2) -> PackedVector2Array:
	var result := poly
	for step in schritte:
		var next := PackedVector2Array()
		for i in result.size():
			var a := result[i]
			var b := result[(i + 1) % result.size()]
			next.append(a.lerp(b, 0.25))
			next.append(a.lerp(b, 0.75))
		result = next
	return result


## Botanical clusters keep open washes; leaf groups replace blanket diagonal hatching.
static func laub(ci: CanvasItem, p: Vector2, r: Vector2, farbe: Color, phase := 0.0) -> void:
	var rand := PackedVector2Array()
	for i in 128:
		var a := TAU * i / 128.0
		var w := 1.0 + 0.055 * sin(a * 7.0 + phase) + 0.025 * sin(a * 11.0 - phase)
		rand.append(p + Vector2(cos(a),sin(a)) * r * w)
	lasur(ci,rand,farbe.lerp(Color("e9ddbd"),0.12))
	ci.draw_polyline(rand+PackedVector2Array([rand[0]]),Color(UMRISS,0.8),0.9,true)
	# Small overlapping washes have no inner outline, avoiding stacked plate edges.
	for i in 7:
		var a := i*2.39996+phase
		var q := p+Vector2(cos(a)*r.x*0.43,sin(a)*r.y*0.37-r.y*0.12)
		var fleck := PackedVector2Array()
		for j in 40:
			var t := TAU*j/40.0
			var w := 1.0+0.08*sin(t*5+a)
			fleck.append(q+Vector2(cos(t)*r.x*0.34,sin(t)*r.y*0.33)*w)
		lasur(ci,fleck,Color(farbe.lightened(0.30),0.19))
	# Paired leaves grow from short curved twigs, with quiet gaps between clusters.
	var anzahl := clampi(int((r.x+r.y)/5.5),4,22)
	var laenge := clampf(minf(r.x,r.y)*0.12,1.0,5.0)
	for i in anzahl:
		var a := i*2.39996+phase
		var q := p+Vector2(cos(a),sin(a))*r*(0.24+0.065*(i%7))
		var d := Vector2(1,-0.5).rotated(sin(a)*0.9)*laenge
		ci.draw_polyline(kurve(PackedVector2Array([q-d*1.7,q,q+d*1.6]),2),Color(UMRISS,0.28),0.55,true)
		for seite in [-1.0,1.0]:
			var start: Vector2 = q+d*seite*0.35
			var ende: Vector2 = start+d*0.9+d.orthogonal()*seite*0.85
			var mitte: Vector2 = start.lerp(ende,0.5)
			var n: Vector2 = (ende-start).orthogonal()*0.22
			var blatt := weich(PackedVector2Array([start,mitte+n,ende,mitte-n]),2)
			lasur(ci,blatt,Color(farbe.lightened(0.23),0.45))
			ci.draw_polyline(blatt+PackedVector2Array([blatt[0]]),Color(UMRISS,0.40),0.55,true)
	# Broken curved pen marks suggest the shaded underside without a solid dark band.
	for i in 7:
		var a := 0.22+PI*0.85*i/6.0
		var q := p+Vector2(cos(a)*r.x*0.78,sin(a)*r.y*0.72)
		var d := Vector2(-sin(a),cos(a))*minf(r.x,r.y)*0.12
		ci.draw_polyline(kurve(PackedVector2Array([q-d,q+Vector2(0,-laenge*0.5),q+d]),2),Color(UMRISS,0.25),0.65,true)


## Open pen curves keep their endpoints; suitable for hills, roots and skin planes.
static func kurve(poly: PackedVector2Array, schritte := 3) -> PackedVector2Array:
	if poly.size() < 2: return poly
	var result := poly
	for step in schritte:
		var next := PackedVector2Array([result[0]])
		for i in result.size()-1:
			next.append(result[i].lerp(result[i+1],0.25))
			next.append(result[i].lerp(result[i+1],0.75))
		next.append(result[-1])
		result = next
	return result


## Round-headed opening, from the left foot to the right foot.
static func bogen(p: Vector2, breite: float, hoehe: float) -> PackedVector2Array:
	var radius := breite * 0.5
	var result := PackedVector2Array([p])
	for i in 33:
		var a := PI+PI*i/32.0
		result.append(p+Vector2(radius,-hoehe*0.62)+Vector2(cos(a)*radius,sin(a)*hoehe*0.38))
	result.append(p+Vector2(breite,0))
	return result


## Roots spread into the ground; only the sides curve, never the closing soil edge.
static func stamm(ci: CanvasItem, p: Vector2, h: float, w: float) -> void:
	var seiten := PackedVector2Array()
	for v in [Vector2(-2.2,0),Vector2(-1.25,-0.05),Vector2(-0.85,-0.2),Vector2(-0.7,-0.54),Vector2(-1.8,-0.95),Vector2(-1.3,-1.0),Vector2(0,-0.69),Vector2(1.7,-1.0),Vector2(2.2,-0.96),Vector2(0.65,-0.53),Vector2(0.85,-0.2),Vector2(1.3,-0.05),Vector2(2.4,0)]:
		seiten.append(p+Vector2(v.x*w,v.y*h))
	var rand := kurve(seiten)
	lasur(ci,rand,STAMM.lerp(Color("e9ddbd"),0.13))
	ci.draw_polyline(rand+PackedVector2Array([rand[0]]),UMRISS,1.0,true)
	# Bark follows the trunk and root flare; clipping keeps every stroke on the wood.
	for i in 7:
		var x := (i-3.0)*w*0.21
		var linie := kurve(PackedVector2Array([p+Vector2(x*3.0,-1),p+Vector2(x*1.3,-h*0.12),p+Vector2(x-w*0.09,-h*0.34),p+Vector2(x+w*0.13,-h*0.55),p+Vector2(x*2.0,-h*0.82)]))
		for teil in Geometry2D.intersect_polyline_with_polygon(linie,rand):
			ci.draw_polyline(teil,Color(UMRISS,0.46 if i%2==0 else 0.24),0.65,true)
	# A small asymmetric knot and short fissures keep the trunk from reading as a tube.
	var knoten := p+Vector2(w*0.16,-h*0.37)
	for seite in [-1.0,1.0]:
		var linie := kurve(PackedVector2Array([knoten+Vector2(0,-h*0.055),knoten+Vector2(seite*w*0.27,-h*0.018),knoten+Vector2(seite*w*0.18,h*0.032),knoten+Vector2(0,h*0.065)]))
		for teil in Geometry2D.intersect_polyline_with_polygon(linie,rand):
			ci.draw_polyline(teil,Color(UMRISS,0.45),0.65,true)



## GLES supports antialiased contour strokes even where viewport 2D MSAA is unavailable.
static func lasur(ci: CanvasItem, poly: PackedVector2Array, farbe: Color) -> void:
	if poly.size()<3: return
	ci.draw_colored_polygon(poly,farbe)
	ci.draw_polyline(poly+PackedVector2Array([poly[0]]),farbe,0.8,true)


# ---------------------------------------------------------------- Feldbuch materials (12.12.2026)
## Deterministic pseudo-noise from coordinates: drawing never touches the simulation RNG.
static func rausch(x: float) -> float:
	return fposmod(sin(x * 12.9898 + 78.233) * 43758.5453, 1.0)

## Pen line with a slight hand wobble and a thin companion stroke, like ink on paper.
static func feder(ci: CanvasItem, linie: PackedVector2Array, farbe := UMRISS, breite := 1.1, zu := false) -> void:
	if linie.size() < 2: return
	var pts := linie.duplicate()
	if zu: pts.append(linie[0])
	var dicht := PackedVector2Array([pts[0]])
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 7.0))
		for k in range(1, n + 1):
			dicht.append(a.lerp(b, float(k) / n))
	var wackel := PackedVector2Array()
	for i in dicht.size():
		var p: Vector2 = dicht[i]
		var d: Vector2 = (dicht[mini(i + 1, dicht.size() - 1)] - dicht[maxi(i - 1, 0)]).normalized().orthogonal()
		var amp := 0.0 if (not zu and (i == 0 or i == dicht.size() - 1)) else 0.45
		wackel.append(p + d * (rausch(p.x * 0.37 + p.y * 0.11) - 0.5) * 2.0 * amp)
	ci.draw_polyline(wackel, farbe, breite, true)
	# a thinner second pass over parts of the line gives the uneven ink weight
	var teil := PackedVector2Array()
	for i in wackel.size() - 1:
		if rausch(float(i) * 3.1 + wackel[0].x) < 0.55:
			teil.append(wackel[i] + Vector2(0.35, 0.35)); teil.append(wackel[i + 1] + Vector2(0.35, 0.35))
	if teil.size() > 1:
		ci.draw_multiline(teil, Color(farbe, 0.55), breite * 0.55, true)

## Parallel hatching clipped to a shape; `ab` (0..1) limits it to the lower part (shade side).
static func schraffur(ci: CanvasItem, poly: PackedVector2Array, winkel := 0.9, abstand := 3.0, alpha := 0.3, ab := 0.0, breite := 0.6) -> void:
	if poly.size() < 3: return
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly: box = box.expand(p)
	var d := Vector2(cos(winkel), -sin(winkel))
	var n := d.orthogonal()
	var mitte := box.get_center()
	var r := box.size.length() * 0.5 + 2.0
	var grenze := box.position.y + box.size.y * ab
	var t := -r
	var striche := PackedVector2Array()
	while t < r:
		var a := mitte + n * t - d * r
		var b := mitte + n * t + d * r
		for stueck in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), poly):
			var s: PackedVector2Array = stueck
			var p0 := s[0]
			var p1 := s[s.size() - 1]
			if ab > 0.0:
				# 13.12.2026: cut along the stroke at the shade boundary. Clamping only y turned the
				# part above it into a flat line at that height that ran out of the shape into the sky.
				if p0.y < grenze and p1.y < grenze: continue
				if p0.y < grenze: p0 = p0.lerp(p1, (grenze - p0.y) / (p1.y - p0.y))
				elif p1.y < grenze: p1 = p1.lerp(p0, (grenze - p1.y) / (p0.y - p1.y))
				if p0.distance_to(p1) < 1.0: continue
			striche.append(p0); striche.append(p1)
		t += abstand
	# all strokes of one hatch as a single command: thousands of separate lines cost the frame rate
	if striche.size() > 1: ci.draw_multiline(striche, Color(UMRISS, alpha), breite, true)

## One irregular rounded stone: wash, pen outline, shade hatching on the lower right.
static func stein(ci: CanvasItem, m: Vector2, r: Vector2, farbe := FELS, saat := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 9
	for i in n:
		var a := TAU * i / n + rausch(saat + i) * 0.3
		var w := 0.82 + rausch(saat * 1.7 + i * 2.3) * 0.3
		pts.append(m + Vector2(cos(a) * r.x, sin(a) * r.y) * w)
	var poly := weich(pts, 2)
	var ton := farbe.lerp(Color("e9ddbd"), 0.06 + rausch(saat + 9.0) * 0.16)
	lasur(ci, poly, ton)
	var schatten := PackedVector2Array()
	for p in poly:
		if (p - m).dot(Vector2(0.55, 0.8)) > -r.length() * 0.05: schatten.append(p)
	if r.x + r.y > 9.0:
		schraffur(ci, poly, 1.0 + rausch(saat) * 0.3, maxf(2.0, (r.x + r.y) / 9.0), 0.28, 0.45)
	feder(ci, poly, UMRISS, 0.9 if r.x + r.y < 30.0 else 1.1, true)
	return poly

## Water as in the field book: blue-green wash with many fine broken horizontal strokes.
static func wasser(ci: CanvasItem, poly: PackedVector2Array, farbe := WASSER) -> void:
	if poly.size() < 3: return
	lasur(ci, poly, farbe.lerp(Color("e9ddbd"), 0.12))
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly: box = box.expand(p)
	var y := box.position.y + 2.5
	var zeile := 0
	while y < box.end.y:
		var x := box.position.x - 6.0 + rausch(y) * 8.0
		while x < box.end.x:
			var laenge := 6.0 + rausch(x * 0.3 + y) * 18.0
			var tief := (y - box.position.y) / maxf(1.0, box.size.y)
			var c := Color(farbe.darkened(0.45), 0.18 + tief * 0.3)
			if zeile % 4 == 0 and rausch(x + y * 2.0) < 0.35: c = Color(WASSER_HELL.lightened(0.2), 0.7)
			for stueck in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + laenge, y + 0.4)]), poly):
				ci.draw_polyline(stueck, c, 0.7, true)
			x += laenge + 3.0 + rausch(x + y) * 7.0
		y += 2.6 + rausch(y * 0.7) * 1.4
		zeile += 1
	feder(ci, poly, UMRISS, 1.0, true)

## Round arch built from separate wedge stones (voussoirs); legs are stone blocks too.
## `tief_l`/`tief_r`: how far each leg reaches below `fuss` to the real ground (13.12.2026: on a
## slope the legs used to end in mid-air). A broken arch keeps nothing unsupported: one full leg
## with only the first arch stones resting on it, and a stump of the other leg standing on the ground.
static func steinbogen(ci: CanvasItem, fuss: Vector2, breite: float, hoehe: float, dicke: float, farbe: Color, gebrochen := false, tief_l := 0.0, tief_r := 0.0) -> void:
	var rx := breite * 0.5
	var cy := hoehe * 0.62
	var ry := hoehe * 0.38
	var c := fuss + Vector2(rx, -cy)
	var innen := PackedVector2Array()
	var aussen := PackedVector2Array()
	var n_bein := maxi(2, roundi((cy + tief_l) / (dicke * 1.1)))
	var n_rechts := maxi(2, roundi((cy + tief_r) / (dicke * 1.1)))
	for k in n_bein + 1:
		var y := tief_l - (cy + tief_l) * k / n_bein
		innen.append(fuss + Vector2(0, y))
		aussen.append(fuss + Vector2(-dicke, y))
	var n_bogen := maxi(5, roundi(PI * (rx + ry) * 0.5 / (dicke * 0.9)))
	for k in range(1, n_bogen):
		var a := PI + PI * k / n_bogen
		innen.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		aussen.append(c + Vector2(cos(a) * (rx + dicke), sin(a) * (ry + dicke)))
	for k in range(n_rechts, -1, -1):
		var y := tief_r - (cy + tief_r) * k / n_rechts
		innen.append(fuss + Vector2(breite, y))
		aussen.append(fuss + Vector2(breite + dicke, y))
	var rechts_start := n_bein + n_bogen  # first segment of the right leg (top end)
	var stumpf := rechts_start + int(n_rechts * (0.35 + rausch(fuss.x * 0.7) * 0.3))
	# continuous mortar/backing band first, so the arch reads as one structure
	var mitte_bogen := n_bein + (n_bogen - 1) / 2
	if not gebrochen:
		var band := innen.duplicate()
		for k in range(aussen.size() - 1, -1, -1): band.append(aussen[k])
		lasur(ci, band, farbe.darkened(0.35))
	for i in innen.size() - 1:
		var bogen_teil := i >= n_bein and i < n_bein + n_bogen - 1
		var rel := float(i - n_bein) / maxf(1.0, n_bogen - 2.0)
		# broken: the arch beyond its first two springers and the upper right leg have fallen
		if gebrochen and i >= n_bein + 2 and i < stumpf: continue
		var quad := PackedVector2Array([innen[i], innen[i + 1], aussen[i + 1], aussen[i]])
		if i == mitte_bogen:  # keystone: a little taller than its neighbours
			quad[2] += (quad[2] - quad[1]).normalized() * dicke * 0.25
			quad[3] += (quad[3] - quad[0]).normalized() * dicke * 0.25
		var mitte := (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
		for j in 4: quad[j] = mitte + (quad[j] - mitte) * 0.965
		# slightly irregular broken stone: one extra point on the outer face
		var aussen_mitte := quad[2].lerp(quad[3], 0.5) + (quad[2].lerp(quad[3], 0.5) - mitte).normalized() * (rausch(i * 2.7 + fuss.x) - 0.3) * 2.0
		var poly := PackedVector2Array([quad[0], quad[1], quad[2], aussen_mitte, quad[3]])
		var ton := farbe.lerp(Color("e9ddbd"), 0.04 + rausch(i * 1.9 + fuss.x) * 0.2)
		lasur(ci, poly, ton)
		# shade toward the opening (intrados), lighter outside
		var innen_kante := PackedVector2Array([quad[0], quad[1], quad[1].lerp(quad[2], 0.45), quad[0].lerp(quad[3], 0.45)])
		schraffur(ci, innen_kante, 0.7 + rausch(i + fuss.y) * 0.4, 2.2, 0.32)
		if i % 2 == 0: schraffur(ci, poly, -0.6, 3.4, 0.14)
		feder(ci, poly, UMRISS, 0.95, true)


# ---------------------------------------------------------------- frame rate (13.12.2026)
## Godot runs `_draw` for every queued item, even far outside the camera; with a dozen creatures
## that alone cost about 12 ms a frame. Moving things call `neu_zeichnen` instead of
## `queue_redraw`: off screen the redraw is only noted, and `nachholen` (once per frame in
## `_process`) draws it as soon as the item comes near the screen again, also while paused.
## `rand` is the drawn reach around the origin in world pixels (speech bubbles included).
static func im_bild(ci: CanvasItem, rand := 260.0) -> bool:
	if not ci.is_inside_tree(): return true
	var t := ci.get_global_transform_with_canvas()
	return ci.get_viewport_rect().grow(rand * absf(t.get_scale().x)).has_point(t.origin)

## 13.12.2026: figures redraw their pose at most BILDTAKT times a second, like drawn animation
## "on twos"; their position still moves every frame. Caps the cost when many are on screen.
static var BILDTAKT := 30.0

static func neu_zeichnen(ci: CanvasItem, rand := 260.0, figur := false) -> void:
	if im_bild(ci, rand):
		if figur and BILDTAKT > 0.0:
			var jetzt := Time.get_ticks_usec()
			var abstand := int(1000000.0 / BILDTAKT)
			if not ci.has_meta(&"_gezeichnet"):  # each figure on its own phase, so they do not all redraw in one frame
				ci.set_meta(&"_gezeichnet", jetzt - (ci.get_instance_id() % abstand))
			if jetzt - int(ci.get_meta(&"_gezeichnet")) < abstand: return
			ci.set_meta(&"_gezeichnet", jetzt)
		ci.queue_redraw()
		if ci.has_meta(&"_veraltet"): ci.remove_meta(&"_veraltet")
	else:
		ci.set_meta(&"_veraltet", true)

static func nachholen(ci: CanvasItem, rand := 260.0) -> void:
	if ci.has_meta(&"_veraltet") and im_bild(ci, rand):
		ci.remove_meta(&"_veraltet")
		ci.queue_redraw()


## A dressed stone: straight faces, only the corners slightly broken (weich() would cut a quarter
## of every edge and turn blocks into a honeycomb of hexagons).
static func quader(r: Rect2) -> PackedVector2Array:
	var c := minf(1.6, minf(r.size.x, r.size.y) * 0.18)
	var a := r.position
	var e := r.end
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(e.x - c, a.y), Vector2(e.x, a.y + c), Vector2(e.x, e.y - c),
			Vector2(e.x - c, e.y), Vector2(a.x + c, e.y), Vector2(a.x, e.y - c), Vector2(a.x, a.y + c)])

## 13.12.2026 coursed masonry: rows of dressed stones with staggered joints, each stone cut to
## `poly`, on a joint wash. Replaces piles of round pebbles (the small round stones
## looked wrong). `lage` = course height, `laenge` = typical stone length. Bottom course at poly's foot.
static func mauerwerk(ci: CanvasItem, poly: PackedVector2Array, lage := 9.0, laenge := 16.0, farbe := FELS, saat := 0.0) -> void:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly: box = box.expand(p)
	lasur(ci, poly, farbe.darkened(0.22))
	var y := box.end.y
	var r := 0
	while y > box.position.y + 0.5:
		var h := minf(lage, y - box.position.y)
		var x := box.position.x - (r % 2) * laenge * 0.5
		var k := 0
		while x < box.end.x:
			var w := laenge * (0.75 + rausch(saat + r * 7.3 + k * 2.9) * 0.5)
			var stein := quader(Rect2(x + 0.7, y - h + 0.7, w - 1.4, h - 1.4))
			for teil in Geometry2D.intersect_polygons(stein, poly):
				var t: PackedVector2Array = teil
				if t.size() < 3: continue
				lasur(ci, t, farbe.lerp(FELS_HELL, rausch(saat + x * 0.37 + y) * 0.4))
				ci.draw_polyline(t + PackedVector2Array([t[0]]), Color(UMRISS, 0.55), 0.7, true)
			x += w
			k += 1
		y -= h
		r += 1


# ---------------------------------------------------------------- anatomy (25.12.2026)
## One limb as a single silhouette from root `a` over joint `b` to end `c` (half widths wa, wb, wc).
## The root stays open, so arms and legs grow out of the body instead of lying on it like tubes,
## and the joint is a bend in the outline rather than a disc between two capsules.
static func glied(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, wa: float, wb: float, wc: float, haut: Color, dunkel: Color, licht: Color) -> void:
	var d1 := (b - a).normalized()
	var d2 := (c - b).normalized()
	var n1 := d1.orthogonal()
	var n2 := d2.orthogonal()
	var nb := (n1 + n2).normalized()
	# folded tightly (climbing, close work): the joint normal degenerates, use the first segment's
	if n1.dot(n2) < -0.6 or nb == Vector2.ZERO: nb = n1
	var m1 := a.lerp(b, 0.42)
	var m2 := b.lerp(c, 0.36)
	var wm := maxf(wa, wb) * 1.12
	var wn := maxf(wb, wc) * 1.14
	var eine := kurve(PackedVector2Array([a - n1 * wa, m1 - n1 * wm, b - nb * wb, m2 - n2 * wn, c - n2 * wc]), 2)
	var andere := kurve(PackedVector2Array([a + n1 * wa, m1 + n1 * wm * 0.8, b + nb * wb, m2 + n2 * wn * 0.8, c + n2 * wc]), 2)
	var mitte := kurve(PackedVector2Array([a + n1 * wa * 0.1, m1, b + nb * wb * 0.1, m2, c]), 2)
	var ton := haut.lerp(Color("e9ddbd"), 0.10)  # same paper mix as form(), so the open root blends in
	# quads along the limb: never self-intersecting for the triangulator, however far it is bent
	ci.draw_circle(a, wa * 0.96, ton)  # rounded root under the first segment
	_streifen(ci, eine, mitte, ton)
	_streifen(ci, mitte, andere, ton.lerp(dunkel, 0.72), ton)
	ci.draw_polyline(eine, UMRISS, 1.25, true)
	ci.draw_polyline(andere, UMRISS, 1.25, true)
	var glanz := PackedVector2Array()
	for i in range(2, eine.size() - 3): glanz.append(eine[i].lerp(mitte[i], 0.38))
	ci.draw_polyline(glanz, Color(licht, 0.8), 1.1, true)


## Surface between two lines with the same number of points, as one triangle strip.
## With `anfang` the colour runs from there to `farbe` over the first third.
static func _streifen(ci: CanvasItem, links: PackedVector2Array, rechts: PackedVector2Array, farbe: Color, anfang := Color(0, 0, 0, 0)) -> void:
	var punkte := links.duplicate()
	punkte.append_array(rechts)
	var n := links.size()
	var idx := PackedInt32Array()
	for i in n - 1:
		idx.append_array([i, i + 1, n + i, i + 1, n + i + 1, n + i])
	var farben := PackedColorArray([farbe])
	if anfang.a > 0.0:
		farben.resize(n * 2)
		for i in n:
			var f := anfang.lerp(farbe, smoothstep(0.08, 0.36, float(i) / (n - 1)))
			farben[i] = f
			farben[n + i] = f
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, punkte, farben)


## Hand or foot: palm and digits share one outline (dark pass first, skin pass on top).
## `wurzel` is the direction toward the wrist or ankle, where the outline stays open.
static func pfote(ci: CanvasItem, ballen: PackedVector2Array, finger: Array, breite: float, haut: Color, licht: Color, wurzel := Vector2.ZERO, wurzel_breite := 3.0) -> void:
	var ton := haut.lerp(Color("e9ddbd"), 0.10)
	for f in finger: ci.draw_polyline(f, UMRISS, breite + 2.0, true)
	ci.draw_polyline(ballen + PackedVector2Array([ballen[0]]), UMRISS, 2.0, true)
	for f in finger: ci.draw_polyline(f, ton, breite, true)
	ci.draw_colored_polygon(ballen, ton)
	if wurzel != Vector2.ZERO:
		var m := Vector2.ZERO
		for p in ballen: m += p
		m /= ballen.size()
		ci.draw_line(m, m + wurzel, ton, wurzel_breite, true)
	var sehnen := PackedVector2Array()  # short tendon strokes lead from the back of the hand into the digits
	for f in finger:
		var los: Vector2 = f[0]
		sehnen.append_array([los, los.lerp(f[f.size() / 2], 0.55)])
	ci.draw_multiline(sehnen, Color(UMRISS, 0.38), 0.7, true)
	var naegel := PackedVector2Array()
	for f in finger:  # a small nail continues each digit
		var n: int = f.size()
		var d: Vector2 = (f[n - 1] - f[n - 2]).normalized()
		naegel.append_array([f[n - 1] - d * 0.6, f[n - 1] + d * 1.6])
	ci.draw_multiline(naegel, licht, breite * 0.62, true)


## Speech bubble on field-guide paper, its tail pointing down to `p` + 17. Shared by all figures.
static func blase(ci: CanvasItem, p: Vector2, text: String, rand := AKZENT) -> void:
	var font := ThemeDB.fallback_font
	var b := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 18.0
	var x := p.x - b * 0.5
	var poly := PackedVector2Array()
	for ecke in [[Vector2(x + 7, p.y - 7), PI], [Vector2(x + b - 7, p.y - 7), PI * 1.5], [Vector2(x + b - 7, p.y + 3), 0.0]]:
		for i in 6:
			var a: float = ecke[1] + PI * 0.5 * i / 5.0
			poly.append(ecke[0] + Vector2(cos(a), sin(a)) * 7.0)
	poly.append_array([p + Vector2(6, 10), p + Vector2(1, 18), p + Vector2(-4, 10)])
	for i in 6:
		var a := PI * 0.5 + PI * 0.5 * i / 5.0
		poly.append(Vector2(x + 7, p.y + 3) + Vector2(cos(a), sin(a)) * 7.0)
	ci.draw_colored_polygon(poly, PANEL)
	ci.draw_polyline(poly + PackedVector2Array([poly[0]]), rand, 1.6, true)
	ci.draw_string(font, Vector2(x + 9, p.y + 3.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT)


## A pointed leaf from its stalk to its tip with midrib and side veins (ears, sprouts, plants).
static func blatt(ci: CanvasItem, von: Vector2, bis: Vector2, breite: float, farbe: Color, ader: Color) -> void:
	var d := bis - von
	var n := d.normalized().orthogonal() * breite
	var rand := kurve(PackedVector2Array([von, von + d * 0.22 + n * 0.95, von + d * 0.58 + n * 0.85, bis]), 2)
	var zurueck := kurve(PackedVector2Array([bis, von + d * 0.58 - n * 0.85, von + d * 0.22 - n * 0.95, von]), 2)
	for i in range(1, zurueck.size() - 1): rand.append(zurueck[i])
	ci.draw_colored_polygon(rand, farbe)  # the outline covers the edge, no soft wash edge needed
	ci.draw_polyline(rand + PackedVector2Array([rand[0]]), UMRISS, 1.1, true)
	var adern := PackedVector2Array([von + d * 0.08, von + d * 0.88])
	if breite > 4.0:
		for t in [0.28, 0.46, 0.63]:
			for seite in [-1.0, 1.0]:
				adern.append_array([von + d * t, von + d * (t + 0.13) + n * seite * 0.52])
	ci.draw_multiline(adern, ader, 0.9, true)


## A living fire on its base point: three nested tongues leaning in the draught, embers rising.
## 25.12.2026, replaces three flat triangles with a bar in each.
static func feuer(ci: CanvasItem, p: Vector2, breite: float, hoehe: float, zeit: float) -> void:
	for lage in [[1.0, Color("b9602f")], [0.70, Color("dd9140")], [0.40, Color("f6d483")]]:
		var g: float = lage[0]
		for i in 3:
			var x := (i - 1.0) * breite * 0.62
			var h := hoehe * g * (1.0 if i == 1 else 0.68) * (1.0 + 0.16 * sin(zeit * 5.3 + i * 2.1) + 0.08 * sin(zeit * 9.7 + i))
			var b := breite * 0.48 * (0.35 + 0.65 * g)
			var neig := sin(zeit * 3.1 + i * 1.7) * 3.2
			var f := p + Vector2(x * (0.55 + 0.45 * g), 0)
			var zunge := weich(PackedVector2Array([f + Vector2(-b * 0.7, 0), f + Vector2(-b, -h * 0.26), f + Vector2(-b * 0.42 + neig * 0.3, -h * 0.62), f + Vector2(neig, -h * 1.12),
				f + Vector2(b * 0.5 + neig * 0.4, -h * 0.55), f + Vector2(b, -h * 0.24), f + Vector2(b * 0.7, 0)]), 2)
			if g < 1.0: lasur(ci, zunge, lage[1])
			else:
				ci.draw_colored_polygon(zunge, lage[1])
				ci.draw_polyline(zunge + PackedVector2Array([zunge[0]]), Color("7c3b22"), 0.9, true)
	for i in 3:
		var t := fposmod(zeit * 0.55 + i * 0.37, 1.0)
		ci.draw_circle(p + Vector2(sin(zeit * 2.0 + i * 2.4) * breite * 0.6, -hoehe * (0.5 + t * 0.75)), 0.9, Color(0.97, 0.78, 0.42, 1.0 - t), true, -1.0, true)


## A bough along a curved line, tapering from `von` to `bis` half width, with bark strokes.
static func ast(ci: CanvasItem, linie: PackedVector2Array, von: float, bis: float) -> void:
	var weg := kurve(linie, 3)
	var links_ := PackedVector2Array()
	var rechts_ := PackedVector2Array()
	var n := weg.size()
	for i in n:
		var d := (weg[mini(i + 1, n - 1)] - weg[maxi(i - 1, 0)]).normalized().orthogonal()
		var w := lerpf(von, bis, float(i) / (n - 1)) * (1.0 + 0.10 * sin(i * 1.3)) * (1.35 if i == 0 else 1.0)
		links_.append(weg[i] - d * w)
		rechts_.append(weg[i] + d * w)
	_streifen(ci, links_, rechts_, STAMM.lerp(Color("e9ddbd"), 0.13))
	var rand := links_.duplicate()
	rechts_.reverse()
	rand.append_array(rechts_)
	ci.draw_polyline(rand, UMRISS, 1.15, true)
	rechts_.reverse()
	for t in [0.28, 0.5, 0.74]:
		var strich := PackedVector2Array()
		for i in range(int(rausch(t * 9.0) * 5.0), n - int(rausch(t * 4.0) * 6.0)): strich.append(links_[i].lerp(rechts_[i], t))
		if strich.size() > 1: ci.draw_polyline(strich, Color(UMRISS, 0.32), 0.7, true)
