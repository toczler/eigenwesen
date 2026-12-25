extends RefCounted
## Pure, simulation-clock poses. Tools are drawn in the hands, mirrored with the creature.
## No timers, RNG or simulation state are changed by rendering.
const B = preload("res://skripte/handwerk_bild.gd")
const HOLZ := Color("78553d")
const EISEN := Color("a5967b")

static func pose(id: String, zeit: float) -> Dictionary:
	var s := sin(zeit * 5)
	var q := cos(zeit * 5)
	var p := {"links": Vector2(18, -35), "rechts": Vector2(34, -42), "beugen": 0.0, "id": id}
	match id:
		"woodcut":
			var schlag := (s + 1) * 0.5
			var winkel := lerpf(-2.0, 0.6, schlag)
			var stiel := Vector2(cos(winkel), sin(winkel))
			p.rechts = Vector2(18, -42) + stiel * 9
			p.links = p.rechts - stiel * 11
			p.beugen = 2 + schlag * 5
		"water":
			p.links = Vector2(27, -56 + s * 17)
			p.rechts = Vector2(31, -56 - s * 17)
			p.beugen = 3 + absf(s) * 3
		"split":
			var schlag := (s + 1) * 0.5
			var winkel := lerpf(-1.8, 0.35, schlag)
			var stiel := Vector2(cos(winkel), sin(winkel))
			p.rechts = Vector2(15, -57) + stiel * 9
			p.links = p.rechts - stiel * 11
			p.beugen = 3 + schlag * 5
		"stoke":
			p.links = Vector2(9 + s * 9, -30 + q * 3)
			p.rechts = Vector2(39 + s * 9, -33 + q * 3)
			p.beugen = 6
		"boil":
			p.links = Vector2(16, -39)
			p.rechts = Vector2(34 + s * 7, -52 + q * 3)
		"filter":
			p.neigung = (1 - cos(zeit * 2)) * 0.55
			p.links = Vector2(32, -40)
			p.rechts = Vector2(40, -59 + q * 4)
			p.beugen = 3
		"drink":
			p.neigung = -maxf(0, s) * 0.65
			p.rechts = Vector2(31, -36 - (s + 1) * 7)
			p.links = p.rechts + Vector2(-8, 5)
		"brew":
			p.links = Vector2(20, -34)
			p.rechts = Vector2(35 + s * 4, -58 + q * 6)
		"tea":
			p.neigung = -maxf(0, sin(zeit * 2)) * 0.5
			p.rechts = Vector2(30, -40 - maxf(0, sin(zeit * 2)) * 10)
			p.links = p.rechts + Vector2(-7, 7)
		"grain":
			p.links = Vector2(22, -24)
			p.rechts = Vector2(41 + s * 7, -16 + q * 6)
			p.beugen = 12 + q * 3
		"mill":
			p.links = Vector2(13, -33)
			p.rechts = Vector2(34 + q * 12, -43 + s * 7)
			p.beugen = 4
		"knead":
			p.links = Vector2(20 + s * 4, -30 + q * 5)
			p.rechts = Vector2(41 - s * 4, -30 + q * 5)
			p.beugen = 5 + q * 3
		"bake":
			p.links = Vector2(16 + s * 5, -34)
			p.rechts = Vector2(42 + s * 5, -34)
			p.beugen = 3 + maxf(0, s) * 4
		"bread":
			p.rechts = Vector2(28, -37 - (s + 1) * 9)
			p.links = Vector2(19, -31)
		"vegetables":
			p.links = Vector2(23, -12 - maxf(0, s) * 18)
			p.rechts = Vector2(35, -11 - maxf(0, s) * 21)
			p.beugen = 16 - maxf(0, s) * 8
		"soup":
			p.links = Vector2(16, -32)
			p.rechts = Vector2(37 + s * 9, -51 + q * 5)
		"eat_soup":
			p.links = Vector2(18, -36)
			p.rechts = Vector2(29, -39 - (s + 1) * 6)
		"herbs":
			p.links = Vector2(14, -30)
			p.rechts = Vector2(35 + s * 6, -20 + q * 9)
			p.beugen = 10 + q * 2
		"salve":
			p.links = Vector2(22, -30)
			p.rechts = Vector2(28 + s * 4, -44 + q * 8)
			p.beugen = 4 + q * 2
		"heal":
			p.links = Vector2(31, -36)
			p.rechts = Vector2(23 + s * 8, -39 + q * 2)
		"reeds":
			p.links = Vector2(17, -33)
			p.rechts = Vector2(34 + s * 12, -22 + q * 5)
			p.beugen = 9
		"weave":
			p.links = Vector2(18, -51)
			p.rechts = Vector2(29 + s * 17, -34 + q * 2)
		"mend":
			p.links = Vector2(19, -36)
			p.rechts = Vector2(34, -44 - (s + 1) * 7)
			p.beugen = 4
		"stars":
			p.links = Vector2(22, -52)
			p.rechts = Vector2(33, -60)
			p.beugen = 3
		"drum":
			p.links = Vector2(18, -40 + s * 13)
			p.rechts = Vector2(40, -40 - s * 13)
			p.beugen = 2 + absf(s) * 2
	return p

