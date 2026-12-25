extends RefCounted
## Original code-drawn craft props and working animations in the island's wood/stone palette.
const S = preload("res://skripte/stimmung.gd")
const HOLZ := Color("70513d")
const METALL := Color("7d817a")
const STEIN := Color("817260")
const TUCH := Color("926866")
const KORN := Color("c4a374")

static func form(c: CanvasItem, p: PackedVector2Array, f: Color) -> void:
	S.form(c, p, f, 1)

static func oval(c: CanvasItem, p: Vector2, r: Vector2, f: Color) -> void:
	var poly := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40
		poly.append(p + Vector2(cos(a), sin(a)) * r)
	form(c, poly, f)

## Mortise joints, apron and a plank top keep the bench grounded and legible.
static func tisch(c: CanvasItem, breite := 37.0, hoehe := 37.0) -> void:
	var y := -hoehe
	for seite in [-1.0,1.0]:
		var x: float = seite*(breite-9)
		form(c,PackedVector2Array([Vector2(x-3,y+8),Vector2(x+4,y+8),Vector2(x+seite*2+4,0),Vector2(x+seite*2-4,0)]),HOLZ)
		c.draw_line(Vector2(x,y+12),Vector2(x+seite*2,-3),KORN,0.7,true)
	form(c,PackedVector2Array([Vector2(-breite+6,y+9),Vector2(breite-6,y+9),Vector2(breite-6,y+16),Vector2(-breite+6,y+16)]),HOLZ.darkened(0.12))
	form(c,PackedVector2Array([Vector2(-breite,y+3),Vector2(breite,y+3),Vector2(breite,y+10),Vector2(-breite,y+10)]),HOLZ)
	# 12.12.2026: a shallow visible top (slight bird's-eye view) so objects stand on the board
	# instead of balancing on its front edge; the standing line y stays where it was.
	var platte := S.weich(PackedVector2Array([Vector2(-breite+5,y-4),Vector2(breite-4,y-4),Vector2(breite,y+3),Vector2(-breite,y+3)]),1)
	form(c,platte,HOLZ.lightened(0.24))
	for i in 2:
		var gy := y-2.2+i*2.4
		c.draw_polyline(S.kurve(PackedVector2Array([Vector2(-breite+7,gy),Vector2(-6,gy-0.5),Vector2(breite-7,gy+0.3)]),1),Color(S.UMRISS,0.18),0.5,true)
	c.draw_line(Vector2(-breite+1,y+3),Vector2(breite-1,y+3),Color(HOLZ.lightened(0.4),0.8),0.8,true)
	for i in 3:
		var gy := y+4.5+i*1.6
		c.draw_polyline(S.kurve(PackedVector2Array([Vector2(-breite+5,gy),Vector2(-8,gy-0.8),Vector2(12,gy+0.5),Vector2(breite-5,gy)])),Color(S.UMRISS,0.4),0.55,true)
	for seite in [-1.0,1.0]:
		c.draw_circle(Vector2(seite*(breite-9),y+12),1.2,S.UMRISS,true,-1,true)
		c.draw_line(Vector2(seite*(breite-11),y+10),Vector2(seite*(breite-7),y+10),KORN,0.7,true)


## A fitted axe eye and curved cutting edge, shared by the bench and working hand.
static func axtkopf(c: CanvasItem, p: Vector2, richtung: Vector2) -> void:
	var n := Vector2(-richtung.y,richtung.x)
	var punkte := PackedVector2Array()
	for v in [Vector2(-5,-3),Vector2(5,-3),Vector2(5,4),Vector2(7,11),Vector2(0,14),Vector2(-8,13),Vector2(-5,4)]:
		punkte.append(p+richtung*v.x+n*v.y)
	form(c,punkte,METALL)
	var schneide := PackedVector2Array([p+richtung*7+n*11,p+n*14,p-richtung*8+n*13])
	c.draw_polyline(S.kurve(schneide),KORN.lightened(0.35),1.3,true)
	c.draw_line(p-richtung*2-n*2,p+richtung*2+n*3,S.UMRISS,2,true)
	c.draw_line(p-richtung*2-n*2,p+richtung*2+n*3,HOLZ,1,true)


