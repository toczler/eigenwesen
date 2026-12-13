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
			p.rechts = Vector2(28, -35 - (s + 1) * 7)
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
			p.links = Vector2(16, -34)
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
			p.links = Vector2(25, -41)
			p.rechts = Vector2(34 + s * 12, -22 + q * 5)
			p.beugen = 9
		"weave":
			p.links = Vector2(18, -51)
			p.rechts = Vector2(29 + s * 17, -34 + q * 2)
		"mend":
			p.links = Vector2(19, -36)
			p.rechts = Vector2(34, -44 - (s + 1) * 7)
			p.beugen = 4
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

static func zeichnen(c: CanvasItem, p: Dictionary, zeit: float) -> void:
	var l: Vector2 = p.links
	var r: Vector2 = p.rechts
	match p.id:
		"woodcut", "split":
			var richtung := (r - l).normalized()
			var kopf := r + richtung * 21
			c.draw_line(l - richtung * 9, kopf, Color("251d24"), 5)
			c.draw_line(l - richtung * 9, kopf, HOLZ, 3)
			B.axtkopf(c,kopf,richtung)
		"water":
			c.draw_polyline(PackedVector2Array([Vector2(34, -88), r, l, l + Vector2(0, 20)]), Color("b19b70"), 1.5)
		"stoke":
			c.draw_line(l, r + Vector2(6, -2), Color("392c28"), 10)
			c.draw_line(l, r + Vector2(6, -2), HOLZ, 6)
			c.draw_circle(r + Vector2(6, -2), 3, Color("c4a374"))
		"boil", "soup", "brew":
			c.draw_line(r - Vector2(3, 5), r + Vector2(4, 20), HOLZ, 3)
			if p.id == "soup": B.oval(c, r + Vector2(4, 20), Vector2(5, 3), EISEN)
			if p.id == "brew":
				for i in 3: c.draw_line(l, l + Vector2(-5 + i * 4, -12), Color("88916b"), 2)
		"filter", "drink", "tea":
			var winkel: float = p.neigung
			B.krug(c,r,winkel,HOLZ if p.id == "filter" else EISEN if p.id == "drink" else Color("967265"))
			if p.id == "filter" and winkel > 0.55:
				var mund := r + Vector2(10, -12).rotated(winkel)
				c.draw_polyline(PackedVector2Array([mund, mund + Vector2(3, 8), mund + Vector2(3, 26)]), Color("a8b8b2"), 1.5)
			if p.id == "tea":
				for i in 2: c.draw_line(r + Vector2(i * 5 - 2, -15), r + Vector2(i * 5 - 3, -22), Color(0.8, 0.75, 0.65, 0.5), 1)
		"grain", "herbs", "reeds":
			for i in 4:
				var spitze := l + Vector2(-8 + i * 5, -13 - i % 2 * 5)
				c.draw_line(l, spitze, Color("8b9268"), 1.5)
				c.draw_circle(spitze, 2, Color("c4a374") if p.id == "grain" else Color("88916b"))
			if p.id == "reeds":
				c.draw_line(r, r + Vector2(6, -7), HOLZ, 3)
				c.draw_arc(r + Vector2(5, -14), 9, -PI * 0.7, PI * 0.65, 12, EISEN, 2)
			elif p.id == "grain": c.draw_line(r, r + Vector2(11, -3), EISEN, 2)
		"mill":
			c.draw_line(r, Vector2(31, -31), HOLZ, 3)
		"knead":
			B.oval(c, (l + r) / 2 + Vector2(0, 4), Vector2(15 + sin(zeit * 5) * 3, 6), Color("c4a374"))
		"bake":
			c.draw_line(l - Vector2(5, -3), r + Vector2(7, 3), EISEN, 3)
			B.oval(c, (l + r) / 2 + Vector2(0, -3), Vector2(12, 6), Color("b17d4d"))
		"bread":
			B.oval(c, r + Vector2(2, -4), Vector2(8, 5), Color("b17d4d"))
			for i in 3:
				var h := fmod(zeit * 12 + i * 7, 17)
				c.draw_circle(r + Vector2(4 + i * 2, 2 + h), 1, Color("c4a374"))
		"vegetables":
			B.form(c, PackedVector2Array([r + Vector2(-4, 0), r + Vector2(4, 0), r + Vector2(1, 13)]), Color("b17d4d"))
			for i in 3: c.draw_line(r, r + Vector2(-5 + i * 5, -9), Color("88916b"), 1.5)
		"eat_soup":
			B.oval(c, l + Vector2(0, -2), Vector2(12, 5), Color("967265"))
			c.draw_line(r, r + Vector2(9, -3), EISEN, 2)
			B.oval(c, r + Vector2(10, -3), Vector2(3, 2), Color("b79c72"))
		"salve":
			B.oval(c, l + Vector2(0, 4), Vector2(10, 5), EISEN.darkened(0.3))
			c.draw_line(r - Vector2(0, 10), r + Vector2(0, 7), EISEN, 5)
		"heal":
			c.draw_line(l + Vector2(-7, -2), l + Vector2(1, 0), Color("9da482"), 3)
		"weave":
			B.form(c, PackedVector2Array([r + Vector2(-8, 0), r + Vector2(0, -3), r + Vector2(8, 0), r + Vector2(0, 3)]), HOLZ)
			c.draw_line(l, r, Color("c4a374"), 1)
		"mend":
			c.draw_rect(Rect2(l - Vector2(7, 3), Vector2(17, 12)), Color("926866"))
			c.draw_polyline(PackedVector2Array([l, (l + r) / 2 + Vector2(8, 4), r]), Color("c4a374"), 1)
			c.draw_line(r, r + Vector2(-2, 8), EISEN, 1.5)
		"drum":
			for hand in [l, r]:
				if hand.y > -32:
					c.draw_arc(hand + Vector2(0, 4), 8, PI, TAU, 10, Color("c4a374"), 1)
