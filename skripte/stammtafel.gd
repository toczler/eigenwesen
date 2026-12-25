extends PanelContainer
## A browsable family ledger. Fixed card sizes keep large pedigrees readable.
const S = preload("res://skripte/stimmung.gd")
var spiel: Node
var fokus := -1
var familie := false
var scroll: ScrollContainer
var blatt: Control
var daten: Array = []
var layout := {}
var signatur := ""
var titel: Label
var erstmalig := true

static func plan(baum: Array, breite: float) -> Dictionary:
	var gruppen := {}
	for e in baum:
		var g: int = e.generation
		if not gruppen.has(g): gruppen[g] = []
		gruppen[g].append(e)
	var nummern: Array = gruppen.keys()
	nummern.sort()
	var karten := {}
	var zeilen := {}
	var y := 10.0
	var spalten := maxi(1, int((breite - 24) / 190))
	for g in nummern:
		zeilen[g] = y
		y += 30
		var liste: Array = gruppen[g]
		liste.sort_custom(func(a,b):
			var pa: int = a.eltern[0]
			var pb: int = b.eltern[0]
			return a.id < b.id if pa == pb else pa < pb)
		for i in liste.size():
			karten[liste[i].id] = Rect2(12 + i % spalten * 190, y + int(i / spalten) * 112, 174, 88)
		y += ceili(float(liste.size()) / spalten) * 112 + 22
	return {"karten": karten, "zeilen": zeilen, "hoehe": y}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var stil := StyleBoxFlat.new()
	stil.bg_color = S.PANEL
	stil.border_color = S.PANEL_RAND
	stil.set_border_width_all(2)
	stil.set_content_margin_all(14)
	add_theme_stylebox_override("panel", stil)
	var v := VBoxContainer.new()
	add_child(v)
	var kopf := HBoxContainer.new()
	v.add_child(kopf)
	titel = Label.new()
	titel.text = tr("Familienbuch")
	titel.add_theme_font_override("font", S.titelschrift())
	titel.add_theme_font_size_override("font_size", 24)
	titel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.add_child(titel)
	for text in ["Alle", "Familie", "Neueste"]:
		var b := Button.new()
		b.text = tr(text)
		b.pressed.connect(func():
			if text == "Neueste": scroll.scroll_vertical = int(layout.get("hoehe", 0))
			else:
				familie = text == "Familie"
				signatur = ""
				aktualisieren(spiel))
		kopf.add_child(b)
	var hilfe := Label.new()
	hilfe.text = tr("Mit Mausrad blättern · Karte anklicken: Verwandtschaft")
	hilfe.add_theme_font_size_override("font_size", 13)
	v.add_child(hilfe)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	blatt = Control.new()
	blatt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	blatt.mouse_filter = Control.MOUSE_FILTER_STOP
	blatt.draw.connect(_zeichnen)
	blatt.gui_input.connect(_klick)
	scroll.add_child(blatt)

func aktualisieren(m: Node) -> void:
	if m == null or scroll == null: return
	if spiel == null: theme = m._thema()
	spiel = m
	if fokus < 0 and m.auswahl: fokus = m.auswahl.id
	var sig := "%d:%d:%s:%d" % [m.stammbaum.size(), fokus, familie, int(size.x)]
	if signatur == sig:
		blatt.queue_redraw()
		return
	signatur = sig
	daten = m.stammbaum.duplicate()
	if familie:
		var ids := [fokus]
		for e in m.stammbaum:
			if e.id == fokus: ids.append_array(e.eltern)
			if fokus in e.eltern: ids.append(e.id)
		daten = daten.filter(func(e): return e.id in ids)
	layout = plan(daten, maxf(220, size.x - 56))
	blatt.custom_minimum_size = Vector2(0, layout.hoehe)
	blatt.queue_redraw()
	if erstmalig and layout.karten.has(fokus):
		erstmalig = false
		scroll.set_deferred("scroll_vertical", maxi(0,int(layout.karten[fokus].position.y)-40))