## 13.12.2026: lying on the bench, `p` = point where the head rests on the top. The head stands on
## its face, the handle slopes down to the bench (it used to stand upright on the tip of its handle).
static func hammer(c: CanvasItem, p: Vector2) -> void:
	var stiel := PackedVector2Array([p + Vector2(3, -6.5), p + Vector2(25, -2.2), p + Vector2(25, 0), p + Vector2(3, -3.5)])
	form(c, stiel, HOLZ.lightened(0.2))
	c.draw_line(p + Vector2(6, -5), p + Vector2(23, -1.5), Color(S.UMRISS, 0.3), 0.6, true)
	var kopf := S.quader(Rect2(p.x - 4.5, p.y - 11, 9, 11))
	form(c, kopf, METALL)
	c.draw_line(p + Vector2(-4, -0.8), p + Vector2(4, -0.8), KORN.lightened(0.3), 0.8, true)  # worn face
	c.draw_line(p + Vector2(2.5, -6.5), p + Vector2(4.5, -4), S.UMRISS, 1.0, true)  # wedge in the eye


## The lip remains exactly at (10,-12), matching the existing pouring animation.
static func krug(c: CanvasItem, p: Vector2, winkel: float, f: Color) -> void:
	var lokal := S.kurve(PackedVector2Array([Vector2(-7,-9),Vector2(-8,-4),Vector2(-8,4),Vector2(-3,7),Vector2(5,6),Vector2(8,0),Vector2(8,-5)]))
	lokal.append(Vector2(10,-12))
	lokal.append(Vector2(6,-9))
	var kontur := PackedVector2Array()
	for v in lokal: kontur.append(p+v.rotated(winkel))
	form(c,kontur,f)
	var griff := PackedVector2Array()
	for v in S.kurve(PackedVector2Array([Vector2(-6,-5),Vector2(-13,-6),Vector2(-14,4),Vector2(-6,3)])):
		griff.append(p+v.rotated(winkel))
	c.draw_polyline(griff,S.UMRISS,2.4,true)
	c.draw_polyline(griff,f.lightened(0.2),1.1,true)
	c.draw_line(p+Vector2(-6,-9).rotated(winkel),p+Vector2(5,-9).rotated(winkel),S.UMRISS,1,true)


static func topf(c: CanvasItem, p: Vector2, f: Color, offen := true) -> void:
	form(c, S.kurve(PackedVector2Array([p+Vector2(-17,-20),p+Vector2(-22,-11),p+Vector2(-18,-3),p+Vector2(-10,0),p+Vector2(10,0),p+Vector2(18,-3),p+Vector2(22,-11),p+Vector2(17,-20)])), f)
	oval(c, p + Vector2(0, -20), Vector2(19, 5), Color("29232b") if offen else f.lightened(0.15))
	for seite in [-1, 1]:
		c.draw_arc(p + Vector2(seite * 21, -14), 4.6, 0, TAU, 24, S.UMRISS, 2.8, true)
		c.draw_arc(p + Vector2(seite * 21, -14), 4.6, 0, TAU, 24, STEIN.lightened(0.15), 1.4, true)

## Turned vessels keep a stable foot; cups and bowls have distinct profiles.
static func schale(c: CanvasItem, p: Vector2, f: Color) -> void:
	form(c,S.kurve(PackedVector2Array([p+Vector2(-20,-14),p+Vector2(-17,-5),p+Vector2(-9,0),p+Vector2(9,0),p+Vector2(17,-5),p+Vector2(20,-14)])),f)
	oval(c,p+Vector2(0,-14),Vector2(20,5),f.lightened(0.18))
	oval(c,p+Vector2(0,-14),Vector2(16,3),Color("9b855f"))

