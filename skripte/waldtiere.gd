extends Node2D
## Wild neighbours (25.12.2026): two squirrels in the fruit tree, an owl, a falcon and a fox.
## Squirrels are busy by day and bury seeds; the owl sleeps on an arch by day and glides at night;
## the falcon circles by day and stoops at the Grummel; the fox roams the grove from dusk to dawn
## and keeps the burrowers from overrunning it. All of them keep away from the creatures.
## They have their own random numbers and start at home again after loading.

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")
const Tageslicht = preload("res://skripte/tageslicht.gd")
const Klang = preload("res://skripte/klang.gd")

const FUCHS := Color("c0703c")
const HORN := Color("a8583a")
const EULE := Color("9c8161")
const FALKE := Color("78706c")
const HELL := Color("efe3c8")

var spiel: Node
var rng := RandomNumberGenerator.new()
const FALKENPLATZ := 3  # the falcon sleeps here, so the owl never uses it
const EULENPLAETZE: Array[int] = [0, 1, 2, 4]
var hoernchen: Array = []  # {x, h, art, t, ziel, blick, tempo, hoch}
var eule := {}
var falke := {}
var fuchs := {}
var _uhr := 0.0


func neu(saat: int) -> void:
	rng.seed = saat + 9173
	var baum: float = spiel.welt.BAUM_X
	hoernchen = []
	for i in 2:
		hoernchen.append({"x": baum + (i * 2 - 1) * 9.0, "h": 175.0, "art": "krone", "t": 4.0 + i * 9.0, "ziel": baum, "blick": 1.0, "nr": i})
	eule = {"platz": 0, "von": 0, "flug": -1.0, "dauer": 1.0, "t": 20.0, "kopf": 0.0, "ruf": 15.0}
	falke = {"x": 300.0, "ziel": 2600.0, "sitzt": 0.0, "stoss": -1.0, "opfer": null, "getroffen": null, "ort": Vector2(300, 110), "blick": 1.0, "wut": 0.0, "von": Vector2.ZERO}
	fuchs = {"x": -1815.0, "ziel": -1815.0, "art": "schlaf", "t": 0.0, "blick": 1.0, "tempo": 0.0, "beute": null, "leise": false, "gang": 0.0}


## Places where the birds perch: tops of the arches and the roof ridge.
func plaetze() -> Array:
	var w = spiel.welt
	var y: float = w.boden_y(2820)
	var ry: float = w.boden_y(3730)
	return [Vector2(2670, y - 229), Vector2(3010, y - 209), Vector2(3490, ry - 209), Vector2(3680, ry - 231), Vector2(1260, w.HAUS_Y - w.EBENEN * w.STOCK - 28.0)]


func _gestoert(x: float, weite: float) -> float:
	for w in spiel.alle_wesen:
		if not w.tot and w.ebene == 0 and absf(w.position.x - x) < weite and not (w.aktion == C.A_RUHEN and w.am_ziel): return w.position.x
	for g in spiel.grummel:
		if absf(g.position.x - x) < weite: return g.position.x
	return NAN


func sim(dt: float) -> void:
	var nacht := Tageslicht.nacht(spiel.zeit)
	for h in hoernchen: _hoernchen_sim(h, dt, nacht)
	_eule_sim(dt, nacht)
	_falke_sim(dt, nacht)
	_fuchs_sim(dt, nacht)


# ---------------------------------------------------------------- squirrels

func _hoernchen_sim(h: Dictionary, dt: float, nacht: float) -> void:
	var baum: float = spiel.welt.BAUM_X
	h.t -= dt
	match h.art:
		"krone":
			if h.t <= 0.0:
				h.t = rng.randf_range(12.0, 30.0)
				if nacht < 0.3 and spiel.kaelte < 0.3 and is_nan(_gestoert(baum, 70.0)): h.art = "runter"
		"runter":
			h.h -= dt * 70.0
			if h.h <= 0.0:
				h.h = 0.0
				h.art = "lauf"
				h.ziel = _nussplatz(baum)
		"hoch":
			h.h += dt * 85.0
			if h.h >= 175.0:
				h.h = 175.0
				h.art = "krone"
				h.t = rng.randf_range(12.0, 40.0)
		"lauf", "heim":
			var dx: float = h.ziel - h.x
			var tempo := 125.0 if h.art == "heim" else 80.0
			if absf(dx) < 3.0:
				if h.art == "heim": h.art = "hoch"
				else:
					h.art = "sitz"
					h.t = rng.randf_range(4.0, 11.0)
			else:
				h.blick = signf(dx)
				h.x += signf(dx) * minf(absf(dx), tempo * dt)
		"sitz":
			if h.t <= 0.0:
				if rng.randf() < 0.4:
					h.art = "graben"
					h.t = 2.5
				elif rng.randf() < 0.5: _heim(h, baum)
				else:
					h.art = "lauf"
					h.ziel = _nussplatz(baum)
		"graben":
			if h.t <= 0.0:
				# forgotten stores sprout: a few bushes on the home island, never a thicket
				var nah: Array = spiel.pflanzen.filter(func(p): return p.position.x > 0.0)
				if nah.size() < 2 and rng.randf() < 0.25: spiel.samen(h.x)
				h.art = "lauf"
				h.ziel = _nussplatz(baum)
	if h.art in ["lauf", "sitz", "graben"]:
		var stoerer := _gestoert(h.x, 58.0)
		if not is_nan(stoerer) or nacht > 0.4 or spiel.kaelte > 0.5: _heim(h, baum)


