extends Control
## On-screen display: drives, current thought, brain view, hints. Drawn with _draw.

const C = preload("res://skripte/konst.gd")

var spiel: Node
var gehirn_sichtbar := false
var stammbaum_sichtbar := false
var koerper_sichtbar := false
var meldung := ""
var meldung_zeit := 0.0

const S = preload("res://skripte/stimmung.gd")
const PANEL := S.PANEL
const TEXT := S.TEXT
const GEDIMMT := S.TEXT_DUNKEL
const Genom = preload("res://skripte/genom.gd")


func zeige(text: String) -> void:
	meldung = text
	meldung_zeit = 2.0


func _process(delta: float) -> void:
	meldung_zeit -= delta
	queue_redraw()


func _box(r: Rect2) -> void:
	draw_rect(r, PANEL)
	draw_rect(r, S.PANEL_RAND, false, 2.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), S.AKZENT)


func _text(p: Vector2, s: String, groesse := 16, farbe := TEXT, breite := -1.0, ausr := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font, p, s, ausr, breite, groesse, farbe)


## Text over the game world: light with a dark outline.
func _text_umriss(p: Vector2, s: String, groesse := 16, farbe := TEXT, breite := -1.0, ausr := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(ThemeDB.fallback_font, p, s, ausr, breite, groesse, 5, Color(S.UMRISS, farbe.a))
	draw_string(ThemeDB.fallback_font, p, s, ausr, breite, groesse, farbe)


func _geschlecht(p: Vector2, weiblich: bool, farbe := TEXT) -> void:
	draw_arc(p, 6.0, 0, TAU, 16, farbe, 2.0)
	if weiblich:
		draw_line(p + Vector2(0, 6), p + Vector2(0, 14), farbe, 2.0)
		draw_line(p + Vector2(-4, 10), p + Vector2(4, 10), farbe, 2.0)
	else:
		draw_line(p + Vector2(4, -4), p + Vector2(10, -10), farbe, 2.0)
		draw_line(p + Vector2(5, -10), p + Vector2(10, -10), farbe, 2.0)
		draw_line(p + Vector2(10, -10), p + Vector2(10, -5), farbe, 2.0)


func _balken(r: Rect2, wert: float, farbe: Color) -> void:
	draw_rect(r, S.BALKEN_LEER)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(wert, 0.0, 1.0), r.size.y)), farbe)
	draw_rect(r, S.UMRISS, false, 2.0)