## Anchor the pouring lip above the actual funnel, independent of body size and approach side.
static func am_filter(p: Dictionary, mund: Vector2) -> Dictionary:
	p.rechts = mund - Vector2(10, -12).rotated(p.neigung)
	p.links = p.rechts + Vector2(-9, 8).rotated(p.neigung)
	return p

## 25.12.2026: hands meet the real fixture. `ort` converts a point of the workplace drawing into the
## creature's own space, so the crank, pestle, ladle or needle is held at every body size and from
## both sides, and nobody works with a second copy of the tool beside the one on the bench.
static func am_platz(p: Dictionary, zeit: float, ort: Callable) -> Dictionary:
	var s := sin(zeit * 5)
	var q := cos(zeit * 5)
	match p.id:
		"boil", "brew", "soup":
			p.kelle = ort.call(Vector2(s * 9, -57 + q * 1.5))
			p.rechts = p.kelle + Vector2(-4, -13)
			p.links = ort.call(Vector2(-21, -49))
		"mill":
			p.rechts = ort.call(Vector2(q * 18, -59 + s * 6))
			p.links = ort.call(Vector2(-24, -43))
		"knead":
			p.links = ort.call(Vector2(-15 + s * 4, -48 + q * 2))
			p.rechts = ort.call(Vector2(9 - s * 4, -51 + q * 2))
		"bake":
			p.schieber = ort.call(Vector2(-7 + s * 7, -21))
			p.rechts = p.schieber + Vector2(-13, -5)
			p.links = p.schieber + Vector2(-27, -10)
		"eat_soup":
			p.links = ort.call(Vector2(-20, -47))
			p.rechts = ort.call(Vector2(-6, -57)).lerp(Vector2(24, -57), (s + 1) * 0.5)
		"salve":  # the mortar makes the salve
			p.rechts = ort.call(Vector2(4 + s * 2, -70))
			p.links = ort.call(Vector2(-21, -48))
		"heal":
			p.spatel = ort.call(Vector2(-1 + s * 3, -55 + maxf(0, q) * 2))
			p.rechts = p.spatel + Vector2(3, -10)
			p.links = ort.call(Vector2(-30, -45))
		"mend":
			p.rechts = ort.call(Vector2(7, -69 + s * 8))
			p.links = ort.call(Vector2(-19, -49))
		"stars":
			p.rechts = ort.call(Vector2(-1 + sin(zeit * 2.0) * 1.5, -72))
			p.links = ort.call(Vector2(-15, -55))
		"drum":
			p.links = ort.call(Vector2(-14, -48 - maxf(0, s) * 9))
			p.rechts = ort.call(Vector2(9, -48 - maxf(0, -s) * 9))
	# nobody's arms grow: a hand that would be out of reach stops short
	p.rechts = Vector2(11, -51) + (p.rechts - Vector2(11, -51)).limit_length(43)
	p.links = Vector2(-2, -54) + (p.links - Vector2(-2, -54)).limit_length(46)
	return p