func _heim(h: Dictionary, baum: float) -> void:
	h.art = "heim"
	h.ziel = baum + (h.nr * 2 - 1) * 9.0


func _nussplatz(baum: float) -> float:
	return clampf(baum + rng.randf_range(60.0, 210.0) * (1.0 if rng.randf() < 0.5 else -1.0), 320.0, 725.0)


# ---------------------------------------------------------------- owl

func _eule_sim(dt: float, nacht: float) -> void:
	if eule.flug >= 0.0:
		eule.flug += dt
		if eule.flug >= eule.dauer:
			eule.flug = -1.0
			eule.t = rng.randf_range(18.0, 45.0)
		return
	eule.t -= dt
	if nacht > 0.5:
		eule.ruf -= dt
		if eule.ruf <= 0.0:
			eule.ruf = rng.randf_range(14.0, 40.0)
			Klang.ton("eule", plaetze()[eule.platz], rng.randf_range(0.94, 1.05), 0.5)
	if eule.t > 0.0: return
	eule.t = rng.randf_range(18.0, 45.0)
	eule.kopf = rng.randf_range(-1.0, 1.0)
	var ziel: int = EULENPLAETZE[rng.randi() % EULENPLAETZE.size()] if nacht > 0.6 else 0  # sleeps on the first arch by day
	if ziel == eule.platz: return
	eule.von = eule.platz
	eule.platz = ziel
	eule.flug = 0.0
	eule.dauer = maxf(2.5, plaetze()[eule.von].distance_to(plaetze()[ziel]) / 150.0)


func eule_ort() -> Vector2:
	var p := plaetze()
	if eule.flug < 0.0: return p[eule.platz]
	var u := smoothstep(0.0, 1.0, float(eule.flug) / eule.dauer)
	return p[eule.von].lerp(p[eule.platz], u) + Vector2(0, 46.0 * sin(PI * u))  # sinks, glides, rises to the perch


# ---------------------------------------------------------------- falcon

