extends Node2D
## The Grummel: a crooked scavenger that comes out of the cave, steals fruit, hits creatures and
## spreads the sniffles. It does not learn. Three slaps from the player chase it away.

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")
const Ausdruck = preload("res://skripte/ausdruck.gd")

const TEMPO := 85.0
const BLEIBT := 600.0  # game seconds until it goes home by itself

var spiel: Node
var rng := RandomNumberGenerator.new()
var zeit := 0.0
var schlaege := 0
var flieht := false
var ziel: Node2D = null
var ziel_x := 0.0
var plan := "umher"  # umher, frucht, aergern, jagen
var plan_zeit := 0.0
var blick := -1.0
var schritt := 0.0
var wut := 0.0  # shows teeth after hitting / being slapped
var ruhe := 0.0  # after a hit it leaves the creatures alone for a while
var fresszeit := 0.0
var beute_farbe := Color("766257")
var satt := 0.0  # after eating it leaves the fruit alone for a while
var effekte: Array = []
var weg := false  # reached the cave while fleeing: main removes it
var sprechblase := ""
var sprech_zeit := 0.0
var laut_pause := 0.0


func sim(dt: float) -> void:
	zeit += dt
	fresszeit = maxf(0, fresszeit - dt)
	plan_zeit += dt
	wut = move_toward(wut, 0.0, dt * 0.5)
	ruhe = maxf(0.0, ruhe - dt)
	satt = maxf(0.0, satt - dt)
	for e in effekte:
		e[2] += dt
	effekte = effekte.filter(func(e): return e[2] < 1.5)
	if zeit > BLEIBT:
		flieht = true
	_laute(dt)
	if flieht:
		if _gehe_zu(spiel.welt.HOEHLE_X, dt, 2.0):
			weg = true
		position.y = spiel.welt.boden_y(position.x)
		return
	if fresszeit > 0:
		return
	if ziel != null and not is_instance_valid(ziel):
		ziel = null
	match plan:
		"frucht":
			if ziel == null or ziel.getragen:
				_neuer_plan()
			elif _gehe_zu(ziel.position.x, dt):
				if plan_zeit > 1.5:
					spiel.entfernen(ziel)
					_effekt("mampf")
					satt = 45.0
					_neuer_plan()
			else:
				plan_zeit = 0.0
		"jagen":
			if ziel == null or ziel.tot or ziel.versteckt or plan_zeit > 14.0:
				_neuer_plan()
			elif _gehe_zu(ziel.position.x, dt, 1.3):
				beute_farbe = ziel.farbe.lerp(Color("766257"), 0.78)
				fresszeit = 3.0
				ziel.tot = true  # prey silhouette is now held by the scavenger
				_effekt("mampf")
				satt = 60.0
				_neuer_plan()
		"aergern":
			if ziel == null or ziel.tot or plan_zeit > 15.0 or spiel.welt.im_haus(ziel.position.x) or ziel.ebene > 0:
				_neuer_plan()
			elif _gehe_zu(ziel.position.x, dt):
				ziel.geschlagen(self)
				wut = 1.0
				ruhe = 30.0
				_neuer_plan()
		_:
			if _gehe_zu(ziel_x, dt) or plan_zeit > 6.0:
				_neuer_plan()
	position.y = spiel.welt.boden_y(position.x)


func _neuer_plan() -> void:
	plan_zeit = 0.0
	ziel = null
	var r := rng.randf()
	if r < 0.2 and satt <= 0.0:
		for t in spiel.tiere:
			if not t.tot and not t.versteckt and absf(t.position.x - position.x) < 500.0:
				ziel = t
				plan = "jagen"
				return
	if r < 0.35 and satt <= 0.0:
		for o in spiel.objekte:
			if o.kat == C.K_FRUCHT and not o.getragen and o.ebene == 0 and absf(o.position.x - position.x) < 700.0:
				if ziel == null or absf(o.position.x - position.x) < absf(ziel.position.x - position.x):
					ziel = o
		if ziel:
			plan = "frucht"
			return
	if r < 0.65 and ruhe <= 0.0:
		var opfer: Array = spiel.alle_wesen.filter(func(w): return not w.tot and w.ebene == 0 and absf(w.position.x - position.x) < 600.0 and not spiel.welt.im_haus(w.position.x))
		if not opfer.is_empty():
			ziel = opfer[rng.randi() % opfer.size()]
			plan = "aergern"
			return
	plan = "umher"
	ziel_x = clampf(position.x + rng.randf_range(-350, 350), spiel.welt.links + 30, spiel.welt.rechts - 30)


