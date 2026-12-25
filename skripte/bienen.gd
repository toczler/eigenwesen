extends Node2D
## Two straw skeps and their bees (25.12.2026). By day, in dry and mild weather, the bees fly to
## bushes, fruit trees and meadow flowers. A visited bush ripens its berries a little sooner, and
## the nectar slowly becomes honeycombs. Four bees carry a finished comb to a hungry creature
## outdoors, or to the doorstep of the house. Honey is food with a comforting effect.
## The bees use their own random numbers, so they never shift those of the rest of the world.

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")
const Tageslicht = preload("res://skripte/tageslicht.gd")

const ORTE: Array[float] = [-770.0, 2370.0]
const BIENEN := 7  # foragers of each skep
const TEMPO := 75.0
const WABE := 60  # loads of nectar for one comb
const WABEN_MAX := 3
const HONIG_LIEGT := 3  # no more deliveries while this many combs lie about
const REICHWEITE := 560.0
const BOTE_REICHWEITE := 1200.0

enum {KORB, HIN, BLUETE, HEIM}

var spiel: Node
var rng := RandomNumberGenerator.new()
var stoecke: Array = []  # {x, nektar, waben, warten, bienen, knoten, bote}
var _uhr := 0.0  # smooth drawing clock, stands still during a pause
var _blumen: Array = []
var gesehen: PackedVector2Array = []  # where bees were drawn last, for pointing at them


func _ready() -> void:
	z_index = 8


func neu(saat: int) -> void:
	rng.seed = saat + 4711
	for s in stoecke: s.knoten.queue_free()
	stoecke.clear()
	for x in ORTE:
		var k := Node2D.new()
		k.position = Vector2(x, spiel.welt.boden_y(x))
		var s := {"x": x, "nektar": 0, "waben": 0, "warten": 30.0, "bienen": [], "knoten": k, "bote": {}}
		k.draw.connect(_korb_zeichnen.bind(s))
		spiel.pflanzen_knoten.add_child(k)
		for i in BIENEN:
			s.bienen.append({"art": KORB, "t": 0.0, "dauer": rng.randf_range(1.0, 20.0), "von": Vector2.ZERO, "nach": Vector2.ZERO, "busch": null, "nr": i + stoecke.size() * 20})
		stoecke.append(s)


func tor(s: Dictionary) -> Vector2:
	return s.knoten.position + Vector2(9, -27)


## 0..1: how busy the bees are. Night, rain and frost keep them at home.
func flugwetter() -> float:
	return clampf(1.0 - Tageslicht.nacht(spiel.zeit) * 2.5, 0.0, 1.0) * (1.0 if spiel.kaelte < 0.15 else 0.0) * (1.0 if spiel.wetter == null or spiel.wetter.staerke() < 0.1 else 0.0)


func frei(x: float, abstand: float) -> bool:
	for ort in ORTE:
		if absf(x - ort) < abstand: return false
	return true


func sim(dt: float) -> void:
	var wetter := flugwetter()
	for s in stoecke:
		for b in s.bienen:
			b.t += dt
			if b.t >= b.dauer: _weiter(s, b, wetter)
		_bote(s, dt, wetter)


func _weiter(s: Dictionary, b: Dictionary, wetter: float) -> void:
	b.t = 0.0
	match b.art:
		KORB:
			if rng.randf() >= wetter:
				b.dauer = rng.randf_range(4.0, 12.0)
				return
			_blume_waehlen(s, b)
			_fliege(b, tor(s), b.nach, HIN)
		HIN:
			b.art = BLUETE
			b.dauer = rng.randf_range(3.0, 7.0)
		BLUETE:
			if is_instance_valid(b.busch) and b.busch.reif(): b.busch.frucht_timer = minf(b.busch.frucht_timer + 4.0, b.busch.naechste)
			b.busch = null
			_fliege(b, b.nach, tor(s), HEIM)
		HEIM:
			b.art = KORB
			b.dauer = rng.randf_range(6.0, 16.0)
			if s.waben >= WABEN_MAX: return
			s.nektar += 1
			if s.nektar >= WABE:
				s.nektar = 0
				s.waben += 1
				s.knoten.queue_redraw()


func _fliege(b: Dictionary, von: Vector2, nach: Vector2, art: int) -> void:
	b.art = art
	b.von = von
	b.nach = nach
	b.dauer = maxf(0.6, von.distance_to(nach) / TEMPO)