func _falke_sim(dt: float, nacht: float) -> void:
	var sitzplatz: Vector2 = plaetze()[FALKENPLATZ]
	falke.wut = maxf(0.0, falke.wut - dt)
	if falke.stoss >= 0.0:  # stoop and climb away again
		falke.stoss += dt / 2.6
		var g = falke.opfer
		if is_instance_valid(g):
			var ziel: Vector2 = g.position + Vector2(0, -70)
			falke.blick = signf(ziel.x - falke.von.x) if ziel.x != falke.von.x else 1.0
			var weg := Vector2(falke.blick * 160.0, -170.0)
			falke.ort = falke.von.lerp(ziel, smoothstep(0.0, 0.5, falke.stoss)) if falke.stoss < 0.5 else ziel + weg * smoothstep(0.5, 1.0, falke.stoss)
			if falke.stoss >= 0.5 and falke.getroffen != g:
				falke.getroffen = g  # once for each visit of the Grummel
				g.klapsen()
		if falke.stoss >= 1.0 or not is_instance_valid(g):
			falke.stoss = -1.0
			falke.opfer = null
			falke.x = falke.ort.x
		return
	if nacht > 0.35 or spiel.wetter.staerke() > 0.5: falke.ziel = sitzplatz.x
	elif falke.sitzt > 0.0: falke.sitzt -= dt
	if falke.sitzt > 0.0 or (absf(falke.x - sitzplatz.x) < 4.0 and falke.ziel == sitzplatz.x):
		falke.ort = falke.ort.move_toward(sitzplatz, dt * 110.0)
		if falke.sitzt <= 0.0 and nacht < 0.2 and spiel.wetter.staerke() < 0.1:
			falke.ziel = rng.randf_range(-1300.0, 3900.0)
		return
	for g in spiel.grummel:
		if not g.flieht and g != falke.getroffen and absf(g.position.x - falke.x) < 700.0:
			falke.opfer = g
			falke.von = falke.ort
			falke.stoss = 0.0
			Klang.ton("falke", falke.ort, 1.0, 0.6)
			return
	var dx: float = falke.ziel - falke.x
	if absf(dx) < 4.0:
		if falke.ziel == sitzplatz.x: falke.sitzt = rng.randf_range(20.0, 50.0)
		else:
			falke.ziel = sitzplatz.x if rng.randf() < 0.3 else rng.randf_range(-1300.0, 3900.0)
			if rng.randf() < 0.4: Klang.ton("falke", falke.ort, rng.randf_range(0.95, 1.08), 0.35)
		return
	falke.x += signf(dx) * minf(absf(dx), 42.0 * dt)
	var a: float = spiel.zeit * 0.55
	var kreis: Vector2 = Vector2(falke.x + cos(a) * 130.0, 118.0 + sin(a) * 26.0)
	var wl = spiel.welt
	if kreis.x > wl.HAUS_A - 140.0 and kreis.x < wl.HAUS_B + 140.0: kreis.y = minf(kreis.y, wl.HAUS_Y - wl.EBENEN * wl.STOCK - 75.0)  # over the roof
	falke.blick = -signf(sin(a)) if sin(a) != 0.0 else 1.0
	falke.ort = falke.ort.move_toward(kreis, dt * 170.0)


# ---------------------------------------------------------------- fox

func _fuchs_sim(dt: float, nacht: float) -> void:
	fuchs.t -= dt
	var munter: bool = nacht > 0.25 and spiel.kaelte < 0.9
	fuchs.tempo = 0.0
	if not munter:
		fuchs.beute = null
		if fuchs.art != "schlaf":
			fuchs.art = "lauf"
			if _fuchs_geht(-1815.0, dt, 60.0): fuchs.art = "schlaf"
		return
	if fuchs.art == "schlaf":
		fuchs.art = "sitz"
		fuchs.t = 5.0
	var stoerer := _gestoert(fuchs.x, 110.0)
	if not is_nan(stoerer):
		fuchs.beute = null
		fuchs.art = "lauf"
		fuchs.ziel = clampf(fuchs.x + (220.0 if fuchs.x > stoerer else -220.0), spiel.welt.links + 40.0, 720.0)
		fuchs.t = 6.0
		_fuchs_geht(fuchs.ziel, dt, 125.0)
		return
	var b = fuchs.beute
	if b != null:
		if not is_instance_valid(b) or b.tot or b.versteckt or fuchs.t <= 0.0:
			fuchs.beute = null
		else:
			var d := absf(b.position.x - fuchs.x)
			if d < 14.0:
				b.tot = true  # one less burrower; only while there are plenty
				fuchs.beute = null
				fuchs.art = "sitz"
				fuchs.t = 30.0
				return
			if d < (22.0 if fuchs.leise else 95.0): b.erschrecken(fuchs.x)
			_fuchs_geht(b.position.x, dt, 34.0 if d < 130.0 and b.angst <= 0.0 else 105.0)
			return
	if fuchs.art == "sitz":
		if fuchs.t > 0.0: return
		fuchs.art = "lauf"
		fuchs.t = 25.0
		fuchs.ziel = clampf(fuchs.x + rng.randf_range(-520.0, 520.0), spiel.welt.links + 40.0, 720.0)
		if spiel.tiere.size() > 6:
			var frei: Array = spiel.tiere.filter(func(t): return not t.versteckt and absf(t.position.x - fuchs.x) < 500.0)
			if not frei.is_empty():
				fuchs.beute = frei[rng.randi() % frei.size()]
				fuchs.leise = rng.randf() < 0.5
				fuchs.t = 14.0
	elif _fuchs_geht(fuchs.ziel, dt, 58.0) or fuchs.t <= 0.0:
		fuchs.art = "sitz"
		fuchs.t = rng.randf_range(4.0, 14.0)


func _fuchs_geht(x: float, dt: float, tempo: float) -> bool:
	if spiel.zaun_dicht():  # the fence at the bridge holds the fox as well
		if fuchs.x < spiel.ZAUN_X: x = minf(x, spiel.ZAUN_X - 24.0)
		else: x = maxf(x, spiel.ZAUN_X + 24.0)
	var dx: float = x - fuchs.x
	if absf(dx) < 4.0: return true
	fuchs.blick = signf(dx)
	fuchs.tempo = tempo
	fuchs.x += signf(dx) * minf(absf(dx), tempo * dt)
	fuchs.gang += dt * tempo / 11.0
	return false