func _gehe_zu(x: float, dt: float, faktor := 1.0) -> bool:
	var dx := x - position.x
	if absf(dx) < 24.0:
		return true
	blick = signf(dx)
	position.x += signf(dx) * minf(absf(dx), TEMPO * faktor * dt)
	schritt += dt * 11.0 * faktor
	return false


## The player slaps it (right click).
func klapsen() -> void:
	schlaege += 1
	wut = 1.0
	_effekt("au")
	if schlaege >= 3:
		flieht = true


## 12.12.2026: three creatures stand together against it: it runs home.
func vertreiben() -> void:
	wut = 1.0
	flieht = true
	_effekt("au")


func treffer(p: Vector2) -> bool:
	return Rect2(-52, -108, 108, 112).has_point(p - position)


func _effekt(art: String) -> void:
	effekte.append([art, Vector2(rng.randf_range(-8, 8), -113), 0.0])


## Calls do not teach words or consume the behaviour RNG; retreat overrides the pause.
func _laute(dt: float) -> void:
	sprech_zeit = maxf(0.0, sprech_zeit - dt)
	laut_pause = maxf(0.0, laut_pause - dt)
	var wort := tr(Ausdruck.grummel(plan, flieht, wut))
	if laut_pause > 0.0 and not (flieht and sprechblase != wort):
		return
	sprechblase = wort
	sprech_zeit = 3.0
	laut_pause = 16.0


func speichern() -> Dictionary:
	return {"x": position.x, "zeit": zeit, "schlaege": schlaege, "flieht": flieht, "fresszeit": fresszeit, "beute_farbe": beute_farbe}


func laden(d: Dictionary) -> void:
	position.x = d["x"]
	zeit = d["zeit"]
	schlaege = d["schlaege"]
	flieht = d["flieht"]
	fresszeit = d.get("fresszeit", 0.0)
	beute_farbe = d.get("beute_farbe", Color("766257"))


# ---------------------------------------------------------------- drawing

func _process(_delta: float) -> void:
	S.neu_zeichnen(self, 260.0, true)  # 13.12.2026 frame rate: no _draw far off screen; pose at BILDTAKT


func _oval(m: Vector2, r: Vector2, n := 32) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(m + Vector2(cos(a), sin(a)) * r)
	return p


func _form(p: PackedVector2Array, f: Color, breite := 1.5) -> void:
	S.form(self, S.weich(p) if p.size() < 24 else p, f, breite)


func _glied(a: Vector2, b: Vector2, wa: float, wb: float, f: Color) -> void:
	var n := (b - a).normalized().orthogonal()
	var m := a.lerp(b, 0.4)
	_form(PackedVector2Array([a - n * wa, m - n * wa * 1.12, b - n * wb, b + n * wb, m + n * wa * 0.9, a + n * wa]), f)
	S.lasur(self,S.weich(PackedVector2Array([a, m, b, b + n * wb, m + n * wa * 0.9, a + n * wa])), f.darkened(0.35))
	draw_polyline(S.kurve(PackedVector2Array([a - n * wa * 0.65, m - n * wa * 0.7, b - n * wb * 0.5])), f.lightened(0.2), 1.5)


func _hand(p: Vector2, f: Color, greift := false) -> void:
	for i in 4:
		var start := p + Vector2(-7 + i * 4, 1)
		var knick := p + Vector2(-10 + i * 6, 8 + i % 2 * 3)
		var ende := p + Vector2(-9 + i * 6, 13 + i % 2 * 2)
		if greift:
			ende = p + Vector2(-4 + i * 3, 5)
		draw_polyline(S.kurve(PackedVector2Array([start, knick, ende])), S.UMRISS, 4.0)
		draw_polyline(S.kurve(PackedVector2Array([start, knick, ende])), f, 2.0)
		draw_rect(Rect2(ende - Vector2.ONE, Vector2(2, 2)), Color("c4ac87"))
	_form(PackedVector2Array([p + Vector2(-8, -4), p + Vector2(-4, -9), p + Vector2(4, -8), p + Vector2(9, -3), p + Vector2(8, 4), p + Vector2(-6, 5)]), f)
	draw_line(p + Vector2(-4, -4), p + Vector2(3, -2), f.lightened(0.2), 2.0)


