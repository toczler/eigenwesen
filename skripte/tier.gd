extends Node2D
## A burrower: a small animal of the grove. It eats fruit and berries, carries their seeds away
## (new bushes grow where it drops them), has young when well fed and dies of age or hunger.
## Creatures can play with it or cuddle it; the Grummel hunts it.
## 13.12.2026: it walks down its tunnel and sleeps curled up in the nest, digs the burrow on from
## inside (nest, store, back exit), hoards a few spare fruits and eats them when hungry, sniffs,
## rears up and scratches when idle, and moves on four legs (a bounding run when it flees).

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")

const TEMPO := 55.0
const FLUCHT := 130.0

var spiel: Node  # main.gd: objekte, entfernen(o), samen(x), tier_geboren(x), welt, rng
var alter := 0.0
var lebensdauer := 2400.0
var hunger := 0.2
var hungern := 0.0  # time spent starving
var mahlzeiten := 0
var samen := -1.0  # seconds until it drops a seed (< 0: none)
var angst := 0.0  # fleeing time left
var angst_von := 0.0
var zahm := 0.0  # being cuddled: stays put
var tot := false
var ziel: Node2D = null
var ziel_x := 0.0
var plan_zeit := 0.0
var blick := 1.0
var hupf := 0.0  # hop phase
var heim := -99999.0
var graben := false
var versteckt := false
var ruhezeit := 0.0
var farbe := Color("e8c15a")
var im_bau := 0.0  # 0 = outside, up to 1 = curled up in the nest (walk along the tunnel between)
var traegt := false  # carries a fruit to its store
var horten: Node2D = null
var geste := 0  # idle gesture: 1 sniff, 2 rear up, 3 scratch
var geste_zeit := 0.0
var lauf := 0.0  # speed of the last step, for the gait
var zufall := RandomNumberGenerator.new()  # own dice for gestures: the island's random sequence stays as it was
var _gesaet := false
var horte_pause := 0.0


