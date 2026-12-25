extends Control
## On-screen display: drives, current thought, brain view, hints. Drawn with _draw.

const C = preload("res://skripte/konst.gd")

var spiel: Node
var gehirn_sichtbar := false
var sinne_sichtbar := false  # what the local model perceives as this creature (N)
var _sinne_text: PackedStringArray = []
var _sinne_t := 0.0
var gehirn_seite := 0
var stammbaum_sichtbar := false
var familientafel: PanelContainer
var koerper_sichtbar := false
var status_flaeche: Control
var tafel_klein := false  # the creature panel folded to a strip with its name (H)
var _falten: Button
var detail_flaeche: Control
var tagesanzeige: Label
var ki_anzeige: Label  # what the local model is doing: loading, thinking, no connection
const Tageslicht = preload("res://skripte/tageslicht.gd")
const Sternkunde = preload("res://skripte/sternkunde.gd")
var meldung := ""
var meldung_zeit := 0.0

const S = preload("res://skripte/stimmung.gd")
const Klang = preload("res://skripte/klang.gd")
const PANEL := S.PANEL
const TEXT := S.TEXT
const GEDIMMT := S.TEXT_DUNKEL
const Genom = preload("res://skripte/genom.gd")


func _ready() -> void:
	status_flaeche = Control.new()
	status_flaeche.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(status_flaeche)
	status_flaeche.gui_input.connect(func(e: InputEvent):
		if tafel_klein and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: tafel_falten())
	_falten = Button.new()
	_falten.theme = spiel._thema()
	_falten.focus_mode = Control.FOCUS_NONE
	_falten.pressed.connect(tafel_falten)
	_falten.custom_minimum_size = Vector2(26, 26)
	_falten.add_theme_font_size_override("font_size", 14)
	for art in ["normal", "hover", "pressed"]:  # tighter than the big buttons
		var feld: StyleBox = _falten.theme.get_stylebox(art, "Button").duplicate()
		feld.set_content_margin_all(1)
		_falten.add_theme_stylebox_override(art, feld)
	status_flaeche.add_child(_falten)
	var cfg := ConfigFile.new()
	if spiel.speichern_an and cfg.load(Klang.EINSTELLUNGEN) == OK: tafel_klein = bool(cfg.get_value("ansicht", "tafel_klein", false))
	detail_flaeche = Control.new()
	detail_flaeche.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(detail_flaeche)
	tagesanzeige = Label.new()
	tagesanzeige.theme = spiel._thema()
	tagesanzeige.add_theme_font_size_override("font_size",14)
	var papier := StyleBoxFlat.new()
	papier.bg_color = S.PANEL
	papier.border_color = S.PANEL_RAND
	papier.set_border_width_all(1)
	papier.content_margin_left = 10
	papier.content_margin_right = 10
	tagesanzeige.add_theme_stylebox_override("normal",papier)
	tagesanzeige.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagesanzeige.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tagesanzeige.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(tagesanzeige)
	ki_anzeige = tagesanzeige.duplicate()
	add_child(ki_anzeige)


static func namenszeile(name_text: String) -> String:
	var font := S.titelschrift()
	if font.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x<=248: return name_text
	var kurz := name_text
	while kurz.length()>0 and font.get_string_size(kurz+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,22).x>248:
		kurz = kurz.left(-1)
	return kurz+"…"


func zustandszeilen(w: Node) -> Array[String]:
	var zeilen: Array[String] = []
	if w.krank>0: zeilen.append(tr("Erkältet (noch %d min)") % ceili(w.krank/60))
	if w.schwanger>=0: zeilen.append(tr("Trägt ein Junges (%d %%)") % int(w.schwanger/w.TRAGZEIT*100))
	if w.stoffe[C.GIFT]>0.3: zeilen.append(tr("Vergiftet"))
	return zeilen