## A click on an animal tells what it is up to, like a note in the field guide.
## Which animal is at p: an index into C.SCHAU, -1 for none. Used to teach its name.
func bei(p: Vector2) -> int:
	for h in hoernchen:
		if p.distance_to(Vector2(h.x, spiel.welt.boden_y(h.x) - h.h - 12.0)) < 20.0: return 1
	if p.distance_to(eule_ort() + Vector2(0, -13)) < 22.0: return 2
	if p.distance_to(falke.ort + Vector2(0, -8)) < 28.0: return 3
	if p.distance_to(Vector2(fuchs.x, spiel.welt.boden_y(fuchs.x) - 16.0)) < 30.0: return 0
	return -1


func beruehren(p: Vector2) -> String:
	for h in hoernchen:
		if h.art != "krone" and p.distance_to(Vector2(h.x, spiel.welt.boden_y(h.x) - h.h - 12.0)) < 20.0:
			return tr("Eichhörnchen: Vergessene Vorräte werden manchmal zu Beerenbüschen")
	if p.distance_to(eule_ort() + Vector2(0, -13)) < 20.0: return tr("Eule: Sie schläft am Tag und gleitet nachts lautlos umher")
	if p.distance_to(falke.ort + Vector2(0, -8)) < 26.0: return tr("Falke: Er stößt auf den Grummel herab, sobald er ihn sieht")
	if p.distance_to(Vector2(fuchs.x, spiel.welt.boden_y(fuchs.x) - 16.0)) < 28.0: return tr("Fuchs: Er streift nachts umher und jagt, wenn es zu viele Wühler gibt")
	return ""


# ---------------------------------------------------------------- drawing

func _process(delta: float) -> void:
	if not spiel.pause: _uhr += delta
	queue_redraw()