func sim(dt: float) -> void:
	alter += dt
	plan_zeit += dt
	hunger = minf(1.0, hunger + dt * 0.0025)
	angst = maxf(0.0, angst - dt)
	horte_pause = maxf(0.0, horte_pause - dt)
	zahm = maxf(0.0, zahm - dt)
	if hunger >= 1.0:
		hungern += dt
	else:
		hungern = 0.0
	if alter > lebensdauer or hungern > 150.0:
		tot = true
		return
	if samen >= 0.0:
		samen -= dt
		if samen < 0.0:
			spiel.samen(position.x)
	for g in spiel.grummel:
		if not g.flieht and absf(g.position.x - position.x) < 120.0:
			erschrecken(g.position.x)
	if ziel != null and (not is_instance_valid(ziel) or ziel.getragen):
		ziel = null
	if horten != null and (not is_instance_valid(horten) or horten.getragen):
		horten = null
	if not _gesaet:
		_gesaet = true
		zufall.seed = hash(int(position.x * 10.0) + int(lebensdauer))
	graben = false
	lauf = 0.0
	if not versteckt:
		ruhezeit = minf(0, ruhezeit + dt)
	if versteckt:
		ruhezeit += dt
		im_bau = minf(1.0, im_bau + dt * 0.8)
		var h: Dictionary = spiel.welt.hoehle_bei(heim if heim > -90000 else position.x)
		if not h.is_empty():
			if traegt and im_bau >= 1.0:
				_einlagern(h)
			if im_bau >= 1.0 and float(h.get("tief", 0.0)) < 2.0:
				var alt: float = h.get("tief", 0.0)
				h["tief"] = minf(2.0, alt + dt / 100.0)  # a burrow grows over several rests
				if int(alt * 20.0) != int(h.tief * 20.0): spiel.welt.dynamik_neu()
			if hunger > 0.4 and int(h.get("vorrat", 0)) > 0:
				h["vorrat"] = int(h.vorrat) - 1
				hunger = maxf(0.0, hunger - 0.5)
				spiel.welt.dynamik_neu()
		if hunger > 0.55 or ruhezeit > 25 and angst <= 0:
			versteckt = false
			ruhezeit = -30
		else:
			return
	if im_bau > 0.0 and angst <= 0.0:  # climbing out along the tunnel
		im_bau = maxf(0.0, im_bau - dt * 1.1)
		var bau: Dictionary = spiel.welt.hoehle_bei(heim if heim > -90000 else position.x)
		if not bau.is_empty(): blick = -spiel.welt.bau_form(bau).d  # comes out facing the way it crawled
		return
	im_bau = 0.0
	if zahm > 0.0:
		hupf = 0.0
	elif angst > 0.0:
		var h: Dictionary = spiel.welt.hoehle_fuer(heim if heim > -90000 else position.x)
		if not h.is_empty() and h.bau >= 1 and absf(h.x - position.x) < 200:
			if _gehe_zu(h.x, dt, FLUCHT):
				versteckt = true
				ziel = null
		else:
			_gehe_zu(position.x + signf(position.x - angst_von + 0.01) * 100.0, dt, FLUCHT)
	elif ziel != null:
		if _gehe_zu(ziel.position.x, dt, TEMPO):
			hunger = maxf(0.0, hunger - (0.5 if ziel.daten.get("beere", false) else 0.7))
			mahlzeiten += 1
			samen = spiel.rng.randf_range(40.0, 90.0)
			spiel.entfernen(ziel)
			ziel = null
			if mahlzeiten >= 4 and alter > 600.0:
				mahlzeiten = 0
				spiel.tier_geboren(self)
	# Check the digging destination, not each point along the route (the bridge is not soil).
	elif ruhezeit >= 0 and hunger < 0.45 and spiel.welt.pflanze_erlaubt(heim if heim > -90000 else position.x):
		var h: Dictionary = spiel.welt.hoehle_fuer(heim if heim > -90000 else position.x)
		if not h.is_empty():
			heim = h.x
			if _gehe_zu(heim, dt, TEMPO):
				if h.bau < 1:
					graben = true
					hupf += dt * 12
					h.bau = minf(1, h.bau + dt / 12)
					spiel.welt.dynamik_neu()
				else:
					versteckt = true
	else:
		if hunger > 0.35:
			_futter_suchen()
			geste_zeit = 0.0
		elif traegt:
			var h: Dictionary = spiel.welt.hoehle_bei(heim)
			if h.is_empty(): traegt = false
			elif _gehe_zu(h.x, dt, TEMPO):
				versteckt = true
				ruhezeit = 18.0  # store it and come out again soon
		elif horten == null and hunger < 0.3:
			_horten_suchen()
		if horten != null and ziel == null and not traegt:
			if _gehe_zu(horten.position.x, dt, TEMPO):
				spiel.entfernen(horten)
				horten = null
				traegt = true
		elif ziel == null and not traegt:
			if geste_zeit > 0.0:
				geste_zeit -= dt
			else:
				geste = 0
				if _gehe_zu(ziel_x, dt, TEMPO * 0.6) or plan_zeit > 8.0:
					plan_zeit = 0.0
					ziel_x = clampf(position.x + spiel.rng.randf_range(-220, 220), spiel.welt.links + 20, spiel.welt.rechts - 20)
					if zufall.randf() < 0.55:
						geste = zufall.randi_range(1, 3)
						geste_zeit = zufall.randf_range(1.4, 3.2)
	position.y = spiel.welt.boden_y(position.x)


func _futter_suchen() -> void:
	var beste := 450.0
	for o in spiel.objekte:
		if spiel.zaun_dicht() and (o.position.x < spiel.ZAUN_X) != (position.x < spiel.ZAUN_X): continue
		if o.daten.has("honig"): continue  # the bees' gift is for the creatures
		if o.kat == C.K_FRUCHT and not o.getragen and o.ebene == 0 and absf(o.position.x - position.x) < beste:
			beste = absf(o.position.x - position.x)
			ziel = o


