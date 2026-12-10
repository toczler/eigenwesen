extends Control
## On-screen display: drives, current thought, brain view, hints. Drawn with _draw.

const C = preload("res://skripte/konst.gd")

var spiel: Node
var gehirn_sichtbar := false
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


func _draw() -> void:
	var w = spiel.wesen
	if w == null:
		return
	# --- status panel
	_box(Rect2(12, 12, 300, 232))
	draw_circle(Vector2(36, 38), 12.0, TEXT)
	draw_circle(Vector2(36, 38), 9.5, w.farbe)
	_text(Vector2(56, 44), w.name_text, 22)
	_text(Vector2(180, 44), "%s · %s" % [tr(w.lebensphase()), tr("Alter: %d min") % int(w.alter / 60.0)], 14)
	for t in C.TRIEBE:
		var y := 64.0 + t * 26.0
		_text(Vector2(24, y + 15), tr(C.TRIEB_NAMEN[t]), 15)
		var r := Rect2(132, y + 2, 164, 16)
		draw_rect(r, Color("e4ddcc"))
		draw_rect(Rect2(r.position, Vector2(r.size.x * w.triebe[t], r.size.y)), C.TRIEB_FARBEN[t])
		draw_rect(r, TEXT, false, 2.0)
	_text(Vector2(24, 210), w.gedanke, 15, TEXT, 276)
	_text(Vector2(24, 232), tr("Letzte Belohnung: %+.2f") % w.letzte_belohnung, 13, Color("6b5f74"))
	# --- hint line
	var unten := size.y - 14.0
	_text(Vector2(0, unten), tr("Linksklick: streicheln / tragen · Rechtsklick: klapsen · A/D: Kamera · Leertaste: Pause · B: Gehirn"),
		14, Color(1, 1, 1, 0.95), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if meldung_zeit > 0.0:
		_text(Vector2(0, 90), meldung, 26, Color(1, 1, 1, minf(1.0, meldung_zeit)), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if gehirn_sichtbar:
		_gehirn(w)


func _farbe_wert(v: float) -> Color:
	var g := clampf(absf(v) * 1.6, 0.0, 1.0)
	return Color("f3eee2").lerp(Color("3fa35a") if v > 0 else Color("d64c4c"), g)


func _gehirn(w) -> void:
	var x0 := size.x - 520.0
	var r := Rect2(x0, 12, 508, 420)
	_box(r)
	_text(Vector2(x0 + 16, 38), tr("Gehirn – was würde es jetzt tun?"), 18)
	var zelle := 58.0
	var ox := x0 + 100.0
	var oy := 70.0
	for a in C.AKTIONEN:
		_text(Vector2(ox + a * zelle, oy - 6), tr(C.AKT_NAMEN[a]), 10, TEXT, zelle, HORIZONTAL_ALIGNMENT_CENTER)
	for k in C.KATEGORIEN:
		_text(Vector2(x0 + 16, oy + k * zelle * 0.6 + 18), tr(C.KAT_NAMEN[k]), 14)
		for a in C.AKTIONEN:
			var v: float = w.gehirn.bewertung(w.triebe, k, a)
			var zr := Rect2(ox + a * zelle + 2, oy + k * zelle * 0.6 + 2, zelle - 4, zelle * 0.6 - 4)
			draw_rect(zr, _farbe_wert(v))
			if w.aktion == a and w.ziel_kat == k:
				draw_rect(zr.grow(2), TEXT, false, 3.0)
	# per-drive weight grids
	var my := oy + C.KATEGORIEN * zelle * 0.6 + 34.0
	_text(Vector2(x0 + 16, my - 10), tr("Gewichte je Trieb (Zeile = Gegenstand, Spalte = Handlung)"), 13)
	var mz := 14.0
	for t in C.TRIEBE:
		var mx := x0 + 18.0 + t * 98.0
		_text(Vector2(mx, my + 12), tr(C.TRIEB_NAMEN[t]), 12, C.TRIEB_FARBEN[t].darkened(0.3))
		for k in C.KATEGORIEN:
			for a in C.AKTIONEN:
				draw_rect(Rect2(mx + a * mz, my + 20 + k * mz, mz - 1, mz - 1), _farbe_wert(w.gehirn.gewicht(t, k, a)))