func _blume_waehlen(s: Dictionary, b: Dictionary) -> void:
	b.busch = null
	var buesche: Array = spiel.pflanzen.filter(func(p): return p.reif() and absf(p.position.x - s.x) < REICHWEITE)
	var blumen: Array = _blumen_bei(s.x)
	if not buesche.is_empty() and (blumen.is_empty() or rng.randf() < 0.4):
		b.busch = buesche[rng.randi() % buesche.size()]
		b.nach = b.busch.position + Vector2(rng.randf_range(-16, 16), rng.randf_range(-40, -18))
	elif not blumen.is_empty():
		b.nach = blumen[rng.randi() % blumen.size()] + Vector2(0, -3)
	else:  # nothing in flower: a short look around
		b.nach = tor(s) + Vector2(rng.randf_range(-90, 90), rng.randf_range(-50, -10))


func _blumen_bei(x: float) -> Array:
	if _blumen.is_empty():
		_blumen = spiel.welt.wiesenblumen()
		for w in spiel.welt.FRUCHTWURZELN: _blumen.append(Vector2(w + 12.0, spiel.welt.boden_y(w) - 62.0))
	return _blumen.filter(func(p): return absf(p.x - x) < REICHWEITE)


# ---------------------------------------------------------------- delivery

func _honig_liegt() -> int:
	var n := 0
	for o in spiel.objekte:
		if o.daten.has("honig"): n += 1
	return n


## Outdoors on firm ground; the bees do not fly through the house or drop honey into the water.
func _erreichbar(w: Node2D) -> bool:
	var x: float = w.position.x
	return not w.tot and w.ebene == 0 and not w.schwebt and spiel.welt.landeplatz(x)


## The hungriest creature within reach, or null.
func _empfaenger(s: Dictionary) -> Node2D:
	var wer: Node2D = null
	var hunger := 0.35
	for w in spiel.alle_wesen:
		if absf(w.position.x - s.x) < BOTE_REICHWEITE and w.triebe[C.HUNGER] > hunger and _erreichbar(w):
			hunger = w.triebe[C.HUNGER]
			wer = w
	return wer


func _bote(s: Dictionary, dt: float, wetter: float) -> void:
	var bote: Dictionary = s.bote
	if bote.is_empty():
		if s.waben <= 0 or wetter < 0.5: return
		s.warten -= dt
		if s.warten > 0.0 or fmod(s.warten, 2.0) < -dt: return  # look for someone every two seconds
		if _honig_liegt() >= HONIG_LIEGT: return
		var wer := _empfaenger(s)
		if wer != null or s.warten < -60.0: liefern(s, wer)
		return
	bote.t += dt
	if bote.heim:
		if bote.t >= bote.dauer: s.bote = {}
		return
	var o = bote.wabe
	if not is_instance_valid(o) or o.is_queued_for_deletion():
		s.bote = {}
		return
	if is_instance_valid(bote.wer) and _erreichbar(bote.wer):
		var x: float = bote.wer.position.x + bote.wer.blick * 40.0
		if spiel.welt.landeplatz(x): bote.nach = Vector2(x, spiel.welt.boden_y(x) - 14.0)
	o.position = bote_ort(bote, bote.t)
	if bote.t < bote.dauer: return
	o.getragen = false
	o.geschw = Vector2.ZERO
	if is_instance_valid(bote.wer) and not bote.wer.tot and absf(bote.wer.position.x - o.position.x) < 120.0:
		bote.wer._effekt("herz")
	s.bote = {"wabe": null, "wer": null, "von": o.position + Vector2(0, -12), "nach": tor(s), "t": 0.0, "dauer": bote.dauer * 0.7, "heim": true}


## Send one comb on its way; without a recipient it goes to the nearer doorstep of the house.
func liefern(s: Dictionary, wer: Node2D) -> void:
	s.waben -= 1
	s.warten = 45.0
	s.knoten.queue_redraw()
	var x: float = wer.position.x if wer != null else (spiel.welt.HAUS_A - 55.0 if s.x < spiel.welt.HAUS_A else spiel.welt.HAUS_B + 32.0)
	var o: Node2D = spiel._objekt(C.K_FRUCHT, tor(s))
	o.daten = {"honig": true}
	o.getragen = true
	var nach := Vector2(x, spiel.welt.boden_y(x) - 14.0)
	s.bote = {"wabe": o, "wer": wer, "von": tor(s), "nach": nach, "t": 0.0, "dauer": maxf(2.0, tor(s).distance_to(nach) / (TEMPO * 0.9)), "heim": false}
	if wer != null: spiel.hud.zeige(tr("Die Bienen bringen %s Honig") % wer.name_text)


func bote_ort(bote: Dictionary, t: float) -> Vector2:
	var u := clampf(t / bote.dauer, 0.0, 1.0)
	var p: Vector2 = bote.von.lerp(bote.nach, smoothstep(0.0, 1.0, u))
	return p + Vector2(0, -minf(70.0, bote.von.distance_to(bote.nach) * 0.25) * sin(PI * u))