func _klick(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for id in layout.get("karten", {}):
			if layout.karten[id].has_point(e.position):
				fokus = id
				familie = true
				signatur = ""
				aktualisieren(spiel)
				accept_event()
				return

## 13.12.2026: family lines like a printed pedigree. Both parents are joined by a bar, one line drops
## from its middle to a bar over their children, short stubs lead into each card. Before, only the
## selected parent's line was drawn: its sideways run under the neighbouring card looked like a stray
## cross stroke and crossed the generation rule. Only the selected person's own families are inked.
## Returns [polylines, verticals as [x, y_top, y_bottom]].
func _familienlinien() -> Array:
	var paare := {}
	for e in daten:
		if not layout.karten.has(e.id): continue
		var el: Array = e.eltern.filter(func(x): return layout.karten.has(x))
		if el.is_empty(): continue
		if e.id != fokus and not fokus in el: continue
		el.sort()
		var schluessel := str(el)
		if not paare.has(schluessel): paare[schluessel] = [el, []]
		paare[schluessel][1].append(e.id)
	var zuege := []
	var senkrecht := []
	for k in paare:
		var el: Array = paare[k][0]
		var kinder: Array = paare[k][1]
		var unten := 0.0
		for p in el: unten = maxf(unten, layout.karten[p].end.y)
		var balken_y := unten + 9.0
		var xs := []
		for p in el:
			var r: Rect2 = layout.karten[p]
			var x := r.get_center().x
			xs.append(x)
			zuege.append(PackedVector2Array([Vector2(x, r.end.y), Vector2(x, balken_y)]))
		xs.sort()
		if xs.size() > 1: zuege.append(PackedVector2Array([Vector2(xs[0], balken_y), Vector2(xs[-1], balken_y)]))
		var mitte: float = (xs[0] + xs[-1]) * 0.5
		var oben := INF
		for c in kinder: oben = minf(oben, layout.karten[c].position.y)
		var kinder_y := oben - 9.0
		var reihe: Array = kinder.filter(func(c): return absf(layout.karten[c].position.y - oben) < 1.0)
		var kx := [mitte]
		for c in reihe: kx.append(layout.karten[c].get_center().x)
		kx.sort()
		zuege.append(PackedVector2Array([Vector2(mitte, balken_y), Vector2(mitte, kinder_y)]))
		senkrecht.append([mitte, balken_y, kinder_y])
		zuege.append(PackedVector2Array([Vector2(kx[0], kinder_y), Vector2(kx[-1], kinder_y)]))
		for c in reihe:
			var r: Rect2 = layout.karten[c]
			zuege.append(PackedVector2Array([Vector2(r.get_center().x, kinder_y), Vector2(r.get_center().x, r.position.y)]))
	return [zuege, senkrecht]


func _zeichnen() -> void:
	if layout.is_empty(): return
	var font := ThemeDB.fallback_font
	var linien := _familienlinien()
	var senkrecht: Array = linien[1]
	for g in layout.zeilen:
		var y: float = layout.zeilen[g]
		blatt.draw_string(font, Vector2(12,y+18), tr("Generation %d") % g, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, S.TEXT)
		# 13.12.2026: the rule breaks where a family line passes through it
		var luecken := []
		for v in senkrecht:
			if v[1] < y + 12.0 and v[2] > y + 12.0: luecken.append(v[0])
		luecken.sort()
		var x0 := 160.0
		var x1 := maxf(180.0, blatt.size.x - 20.0)
		for lx in luecken + [x1 + 6.0]:
			if lx - 6.0 > x0: blatt.draw_line(Vector2(x0, y + 12), Vector2(minf(lx - 6.0, x1), y + 12), Color(S.PANEL_RAND, 0.5), 1, true)
			x0 = maxf(x0, lx + 6.0)
	for zug in linien[0]:
		blatt.draw_polyline(zug, Color(S.AKZENT, 0.75), 1.4, true)
	for e in daten:
		var r: Rect2 = layout.karten[e.id]
		blatt.draw_rect(r, S.PANEL.lightened(0.035))
		blatt.draw_rect(r, S.AKZENT if e.id == fokus else S.PANEL_RAND,false,2 if e.id == fokus else 1)
		blatt.draw_circle(r.position+Vector2(16,19),6,e.farbe, true, -1.0, true)
		var name: String = e.name
		while font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x > 132 and name.length()>3: name = name.left(-2)+"…"
		blatt.draw_string(font,r.position+Vector2(28,24),name,HORIZONTAL_ALIGNMENT_LEFT,-1,15,S.TEXT)
		blatt.draw_string(font,r.position+Vector2(10,45),"#%d  %s" % [e.id,"♀" if e.weiblich else "♂"],HORIZONTAL_ALIGNMENT_LEFT,-1,13,S.TEXT_DUNKEL)
		var status: String = tr("Lebt") if e.gestorben < 0 else tr(e.ursache)
		blatt.draw_string(font,r.position+Vector2(10,66),status,HORIZONTAL_ALIGNMENT_LEFT,-1,13,S.TEXT_DUNKEL)