func _draw() -> void:
	# --- population line
	var eier := 0
	for o in spiel.objekte:
		if o.kat == C.K_EI:
			eier += 1
	var gen := 1
	for e in spiel.stammbaum:
		gen = maxi(gen, e["generation"])
	var unten := size.y - 14.0
	_text_umriss(Vector2(0, unten - 24), tr("Lebend: %d · Fruchtblasen: %d · Generationen: %d · Büsche: %d · Wühler: %d") % [
		spiel.lebende(), eier, gen, spiel.pflanzen.size(), spiel.tiere.size()], 16,
		Color(1, 1, 1, 0.95), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_text_umriss(Vector2(0, unten), tr("Klick: wählen / benutzen · Enter: sprechen · Tab: nächstes · A/D: Kamera · Leertaste: Pause · Esc: Menü"),
		14, Color(1, 1, 1, 0.95), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if meldung_zeit > 0.0:
		_text_umriss(Vector2(0, 90), meldung, 26, Color(1, 1, 1, minf(1.0, meldung_zeit)), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if spiel.hand_aktiv():
		for m in spiel.moebel:
			if m.treffer(spiel.hand_pos):
				_text_umriss(Vector2(0, size.y - 112), m.hinweis(), 15, TEXT, size.x, HORIZONTAL_ALIGNMENT_CENTER)
				break
	if stammbaum_sichtbar:
		_stammbaum()
	var w = spiel.auswahl
	if w == null:
		if spiel.lebende() == 0 and eier == 0:
			_text_umriss(Vector2(0, 200), tr("Alle Wesen sind gestorben – füge eine Fruchtblase hinzu."), 22, Color.WHITE, size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	# --- status panel
	draw_set_transform(Vector2(0, 48))
	_box(Rect2(12, 12, 330, 326))
	draw_rect(Rect2(25, 27, 22, 22), S.UMRISS)
	draw_rect(Rect2(28, 30, 16, 16), w.farbe.lerp(Color("63747a"), 0.55))
	_text(Vector2(56, 44), w.name_text, 22)
	var nb := ThemeDB.fallback_font.get_string_size(w.name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_geschlecht(Vector2(70 + nb, 36), w.weiblich())
	_text(Vector2(140, 44), "%s · %s" % [tr(w.lebensphase()), tr("Alter: %d min") % int(w.alter / 60.0)], 13, TEXT, 188, HORIZONTAL_ALIGNMENT_RIGHT)
	for t in C.TRIEBE:
		var y := 58.0 + t * 25.0
		_text(Vector2(24, y + 15), tr(C.TRIEB_NAMEN[t]), 15)
		_balken(Rect2(132, y + 2, 196, 15), w.triebe[t], C.TRIEB_FARBEN[t])
	var gy := 58.0 + C.TRIEBE * 25.0
	_text(Vector2(24, gy + 15), tr("Gesundheit"), 15)
	_balken(Rect2(132, gy + 2, 196, 15), w.gesundheit, Color("87956b") if w.gesundheit > 0.4 else Color("b26256"))
	var g = w.genom
	_text(Vector2(24, gy + 42), tr("Gen. %d · lebt ca. %.1f h · Stoffwechsel %.2f") % [w.generation, g.gene["lebensdauer"] / 3600.0, g.gene["stoffwechsel"]], 13, GEDIMMT)
	_text(Vector2(24, gy + 60), tr("Kennt %d Wörter · Gehorsam %d %%") % [w.woerter(), int(w.gehorsam * 100.0)], 13, GEDIMMT)
	var zeile := ""
	if w.krank > 0.0:
		zeile = tr("Erkältet (noch %d min)") % ceili(w.krank / 60.0)
	if w.schwanger >= 0.0:
		zeile += (" · " if zeile != "" else "") + tr("Trägt ein Junges (%d %%)") % int(w.schwanger / w.TRAGZEIT * 100.0)
	if w.stoffe[C.GIFT] > 0.3:
		zeile += (" · " if zeile != "" else "") + tr("Vergiftet")
	_text(Vector2(24, gy + 78), zeile, 13, Color("ff8fb0"))
	_text(Vector2(24, gy + 102), w.gedanke, 15, TEXT, 306)
	_text(Vector2(24, gy + 122), tr("Letzte Belohnung: %+.2f") % w.letzte_belohnung, 13, GEDIMMT)
	draw_set_transform(Vector2(0, 48))
	if gehirn_sichtbar:
		_gehirn(w)
	elif koerper_sichtbar:
		_koerper(w)


func _farbe_wert(v: float, faktor := 1.6) -> Color:
	var g := clampf(absf(v) * faktor, 0.0, 1.0)
	return S.BALKEN_LEER.lerp(Color("87956b") if v > 0 else Color("b26256"), g)


func _gehirn(w) -> void:
	var x0 := size.x - 560.0
	var r := Rect2(x0, 12, 548, 548)
	_box(r)
	_text(Vector2(x0 + 16, 38), tr("Gehirn – was würde es jetzt tun?"), 18)
	var zelle := 58.0
	var ox := x0 + 100.0
	var oy := 70.0
	for a in C.AKTIONEN:
		_text(Vector2(ox + a * zelle, oy - 6), tr(C.AKT_NAMEN[a]), 10, TEXT, zelle, HORIZONTAL_ALIGNMENT_CENTER)
	var zh := 18.0
	for k in C.KATEGORIEN:
		_text(Vector2(x0 + 16, oy + k * zh + 13), tr(C.KAT_NAMEN[k]), 11)
		for a in C.AKTIONEN:
			var v: float = w.gehirn.bewertung(w.triebe, k, a)
			var zr := Rect2(ox + a * zelle + 2, oy + k * zh + 2, zelle - 4, zh - 4)
			draw_rect(zr, _farbe_wert(v, 3.0))
			if w.aktion == a and w.ziel_kat == k:
				draw_rect(zr.grow(2), TEXT, false, 3.0)
	# per-drive weight grids
	var my := oy + C.KATEGORIEN * zh + 34.0
	_text(Vector2(x0 + 16, my - 10), tr("Gewichte je Trieb (Zeile = Gegenstand, Spalte = Handlung)"), 13)
	var mz := 10.0
	for t in C.TRIEBE:
		var mx := x0 + 18.0 + t * 88.0
		_text(Vector2(mx, my + 12), tr(C.TRIEB_NAMEN[t]), 12, C.TRIEB_FARBEN[t].darkened(0.3))
		for k in C.KATEGORIEN:
			for a in C.AKTIONEN:
				draw_rect(Rect2(mx + a * mz, my + 20 + k * mz, mz - 1, mz - 1), _farbe_wert(w.gehirn.gewicht(t, k, a)))


## Family tree: one row per generation (the last five), lines from parents to children.
func _stammbaum() -> void:
	var r := Rect2(size.x / 2 - 460, 390, 920, size.y - 494)
	draw_rect(r, Color(PANEL, 1.0))
	draw_rect(r, S.PANEL_RAND, false, 2.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), S.AKZENT)
	_text(r.position + Vector2(16, 26), tr("Stammbaum"), 18)
	var baum: Array = spiel.stammbaum
	if baum.is_empty():
		return
	var max_gen := 1
	for e in baum:
		max_gen = maxi(max_gen, e["generation"])
	var min_gen := maxi(1, max_gen - 4)
	var zeilen := {}
	for e in baum:
		if e["generation"] >= min_gen:
			if not zeilen.has(e["generation"]):
				zeilen[e["generation"]] = []
			zeilen[e["generation"]].append(e)
	var pos := {}
	var hoehe := (r.size.y - 60.0) / maxf(1.0, max_gen - min_gen + 1)
	for gen in zeilen:
		var liste: Array = zeilen[gen]
		var abstand := minf(110.0, (r.size.x - 40.0) / liste.size())
		var start := r.position.x + r.size.x / 2 - abstand * (liste.size() - 1) / 2.0
		for i in liste.size():
			pos[liste[i]["id"]] = Vector2(start + i * abstand, r.position.y + 60 + (gen - min_gen) * hoehe)
	for e in baum:
		if not pos.has(e["id"]):
			continue
		# one line from between the parents down to the child
		var ep: Array = e["eltern"].filter(func(el): return pos.has(el))
		if ep.is_empty():
			continue
		var von: Vector2 = pos[ep[0]] if ep.size() == 1 else (pos[ep[0]] + pos[ep[1]]) / 2.0
		if ep.size() == 2:
			draw_line(pos[ep[0]] + Vector2(0, 14), von + Vector2(0, 22), Color("5a4f6e"), 2.0)
			draw_line(pos[ep[1]] + Vector2(0, 14), von + Vector2(0, 22), Color("5a4f6e"), 2.0)
		draw_line(von + Vector2(0, 22), pos[e["id"]] - Vector2(0, 14), Color("5a4f6e"), 2.0)
	for e in baum:
		if not pos.has(e["id"]):
			continue
		var p: Vector2 = pos[e["id"]]
		var tot: bool = e["gestorben"] >= 0.0
		var f: Color = e["farbe"]
		if tot:
			f = f.lerp(Color("6f6680"), 0.6)
		draw_circle(p, 14.0, S.UMRISS)
		draw_circle(p, 11.5, f)
		if spiel.auswahl and spiel.auswahl.id == e["id"]:
			draw_arc(p, 18.0, 0, TAU, 24, S.AKZENT, 2.5)
		_geschlecht(p + Vector2(20, -6), e["weiblich"], GEDIMMT)
		_text(p + Vector2(-50, 30), e["name"], 13, TEXT if not tot else Color("7d7290"), 100, HORIZONTAL_ALIGNMENT_CENTER)
		if tot:
			draw_line(p + Vector2(-20, -22), p + Vector2(-20, -8), Color("7d7290"), 2.0)
			draw_line(p + Vector2(-24, -18), p + Vector2(-16, -18), Color("7d7290"), 2.0)
			_text(p + Vector2(-50, 44), tr(e["ursache"]), 11, Color("7d7290"), 100, HORIZONTAL_ALIGNMENT_CENTER)


## Body view: chemistry now and over the last minutes, the genes, and life on the islands.
func _koerper(w) -> void:
	var x0 := size.x - 560.0
	var r := Rect2(x0, 12, 548, size.y - 178.0)
	_box(r)
	_text(Vector2(x0 + 16, 38), tr("Körper – Chemie und Gene"), 18)
	# --- substances: name, value, history curve
	var y := 56.0
	var kurve := Rect2(x0 + 300, y, 232, C.STOFFE * 22.0)
	draw_rect(kurve, S.BALKEN_LEER)
	for i in C.STOFFE:
		var zy := y + i * 22.0
		_text(Vector2(x0 + 16, zy + 15), tr(C.STOFF_NAMEN[i]), 14, C.STOFF_FARBEN[i])
		_balken(Rect2(x0 + 150, zy + 4, 136, 13), w.stoffe[i], C.STOFF_FARBEN[i])
	var verlauf: Array = w.stoff_verlauf
	if verlauf.size() > 1:
		for i in C.STOFFE:
			var linie := PackedVector2Array()
			for j in verlauf.size():
				linie.append(Vector2(kurve.position.x + kurve.size.x * j / 119.0, kurve.end.y - 2 - verlauf[j][i] * (kurve.size.y - 4)))
			draw_polyline(linie, C.STOFF_FARBEN[i], 2.0)
	draw_rect(kurve, S.UMRISS, false, 2.0)
	_text(Vector2(kurve.position.x, kurve.end.y + 14), tr("letzte 4 Minuten"), 11, GEDIMMT)
	# --- genes: where each value lies in its possible range
	y = kurve.end.y + 36.0
	_text(Vector2(x0 + 16, y), tr("Gene (Strich = Mitte des Bereichs)"), 14)
	var namen: Array = Genom.GEN_NAMEN.keys()
	for i in namen.size():
		var n: String = namen[i]
		var spalte := i % 2
		var gx := x0 + 16.0 + spalte * 262.0
		var gy := y + 10.0 + int(i / 2) * 22.0
		var b: Array = Genom.BEREICH[n]
		var v: float = w.genom.gene[n]
		var anteil: float = (v - b[0]) / (b[1] - b[0])
		_text(Vector2(gx, gy + 14), tr(Genom.GEN_NAMEN[n]), 13)
		var br := Rect2(gx + 108, gy + 4, 132, 12)
		var f := Color.from_hsv(v, 0.58, 0.9) if n == "farbe" else S.AKZENT
		_balken(br, anteil, f)
		draw_line(Vector2(br.position.x + br.size.x / 2, br.position.y - 2), Vector2(br.position.x + br.size.x / 2, br.end.y + 2), TEXT, 1.5)
	# --- the islands: creatures, hoppers and bushes over time
	y += 10.0 + ceili(namen.size() / 2.0) * 22.0 + 26.0
	_text(Vector2(x0 + 16, y), tr("Insel – Bewohner in den letzten 2 Stunden"), 14)
	var g := Rect2(x0 + 16, y + 10, 516, r.end.y - y - 44)
	if g.size.y < 40:
		return
	draw_rect(g, S.BALKEN_LEER)
	var daten: Array = spiel.verlauf
	var farben := [S.AKZENT, Color("e8c15a").lightened(0.2), Color("3f9e8c").lightened(0.2)]
	var maximum := 4.0
	for e in daten:
		maximum = maxf(maximum, maxf(e[1], maxf(e[2], e[3])))
	if daten.size() > 1:
		for k in 3:
			var linie := PackedVector2Array()
			for j in daten.size():
				linie.append(Vector2(g.position.x + g.size.x * j / 239.0, g.end.y - 2 - daten[j][k + 1] / maximum * (g.size.y - 4)))
			draw_polyline(linie, farben[k], 2.0)
	draw_rect(g, S.UMRISS, false, 2.0)
	var legende := [tr("Wesen"), tr("Wühler"), tr("Büsche")]
	for k in 3:
		draw_rect(Rect2(g.position.x + 8 + k * 110, g.end.y + 8, 10, 10), farben[k])
		_text(Vector2(g.position.x + 24 + k * 110, g.end.y + 18), legende[k], 12, TEXT)
	_text(Vector2(g.end.x - 60, g.end.y + 18), "max %d" % int(maximum), 12, GEDIMMT, 60, HORIZONTAL_ALIGNMENT_RIGHT)