func _draw() -> void:
	var tritt := sin(schritt) * (5.0 if flieht else 3.8)
	var atem := sin(zeit * 2.3) * 0.8
	var haut := Color("7e6a58")
	var dunkel := Color("48393c")
	var licht := Color("baa17a")
	var narbe := Color("693b43")
	S.lasur(self,_oval(Vector2.ZERO, Vector2(45, 5)), Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2(0, -absf(tritt) * 0.2), 0.0, Vector2(blick * 1.2, 1.2))
	# Bowed legs carry a heavy torso; the long feet end in bare hooked toes.
	for i in 2:
		var x := -11.0 if i == 0 else 9.0
		var dx := tritt if i == 0 else -tritt
		var knie := Vector2(x + dx * 0.4 + (6 if i == 1 else -6), -16)
		var fuss := Vector2(x + dx, -3)
		_glied(Vector2(x, -34), knie, 7.0, 4.0, dunkel if i == 0 else haut)
		_glied(knie, fuss, 4.0, 2.5, haut)
		for j in 3:
			var p := fuss + Vector2(j * 3 - 3, 0)
			draw_line(p, p + Vector2(6 + j, 3), S.UMRISS, 3.0)
			draw_line(p, p + Vector2(6 + j, 3), haut, 1.5)
	# Collapsed, ridged shoulders and a broad abdomen make a distinct scavenger silhouette.
	_form(PackedVector2Array([Vector2(-13, -26), Vector2(-23, -35), Vector2(-31, -53), Vector2(-32, -66), Vector2(-26, -76), Vector2(-15, -83), Vector2(-5, -81), Vector2(5, -74), Vector2(12, -65), Vector2(21, -54), Vector2(25 + atem, -42), Vector2(21, -28), Vector2(7, -22)]), haut, 2.0)
	S.lasur(self,S.weich(PackedVector2Array([Vector2(-27, -65), Vector2(-18, -74), Vector2(-13, -61), Vector2(-14, -43), Vector2(-6, -29), Vector2(-17, -33), Vector2(-25, -48)])), dunkel)
	draw_polyline(S.kurve(PackedVector2Array([Vector2(-25, -72), Vector2(-16, -80), Vector2(-8, -78), Vector2(-2, -74)])), licht, 2.0)
	for i in 5:
		var p := Vector2(-24 + i * 5, -67 + i * 5)
		draw_polyline(S.kurve(PackedVector2Array([p + Vector2(-3, -3), p + Vector2(-4, 4), p + Vector2(0, 7)])), dunkel, 2.0)
		draw_line(p + Vector2(0, -2), p + Vector2(-1, 4), licht.darkened(0.15), 1.0)
	for i in 3:
		var p := Vector2(1, -48 + i * 6)
		draw_polyline(S.kurve(PackedVector2Array([p + Vector2(-5, -2), p + Vector2(3, 2), p + Vector2(12, -1)])), narbe, 2.0)
		draw_line(p + Vector2(-3, -3), p + Vector2(5, -1), licht.darkened(0.2), 1.5)
	# A sunken humanoid face and a deep jaw replace the muzzle, horns and mane.
	var kopf := Vector2(18, -59)
	_form(PackedVector2Array([Vector2(1, -73), Vector2(11, -71), kopf + Vector2(-4, -11), kopf + Vector2(-4, 1), Vector2(5, -58), Vector2(-2, -65)]), haut)
	_form(PackedVector2Array([kopf + Vector2(-8, -8), kopf + Vector2(-5, -15), kopf + Vector2(3, -14), kopf + Vector2(9, -8), kopf + Vector2(9, -3), kopf + Vector2(12, 0), kopf + Vector2(9, 3), kopf + Vector2(10, 10), kopf + Vector2(4, 15), kopf + Vector2(-4, 11), kopf + Vector2(-7, 3)]), haut.lightened(0.08))
	draw_polyline(S.kurve(PackedVector2Array([kopf + Vector2(-4, -11), kopf + Vector2(1, -12), kopf + Vector2(6, -9)])), licht, 2.0)
	draw_polyline(S.kurve(PackedVector2Array([kopf + Vector2(0, -4), kopf + Vector2(4, -5), kopf + Vector2(8, -3)])), dunkel.darkened(0.2), 3.0)
	draw_rect(Rect2(kopf + Vector2(5, -4), Vector2(2, 2)), Color("e4b575"))
	var offen := 3.0 + absf(sin(fresszeit * 13)) * 7 if fresszeit > 0 else (5.0 if wut > 0.3 else 2.0)
	_form(PackedVector2Array([kopf + Vector2(-1, 6), kopf + Vector2(9, 5), kopf + Vector2(8, 9 + offen), kopf + Vector2(1, 11 + offen), kopf + Vector2(-3, 8)]), dunkel.darkened(0.35), 1.0)
	for i in 3:
		draw_rect(Rect2(kopf + Vector2(i * 3, 6), Vector2(2, 2 + i % 2)), licht)
	# One enormous arm drags its fingers; the other guards food close to the chest.
	var hand := Vector2(-31 - tritt * 0.5, -14)
	_glied(Vector2(-20, -64), Vector2(-34, -38), 9.0, 5.0, haut)
	_glied(Vector2(-34, -38), hand, 5.0, 3.0, haut)
	_hand(hand, haut)
	var nah := Vector2(23, -28)
	var frisst := plan == "frucht" and is_instance_valid(ziel) and absf(ziel.position.x - position.x) < 30
	if fresszeit > 0:
		nah = Vector2(30, -12).lerp(kopf + Vector2(2, 14), clampf((3 - fresszeit) / 0.9, 0, 1))
	elif frisst:
		nah = kopf + Vector2(2, 16)
	elif flieht:
		nah = Vector2(30, -37)
	_glied(Vector2(13, -51), Vector2(30, -38), 6.0, 3.5, haut)
	_glied(Vector2(30, -38), nah, 3.5, 2.5, haut)
	if fresszeit > 0:
		var groesse := clampf(fresszeit / 1.6, 0.05, 1.0)
		_form(_oval(nah + Vector2(2, -4), Vector2(19, 10) * groesse), beute_farbe)
		for i in 3:
			draw_line(nah + Vector2(-8 + i * 7, 0) * groesse, nah + Vector2(-12 + i * 8, 8) * groesse, beute_farbe.darkened(0.3), 3)
	_hand(nah, haut, frisst or fresszeit > 0)
	if frisst:
		draw_rect(Rect2(kopf + Vector2(4, 10), Vector2(4, 3)), S.FRUCHT)
	draw_set_transform(Vector2.ZERO)
	if sprech_zeit > 0.0:
		_blase(Vector2(0, -116), sprechblase)
	for e in effekte:
		var p: Vector2 = e[1] + Vector2(0, -e[2] * 30.0)
		var alpha: float = 1.0 - e[2] / 1.5
		var text := tr("Khrr…") if e[0] == "au" else tr("Meins.") if e[0] == "mampf" else tr(Ausdruck.reaktion(e[0]))
		draw_string_outline(ThemeDB.fallback_font, p, text, HORIZONTAL_ALIGNMENT_CENTER, -1, 16, 3, Color(S.UMRISS, alpha))
		draw_string(ThemeDB.fallback_font, p, text, HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(S.TEXT, alpha))


func _blase(p: Vector2, text: String) -> void:
	var font := ThemeDB.fallback_font
	var b := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16
	var r := Rect2(p - Vector2(b / 2.0, 14), Vector2(b, 24))
	draw_rect(r, S.PANEL)
	draw_rect(r, Color("8b6255"), false, 1.5)
	draw_line(p + Vector2(0, 10), p + Vector2(0, 16), Color("8b6255"), 1.5)
	draw_string(font, r.position + Vector2(8, 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, S.TEXT)