## `winkel`/`g`: tilted and smaller in a drinking hand (25.12.2026).
static func tasse(c: CanvasItem, p: Vector2, f: Color, winkel := 0.0, g := 1.0) -> void:
	var dreh := func(liste: Array) -> PackedVector2Array:
		var aus := PackedVector2Array()
		for v in liste: aus.append(p + (v * g).rotated(winkel))
		return aus
	var griff := S.kurve(dreh.call([Vector2(13,-16),Vector2(24,-19),Vector2(24,-5),Vector2(13,-6)]))
	c.draw_polyline(griff,S.UMRISS,3.4*g,true)
	c.draw_polyline(griff,f.lightened(0.2),1.8*g,true)
	form(c,S.kurve(dreh.call([Vector2(-14,-20),Vector2(-13,-3),Vector2(-8,0),Vector2(8,0),Vector2(13,-3),Vector2(14,-20)])),f)
	for ring in [[Vector2(14,4),S.UMRISS],[Vector2(11,2.5),Color("96744e")]]:
		var oval_punkte := []
		for i in 28: oval_punkte.append(Vector2(0,-20)+Vector2(cos(TAU*i/28.0),sin(TAU*i/28.0))*ring[0])
		S.lasur(c,dreh.call(oval_punkte),ring[1])


static func dampf(c: CanvasItem, zeit: float, y: float) -> void:
	for i in 3:
		var h := fmod(zeit * 11 + i * 12, 36)
		var faden := PackedVector2Array()
		for k in 7: faden.append(Vector2(-10 + i * 10 + sin(zeit * 2.4 + i * 2 + k * 0.7) * (1.5 + k * 0.3), y - h - k * 2.0))
		c.draw_polyline(faden, Color(0.98, 0.95, 0.87, sin(PI * h / 36.0) * 0.75), 2.2, true)

