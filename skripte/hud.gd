extends Control
## On-screen display: drives, current thought, brain view, hints. Drawn with _draw.

const C = preload("res://skripte/konst.gd")

var spiel: Node
var gehirn_sichtbar := false
var stammbaum_sichtbar := false
var meldung := ""
var meldung_zeit := 0.0

const PANEL := Color(0.98, 0.96, 0.9, 0.92)
const TEXT := Color("2a2233")


func zeige(text: String) -> void:
	meldung = text
	meldung_zeit = 2.0


func _process(delta: float) -> void:
	meldung_zeit -= delta
	queue_redraw()


func _box(r: Rect2) -> void:
	draw_rect(r, PANEL)
	draw_rect(r, TEXT, false, 3.0)


func _text(p: Vector2, s: String, groesse := 16, farbe := TEXT, breite := -1.0, ausr := HORIZONTAL_ALIGNMENT_LEFT) -> void:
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
	draw_rect(r, Color("e4ddcc"))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(wert, 0.0, 1.0), r.size.y)), farbe)
	draw_rect(r, TEXT, false, 2.0)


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
	_text(Vector2(0, unten - 24), tr("Lebend: %d · Eier: %d · Generationen: %d") % [spiel.lebende(), eier, gen], 16,
		Color(1, 1, 1, 0.95), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(0, unten), tr("Linksklick: wählen, streicheln, tragen · Rechtsklick: klapsen · Enter: sprechen · Tab: nächstes · A/D: Kamera · Leertaste: Pause · B: Gehirn · T: Stammbaum"),
		14, Color(1, 1, 1, 0.95), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if meldung_zeit > 0.0:
		_text(Vector2(0, 90), meldung, 26, Color(1, 1, 1, minf(1.0, meldung_zeit)), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if stammbaum_sichtbar:
		_stammbaum()
	var w = spiel.auswahl
	if w == null:
		if spiel.lebende() == 0 and eier == 0:
			_text(Vector2(0, 200), tr("Alle Wesen sind gestorben – lege ein neues Ei."), 22, Color.WHITE, size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	# --- status panel
	_box(Rect2(12, 12, 330, 326))
	draw_circle(Vector2(36, 38), 12.0, TEXT)
	draw_circle(Vector2(36, 38), 9.5, w.farbe)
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
	_balken(Rect2(132, gy + 2, 196, 15), w.gesundheit, Color("3fa35a") if w.gesundheit > 0.4 else Color("d64c4c"))
	var g = w.genom
	_text(Vector2(24, gy + 42), tr("Gen. %d · lebt ca. %.1f h · Stoffwechsel %.2f") % [w.generation, g.gene["lebensdauer"] / 3600.0, g.gene["stoffwechsel"]], 13, Color("6b5f74"))
	_text(Vector2(24, gy + 60), tr("Kennt %d Wörter · Gehorsam %d %%") % [w.woerter(), int(w.gehorsam * 100.0)], 13, Color("6b5f74"))
	var zeile := ""
	if w.krank > 0.0:
		zeile = tr("Erkältet (noch %d min)") % ceili(w.krank / 60.0)
	if w.schwanger >= 0.0:
		zeile += (" · " if zeile != "" else "") + tr("Trägt ein Ei (%d %%)") % int(w.schwanger / w.TRAGZEIT * 100.0)
	_text(Vector2(24, gy + 78), zeile, 13, Color("c0567f"))
	_text(Vector2(24, gy + 102), w.gedanke, 15, TEXT, 306)
	_text(Vector2(24, gy + 122), tr("Letzte Belohnung: %+.2f") % w.letzte_belohnung, 13, Color("6b5f74"))
	if gehirn_sichtbar:
		_gehirn(w)


func _farbe_wert(v: float) -> Color:
	var g := clampf(absf(v) * 1.6, 0.0, 1.0)
	return Color("f3eee2").lerp(Color("3fa35a") if v > 0 else Color("d64c4c"), g)


func _gehirn(w) -> void:
	var x0 := size.x - 560.0
	var r := Rect2(x0, 12, 548, 478)
	_box(r)
	_text(Vector2(x0 + 16, 38), tr("Gehirn – was würde es jetzt tun?"), 18)
	var zelle := 58.0
	var ox := x0 + 100.0
	var oy := 70.0
	for a in C.AKTIONEN:
		_text(Vector2(ox + a * zelle, oy - 6), tr(C.AKT_NAMEN[a]), 10, TEXT, zelle, HORIZONTAL_ALIGNMENT_CENTER)
	var zh := 26.0
	for k in C.KATEGORIEN:
		_text(Vector2(x0 + 16, oy + k * zh + 18), tr(C.KAT_NAMEN[k]), 13)
		for a in C.AKTIONEN:
			var v: float = w.gehirn.bewertung(w.triebe, k, a)
			var zr := Rect2(ox + a * zelle + 2, oy + k * zh + 2, zelle - 4, zh - 4)
			draw_rect(zr, _farbe_wert(v))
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
	var r := Rect2(size.x / 2 - 460, 370, 920, size.y - 440)
	draw_rect(r, Color(PANEL, 1.0))
	draw_rect(r, TEXT, false, 3.0)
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
			draw_line(pos[ep[0]] + Vector2(0, 14), von + Vector2(0, 22), Color("b3a99a"), 2.0)
			draw_line(pos[ep[1]] + Vector2(0, 14), von + Vector2(0, 22), Color("b3a99a"), 2.0)
		draw_line(von + Vector2(0, 22), pos[e["id"]] - Vector2(0, 14), Color("b3a99a"), 2.0)
	for e in baum:
		if not pos.has(e["id"]):
			continue
		var p: Vector2 = pos[e["id"]]
		var tot: bool = e["gestorben"] >= 0.0
		var f: Color = e["farbe"]
		if tot:
			f = f.lerp(Color("b8b0a8"), 0.6)
		draw_circle(p, 14.0, TEXT)
		draw_circle(p, 11.5, f)
		if spiel.auswahl and spiel.auswahl.id == e["id"]:
			draw_arc(p, 18.0, 0, TAU, 24, TEXT, 2.5)
		_geschlecht(p + Vector2(20, -6), e["weiblich"], Color("6b5f74"))
		_text(p + Vector2(-50, 30), e["name"], 13, TEXT if not tot else Color("8a8178"), 100, HORIZONTAL_ALIGNMENT_CENTER)
		if tot:
			draw_line(p + Vector2(-20, -22), p + Vector2(-20, -8), Color("8a8178"), 2.0)
			draw_line(p + Vector2(-24, -18), p + Vector2(-16, -18), Color("8a8178"), 2.0)
			_text(p + Vector2(-50, 44), tr(e["ursache"]), 11, Color("8a8178"), 100, HORIZONTAL_ALIGNMENT_CENTER)