static func zeichnen(c: CanvasItem, p: Dictionary, zeit: float) -> void:
	var l: Vector2 = p.links
	var r: Vector2 = p.rechts
	match p.id:
		"woodcut", "split":
			var richtung := (r - l).normalized()
			var kopf := r + richtung * 21
			c.draw_line(l - richtung * 9, kopf, Color("251d24"), 5, true)
			c.draw_line(l - richtung * 9, kopf, HOLZ, 3, true)
			B.axtkopf(c,kopf,richtung)
		"water":
			c.draw_polyline(PackedVector2Array([Vector2(34, -88), r, l, l + Vector2(0, 20)]), Color("b19b70"), 1.5, true)
		"stoke":
			# a log with bark and a cut face, like those on the pile
			var a := l + Vector2(-3, -2)
			var b := r + Vector2(6, -3)
			var n := (b - a).normalized().orthogonal() * 5.0
			B.form(c, PackedVector2Array([a - n, b - n, b + n, a + n]), HOLZ)
			B.oval(c, b, Vector2(3.4, 5.2), Color("c4a374"))
		"boil", "soup", "brew":
			var ende: Vector2 = p.get("kelle", r + Vector2(4, 13))
			var griff := r + (r - ende).normalized() * 7.0
			c.draw_line(griff, ende, B.S.UMRISS, 4.4, true)
			c.draw_line(griff, ende, HOLZ.lightened(0.15), 2.6, true)
			if p.id == "brew":  # herbs in the other hand
				for i in 3: B.S.blatt(c, l, l + Vector2(-7 + i * 6, -11), 2.4, Color("88916b"), Color(B.S.UMRISS, 0.4))
		"tea":
			var w: float = p.neigung
			B.tasse(c, r + Vector2(-5, 7).rotated(w), Color("967265"), w, 0.62)
			for i in 2: c.draw_line(r + Vector2(i * 5 - 8, -12), r + Vector2(i * 5 - 9, -19), Color(0.8, 0.75, 0.65, 0.6), 1.2, true)
		"filter", "drink":
			var winkel: float = p.neigung
			B.krug(c,r,winkel,HOLZ if p.id == "filter" else EISEN)
			if p.id == "filter" and winkel > 0.55:
				var mund := r + Vector2(10, -12).rotated(winkel)
				c.draw_polyline(PackedVector2Array([mund, mund + Vector2(3, 8), mund + Vector2(3, 26)]), Color("a8b8b2"), 1.5, true)
		"grain", "herbs", "reeds":
			for i in 4:
				var spitze := l + Vector2(-8 + i * 5, -13 - i % 2 * 5)
				c.draw_line(l, spitze, Color("8b9268"), 1.5, true)
				c.draw_circle(spitze, 2, Color("c4a374") if p.id == "grain" else Color("88916b"), true, -1.0, true)
			if p.id != "herbs":  # sickle: wooden grip, tapering curved blade
				c.draw_line(r + Vector2(-2, 2), r + Vector2(5, -5), B.S.UMRISS, 4.6, true)
				c.draw_line(r + Vector2(-2, 2), r + Vector2(5, -5), HOLZ, 2.8, true)
				var aussen := PackedVector2Array()
				var innen := PackedVector2Array()
				for i in 15:
					var a := PI * 0.75 + PI * 1.05 * i / 14.0
					var m := r + Vector2(13, -9)
					aussen.append(m + Vector2(cos(a), sin(a)) * 11.0)
					innen.append(m + Vector2(0.6, 0.6) + Vector2(cos(a), sin(a)) * (11.0 - 2.8 * sin(PI * i / 14.0) - 0.4))
				innen.reverse()
				aussen.append_array(innen)
				B.S.lasur(c, aussen, Color("a9aaa0"))
				c.draw_polyline(aussen + PackedVector2Array([aussen[0]]), B.S.UMRISS, 0.9, true)
		"bake":  # a wooden peel carries the loaf into the chamber
			var blatt: Vector2 = p.get("schieber", r + Vector2(13, 5))
			var hinten := l + (l - blatt).normalized() * 6.0
			c.draw_line(hinten, blatt, B.S.UMRISS, 4.6, true)
			c.draw_line(hinten, blatt, HOLZ.lightened(0.2), 2.8, true)
			B.oval(c, blatt + Vector2(7, 1), Vector2(13, 2.6), HOLZ.lightened(0.25))
			B.oval(c, blatt + Vector2(8, -3.5), Vector2(10, 5), Color("b17d4d"))
		"bread":
			B.oval(c, r + Vector2(2, -4), Vector2(8, 5), Color("b17d4d"))
			for i in 3:
				var h := fmod(zeit * 12 + i * 7, 17)
				c.draw_circle(r + Vector2(4 + i * 2, 2 + h), 1, Color("c4a374"), true, -1.0, true)
		"vegetables":
			B.form(c, PackedVector2Array([r + Vector2(-4, 0), r + Vector2(4, 0), r + Vector2(1, 13)]), Color("b17d4d"))
			for i in 3: c.draw_line(r, r + Vector2(-5 + i * 5, -9), Color("88916b"), 1.5, true)
		"eat_soup":
			c.draw_line(r - Vector2(3, -1), r + Vector2(9, -3), B.S.UMRISS, 3.0, true)
			c.draw_line(r - Vector2(3, -1), r + Vector2(9, -3), EISEN, 1.6, true)
			B.oval(c, r + Vector2(10, -3), Vector2(3.4, 2.2), Color("b79c72"))
		"heal":
			var spitze: Vector2 = p.get("spatel", r + Vector2(-3, 10))
			c.draw_line(r + (r - spitze) * 0.5, spitze, B.S.UMRISS, 3.6, true)
			c.draw_line(r + (r - spitze) * 0.5, spitze, EISEN, 2.0, true)
		"weave":
			B.form(c, PackedVector2Array([r + Vector2(-8, 0), r + Vector2(0, -3), r + Vector2(8, 0), r + Vector2(0, 3)]), HOLZ)
			c.draw_line(l, r, Color("c4a374"), 1, true)