## A spare fruit near home goes into the store chamber (when the burrow has one and it is not full).
func _horten_suchen() -> void:
	var h: Dictionary = spiel.welt.hoehle_bei(heim)
	if h.is_empty() or float(h.get("tief", 0.0)) < 1.45 or int(h.get("vorrat", 0)) >= 3 or horte_pause > 0.0:
		return
	# only from plenty: never while the creatures could run short of fruit
	var frei := 0
	for o in spiel.objekte:
		if o.kat == C.K_FRUCHT and o.ebene == 0 and not o.getragen: frei += 1
	if frei < spiel.alle_wesen.size() * 2 + 3:
		horte_pause = 30.0
		return
	var beste := 260.0
	for o in spiel.objekte:
		if o.kat != C.K_FRUCHT or o.getragen or o.ebene != 0 or o.daten.has("honig"): continue
		if spiel.zaun_dicht() and (o.position.x < spiel.ZAUN_X) != (h.x < spiel.ZAUN_X): continue
		if absf(o.position.x - h.x) >= beste: continue
		if spiel.alle_wesen.any(func(w): return w.ziel == o): continue  # never take a creature's meal
		beste = absf(o.position.x - h.x)
		horten = o


func _einlagern(h: Dictionary) -> void:
	traegt = false
	horte_pause = 150.0
	if float(h.get("tief", 0.0)) >= 1.45:
		h["vorrat"] = mini(int(h.get("vorrat", 0)) + 1, 4)
		spiel.welt.dynamik_neu()


func _gehe_zu(x: float, dt: float, tempo: float) -> bool:
	x = clampf(x, spiel.welt.links + 20, spiel.welt.rechts - 20)
	# 12.12.2026: an intact fence at the bridge end blocks the way in both directions
	if spiel.zaun_dicht():
		var zx: float = spiel.ZAUN_X
		if position.x < zx and x > zx - 12.0: x = zx - 12.0
		elif position.x > zx and x < zx + 12.0: x = zx + 12.0
	var dx := x - position.x
	if absf(dx) < 8.0:
		return true
	blick = signf(dx)
	lauf = tempo
	position.x += signf(dx) * minf(absf(dx), tempo * dt)
	hupf += dt * tempo / 18.0
	return false


## Something big comes too close: hop away from x.
func erschrecken(x: float) -> void:
	if zahm > 0.0:
		return
	angst = 2.5
	angst_von = x


func kuscheln() -> void:
	zahm = 1.0
	angst = 0.0


func treffer(p: Vector2) -> bool:
	return not versteckt and im_bau <= 0.0 and p.distance_to(position + Vector2(0, -10)) < 18.0


func speichern() -> Array:
	return [position.x, alter, lebensdauer, hunger, mahlzeiten, samen, heim, versteckt, ruhezeit, traegt]


func laden(d: Array) -> void:
	position.x = d[0]
	alter = d[1]
	lebensdauer = d[2]
	hunger = d[3]
	mahlzeiten = d[4]
	samen = d[5]
	if d.size() > 8:
		heim = d[6]
		versteckt = d[7]
		ruhezeit = d[8]
		im_bau = 1.0 if versteckt else 0.0
	if d.size() > 9:
		traegt = d[9]


func _process(_delta: float) -> void:
	S.neu_zeichnen(self, 260.0, true)  # 13.12.2026 frame rate: no _draw far off screen; pose at BILDTAKT


