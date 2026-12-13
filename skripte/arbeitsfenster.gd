extends PanelContainer
## Pause-and-inspect catalogue: real recipe availability and explicit creature orders.
const H = preload("res://skripte/handwerk.gd")
var spiel: Node
func aufbauen() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	theme = spiel._thema()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -500
	offset_right = 500
	offset_top = -310
	offset_bottom = 310
	var style := StyleBoxFlat.new()
	style.bg_color = preload("res://skripte/stimmung.gd").PANEL
	style.border_color = preload("res://skripte/stimmung.gd").PANEL_RAND
	style.set_border_width_all(2)
	style.set_content_margin_all(18)
	add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var title := Label.new()
	title.text = tr("Handwerk & Vorräte (W)")
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_button(top, tr("Schließen"), spiel._arbeit_wechsel)
	var stock := GridContainer.new()
	stock.columns = 4
	col.add_child(stock)
	for k in H.NAMEN:
		var label := Label.new()
		label.text = "%s: %d" % [tr(H.NAMEN[k]), spiel.vorratslager.get(k, 0)]
		label.custom_minimum_size.x = 230
		stock.add_child(label)
	var purity := Label.new()
	purity.text = tr("Roh 20 % · gefiltert 65 % · gekocht 100 % sauber")
	col.add_child(purity)
	var help := Label.new()
	help.text = tr("Eingang → Ausgang · Klick: ausgewähltes Wesen beauftragen")
	col.add_child(help)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 9)
	scroll.add_child(list)
	for m in spiel.moebel:
		if not m.has_method("rezept"): continue
		var row := HBoxContainer.new()
		list.add_child(row)
		var description := VBoxContainer.new()
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(description)
		var name_label := Label.new()
		name_label.text = "%s · %s / %d · %d s · %s" % [tr(m.rezept().name), tr(spiel.welt.gebiet(m.position.x)), m.ebene, int(m.dauer()), tr("Arbeit: %d %%") % int(m.arbeit * 100)]
		description.add_child(name_label)
		var recipe_label := Label.new()
		var fehl: String = m.hindernis()
		recipe_label.text = "%s → %s · %s" % [H.text(m.kosten()) if not m.kosten().is_empty() else "—", H.text(m.rezept().ertrag) if not m.rezept().ertrag.is_empty() else tr(m.rezept().verb), fehl if not fehl.is_empty() else tr("Bereit")]
		recipe_label.add_theme_font_size_override("font_size", 13)
		description.add_child(recipe_label)
		_button(row, tr("Ansehen"), func():
			spiel.kamera.position.x = m.position.x
			spiel.folgen = false
			spiel._arbeit_wechsel())
		var ask := _button(row, tr("Beauftragen"), func():
			var text: String = spiel.arbeitsauftrag(m)
			spiel._arbeit_wechsel()
			spiel.hud.zeige(text))
		ask.disabled = not m.verfuegbar() or not spiel.auswahl or spiel.auswahl.tot

func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button