func _draw() -> void:
	if fuchs.is_empty(): return
	var sicht: Rect2 = (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(70.0)
	var nacht := Tageslicht.nacht(spiel.zeit)
	for h in hoernchen:
		var p := Vector2(h.x, spiel.welt.boden_y(h.x) - h.h)
		if sicht.has_point(p): _hoernchen_zeichnen(h, p)
	var e := eule_ort()
	if sicht.has_point(e): _eule_zeichnen(e, nacht)
	if sicht.has_point(falke.ort): _falke_zeichnen()
	var f := Vector2(fuchs.x, spiel.welt.boden_y(fuchs.x))
	if sicht.has_point(f): _fuchs_zeichnen(f)
	draw_set_transform(Vector2.ZERO)


func _f(punkte: Array, farbe: Color, breite := 1.1) -> void:
	S.form(self, S.weich(PackedVector2Array(punkte)), farbe, breite)


func _w(punkte: Array, farbe: Color) -> void:
	S.lasur(self, S.weich(PackedVector2Array(punkte)), farbe)


func _bein(von: Vector2, bis: Vector2, farbe: Color, socke: Color, dick: float) -> void:
	draw_line(von, bis, S.UMRISS, dick + 1.8, true)
	draw_line(von, bis, farbe, dick, true)
	draw_line(von.lerp(bis, 0.55), bis, socke, dick, true)
	draw_line(bis, bis + Vector2(2.4, 0), S.UMRISS, dick * 0.7, true)


func _schatten(p: Vector2, r: float) -> void:
	draw_set_transform(p, 0.0, Vector2(1.0, 0.16))
	draw_circle(Vector2.ZERO, r, Color(S.UMRISS, 0.2), true, -1.0, true)


func _hoernchen_zeichnen(h: Dictionary, p: Vector2) -> void:
	if h.art == "krone":
		# only the tail and the back show between the leaves
		draw_set_transform(p + Vector2((h.nr * 2 - 1) * 30.0, -6), 0.0, Vector2(h.nr * 2 - 1, 1))
		_hoernchen_sitz(false, 0.0)
		return
	if h.art in ["hoch", "runter"]:
		draw_set_transform(p + Vector2((h.nr * 2 - 1) * 2.0, 0), -PI / 2 if h.art == "hoch" else PI / 2, Vector2(1, 1 if (h.nr == 0) != (h.art == "hoch") else -1))
		_hoernchen_lauf(_uhr * 16.0)
		return
	_schatten(p, 11.0)
	if h.art in ["lauf", "heim"]:
		var sprung := absf(sin(_uhr * 9.0 + h.nr))
		draw_set_transform(p + Vector2(0, -sprung * 4.0), (0.5 - sprung) * 0.25 * h.blick, Vector2(h.blick, 1))
		_hoernchen_lauf(_uhr * 18.0)
	else:
		draw_set_transform(p, 0.35 * h.blick if h.art == "graben" else 0.0, Vector2(h.blick, 1))
		_hoernchen_sitz(h.art == "sitz", _uhr * (15.0 if h.art == "graben" else 9.0))


func _hoernchen_sitz(nuss: bool, t: float) -> void:
	var zuck := sin(_uhr * 2.1) * 1.2
	_f([Vector2(-4, -1), Vector2(-13, -5), Vector2(-17, -16), Vector2(-14 + zuck, -28), Vector2(-6 + zuck, -31), Vector2(-3 + zuck, -26), Vector2(-8, -20), Vector2(-7, -10), Vector2(-2, -5)], HORN.lightened(0.12))
	draw_polyline(S.kurve(PackedVector2Array([Vector2(-8, -5), Vector2(-12, -15), Vector2(-9 + zuck, -27)]), 2), HELL.lerp(HORN, 0.45), 1.6, true)
	_f([Vector2(-6, 0), Vector2(-7, -8), Vector2(-2, -15), Vector2(4, -14), Vector2(6, -6), Vector2(5, 0)], HORN)
	_w([Vector2(1, -1), Vector2(1, -8), Vector2(4, -12), Vector2(5, -6), Vector2(4, -1)], HELL)
	_kopf_hoernchen(Vector2(5, -18))
	var hand := Vector2(8.5, -12.0 + sin(t) * 0.8)
	draw_line(Vector2(2, -11), hand, S.UMRISS, 2.8, true)
	draw_line(Vector2(2, -11), hand, HORN, 1.6, true)
	if nuss: S.form(self, S.bogen(hand + Vector2(0.5, 2), 5, 5), Color("7d5a34"), 0.8)
	draw_line(Vector2(0, -0.5), Vector2(7, -0.5), S.UMRISS, 2.4, true)


func _hoernchen_lauf(t: float) -> void:
	_f([Vector2(-7, -6), Vector2(-14, -13), Vector2(-25, -15), Vector2(-31, -10), Vector2(-26, -7), Vector2(-15, -5)], HORN.lightened(0.12))
	for i in 2:
		var s := sin(t + i * PI) * 3.5
		draw_line(Vector2(-5 + i, -5), Vector2(-6 + s, 0), S.UMRISS, 2.4, true)
		draw_line(Vector2(6 + i, -5), Vector2(8 - s, 0), S.UMRISS, 2.4, true)
	_f([Vector2(-9, -4), Vector2(-8, -10), Vector2(1, -11), Vector2(9, -10), Vector2(10, -5), Vector2(0, -3)], HORN)
	draw_line(Vector2(-4, -4), Vector2(7, -4.6), HELL, 1.6, true)
	_kopf_hoernchen(Vector2(13, -11))


func _kopf_hoernchen(m: Vector2) -> void:
	for x in [-2.5, 1.0]:
		draw_line(m + Vector2(x, -3), m + Vector2(x - 1.2, -8.5), S.UMRISS, 2.6, true)
		draw_line(m + Vector2(x, -3), m + Vector2(x - 1.0, -7.5), HORN, 1.3, true)
	_f([m + Vector2(-5, 0), m + Vector2(-3, -4.5), m + Vector2(2, -4.2), m + Vector2(6.5, 0.5), m + Vector2(3, 3.5), m + Vector2(-3, 3.8)], HORN, 1.0)
	draw_circle(m + Vector2(1.2, -0.8), 1.3, S.UMRISS, true, -1.0, true)
	draw_circle(m + Vector2(1.6, -1.2), 0.45, HELL, true, -1.0, true)
	draw_circle(m + Vector2(6.0, 0.6), 0.9, S.UMRISS, true, -1.0, true)


func _eule_zeichnen(p: Vector2, nacht: float) -> void:
	if eule.flug >= 0.0:
		var blick := signf(plaetze()[eule.platz].x - plaetze()[eule.von].x)
		draw_set_transform(p + Vector2(0, -12), 0.0, Vector2(blick, 1) * 1.15)
		_flug(EULE, 0.55 + 0.45 * sin(_uhr * 5.0) if fmod(_uhr, 3.0) < 1.7 else 0.35, true)
		return
	draw_set_transform(p)
	var kopf: float = eule.kopf * 2.6
	for x in [-4.0, 3.0]: draw_line(Vector2(x - 1.5, 0), Vector2(x + 2.5, 0), Color("b98a4d"), 2.2, true)
	_f([Vector2(-8, -1), Vector2(-11, -11), Vector2(-9, -20), Vector2(0, -24), Vector2(9, -20), Vector2(11, -11), Vector2(8, -1), Vector2(0, 1)], EULE)
	_w([Vector2(-5, -2), Vector2(-6, -11), Vector2(0, -15), Vector2(6, -11), Vector2(5, -2)], EULE.lerp(HELL, 0.6))
	var federn := PackedVector2Array()
	for i in 7: federn.append_array([Vector2(-4 + (i % 3) * 4.0, -11.0 + int(i / 3) * 3.6), Vector2(-3.4 + (i % 3) * 4.0, -8.8 + int(i / 3) * 3.6)])
	draw_multiline(federn, Color(S.UMRISS, 0.6), 1.0, true)
	for s in [-1.0, 1.0]:
		_f([Vector2(s * 8.5, -18), Vector2(s * 12.5, -9), Vector2(s * 8, 1), Vector2(s * 7, -9)], EULE.darkened(0.16), 0.9)
		_f([Vector2(s * 4 + kopf, -25), Vector2(s * 9.5 + kopf, -32), Vector2(s * 9 + kopf, -23)], EULE.darkened(0.1), 0.9)
	_f([Vector2(-10 + kopf, -20), Vector2(-7 + kopf, -28), Vector2(0 + kopf, -29), Vector2(7 + kopf, -28), Vector2(10 + kopf, -20), Vector2(5 + kopf, -15), Vector2(-5 + kopf, -15)], EULE.lightened(0.06))
	var wach := nacht > 0.4 and fmod(_uhr, 5.3) > 0.18
	for s in [-1.0, 1.0]:
		var m := Vector2(s * 4.3 + kopf * 1.3, -21.5)
		draw_circle(m, 4.4, EULE.lerp(HELL, 0.75), true, -1.0, true)
		draw_arc(m, 4.4, 0, TAU, 20, Color(S.UMRISS, 0.7), 0.8, true)
		if wach:
			draw_circle(m, 2.9, Color(2.0, 1.45, 0.5), true, -1.0, true)  # shines through the night colour
			draw_circle(m, 1.6, S.UMRISS, true, -1.0, true)
		else: draw_arc(m + Vector2(0, -0.6), 2.6, 0.3, PI - 0.3, 10, S.UMRISS, 1.1, true)
	_f([Vector2(-1.5 + kopf * 1.3, -20), Vector2(1.5 + kopf * 1.3, -20), Vector2(kopf * 1.3, -16)], Color("c79a54"), 0.8)


## Bird in the air facing right; `s` is the wing beat from 1 (up) to -1 (down).
func _flug(f: Color, s: float, rund: bool) -> void:
	var b := 1.35 if rund else 1.0
	if absf(s) < 0.3: s = 0.3 if s >= 0.0 else -0.3  # wings never fold into a line
	for fern in [true, false]:
		if fern:
			_f([Vector2(8, -2), Vector2(7, -13 * s), Vector2(1, -25 * s), Vector2(-5 * b, -27 * s), Vector2(-4 * b, -12 * s), Vector2(-3, 0)], f.darkened(0.28), 0.9)
			_f([Vector2(-10, -3), Vector2(-23, -4 if not rund else -6), Vector2(-24, 3), Vector2(-10, 3)], f.darkened(0.12), 0.9)
			_f([Vector2(-13, 0), Vector2(-6, -4.5 * b), Vector2(6, -5 * b), Vector2(13, -4), Vector2(17, -1), Vector2(12, 3), Vector2(-4, 4.5)], f)
			_w([Vector2(-8, 1), Vector2(4, 0), Vector2(12, 0.5), Vector2(9, 2.6), Vector2(-4, 3.6)], HELL.lerp(f, 0.2))
		else:
			_f([Vector2(4, -2), Vector2(2, -14 * s), Vector2(-6, -28 * s), Vector2(-13 * b, -31 * s), Vector2(-10 * b, -14 * s), Vector2(-8, 0)], f.darkened(0.08))
			var kiel := PackedVector2Array()
			for i in 4: kiel.append_array([Vector2(-6 + i * 2.2, -3), Vector2(-11.0 * b + i * 3.4, -24 * s + i * 3.0 * s)])
			draw_multiline(kiel, Color(S.UMRISS, 0.4), 0.8, true)
	draw_circle(Vector2(12.5, -1.6), 1.1, S.UMRISS, true, -1.0, true)
	draw_line(Vector2(16, -0.8), Vector2(18.5, 1.0), Color("c79a54"), 2.0, true)


func _falke_zeichnen() -> void:
	var sitzplatz: Vector2 = plaetze()[FALKENPLATZ]
	if falke.stoss < 0.0 and falke.ort.distance_to(sitzplatz) < 1.0:
		draw_set_transform(sitzplatz)
		_f([Vector2(-5, -3), Vector2(-12, 8), Vector2(-7, 10), Vector2(-1, -1)], FALKE.darkened(0.2), 0.9)
		for x in [-1.0, 3.0]: draw_line(Vector2(x, -4), Vector2(x + 1, 0), Color("c79a54"), 1.8, true)
		_f([Vector2(-4, -2), Vector2(-8, -9), Vector2(-5, -18), Vector2(0, -24), Vector2(7, -22), Vector2(8, -14), Vector2(5, -4)], FALKE)
		_w([Vector2(2, -4), Vector2(1, -12), Vector2(4, -20), Vector2(7, -18), Vector2(7, -11), Vector2(4, -4)], HELL)
		var baender := PackedVector2Array()
		for i in 4: baender.append_array([Vector2(3, -15 + i * 2.8), Vector2(6, -14.4 + i * 2.8)])
		draw_multiline(baender, Color(S.UMRISS, 0.55), 0.9, true)
		_f([Vector2(-3, -20), Vector2(-1, -28), Vector2(5, -30), Vector2(10, -26), Vector2(8, -21), Vector2(2, -19)], FALKE.darkened(0.3))
		_w([Vector2(4, -21), Vector2(5, -24), Vector2(9, -24), Vector2(8, -21)], HELL)
		draw_circle(Vector2(5.6, -26), 1.3, Color("d9a441"), true, -1.0, true)
		draw_circle(Vector2(5.8, -26), 0.8, S.UMRISS, true, -1.0, true)
		draw_line(Vector2(9.5, -25.5), Vector2(12, -22.8), Color("6a5a48"), 2.0, true)
		return
	var stoss: bool = falke.stoss >= 0.0 and falke.stoss < 0.5
	draw_set_transform(falke.ort, (0.7 if stoss else 0.0) * falke.blick, Vector2(falke.blick, 1))
	_flug(FALKE, 0.28 if stoss else (0.5 + 0.12 * sin(_uhr * 1.3) if fmod(_uhr, 7.0) > 1.6 else sin(_uhr * 11.0) * 0.7), false)


func _fuchs_zeichnen(p: Vector2) -> void:
	_schatten(p, 26.0)
	var steil: float = atan2(spiel.welt.boden_y(p.x + 14.0) - spiel.welt.boden_y(p.x - 14.0), 28.0)
	var t: float = fuchs.gang
	match fuchs.art if fuchs.beute == null else "lauf":
		"schlaf":
			var atem := 1.0 + 0.03 * sin(_uhr * 1.5)
			draw_set_transform(p + Vector2(0, 1), steil, Vector2(1, atem))
			_f([Vector2(-22, -4), Vector2(-20, -13), Vector2(-8, -18), Vector2(8, -17), Vector2(20, -10), Vector2(20, -2), Vector2(0, 0)], FUCHS)
			_f([Vector2(-22, -8), Vector2(-24, -2), Vector2(-10, 1), Vector2(6, 0), Vector2(14, -4), Vector2(6, -7), Vector2(-10, -6)], FUCHS.darkened(0.07))
			_w([Vector2(3, -6), Vector2(14, -4), Vector2(6, 0), Vector2(1, -1)], HELL)
			draw_set_transform(p + Vector2(-8, 17), 0.1, Vector2(0.95, 0.95))
			_fuchs_kopf(false)
		"sitz":
			draw_set_transform(p, 0.0, Vector2(fuchs.blick, 1))
			var w := sin(_uhr * 1.1) * 2.0
			_f([Vector2(-8, -5), Vector2(-20, -8), Vector2(-33, -4 + w), Vector2(-38, -1), Vector2(-24, 1), Vector2(-8, 0)], FUCHS.darkened(0.05))
			_w([Vector2(-30, -5 + w), Vector2(-38, -1), Vector2(-28, 0)], HELL)
			_f([Vector2(-13, 0), Vector2(-15, -11), Vector2(-7, -25), Vector2(3, -33), Vector2(11, -28), Vector2(10, -12), Vector2(3, 0)], FUCHS)
			_w([Vector2(6, -10), Vector2(4, -22), Vector2(9, -28), Vector2(11, -22), Vector2(10, -12)], HELL)
			_bein(Vector2(7, -14), Vector2(8, -1), FUCHS, Color("4c3a30"), 3.6)
			_bein(Vector2(-6, -4), Vector2(1, -1), FUCHS, Color("4c3a30"), 4.0)
			draw_set_transform(p + Vector2(-13 * fuchs.blick, -11), 0.0, Vector2(fuchs.blick, 1))
			_fuchs_kopf(true)
		_:
			var schleicht: bool = fuchs.beute != null and fuchs.tempo < 50.0
			var wippe := absf(sin(t)) * (0.5 if schleicht else 1.8)
			var weite := 5.0 if schleicht else 8.0
			draw_set_transform(p + Vector2(0, 4.0 if schleicht else 0.0), steil * fuchs.blick * fuchs.blick, Vector2(fuchs.blick, 1))
			for i in 2:
				_bein(Vector2(-14, -14 - wippe), Vector2(-15 + sin(t + PI * 0.5 + i * PI) * weite, -maxf(0.0, cos(t + PI * 0.5 + i * PI)) * 4.0 - 1.0), FUCHS.darkened(0.22 if i == 0 else 0.05), Color("4c3a30"), 3.8)
				_bein(Vector2(11, -14 - wippe), Vector2(12 + sin(t + i * PI) * weite, -maxf(0.0, cos(t + i * PI)) * 4.0 - 1.0), FUCHS.darkened(0.22 if i == 0 else 0.05), Color("4c3a30"), 3.6)
			var s := sin(t * 0.5) * 2.5
			_f([Vector2(-18, -20 - wippe), Vector2(-30, -25 + s), Vector2(-46, -21 + s), Vector2(-57, -12 + s), Vector2(-50, -8 + s), Vector2(-36, -10 + s), Vector2(-19, -13 - wippe)], FUCHS.darkened(0.05))
			_w([Vector2(-46, -19 + s), Vector2(-57, -12 + s), Vector2(-50, -9 + s), Vector2(-43, -11 + s)], HELL)
			_f([Vector2(-21, -13 - wippe), Vector2(-21, -22 - wippe), Vector2(-8, -26 - wippe), Vector2(8, -25 - wippe), Vector2(18, -25 - wippe), Vector2(17, -14 - wippe), Vector2(4, -10 - wippe), Vector2(-10, -11 - wippe)], FUCHS)
			_w([Vector2(-8, -12 - wippe), Vector2(6, -11 - wippe), Vector2(17, -15 - wippe), Vector2(18, -20 - wippe), Vector2(6, -14 - wippe)], HELL)
			draw_set_transform(p + Vector2(0, -wippe + (6.0 if schleicht else 0.0)), 0.0, Vector2(fuchs.blick, 1))
			_fuchs_kopf(true)


## Head in the place it has on the walking body, around (24, -29).
func _fuchs_kopf(wach: bool) -> void:
	for o in [[Vector2(21, -34), Vector2(24, -46), Vector2(29, -34), 0.18], [Vector2(14, -33), Vector2(14, -45), Vector2(22, -36), 0.0]]:
		S.form(self, PackedVector2Array([o[0], o[1], o[2]]), FUCHS.darkened(o[3]), 1.1)
		draw_line(o[1], o[1].lerp((o[0] + o[2]) * 0.5, 0.4), Color("4c3a30"), 2.2, true)
	_f([Vector2(12, -22), Vector2(13, -32), Vector2(21, -36), Vector2(29, -32), Vector2(41, -25), Vector2(39, -22), Vector2(28, -20), Vector2(19, -18)], FUCHS)
	_w([Vector2(20, -20), Vector2(25, -26), Vector2(39, -24), Vector2(38, -22), Vector2(28, -20)], HELL)
	draw_circle(Vector2(40.4, -24.6), 1.9, S.UMRISS, true, -1.0, true)
	if wach and fmod(_uhr, 4.7) > 0.15:
		draw_circle(Vector2(27.5, -28.5), 1.9, Color("d9a441"), true, -1.0, true)
		draw_circle(Vector2(27.9, -28.5), 1.2, S.UMRISS, true, -1.0, true)
	else: draw_arc(Vector2(27.5, -29), 2.0, 0.2, PI - 0.2, 8, S.UMRISS, 1.1, true)
	draw_arc(Vector2(33, -24.4), 3.4, 0.4, 1.7, 8, Color(S.UMRISS, 0.8), 0.8, true)