## A click on a skep: send honey to the selected creature, or tell how far the comb is.
func beruehren(p: Vector2) -> String:
	for s in stoecke:
		if not Rect2(s.x - 24, s.knoten.position.y - 56, 48, 58).has_point(p): continue
		if s.waben <= 0: return tr("Bienenkorb: Die nächste Wabe ist zu %d %% gefüllt") % int(100.0 * s.nektar / WABE)
		if flugwetter() < 0.5: return tr("Die Bienen bleiben im Korb: zu dunkel, zu nass oder zu kalt")
		if not s.bote.is_empty(): return tr("Die Bienen sind schon unterwegs")
		var wer = spiel.auswahl
		if not is_instance_valid(wer) or not _erreichbar(wer): wer = null
		liefern(s, wer)
		return tr("Die Bienen bringen %s Honig") % wer.name_text if wer else tr("Die Bienen bringen Honig zur Haustür")
	return ""


# ---------------------------------------------------------------- saving

func speichern() -> Array:
	return stoecke.map(func(s): return [s.nektar, s.waben, s.warten])


func laden(d: Array) -> void:
	for i in mini(d.size(), stoecke.size()):
		stoecke[i].nektar = d[i][0]
		stoecke[i].waben = d[i][1]
		stoecke[i].warten = d[i][2]
		stoecke[i].knoten.queue_redraw()


# ---------------------------------------------------------------- drawing

func _process(delta: float) -> void:
	if not spiel.pause: _uhr += delta
	queue_redraw()


## Index into C.SCHAU of what is at p (bee, skep), -1 for neither.
func bei(p: Vector2) -> int:
	for b in gesehen:
		if b.distance_to(p) < 13.0: return 4
	for s in stoecke:
		if p.distance_to(s.knoten.position + Vector2(0, -26)) < 28.0: return 5
	return -1