func status_rechteck(w: Node) -> Rect2:
	if tafel_klein:
		var breite := S.titelschrift().get_string_size(namenszeile(w.name_text),HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
		return Rect2(12,60,breite+116,46)
	return Rect2(12,60,330,365+maxi(0,zustandszeilen(w).size()-1)*17)


## Folds the creature panel to a small strip or opens it again (H, or the button on the panel).
func tafel_falten() -> void:
	tafel_klein = not tafel_klein
	if not spiel.speichern_an: return
	var cfg := ConfigFile.new()
	cfg.load(Klang.EINSTELLUNGEN)  # keep the volumes in the same file
	cfg.set_value("ansicht", "tafel_klein", tafel_klein)
	cfg.save(Klang.EINSTELLUNGEN)


## 13.12.2026: while typing, what the word will do, and a dashed ring around the thing shown.
func _lehren() -> void:
	var y: float = size.y - 142.0 if spiel.wortleiste.visible else size.y - 110.0
	_zettel(y, spiel.lehr_hinweis(), 15)
	if spiel.lehr_ziel.is_empty():
		return
	var p: Vector2 = spiel.get_canvas_transform() * Vector2(spiel.lehr_ziel["pos"])
	var r: float = 30.0 * spiel.get_canvas_transform().get_scale().x
	var dreh := Time.get_ticks_msec() / 1000.0 * 0.8
	for i in 12:
		var a := dreh + i * TAU / 12.0
		draw_arc(p, r, a, a + TAU / 24.0, 5, S.UMRISS, 4.0, true)
		draw_arc(p, r, a, a + TAU / 24.0, 5, S.AKZENT, 2.0, true)


## The words it knows, strongest first, cut to one line.
func _wortzeile(w: Node) -> String:
	var liste: PackedStringArray = w.wortliste()
	if liste.is_empty():
		return tr("Noch keine Wörter – zeige auf etwas, Enter, Name")
	var aus := ""
	for wort in liste:
		var neu := wort if aus == "" else aus + ", " + wort
		if ThemeDB.fallback_font.get_string_size(neu + " …", HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > 300.0:
			return aus + " …"
		aus = neu
	return aus


func zeige(text: String) -> void:
	meldung = text
	meldung_zeit = 2.0


func _process(delta: float) -> void:
	if not is_instance_valid(familientafel):
		familientafel = preload("res://skripte/stammtafel.gd").new()
		add_child(familientafel)
	familientafel.position = Vector2(24,62)
	familientafel.size = Vector2(maxf(240,size.x-48),maxf(240,size.y-180))
	familientafel.visible = stammbaum_sichtbar
	if stammbaum_sichtbar: familientafel.aktualisieren(spiel)
	var w = spiel.auswahl
	status_flaeche.visible = is_instance_valid(w)
	if is_instance_valid(w):
		var r := status_rechteck(w)
		status_flaeche.position = r.position
		status_flaeche.size = r.size
		status_flaeche.tooltip_text = w.name_text
		_falten.text = "+" if tafel_klein else "–"
		_falten.tooltip_text = tr("Tafel einblenden (H)") if tafel_klein else tr("Tafel ausblenden (H)")
		_falten.size = Vector2(26, 26)
		_falten.position = Vector2(r.size.x - 34, 10)
	detail_flaeche.visible = is_instance_valid(w) and (gehirn_sichtbar or koerper_sichtbar)
	detail_flaeche.position = Vector2(size.x-560,60)
	detail_flaeche.size = Vector2(548,548 if gehirn_sichtbar else size.y-178)
	tagesanzeige.text = (tr("Pause")+" · " if spiel.pause else "")+tr(Tageslicht.phase_name(spiel.zeit))+" · "+Tageslicht.uhrzeit(spiel.zeit)
	# 25.12.2026: the label is as wide as its text, centred in its frame
	var tb := ThemeDB.fallback_font.get_string_size(tagesanzeige.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+32.0
	tagesanzeige.size = Vector2(tb,30)
	tagesanzeige.position = Vector2(maxf(870,size.x-tb-14),12)
	ki_anzeige.text = spiel.geist.anzeige() if spiel.geist else ""
	ki_anzeige.visible = ki_anzeige.text != ""
	if ki_anzeige.visible:
		var kb := ThemeDB.fallback_font.get_string_size(ki_anzeige.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+28.0
		ki_anzeige.size = Vector2(kb,30)
		var kx := tagesanzeige.position.x-kb-8
		ki_anzeige.position = Vector2(kx,12) if kx > 820.0 else Vector2(tagesanzeige.position.x+tb-kb,46)  # below the clock in small windows
		ki_anzeige.tooltip_text = spiel.geist.modell
	tagesanzeige.tooltip_text = tr("Tag %d · Ein Tag dauert 30 Spielminuten.") % (int(spiel.zeit/Tageslicht.DAUER)+1)
	meldung_zeit -= delta
	queue_redraw()


func _box(r: Rect2) -> void:
	draw_rect(r, PANEL)
	draw_rect(r, S.PANEL_RAND, false, 2.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), S.AKZENT)


func _text(p: Vector2, s: String, groesse := 16, farbe := TEXT, breite := -1.0, ausr := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(S.titelschrift() if groesse >= 18 else ThemeDB.fallback_font, p, s, ausr, breite, groesse, farbe)



## 13.12.2026: hover hints on a paper label. Dark text with a dark outline merged into one smudge
## (hard to read). Long hints shrink to fit the window.
## Several centred lines on one paper label; `grundlinie` is the baseline of the last line.
func _zettel_zeilen(grundlinie: float, zeilen: Array, alpha := 1.0) -> void:
	var f := ThemeDB.fallback_font
	var breiten := []
	var groessen := []
	var w := 0.0
	for z in zeilen:
		var g: int = z[1]
		var b := f.get_string_size(z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
		while b > size.x - 60.0 and g > 10:
			g -= 1
			b = f.get_string_size(z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
		breiten.append(b)
		groessen.append(g)
		w = maxf(w, b)
	var hoehe := 0.0
	for g in groessen: hoehe += g + 6.0
	var r := Rect2(size.x / 2.0 - w / 2.0 - 12.0, grundlinie - hoehe - 4.0, w + 24.0, hoehe + 12.0)
	draw_set_transform(Vector2.ZERO)
	if alpha < 1.0:
		draw_rect(r, Color(PANEL, PANEL.a * alpha))
		draw_rect(r, Color(S.PANEL_RAND, alpha), false, 2.0)
	else:
		_box(r)
	var y: float = grundlinie - hoehe + float(groessen[0]) + 2.0
	for i in zeilen.size():
		draw_string(f, Vector2(size.x / 2.0 - breiten[i] / 2.0, y), zeilen[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, groessen[i], Color(TEXT, alpha))
		if i + 1 < zeilen.size(): y += groessen[i + 1] + 6.0


func _zettel(grundlinie: float, s: String, groesse := 15) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x
	while w > size.x - 60.0 and groesse > 11:
		groesse -= 1
		w = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x
	var r := Rect2(size.x / 2.0 - w / 2.0 - 12.0, grundlinie - groesse - 6.0, w + 24.0, groesse + 16.0)
	_box(r)
	draw_string(f, Vector2(size.x / 2.0 - w / 2.0, grundlinie), s, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse, TEXT)


func _geschlecht(p: Vector2, weiblich: bool, farbe := TEXT) -> void:
	draw_arc(p, 6.0, 0, TAU, 16, farbe, 2.0, true)
	if weiblich:
		draw_line(p + Vector2(0, 6), p + Vector2(0, 14), farbe, 2.0, true)
		draw_line(p + Vector2(-4, 10), p + Vector2(4, 10), farbe, 2.0, true)
	else:
		draw_line(p + Vector2(4, -4), p + Vector2(10, -10), farbe, 2.0, true)
		draw_line(p + Vector2(5, -10), p + Vector2(10, -10), farbe, 2.0, true)
		draw_line(p + Vector2(10, -10), p + Vector2(10, -5), farbe, 2.0, true)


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
	# 13.12.2026: status lines on one paper label (white text with a dark outline smeared on the
	# light field-book scenery, like the hover hint before)
	_zettel_zeilen(unten, [[tr("Lebend: %d · Fruchtblasen: %d · Generationen: %d · Büsche: %d · Wühler: %d") % [
		spiel.lebende(), eier, gen, spiel.pflanzen.size(), spiel.tiere.size()], 15],
		[tr("Klick: wählen / benutzen · Enter: sprechen · Tab: nächstes · A/D: Kamera · Leertaste: Pause · Esc: Menü"), 13]])
	if meldung_zeit > 0.0:
		_zettel_zeilen(90, [[meldung, 22]], minf(1.0, meldung_zeit))
	if spiel.eingabe and spiel.eingabe.has_focus():
		_lehren()
	elif spiel.hand_aktiv():
		for m in spiel.moebel:
			if m.treffer(spiel.hand_pos):
				_zettel(size.y - 112, m.hinweis(), 15)
				break
	if stammbaum_sichtbar:
		_stammbaum()
	var w = spiel.auswahl
	if w == null:
		if spiel.lebende() == 0 and eier == 0:
			_zettel_zeilen(200, [[tr("Alle Wesen sind gestorben – füge eine Fruchtblase hinzu."), 20]])
		return
	if sinne_sichtbar and spiel.geist and spiel.geist.modell != "": _sinne(w)
	else: _okular(w)
	# --- status panel
	draw_set_transform(Vector2(0, 48))
	var panel := status_rechteck(w)
	_box(Rect2(panel.position-Vector2(0,48),panel.size))
	draw_rect(Rect2(25, 27, 22, 22), S.UMRISS)
	draw_rect(Rect2(28, 30, 16, 16), w.farbe.lerp(Color("63747a"), 0.55))
	var name_anzeige := namenszeile(w.name_text)
	_text(Vector2(56,44),name_anzeige,22)
	var nb := S.titelschrift().get_string_size(name_anzeige,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
	_geschlecht(Vector2(70+nb,36),w.weiblich())
	if not tafel_klein: _tafelinhalt(w)
	draw_set_transform(Vector2(0, 48))
	if gehirn_sichtbar:
		_gehirn(w)
	elif koerper_sichtbar:
		_koerper(w)


## Everything on the open creature panel below its name.
func _tafelinhalt(w) -> void:
	_text(Vector2(24,66),"%s · %s" % [tr(w.lebensphase()),tr("Alter: %d min") % int(w.alter/60)],13,GEDIMMT,304)
	for t in C.TRIEBE:
		var y := 80.0 + t * 25.0
		_text(Vector2(24, y + 15), tr(C.TRIEB_NAMEN[t]), 15)
		_balken(Rect2(132, y + 2, 196, 15), w.triebe[t], C.TRIEB_FARBEN[t])
	var gy := 80.0 + C.TRIEBE * 25.0
	_text(Vector2(24, gy + 15), tr("Gesundheit"), 15)
	_balken(Rect2(132, gy + 2, 196, 15), w.gesundheit, Color("87956b") if w.gesundheit > 0.4 else Color("b26256"))
	var g = w.genom
	_text(Vector2(24, gy + 42), tr("Gen. %d · lebt ca. %.1f h · Stoffwechsel %.2f") % [w.generation, g.gene["lebensdauer"] / 3600.0, g.gene["stoffwechsel"]], 13, GEDIMMT)
	_text(Vector2(24, gy + 60), tr("Kennt %d Wörter · Sternkunde %d/%d") % [w.woerter(), w.sternkunde, Sternkunde.LEHRE.size()] if w.sternkunde > 0 else tr("Kennt %d Wörter · Gehorsam %d %%") % [w.woerter(), int(w.gehorsam * 100.0)], 13, GEDIMMT)
	var worte := _wortzeile(w)
	var wg := 13
	while wg > 10 and ThemeDB.fallback_font.get_string_size(worte, HORIZONTAL_ALIGNMENT_LEFT, -1, wg).x > 304.0: wg -= 1
	_text(Vector2(24, gy + 77), worte, wg, TEXT)
	gy += 17.0
	var zeilen := zustandszeilen(w)
	for i in zeilen.size():
		_text(Vector2(24,gy+78+i*17),zeilen[i],13,Color("a04e43"),306)
	var zusatz := maxi(0,zeilen.size()-1)*17
	if spiel.geist and spiel.geist.modell != "" and w.innere_stimme != "" and w.alter - w.innere_zeit < 60.0:
		_innere_stimme(w.innere_stimme, Vector2(24, gy + (102 + zusatz if not zeilen.is_empty() else 86)), zeilen.is_empty())
	else: _text(Vector2(24,gy+102+zusatz),w.gedanke,15,TEXT,306)
	_text(Vector2(24,gy+122+zusatz),tr("Letzte Belohnung: %+.2f") % w.letzte_belohnung,13,GEDIMMT)


## A thought from the local model, in quotation marks, on two lines when there is room.
func _innere_stimme(text: String, p: Vector2, zweizeilig: bool) -> void:
	var f := ThemeDB.fallback_font
	var zeilen := [""]
	for wort in (tr("„%s“") % text).split(" ", false):
		var probe: String = (zeilen[-1] + " " + wort).strip_edges()
		if f.get_string_size(probe, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= 300.0: zeilen[-1] = probe
		elif zweizeilig and zeilen.size() < 2: zeilen.append(wort)
		else:
			zeilen[-1] += "…"
			break
	for i in zeilen.size(): _text(p + Vector2(0, i * 17), zeilen[i], 13, S.AKZENT.darkened(0.25), 306)


## The view through the telescope while the selected creature observes, with one line of astronomy.
func _okular(w) -> void:
	if gehirn_sichtbar or koerper_sichtbar or stammbaum_sichtbar or not is_instance_valid(w.ziel) or w.ziel_kat != C.K_ARBEIT + 24 or not w.am_ziel or not w.ziel.arbeitet(): return
	var i := mini(w.sternkunde, Sternkunde.LEHRE.size() - 1)
	var m := Vector2(size.x - 130.0, 190.0)
	Sternkunde.zeichnen(self, m, 84.0, i, w.aktion_zeit)
	_zettel_mitte(Vector2(size.x - 14.0, m.y + 122.0), Sternkunde.satz(i))


## What the creature sees, hears, smells and feels, and what it makes of it.
func _sinne(w) -> void:
	if Time.get_ticks_msec() / 1000.0 - _sinne_t > 0.5 or _sinne_text.is_empty():
		_sinne_t = Time.get_ticks_msec() / 1000.0
		_sinne_text = spiel.geist.sinne(w)
		if _sinne_text.is_empty(): _sinne_text.append(tr("Gerade ist es still."))
		var orte := PackedStringArray()
		for k in w.orte: orte.append(spiel.geist._ding(w, k))
		if not orte.is_empty(): _sinne_text.append(tr("Erinnert sich an: %s.") % ", ".join(orte))
		if not w.tagebuch.is_empty(): _sinne_text.append(tr("Zuletzt getan: %s.") % " / ".join(PackedStringArray(w.tagebuch)))
	var f := ThemeDB.fallback_font
	var hoehe := 44.0
	for z in _sinne_text: hoehe += f.get_multiline_string_size(z, HORIZONTAL_ALIGNMENT_LEFT, 380.0, 13).y + 6.0
	var r := Rect2(size.x - 424.0, 60.0, 410.0, minf(hoehe + 8.0, size.y - 180.0))
	_box(r)
	_text(r.position + Vector2(14, 27), tr("Sinne"), 18)
	var y := r.position.y + 50.0
	for z in _sinne_text:
		var h := f.get_multiline_string_size(z, HORIZONTAL_ALIGNMENT_LEFT, 380.0, 13).y
		if y + h > r.end.y: break
		draw_multiline_string(f, Vector2(r.position.x + 14.0, y), z, HORIZONTAL_ALIGNMENT_LEFT, 380.0, 13, -1, TEXT)
		y += h + 6.0


## A paper label with its right edge at p.x, wrapped to a readable width.
func _zettel_mitte(p: Vector2, text: String) -> void:
	var f := ThemeDB.fallback_font
	var g := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, 236.0, 13)
	var r := Rect2(p.x - 256.0, p.y - 16.0, 256.0, g.y + 14.0)
	_box(r)
	draw_multiline_string(f, r.position + Vector2(10, 20), text, HORIZONTAL_ALIGNMENT_CENTER, 236.0, 13, -1, TEXT)


func _farbe_wert(v: float, faktor := 1.6) -> Color:
	var g := clampf(absf(v) * faktor, 0.0, 1.0)
	return S.BALKEN_LEER.lerp(Color("87956b") if v > 0 else Color("b26256"), g)


func _gehirn(w) -> void:
	var x0 := size.x - 560.0
	var r := Rect2(x0, 12, 548, 548)
	_box(r)
	_text(Vector2(x0 + 16, 38), tr("Gehirn – was würde es jetzt tun?"), 18)
	var zelle := 60.0
	var ox := x0 + 114.0
	var oy := 70.0
	for a in C.AKTIONEN:
		var g := 10
		while g > 7 and ThemeDB.fallback_font.get_string_size(tr(C.AKT_NAMEN[a]), HORIZONTAL_ALIGNMENT_LEFT, -1, g).x > zelle - 2.0: g -= 1
		_text(Vector2(ox + a * zelle, oy - 6), tr(C.AKT_NAMEN[a]), g, TEXT, zelle, HORIZONTAL_ALIGNMENT_CENTER)
	var zh := 18.0
	var start := gehirn_seite * 15
	var anzahl := mini(15, C.KATEGORIEN - start)
	_text(Vector2(x0 + 332, 38), tr("Bild ↑ / ↓: Kategorien %d–%d") % [start + 1, start + anzahl], 11, GEDIMMT, 200, HORIZONTAL_ALIGNMENT_RIGHT)
	for zeile in anzahl:
		var k := start + zeile
		_text(Vector2(x0 + 16, oy + zeile * zh + 13), tr(C.KAT_NAMEN[k]), 11)
		for a in C.AKTIONEN:
			var v: float = w.gehirn.bewertung(w.triebe, k, a)
			var zr := Rect2(ox + a * zelle + 2, oy + zeile * zh + 2, zelle - 4, zh - 4)
			draw_rect(zr, _farbe_wert(v, 3.0))
			if w.aktion == a and w.ziel_kat == k:
				draw_rect(zr.grow(2), TEXT, false, 3.0)
	# per-drive weight grids
	var my := oy + anzahl * zh + 34.0
	_text(Vector2(x0 + 16, my - 10), tr("Gewichte je Trieb (Zeile = Gegenstand, Spalte = Handlung)"), 13)
	var mz := 10.0
	for t in C.TRIEBE:
		var mx := x0 + 18.0 + t * 88.0
		_text(Vector2(mx, my + 12), tr(C.TRIEB_NAMEN[t]), 12, C.TRIEB_FARBEN[t].darkened(0.3))
		for zeile in anzahl:
			var k := start + zeile
			for a in C.AKTIONEN:
				draw_rect(Rect2(mx + a * mz, my + 20 + zeile * mz, mz - 1, mz - 1), _farbe_wert(w.gehirn.gewicht(t, k, a)))


func _stammbaum() -> void:
	pass  # The scrollable family ledger is a child Control.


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
			draw_polyline(linie, C.STOFF_FARBEN[i], 2.0, true)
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
		draw_line(Vector2(br.position.x + br.size.x / 2, br.position.y - 2), Vector2(br.position.x + br.size.x / 2, br.end.y + 2), TEXT, 1.5, true)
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
			draw_polyline(linie, farben[k], 2.0, true)
	draw_rect(g, S.UMRISS, false, 2.0)
	var legende := [tr("Wesen"), tr("Wühler"), tr("Büsche")]
	for k in 3:
		draw_rect(Rect2(g.position.x + 8 + k * 110, g.end.y + 8, 10, 10), farben[k])
		_text(Vector2(g.position.x + 24 + k * 110, g.end.y + 18), legende[k], 12, TEXT)
	_text(Vector2(g.end.x - 60, g.end.y + 18), "max %d" % int(maximum), 12, GEDIMMT, 60, HORIZONTAL_ALIGNMENT_RIGHT)