static func zeichnen(c: Node2D) -> void:
	var art: String = c.rezept().art
	var arbeitet: bool = c.arbeitet()
	var takt: float = c.gestenzeit if arbeitet else c.phase
	var bewegung: float = sin(takt * 5) if arbeitet else 0.0
	match art:
		"tree":
			form(c,PackedVector2Array([Vector2(-15,0),Vector2(-10,-12),Vector2(10,-12),Vector2(15,0)]),HOLZ)
			oval(c,Vector2(0,-12),Vector2(10,3),KORN.darkened(0.15))
			var waechst: float = 1 if c.bestand > 0 else clampf(c.wachstum / 120, 0.12, 1)
			var faellt: bool = c.bestand == 0 and c.wachstum < 1.5
			c.draw_set_transform(Vector2(0, -6), clampf(c.wachstum / 1.2, 0, 1) * 1.4 if faellt else 0, Vector2.ONE * (1 if faellt else waechst))
			S.stamm(c,Vector2(0,6),95.0,7.0)
			for i in 3:
				var p := Vector2(-19 + i * 18, -76 + i % 2 * -16)
				S.laub(c, p + Vector2(0,-5), Vector2(26,23), S.LAUB[0].lerp(S.LAUB[1],i*0.16),float(i))
			c.draw_set_transform(Vector2.ZERO)
			if arbeitet and bewegung > 0.6:
				for i in 4:
					var h := fmod(takt * 18 + i * 5, 18)
					c.draw_line(Vector2(-5 - h, -26 + h * 0.6 + i), Vector2(-8 - h, -25 + h * 0.6 + i), KORN, 2, true)
		"well":
			oval(c,Vector2(0,-3),Vector2(31,8),STEIN.darkened(0.1))
			form(c,PackedVector2Array([Vector2(-31,-25),Vector2(31,-25),Vector2(31,-3),Vector2(-31,-3)]),STEIN)
			for i in 2:
				c.draw_line(Vector2(-29,-9-i*9),Vector2(29,-9-i*9),S.UMRISS,0.7,true)
			for x in [-22,-3,17]: c.draw_line(Vector2(x,-24),Vector2(x,-18),S.UMRISS,0.7,true)
			for x in [-13,9,25]: c.draw_line(Vector2(x,-17),Vector2(x,-10),S.UMRISS,0.7,true)
			oval(c,Vector2(0,-25),Vector2(32,10),STEIN.lightened(0.22))
			oval(c, Vector2(0, -25), Vector2(25, 6), Color("28262c"))
			for x in [-28.0, 28.0]: form(c, S.quader(Rect2(x - 3, -84, 6, 61)), HOLZ)  # 13.12.2026: outlined
			form(c, S.quader(Rect2(-34, -88, 68, 7)), HOLZ.lightened(0.06))
			oval(c,Vector2(0,-82),Vector2(7,6),KORN.darkened(0.2))
			for i in 4: c.draw_line(Vector2(-5+i*3,-87),Vector2(-5+i*3,-78),S.UMRISS,0.65,true)
			var y: float = -38 - (c.arbeit * 26 if arbeitet else 0)
			c.draw_line(Vector2(0, -84), Vector2(0, y), KORN, 2, true)
			topf(c, Vector2(0, y + 13), HOLZ)
		"grain", "garden", "herbs", "reeds":
			# 13.12.2026 field book: a plank raised bed with a soil mound (was a bare dark rectangle)
			form(c, S.kurve(PackedVector2Array([Vector2(-35, -6), Vector2(-24, -10.5), Vector2(24, -10.5), Vector2(35, -6)]), 2), Color("5e4a3c"))
			form(c, S.quader(Rect2(-37, -7, 74, 7)), HOLZ)
			c.draw_line(Vector2(-35, -3.4), Vector2(35, -3.4), Color(S.UMRISS, 0.45), 0.6, true)
			for x in [-37.0, 33.0]: form(c, S.quader(Rect2(x, -8.5, 4, 8.5)), HOLZ.darkened(0.15))
			var groesse: float = 1 if c.bestand > 0 else clampf(c.wachstum / float(c.rezept().erneuern), 0.15, 1)
			for i in 5:
				var x := -28 + i * 14
				var h: float = (48 if art in ["grain", "reeds"] else 24) * groesse
				var p := Vector2(x + bewegung * (i % 2 + 1), -h)
				c.draw_line(Vector2(x, -9), p, S.UMRISS, 3.2, true)
				c.draw_line(Vector2(x, -9), p, Color("777953"), 1.6, true)
				if art == "grain":
					for j in 3: oval(c, p + Vector2(j % 2 * 5 - 2, j * 6), Vector2(3, 5), KORN)
				elif art == "reeds":
					# cattail head as an outlined spike on its stem
					var k := p + Vector2(2, -6.5 * groesse)
					form(c, S.weich(PackedVector2Array([k + Vector2(-2.4, 6.5 * groesse), k + Vector2(-2.4 + 1, -6.5 * groesse), k + Vector2(2.4 + 1, -6.5 * groesse), k + Vector2(2.4, 6.5 * groesse)]), 1), Color("97805c"))
				elif art == "garden":
					oval(c, Vector2(x, -9), Vector2(6, 8) * groesse, Color("ab7959"))
					c.draw_line(p, p + Vector2(-7, 8), S.UMRISS, 5, true)
					c.draw_line(p, p + Vector2(-7, 8), Color("697852"), 3, true)
				else:
					for j in 2: oval(c, p + Vector2(j * 9 - 5, j * 7), Vector2(7, 3) * groesse, Color("88916b"))
		"split":
			# 13.12.2026: outlined stump with a flared foot and an outlined split billet and haft
			form(c, S.kurve(PackedVector2Array([Vector2(-25, 0), Vector2(-22, -4), Vector2(-22, -24), Vector2(22, -24), Vector2(22, -4), Vector2(25, 0)]), 1), HOLZ)
			oval(c, Vector2(0, -24), Vector2(22, 7), KORN.darkened(0.15))
			for i in 3:
				var ring := PackedVector2Array()
				for j in 41:
					var a := TAU*j/40.0
					ring.append(Vector2(cos(a)*(5+i*5),-24+sin(a)*(1.5+i*1.5)))
				c.draw_polyline(ring,Color(S.UMRISS,0.4),0.65,true)
			for x in [-17,-9,4,15]: c.draw_line(Vector2(x,-19),Vector2(x+1,-2),S.UMRISS,0.7,true)
			form(c, S.quader(Rect2(-5, -46, 10, 23)), HOLZ.lightened(0.2))
			if not arbeitet:
				c.draw_line(Vector2(-25, -35), Vector2(1, -50), S.UMRISS, 5.5, true)
				c.draw_line(Vector2(-25, -35), Vector2(1, -50), HOLZ, 3.5, true)
				axtkopf(c,Vector2(1,-50),Vector2(1,-0.6).normalized())
			elif bewegung > 0.6:
				for i in 3: c.draw_circle(Vector2(-10 + i * 10, -27 - i * 3), 2, KORN, true, -1.0, true)
		"fire":
			# 13.12.2026 field book: a woodpile seen end-on, every log lying on the base or on two
			# logs below, between outlined posts (the slanted logs used to hang in the air)
			for x in [-31.0, 31.0]: form(c, S.quader(Rect2(x - 2.6, -42, 5.2, 37)), HOLZ)
			form(c, S.quader(Rect2(-36, -6.5, 72, 6.5)), HOLZ.darkened(0.1))
			for reihe in 3:
				for i in 4 - reihe:
					var p := Vector2(-19.5 + reihe * 6.5 + i * 13, -12.5 - reihe * 11.3)
					oval(c, p, Vector2(6.3, 6.1), HOLZ.lightened(0.1))
					oval(c, p, Vector2(4.6, 4.4), KORN)
					c.draw_arc(p, 2.2, 0, TAU, 16, Color(HOLZ, 0.7), 0.6, true)
		"oven":
			# A masonry baking chamber has a hearth and arched door, not a cooking pot.
			form(c,S.kurve(PackedVector2Array([Vector2(-34,0),Vector2(-34,-58),Vector2(-26,-78),Vector2(22,-82),Vector2(34,-63),Vector2(36,0)])),STEIN)
			for i in 4:
				var y := -10-i*16
				c.draw_line(Vector2(-31,y),Vector2(31,y),Color(S.UMRISS,0.5),0.7,true)
				for x in [-19,0,19]: c.draw_line(Vector2(x+(i%2)*6,y),Vector2(x+(i%2)*6,y-12),Color(S.UMRISS,0.4),0.6,true)
			form(c,S.bogen(Vector2(-23,-17),46,45),S.UMRISS)
			c.draw_line(Vector2(-28,-15),Vector2(28,-15),KORN,3,true)
			if not arbeitet:  # at work the loaf is on the peel
				oval(c,Vector2(0,-20),Vector2(15,5),KORN.darkened(0.1))
				for x in [-8,0,8]: c.draw_line(Vector2(x,-23),Vector2(x+3,-18),HOLZ,0.8,true)
			if arbeitet: S.glimmen(c,Vector2(0,-29),18,Color("d69b58"))
		"drum":
			form(c, PackedVector2Array([Vector2(-28, -45), Vector2(28, -45), Vector2(19, -2), Vector2(-19, -2)]), HOLZ)
			oval(c, Vector2(0, -45 + bewegung * 2), Vector2(29, 10), KORN)
			for i in 5: c.draw_line(Vector2(-24 + i * 12, -40), Vector2(-17 + i * 9, -5), TUCH, 2, true)
			if arbeitet and absf(bewegung) < 0.55:  # short marks jump off the skin at each beat
				for i in 3:
					var a := -PI * 0.5 + (i - 1) * 0.5
					var d := Vector2(cos(a), sin(a))
					c.draw_line(Vector2(0, -52) + d * 14, Vector2(0, -52) + d * (20 + i % 2 * 3), Color(S.UMRISS, 0.6), 1.3, true)
		"telescope":
			# a brass tube on a wooden tripod, its eyepiece at the height of a creature's eye
			for x in [-17.0, 19.0, 3.0]:
				form(c, PackedVector2Array([Vector2(x * 0.12 - 2, -66), Vector2(x * 0.12 + 2, -66), Vector2(x + 2.4, 1), Vector2(x - 1.6, 1)]), HOLZ if x != 3.0 else HOLZ.darkened(0.2))
			c.draw_line(Vector2(-9, -27), Vector2(11, -27), S.UMRISS, 3.0, true)
			c.draw_line(Vector2(-9, -27), Vector2(11, -27), HOLZ.lightened(0.15), 1.6, true)
			oval(c, Vector2(0, -67), Vector2(6, 4.5), METALL)
			var d := Vector2(0.72, -0.69)
			var n := Vector2(-d.y, d.x)
			var m := Vector2(0, -73)
			for teil in [[-27.0, -17.0, 3.4, 3.4], [-18.0, 14.0, 5.0, 6.4], [13.0, 40.0, 7.0, 8.6], [38.0, 44.0, 10.0, 10.0]]:
				form(c, PackedVector2Array([m + d * teil[0] - n * teil[2], m + d * teil[1] - n * teil[3], m + d * teil[1] + n * teil[3], m + d * teil[0] + n * teil[2]]), Color("b98f4e").darkened(0.12 if teil[2] == 5.0 else 0.0))
			c.draw_line(m + d * -14 - n * 2.4, m + d * 37 - n * 4.4, Color("ecd49a", 0.8), 1.6, true)
			for k in [-17.0, 13.0]: c.draw_line(m + d * k - n * 6.6, m + d * k + n * 6.6, S.UMRISS, 1.6, true)
			oval(c, m + d * -8 + n * 7.5, Vector2(3, 3), METALL)  # focusing knob
		"loom":
			# 13.12.2026 field book: outlined tapered posts on feet, round beams with end caps,
			# warp threads, woven cloth and a wooden heddle bar (were bare lines without outline)
			for x in [-30.0, 30.0]:
				form(c, PackedVector2Array([Vector2(x - 3.6, 0), Vector2(x - 2.8, -86), Vector2(x + 2.8, -86), Vector2(x + 3.6, 0)]), HOLZ)
				form(c, S.quader(Rect2(x - 7, -4, 14, 4)), HOLZ.darkened(0.15))  # foot
			for x in range(-25, 26, 5): c.draw_line(Vector2(x, -79), Vector2(x, -24), Color(KORN, 0.9), 0.8, true)
			var tuch_oben: float = -24.0 - c.arbeit * 45.0
			var tuch := S.quader(Rect2(-25, tuch_oben, 50, -22.0 - tuch_oben))
			form(c, tuch, TUCH)
			var reihe := 0
			var ty := -24.0
			while ty > tuch_oben + 1.5:
				for x in range(-24 + (reihe % 2) * 3, 24, 6):
					c.draw_line(Vector2(x, ty), Vector2(x + 3, ty), Color(TUCH.lightened(0.35), 0.9), 0.9, true)
				ty -= 2.5
				reihe += 1
			for y in [-81.0, -21.0]:
				form(c, S.quader(Rect2(-34, y - 3.2, 68, 6.4)), HOLZ.lightened(0.08))
				for x in [-34.0, 34.0]: oval(c, Vector2(x, y), Vector2(2.2, 3.6), HOLZ.darkened(0.2))
			var schaft: float = -50.0 + bewegung * 13.0
			form(c, S.quader(Rect2(-24, schaft - 1.8, 48, 3.6)), HOLZ.lightened(0.15))
		_:
			tisch(c)
			# contact shadow on the board, peeking out from under whatever stands there
			c.draw_colored_polygon(_ellipse(Vector2(1.5, -37.2), Vector2(24, 2.4)), Color(S.UMRISS, 0.16))
			match art:
				"kettle", "tea", "soup", "oven":
					topf(c, Vector2(0, -38), STEIN if art == "kettle" else HOLZ.darkened(0.2), art == "soup")
					if art == "soup": oval(c, Vector2(0, -58), Vector2(16, 3), Color("9b8559"))
					if art == "oven": oval(c, Vector2(0, -59), Vector2(13, 6), KORN.lerp(HOLZ, c.arbeit * 0.5))
					if arbeitet: dampf(c, c.phase, -62)
					if not arbeitet:  # at work the ladle is in the hand
						c.draw_line(Vector2(0, -58), Vector2(9, -78), S.UMRISS, 4.6, true)
						c.draw_line(Vector2(0, -58), Vector2(9, -78), HOLZ.lightened(0.15), 2.8, true)
				"filter":
					# One supported funnel above its collector, with a continuous outlet.
					c.draw_line(Vector2(26,-38),Vector2(26,-80),HOLZ,2,true)
					c.draw_line(Vector2(26,-78),Vector2(17,-78),HOLZ,2,true)
					topf(c,Vector2(0,-36),HOLZ)
					form(c,S.kurve(PackedVector2Array([Vector2(-21,-79),Vector2(-17,-67),Vector2(-10,-58),Vector2(-4,-55),Vector2(-3,-51),Vector2(3,-51),Vector2(4,-55),Vector2(10,-58),Vector2(17,-67),Vector2(21,-79)])),STEIN)
					oval(c,Vector2(0,-79),Vector2(21,5),STEIN.lightened(0.2))
					oval(c,Vector2(0,-79),Vector2(17,3),HOLZ.darkened(0.3))
					for i in 5: c.draw_circle(Vector2(-12+i*6,-79+i%2),1.5,KORN,true,-1,true)
					if arbeitet: c.draw_circle(Vector2(0,-52+fmod(c.phase*20,13)),1.3,S.WASSER_HELL,true,-1,true)
				"jug":
					topf(c,Vector2(0,-37),STEIN)
					oval(c,Vector2(0,-57),Vector2(15,3),S.WASSER_HELL)
				"cup":
					if arbeitet:  # the cup is in the hand; the saucer stays
						oval(c,Vector2(0,-38.5),Vector2(16,3),TUCH.lightened(0.15))
					else:
						tasse(c,Vector2(0,-37),TUCH)
				"bowl":
					schale(c,Vector2(0,-37),STEIN)
				"mill":
					oval(c, Vector2(0, -40), Vector2(28, 8), STEIN.darkened(0.2))
					oval(c, Vector2(0, -50), Vector2(24, 9), STEIN)
					var p := Vector2(cos(takt * 5) * 18, -50 + sin(takt * 5) * 6) if arbeitet else Vector2(18, -50)
					# 13.12.2026: outlined crank arm, hub and handle (were two bare lines)
					var d := (p - Vector2(0, -50)).normalized().orthogonal() * 1.6
					form(c, PackedVector2Array([Vector2(0, -50) - d, p - d, p + d, Vector2(0, -50) + d]), HOLZ)
					oval(c, Vector2(0, -50), Vector2(3.2, 2.2), HOLZ.darkened(0.2))
					form(c, S.quader(Rect2(p.x - 2.2, p.y - 15, 4.4, 15)), HOLZ.lightened(0.15))
				"knead", "bread":
					form(c, S.weich(PackedVector2Array([Vector2(-29,-37),Vector2(-27,-41),Vector2(27,-41),Vector2(29,-37)]),1), HOLZ.lightened(0.2))
					oval(c, Vector2(0, -46), Vector2(21 + bewegung * 4, 9 - bewegung * 2), KORN if art == "knead" else Color("b17d4d"))
					for i in 3: c.draw_line(Vector2(-12 + i * 10, -51), Vector2(-8 + i * 10, -42), HOLZ, 2, true)
				"mortar":
					topf(c, Vector2(0, -37), STEIN)
					c.draw_line(Vector2(-3+bewegung*7,-54),Vector2(6,-78),S.UMRISS,8,true)  # 13.12.2026: outlined
					c.draw_line(Vector2(-3+bewegung*7,-54),Vector2(6,-78),STEIN.lightened(0.2),6,true)
					oval(c, Vector2(6, -78), Vector2(3.6, 3.6), STEIN.lightened(0.2))  # rounded grip end
					oval(c, Vector2(-3, -58), Vector2(4, 3), Color("88916b"))
				"salve":
					for i in 3:
						var p := Vector2(-21+i*21,-38)
						form(c,S.kurve(PackedVector2Array([p+Vector2(-8,0),p+Vector2(-9,-12),p+Vector2(-6,-18),p+Vector2(6,-18),p+Vector2(9,-12),p+Vector2(8,0)])),TUCH)
						oval(c,p+Vector2(0,-18),Vector2(7,2.5),KORN)
						c.draw_line(p+Vector2(-3,-8),p+Vector2(3,-8),S.PANEL,2,true)
				"sew":
					form(c, PackedVector2Array([Vector2(-28, -39), Vector2(-25, -60), Vector2(21, -58), Vector2(28, -39)]), HOLZ)
					form(c, S.quader(Rect2(-19, -61, 26, 20)), TUCH)  # 13.12.2026: outlined, lying on the frame
					for i in 3: c.draw_line(Vector2(-16, -55 + i * 5), Vector2(4, -55 + i * 5), Color(TUCH.lightened(0.3), 0.8), 0.7, true)
					# 25.12.2026: at work the needle rises within the worker's reach
					var nadel := Vector2(7, -69 + bewegung * 8) if arbeitet else Vector2(16, -63)
					c.draw_line(Vector2(0, -54), nadel, KORN, 1.1, true)
					c.draw_line(nadel + Vector2(1, -3), nadel + Vector2(-2, 7), STEIN.lightened(0.3), 1.8, true)


static func _ellipse(m: Vector2, r: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 24:
		p.append(m + Vector2(cos(TAU * i / 24.0) * r.x, sin(TAU * i / 24.0) * r.y))
	return p