func _draw() -> void:
	gesehen.clear()
	var sicht: Rect2 = (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(20.0)
	var rest: float = spiel.rest
	for s in stoecke:
		for b in s.bienen:
			if b.art == KORB: continue
			var u: float = clampf((b.t + rest) / b.dauer, 0.0, 1.0)
			var ziel: Vector2 = b.nach
			var p: Vector2 = ziel
			var blick := signf(b.nach.x - b.von.x)
			if b.art == BLUETE:
				p += Vector2(sin(_uhr * 0.9 + b.nr) * 4.0, absf(sin(_uhr * 1.7 + b.nr)) * -3.0)
			else:
				p = b.von.lerp(ziel, smoothstep(0.0, 1.0, u))
				p += Vector2(sin(_uhr * 3.1 + b.nr) * 5.0, sin(_uhr * 4.3 + b.nr * 2.0) * 6.0 - 26.0 * sin(PI * u)) * minf(1.0, minf(u, 1.0 - u) * 8.0)
			if sicht.has_point(p): biene(p, blick, _uhr + b.nr)
		var bote: Dictionary = s.bote
		if bote.is_empty(): continue
		var m := bote_ort(bote, bote.t + rest)
		if not sicht.has_point(m): continue
		var richtung := signf(bote.nach.x - bote.von.x)
		for i in 4:
			var q := m + Vector2((i - 1.5) * 9.0, -17.0 - (i % 2) * 5.0 + sin(_uhr * 5.0 + i * 1.7) * 1.8)
			if not bote.heim: draw_line(q + Vector2(0, 2), m + Vector2((i - 1.5) * 4.5, -5), Color(S.UMRISS, 0.6), 0.7, true)
			biene(q, richtung, _uhr + i * 0.3)


## One bee, about nine units long: striped body, dark head, two veiled wings.
func biene(p: Vector2, blick: float, t: float) -> void:
	gesehen.append(p)
	var s := Vector2(blick if blick != 0.0 else 1.0, 1.0)
	var schlag := 0.55 + 0.45 * sin(t * 46.0)
	for w in 2:
		var spitze := p + Vector2(-2.5 - w * 2.2, -5.5 * schlag - 1.5) * s
		draw_line(p + Vector2(0.4 - w, -1.5) * s, spitze, Color(0.99, 0.97, 0.90, 0.85), 2.6, true)
		draw_line(p + Vector2(0.4 - w, -1.5) * s, spitze, Color(S.UMRISS, 0.35), 0.6, true)
	draw_line(p + Vector2(-3.4, 0.5) * s, p + Vector2(2.0, 0) * s, S.UMRISS, 5.0, true)
	draw_line(p + Vector2(-3.0, 0.5) * s, p + Vector2(1.6, 0) * s, Color("d9a13e"), 3.8, true)
	draw_line(p + Vector2(-0.4, -1.8) * s, p + Vector2(-0.6, 2.1) * s, S.UMRISS, 1.0, true)
	draw_line(p + Vector2(-2.6, -1.5) * s, p + Vector2(-2.7, 2.2) * s, S.UMRISS, 1.0, true)
	draw_circle(p + Vector2(3.0, 0) * s, 1.7, S.UMRISS, true, -1.0, true)


## A straw skep on a small bench; finished combs lie ready beside it.
func _korb_zeichnen(s: Dictionary) -> void:
	var k: Node2D = s.knoten
	# legs reach into the sloping turf on both sides
	for x in [-19.0, 17.0]:
		var tief: float = spiel.welt.boden_y(s.x + x) - k.position.y + 4.0
		S.form(k, PackedVector2Array([Vector2(x - 2.2, -16), Vector2(x + 2.2, -16), Vector2(x + 3.0, tief), Vector2(x - 3.0, tief)]), S.HOLZ_DUNKEL)
	k.draw_line(Vector2(-18, -6), Vector2(17, -6), S.UMRISS, 3.0, true)
	k.draw_line(Vector2(-18, -6), Vector2(17, -6), S.HOLZ, 1.6, true)
	S.form(k, S.quader(Rect2(-25, -19, 50, 5)), S.HOLZ)
	var stroh := Color("c9a765")
	var kuppel := PackedVector2Array()
	for i in 25:
		var a := PI + PI * i / 24.0
		kuppel.append(Vector2(cos(a) * 18.0 * (1.0 + 0.07 * sin(-a * 2.0) * signf(cos(a))) - 1.0, -19.0 + sin(a) * 33.0))
	S.lasur(k, kuppel, stroh)
	var naht := PackedVector2Array()
	for i in 6:  # coiled straw ropes, bound with short slanting stitches
		var y := -24.0 - i * 5.0
		var b := 18.0 * sqrt(maxf(0.0, 1.0 - pow((y + 19.0) / 33.0, 2.0)))
		k.draw_polyline(S.kurve(PackedVector2Array([Vector2(-b - 1, y), Vector2(-1, y + 2.2), Vector2(b - 1, y)]), 2), Color(S.UMRISS, 0.55), 0.9, true)
		var x := -b + 3.0
		while x < b - 3.0:
			naht.append_array([Vector2(x, y + 1.5), Vector2(x + 1.6, y + 5.0)])
			x += 4.6
	k.draw_multiline(naht, Color(S.UMRISS, 0.32), 0.7, true)
	k.draw_polyline(S.kurve(PackedVector2Array([Vector2(-13, -26), Vector2(-11, -38), Vector2(-5, -47)]), 2), Color(1.0, 0.95, 0.78, 0.45), 2.2, true)
	S.feder(k, kuppel, S.UMRISS, 1.2, true)
	S.form(k, S.bogen(Vector2(9, -19), 9, 9), Color("4a372b"))
	k.draw_line(Vector2(-1, -52), Vector2(-1, -57), S.UMRISS, 3.2, true)
	k.draw_line(Vector2(-1, -52), Vector2(-1, -57), stroh, 1.8, true)
	for i in s.waben: wabe(k, Vector2(-19 + i * 3.0, -24 - i * 4.5), 0.55)


## A piece of honeycomb with a few glistening cells and a drop at its lower edge.
static func wabe(ci: CanvasItem, p := Vector2.ZERO, g := 1.0) -> void:
	var rand := PackedVector2Array()
	for v in [Vector2(-10, -3), Vector2(-6, -9), Vector2(1, -8), Vector2(5, -10), Vector2(11, -4), Vector2(10, 4), Vector2(5, 9), Vector2(-2, 8), Vector2(-7, 9), Vector2(-11, 3)]: rand.append(p + v * g)
	S.form(ci, rand, Color("d39a3c"), 1.3 * g)
	for zeile in 3:
		for spalte in 3:
			var m := p + Vector2((spalte - 1) * 6.0 + (zeile % 2) * 3.0 - 1.5, (zeile - 1) * 5.2) * g
			var zelle := PackedVector2Array()
			for i in 6: zelle.append(m + Vector2.from_angle(TAU * i / 6.0 + PI / 6.0) * 2.7 * g)
			ci.draw_colored_polygon(zelle, Color("a8682b") if (zeile + spalte) % 3 else Color("efc45f"))
			zelle.append(zelle[0])
			ci.draw_polyline(zelle, Color("7d4f26"), 0.7 * g, true)
	ci.draw_line(p + Vector2(4, 8) * g, p + Vector2(4, 11) * g, Color("e3ac45"), 2.4 * g, true)