func _draw() -> void:
	var jung := clampf(alter / 300.0, 0.6, 1.0)
	var f := farbe.lerp(Color("766257"), 0.78).darkened(0.12)
	if versteckt or im_bau > 0.0:
		_im_bau_zeichnen(f, jung)
		return
	draw_colored_polygon(_oval(Vector2(0, 0), Vector2(17, 3) * jung), Color(S.UMRISS, 0.2))
	var fliehen := angst > 0.0 and lauf > TEMPO
	var schritt := 0.0 if lauf <= 0.0 and not graben else (5.5 if fliehen else 3.2)
	var phase := hupf * 2.0
	var hop := absf(sin(hupf)) * (6.5 if fliehen else (1.0 if lauf > 0.0 else 0.0))
	var streck := 1.0 + (0.09 * sin(hupf * 2.0) if fliehen else 0.03 * sin(phase))
	var winkel := 0.0
	var dreh := Vector2.ZERO  # pivot in local coordinates (feet)
	var schnuppern := 0.0
	if graben:
		winkel = 0.2
		dreh = Vector2(12, 0)
		schritt = 7.0
		phase = hupf * 3.0
	elif lauf <= 0.0 and zahm <= 0.0:
		match geste:
			1: schnuppern = 1.0
			2:
				winkel = -0.5 * clampf(geste_zeit * 2.0, 0.0, 1.0)  # sits up on its hind legs to look around
				dreh = Vector2(-13, 0)
				schnuppern = 0.6
			3:
				schritt = 2.5
				phase = alter * 22.0  # scratching with a foreleg
	var sk := Vector2(blick * jung * streck, jung / streck)
	var r := Transform2D(winkel * blick, Vector2.ZERO)
	var pos := Vector2(dreh.x * blick * jung, -hop) - r * (dreh * sk)
	draw_set_transform(pos, winkel * blick, sk)
	_koerper(f, phase, schritt, schnuppern, geste == 3 and lauf <= 0.0)
	if graben:
		draw_set_transform(Vector2.ZERO)
		for i in 4:  # soil flying back between the hind legs
			var k := fmod(hupf * 9 + i * 11, 42)
			draw_circle(Vector2(blick * (4 - k), -2 - absf(sin(hupf + i)) * 9), 1.8, Color("8b7460"), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _im_bau_zeichnen(f: Color, jung: float) -> void:
	var h: Dictionary = spiel.welt.hoehle_bei(heim if heim > -90000 else position.x)
	if h.is_empty(): return
	var form: Dictionary = spiel.welt.bau_form(h)
	var platz := float(get_instance_id() % 3 - 1) * 9.0  # several sleepers lie side by side
	if versteckt and im_bau >= 1.0 and float(form.tief) >= 0.55:
		_schlafend(form.nest + Vector2(platz, 10.0) - position, f, jung)
		return
	var weg: PackedVector2Array = form.weg
	var grabtiefe := float(form.tief)
	if grabtiefe < 0.2 and versteckt:  # nothing to crawl into yet: digs head down at the mouth
		draw_set_transform(Vector2(0, 2.0 + grabtiefe * 12.0), 0.42 * blick, Vector2(blick, 1.0) * jung)
		_koerper(f, alter * 16.0, 6.0, 0.0, false)
		draw_set_transform(Vector2.ZERO)
		return
	var bis := minf(im_bau, clampf(grabtiefe * 1.4, 0.15, 1.0))  # not deeper than dug
	var w: Array = spiel.welt.auf_weg(weg, bis)
	var v: Vector2 = w[1] if versteckt else -w[1]
	var sx := 1.0 if v.x >= 0.0 else -1.0
	# 25.12.2026: it keeps its length and only ducks into the tunnel little by little. It used to jump
	# from full size to 72 % length and 46 % height at the mouth, and back again on the way out.
	var k := smoothstep(0.0, 0.45, bis)
	var neigung := atan2(v.y * sx, v.x * sx) * k
	var ort: Vector2 = Vector2(w[0].x - position.x, (w[0].y - position.y) * k) + Vector2(0, 8.5 * jung * k).rotated(neigung)
	draw_set_transform(ort, neigung, Vector2(sx * lerpf(1.0, 0.92, k), lerpf(1.0, 0.68, k)) * jung)
	_koerper(f, alter * 9.0, 3.0, 0.0, false)
	draw_set_transform(Vector2.ZERO)


## Curled up asleep in the nest, breathing slowly.
func _schlafend(p: Vector2, f: Color, jung: float) -> void:
	var atem := 1.0 + 0.04 * sin(alter * 1.7 + get_instance_id())
	draw_set_transform(p, 0.0, Vector2(jung * (1.0 if get_instance_id() % 2 == 0 else -1.0), jung * atem))
	_form(_oval(Vector2(0, -8), Vector2(14, 8.5)), f, 2)
	draw_arc(Vector2(-1, -8), 8.0, PI * 1.05, PI * 1.85, 12, f.darkened(0.3), 1.2, true)
	draw_arc(Vector2(-3, -7), 4.5, PI * 1.1, PI * 1.9, 10, f.darkened(0.3), 1.0, true)
	_form(PackedVector2Array([Vector2(-13, -5), Vector2(-9, -2), Vector2(-4, -1), Vector2(-9, -4)]), f.darkened(0.1), 1)  # tail curled round
	_form(_oval(Vector2(10, -4), Vector2(5, 3.5)), f.darkened(0.08), 1)  # snout tucked under
	draw_circle(Vector2(14, -3.5), 1.8, S.UMRISS, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


## Body facing right, feet on y = 0. Far legs behind the body, near legs in front.
func _koerper(f: Color, phase: float, schritt: float, schnuppern: float, kratzen: bool) -> void:
	var bein := f.darkened(0.3)
	_bein(Vector2(5, -7), phase + PI, schritt, bein.darkened(0.18), 3.4, true)
	_bein(Vector2(-14, -6), phase, schritt, bein.darkened(0.18), 3.2, false)
	_form(PackedVector2Array([Vector2(-18, -9), Vector2(-26, -8), Vector2(-28, -6), Vector2(-19, -5)]), f.darkened(0.08), 1)  # short tail
	# a low, blind digging mammal: folded hide, blunt snout
	_form(PackedVector2Array([Vector2(-20, -3), Vector2(-21, -12), Vector2(-14, -23), Vector2(-3, -27), Vector2(9, -23), Vector2(16, -14), Vector2(24, -10), Vector2(23, -5), Vector2(10, -3)]), f, 2)
	_form(_oval(Vector2(-11, -10), Vector2(8, 6)), f.darkened(0.16), 1.5)
	for i in 4:
		var x := -14.0 + i * 7
		draw_line(Vector2(x, -19 - sin(i) * 4), Vector2(x - 3, -9), f.darkened(0.32), 1.3, true)
	draw_line(Vector2(14, -14), Vector2(18, -13), S.UMRISS, 1.6, true)  # eye slit
	var nase := Vector2(24.0 + sin(alter * 28.0) * schnuppern, -8.0 + cos(alter * 33.0) * schnuppern * 0.6)
	for k in [-3.5, 0.0, 3.0]:  # whiskers
		draw_line(nase + Vector2(-4, -1), nase + Vector2(5, k - 1.5), Color(S.UMRISS, 0.55), 0.5, true)
	draw_circle(nase, 2.6, S.UMRISS, true, -1.0, true)
	draw_circle(nase + Vector2(0.3, -0.5), 1.5, Color("b98276"), true, -1.0, true)
	if traegt:  # a plain pod in the mouth, like those in the store
		var schote := _oval(nase + Vector2(3.5, 3.5), Vector2(3.4, 2.8))
		draw_colored_polygon(schote, Color("8f5b43"))
		S.feder(self, schote, S.UMRISS, 0.8, true)
	_bein(Vector2(8, -7), phase + (PI * 0.5 if kratzen else 0.0), schritt, bein, 4.2, true)
	_bein(Vector2(-12, -6), phase + PI, 0.0 if kratzen else schritt, bein, 3.8, false)


## A leg from hip to foot; it swings forward and lifts off in the first half of its step.
func _bein(huefte: Vector2, phase: float, schritt: float, farbe: Color, dicke: float, vorn: bool) -> void:
	var heben := maxf(0.0, cos(phase)) * minf(schritt, 5.0) * 0.7
	var fuss := Vector2(huefte.x + (3.0 if vorn else 1.0) + sin(phase) * schritt, -heben)
	draw_line(huefte, fuss, S.UMRISS, dicke + 2.2, true)
	draw_line(huefte, fuss, farbe, dicke, true)
	if vorn:
		for i in 3:  # broad digging claws
			draw_line(fuss + Vector2(i * 2.2 - 1.0, 0.5), fuss + Vector2(i * 2.2 + 1.6, 2.0), Color("b7a58a"), 1.4, true)
	else:
		_form(_oval(fuss + Vector2(1.5, -0.3), Vector2(3.2, 1.6)), farbe, 1)


func _form(p: PackedVector2Array, f: Color, dicke := 2.5) -> void:
	S.form(self,S.weich(p) if p.size() < 24 else p,f,1.1)


func _oval(m: Vector2, r: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		p.append(m + Vector2(cos(a) * r.x, sin(a) * r.y))
	return p
