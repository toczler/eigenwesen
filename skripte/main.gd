extends Node2D
## Game root: builds the world, runs the simulation, handles the player's hand, camera, saving.
##
## Command line (after "--"):
##   --shot=<png> --sek=<s>   save a screenshot after s real seconds, then quit
##   --vorlauf=<s>            simulate s game seconds before starting
##   --gehirn                 open the brain view
##   --keinspeichern          do not load or save the save file
##   --sprache=en|de
##   --grummel                a Grummel appears at once (screenshots)
##   --woerter                all creatures know the basic words (screenshots)
##   --kamera=<x>             camera stays at this x position

const C = preload("res://skripte/konst.gd")
const Welt = preload("res://skripte/welt.gd")
const Wesen = preload("res://skripte/wesen.gd")
const Objekt = preload("res://skripte/objekt.gd")
const Hud = preload("res://skripte/hud.gd")
const Sprache = preload("res://skripte/sprache.gd")
const Genom = preload("res://skripte/genom.gd")
const Grummel = preload("res://skripte/grummel.gd")
const Kulisse = preload("res://skripte/kulisse.gd")

const SPEICHER := "user://spielstand.dat"
const AUTOSAVE := 300.0
const SCHRITT := 0.05  # fixed simulation step in game seconds
const BRUTZEIT := 120.0  # egg hatches after this many game seconds
const TOT_WEG := 30.0  # a dead body disappears after this

var welt: Node2D
var alle_wesen: Array = []
var auswahl: Node2D = null  # creature shown in the panel and followed by the camera
var objekte: Array = []
var stammbaum: Array = []  # every creature ever: {id, name, farbe, eltern, generation, geboren, gestorben, ursache, weiblich}
var naechste_id := 1
var speicher_pfad := SPEICHER
var hud: Control
var kamera: Camera2D
var rng := RandomNumberGenerator.new()

var hand_pos := Vector2(-9999, -9999)
var hand_zuletzt := -100.0
var getragen: Node2D = null
var trage_geschw := Vector2.ZERO
var zeit := 0.0
var tempo := 1.0
var pause := false
var folgen := true
var rest := 0.0
var seit_autosave := 0.0
var speichern_an := true
var frucht_timer := 0.0
var pilz_timer := 0.0
var kraut_timer := 0.0
var grummel: Array = []
var grummel_timer := 0.0
var grummel_naechster := 900.0  # game seconds until the next Grummel comes out
var eingabe: LineEdit
var knopf_tempo: Button


func _ready() -> void:
	Sprache.registrieren()
	var args := _args()
	if args.has("sprache"):
		TranslationServer.set_locale(args["sprache"])
	speichern_an = not args.has("keinspeichern")
	rng.randomize()
	welt = Welt.new()
	add_child(welt)
	kamera = Camera2D.new()
	kamera.limit_top = -400
	kamera.limit_bottom = 1000
	kamera.limit_left = -200
	kamera.limit_right = 2600
	kamera.position_smoothing_enabled = true
	add_child(kamera)
	var kulisse := Kulisse.new()
	kulisse.kamera = kamera
	add_child(kulisse)
	move_child(kulisse, 0)
	_oberflaeche()
	if not (speichern_an and _laden()):
		_neue_welt(rng.randi())
	if args.has("gehirn"):
		hud.gehirn_sichtbar = true
	if args.has("stammbaum"):
		hud.stammbaum_sichtbar = true
	if args.has("vorlauf"):
		var n := int(float(args["vorlauf"]) / SCHRITT)
		for i in n:
			_sim(SCHRITT)
	if args.has("grummel"):
		var g := _neuer_grummel()
		g.position.x = auswahl.position.x + 160.0 if auswahl else 1200.0
		if auswahl:
			auswahl.anstecken()
	if args.has("woerter"):
		for w in alle_wesen:
			for k in range(1, C.KATEGORIEN):
				w.lernen_nomen(tr(C.KAT_NAMEN[k]).to_lower(), k, 0.8)
			for a in C.AKTIONEN:
				w.lernen_verb(tr(C.AKT_NAMEN[a]).to_lower(), a, 0.8)
	kamera.position = Vector2(auswahl.position.x if auswahl else 1000.0, 380)
	if args.has("kamera"):
		folgen = false
		kamera.position.x = float(args["kamera"])
	kamera.reset_smoothing()
	if args.has("shot"):
		_foto(args["shot"], float(args.get("sek", "2")))


func _args() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		var t := a.trim_prefix("--").split("=", true, 1)
		d[t[0]] = t[1] if t.size() > 1 else ""
	return d


func _foto(pfad: String, sek: float) -> void:
	await get_tree().create_timer(sek).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pfad)
	get_tree().quit()


# ---------------------------------------------------------------- world

func _neue_welt(saat: int) -> void:
	for o in objekte:
		o.queue_free()
	objekte.clear()
	for w in alle_wesen:
		w.queue_free()
	alle_wesen.clear()
	for g in grummel:
		g.queue_free()
	grummel.clear()
	grummel_timer = 0.0
	auswahl = null
	stammbaum.clear()
	naechste_id = 1
	zeit = 0.0
	rng.seed = saat
	_objekt(C.K_NEST, Vector2(1150, 0))
	_objekt(C.K_BALL, Vector2(880, 0))
	for x in [470.0, 560.0, 610.0]:
		_objekt(C.K_FRUCHT, Vector2(x, 0))
	for x in [1450.0, 1600.0]:
		_objekt(C.K_PILZ, Vector2(x, 0))
	# a female and a male to start with
	for i in 2:
		var g = Genom.zufall(rng)
		g.gene["geschlecht"] = float(i)
		_neues_wesen(g, [-1, -1], 1, 900.0 + i * 200.0)


func _neues_wesen(g: RefCounted, eltern: Array, gen: int, x: float) -> Node2D:
	var w := Wesen.new()
	w.spiel = self
	w.schluepfen(g, naechste_id, eltern, gen, rng.randi())
	naechste_id += 1
	var namen := stammbaum.map(func(e): return e["name"])
	while w.name_text in namen:
		w.name_text = Genom.name_neu(w.rng)
	w.position = Vector2(x, welt.boden_y(x))
	add_child(w)
	alle_wesen.append(w)
	stammbaum.append({"id": w.id, "name": w.name_text, "farbe": w.farbe, "eltern": eltern, "generation": gen,
		"geboren": zeit, "gestorben": -1.0, "ursache": "", "weiblich": w.weiblich()})
	if auswahl == null:
		auswahl = w
	return w


func _eintrag(id: int) -> Dictionary:
	for e in stammbaum:
		if e["id"] == id:
			return e
	return {}


func lebende() -> int:
	var n := 0
	for w in alle_wesen:
		if not w.tot:
			n += 1
	return n


## Old creatures do not count against MAX_WESEN, so the next generation can breed before they die.
func platz_frei() -> bool:
	var jung := 0
	var eier := _zaehle(C.K_EI)
	for w in alle_wesen:
		if not w.tot and w.lebensphase() != "Alt":
			jung += 1
		if not w.tot and w.schwanger >= 0.0:
			eier += 1  # an egg on the way
	return jung + eier < C.MAX_WESEN and lebende() + eier < C.MAX_GESAMT


func ei_legen(mutter: Node2D) -> void:
	if mutter.vater_genom == null:
		return
	var o := _objekt(C.K_EI, Vector2(mutter.position.x - mutter.blick * 30.0, 0))
	o.daten = {"genom": Genom.kreuzen(mutter.genom, mutter.vater_genom, rng),
		"eltern": [mutter.id, mutter.vater_id],
		"generation": maxi(mutter.generation, _eintrag(mutter.vater_id).get("generation", 1)) + 1, "brut": 0.0}
	mutter.vater_genom = null
	hud.zeige(tr("%s hat ein Ei gelegt") % mutter.name_text)


func _neuer_grummel() -> Node2D:
	var g := Grummel.new()
	g.spiel = self
	g.rng.seed = rng.randi()
	g.position = Vector2(welt.HOEHLE_X, welt.boden_y(welt.HOEHLE_X))
	add_child(g)
	grummel.append(g)
	hud.zeige(tr("Ein Grummel kommt aus seiner Höhle!"))
	return g


## The player says something (text box). Pointing at a thing teaches its name to the creatures nearby;
## otherwise words the selected creature knows are a command, unknown words name what it is doing.
func sagen(text: String) -> void:
	text = text.strip_edges().to_lower()
	if text == "" or auswahl == null:
		return
	var woerter := text.split(" ", false)
	var kat := _gezeigt()
	if kat >= 0 and woerter.size() == 1:
		var p := hand_pos
		for w in alle_wesen:
			if not w.tot and absf(w.position.x - p.x) < 400.0 and not (w.aktion == C.A_RUHEN and w.am_ziel):
				w.lernen_nomen(woerter[0], kat)
		hud.zeige("„%s“ = %s" % [woerter[0], tr(C.KAT_NAMEN[kat])])
		return
	var bekannt := false
	for wort in woerter:
		for l in [auswahl.nomen, auswahl.verben]:
			if l.has(wort) and l[wort][1] >= auswahl.WORT_SICHER:
				bekannt = true
	if bekannt or woerter.size() > 1:
		auswahl.befehlen(text)
	elif auswahl.aktion >= 0:
		auswahl.lernen_verb(woerter[0], auswahl.aktion)
		hud.zeige("„%s“ = %s" % [woerter[0], tr(C.AKT_NAMEN[auswahl.aktion])])


## Category of the thing the hand points at (-1 = nothing).
func _gezeigt() -> int:
	if not hand_aktiv():
		return -1
	for o in objekte:
		if o.kat != C.K_EI and o.position.distance_to(hand_pos) < o.radius() + 30.0:
			return o.kat
	for g in grummel:
		if g.treffer(hand_pos):
			return C.K_GRUMMEL
	for w in alle_wesen:
		if not w.tot and w.treffer(hand_pos) and w != auswahl:
			return C.K_WESEN
	return -1


func gestorben(w: Node2D) -> void:
	var e := _eintrag(w.id)
	e["gestorben"] = zeit
	e["ursache"] = w.ursache
	hud.zeige(tr("%s ist gestorben (%s)") % [w.name_text, tr(w.ursache)])


func neues_ei() -> void:
	if not platz_frei():
		hud.zeige(tr("Die Insel ist voll"))
		return
	var x := rng.randf_range(800, 1300)
	var o := _objekt(C.K_EI, Vector2(x, 0))
	o.daten = {"genom": Genom.zufall(rng), "eltern": [-1, -1], "generation": 1, "brut": 0.0}


func _objekt(kat: int, p: Vector2) -> Node2D:
	var o := Objekt.new()
	o.kat = kat
	o.welt = welt
	o.position = Vector2(p.x, welt.boden_y(p.x) - 10.0 if p.y == 0 else p.y)
	add_child(o)
	objekte.append(o)
	return o


func entfernen(o: Node2D) -> void:
	if o == getragen:
		getragen = null
	objekte.erase(o)
	o.queue_free()


func hand_aktiv() -> bool:
	return zeit - hand_zuletzt < 4.0


func _zaehle(kat: int) -> int:
	var n := 0
	for o in objekte:
		if o.kat == kat:
			n += 1
	return n


func _sim(dt: float) -> void:
	zeit += dt
	for w in alle_wesen.duplicate():
		w.sim(dt)
		if w.tot and w.tot_seit > TOT_WEG:
			alle_wesen.erase(w)
			w.queue_free()
			if auswahl == w:
				auswahl = null
	if auswahl == null or auswahl.tot:
		for w in alle_wesen:
			if not w.tot:
				auswahl = w
				break
	for o in objekte.duplicate():
		o.sim(dt)
		if o.kat == C.K_EI and not o.getragen:
			o.daten["brut"] += dt
			if o.daten["brut"] >= BRUTZEIT:
				var w := _neues_wesen(o.daten["genom"], o.daten["eltern"], o.daten["generation"], o.position.x)
				hud.zeige(tr("%s ist geschlüpft") % w.name_text)
				entfernen(o)
	# the tree drops fruit (faster when more mouths need feeding), mushrooms grow near the pond
	var n := lebende()
	frucht_timer += dt * maxf(1.0, n * 0.6)
	if frucht_timer > 20.0 and _zaehle(C.K_FRUCHT) < 3 + n:
		frucht_timer = 0.0
		var x: float = welt.BAUM_X + rng.randf_range(-80, 80)
		var o := _objekt(C.K_FRUCHT, Vector2(x, welt.boden_y(x) - 200))
		o.geschw = Vector2(rng.randf_range(-40, 40), 0)
	pilz_timer += dt
	if pilz_timer > 60.0 and _zaehle(C.K_PILZ) < 3:
		pilz_timer = 0.0
		_objekt(C.K_PILZ, Vector2(rng.randf_range(1350, 1850), 0))
	# healing herbs grow by the pond
	kraut_timer += dt
	if kraut_timer > 120.0 and _zaehle(C.K_KRAUT) < 2:
		kraut_timer = 0.0
		_objekt(C.K_KRAUT, Vector2(rng.randf_range(1700, 1860), 0))
	# now and then a Grummel comes out of its cave
	grummel_timer += dt
	if grummel.is_empty() and grummel_timer > grummel_naechster and lebende() >= 2:
		grummel_timer = 0.0
		grummel_naechster = rng.randf_range(1200.0, 2400.0)
		_neuer_grummel()
	for g in grummel.duplicate():
		g.sim(dt)
		if g.weg:
			grummel.erase(g)
			g.queue_free()


func _process(delta: float) -> void:
	if not pause:
		rest += delta * tempo
		var n := 0
		while rest >= SCHRITT and n < 400:
			_sim(SCHRITT)
			rest -= SCHRITT
			n += 1
	# camera (not while typing)
	var dx := 0.0
	if not eingabe.has_focus():
		dx = Input.get_axis("ui_left", "ui_right")
		if Input.is_key_pressed(KEY_A):
			dx -= 1.0
		if Input.is_key_pressed(KEY_D):
			dx += 1.0
	if dx != 0.0:
		folgen = false
		kamera.position.x += dx * 700.0 * delta
	elif folgen and auswahl:
		kamera.position.x = auswahl.position.x
	kamera.position.x = clampf(kamera.position.x, 400, 2000)
	if getragen:
		getragen.position = hand_pos
	seit_autosave += delta
	if seit_autosave > AUTOSAVE:
		_speichern()


# ---------------------------------------------------------------- input

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var neu := get_global_mouse_position()
		trage_geschw = (neu - hand_pos) / maxf(get_process_delta_time(), 0.001)
		hand_pos = neu
		hand_zuletzt = zeit
	elif e is InputEventMouseButton:
		eingabe.release_focus()
		hand_pos = get_global_mouse_position()
		hand_zuletzt = zeit
		var w := _wesen_bei(hand_pos)
		if e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			for g in grummel:
				if g.treffer(hand_pos):
					g.klapsen()
					if g.flieht:
						hud.zeige(tr("Der Grummel läuft weg!"))
					return
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if w:
				auswahl = w
				folgen = true
				w.streicheln()
			else:
				for o in objekte:
					if o.position.distance_to(hand_pos) < o.radius() + 8.0:
						getragen = o
						o.getragen = true
						break
		elif not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and getragen:
			getragen.getragen = false
			getragen.geschw = trage_geschw.limit_length(900.0)
			getragen = null
		elif e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and w:
			w.klapsen()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE:
				_pause()
			KEY_ENTER, KEY_KP_ENTER:
				eingabe.grab_focus()
			KEY_B:
				hud.gehirn_sichtbar = not hud.gehirn_sichtbar
			KEY_T:
				hud.stammbaum_sichtbar = not hud.stammbaum_sichtbar
			KEY_TAB:
				_naechstes()
			KEY_F:
				folgen = true
				hud.zeige(tr("Kamera folgt"))
			KEY_F5:
				_speichern()


func _wesen_bei(p: Vector2) -> Node2D:
	for w in alle_wesen:
		if not w.tot and w.treffer(p):
			return w
	return null


func _naechstes() -> void:
	var lebend := alle_wesen.filter(func(w): return not w.tot)
	if lebend.is_empty():
		return
	auswahl = lebend[(lebend.find(auswahl) + 1) % lebend.size()]
	folgen = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_speichern()


# ---------------------------------------------------------------- user interface

func _oberflaeche() -> void:
	var ebene := CanvasLayer.new()
	add_child(ebene)
	hud = Hud.new()
	hud.spiel = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ebene.add_child(hud)
	var thema := _thema()
	var leiste := HBoxContainer.new()
	leiste.theme = thema
	leiste.position = Vector2(12, 348)
	leiste.add_theme_constant_override("separation", 6)
	ebene.add_child(leiste)
	knopf_tempo = _knopf(leiste, "1×", _tempo_wechsel)
	_knopf(leiste, tr("Gehirn"), func(): hud.gehirn_sichtbar = not hud.gehirn_sichtbar)
	_knopf(leiste, "DE/EN", _sprache_wechsel)
	_knopf(leiste, tr("Stammbaum"), func(): hud.stammbaum_sichtbar = not hud.stammbaum_sichtbar)
	_knopf(leiste, tr("Neues Ei"), neues_ei)
	_knopf(leiste, tr("Neu"), _neu_beginnen)
	eingabe = LineEdit.new()
	eingabe.theme = thema
	eingabe.placeholder_text = tr("Sprich mit deinem Wesen … (Enter)")
	eingabe.anchor_left = 0.5
	eingabe.anchor_right = 0.5
	eingabe.anchor_top = 1.0
	eingabe.anchor_bottom = 1.0
	eingabe.offset_left = -220
	eingabe.offset_right = 220
	eingabe.offset_top = -98
	eingabe.offset_bottom = -66
	eingabe.text_submitted.connect(func(t):
		sagen(t)
		eingabe.clear()
		eingabe.release_focus())
	ebene.add_child(eingabe)


## Dark panels with a thin border, amber when hovered or focused.
func _thema() -> Theme:
	var S = preload("res://skripte/stimmung.gd")
	var t := Theme.new()
	var flach := func(hinten: Color, rand: Color) -> StyleBoxFlat:
		var b := StyleBoxFlat.new()
		b.bg_color = hinten
		b.border_color = rand
		b.set_border_width_all(2)
		b.set_corner_radius_all(3)
		b.content_margin_left = 10
		b.content_margin_right = 10
		b.content_margin_top = 4
		b.content_margin_bottom = 4
		return b
	t.set_stylebox("normal", "Button", flach.call(S.PANEL, S.PANEL_RAND))
	t.set_stylebox("hover", "Button", flach.call(S.PANEL, S.AKZENT))
	t.set_stylebox("pressed", "Button", flach.call(S.PANEL_RAND, S.AKZENT))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("normal", "LineEdit", flach.call(S.PANEL, S.PANEL_RAND))
	t.set_stylebox("focus", "LineEdit", flach.call(S.PANEL, S.AKZENT))
	t.set_stylebox("panel", "AcceptDialog", flach.call(Color(S.PANEL, 1.0), S.AKZENT))
	for typ in ["Button", "LineEdit", "Label"]:
		t.set_color("font_color", typ, S.TEXT)
	t.set_color("font_hover_color", "Button", S.AKZENT)
	t.set_color("font_pressed_color", "Button", S.AKZENT)
	t.set_color("font_placeholder_color", "LineEdit", S.TEXT_DUNKEL)
	t.set_color("caret_color", "LineEdit", S.AKZENT)
	return t


func _knopf(eltern: Node, text: String, aktion: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(aktion)
	eltern.add_child(b)
	return b


func _tempo_wechsel() -> void:
	var stufen := [1.0, 2.0, 4.0, 8.0, 16.0]
	tempo = stufen[(stufen.find(tempo) + 1) % stufen.size()]
	knopf_tempo.text = "%d×" % int(tempo)


func _pause() -> void:
	pause = not pause
	hud.zeige(tr("Pause") if pause else "")


func _sprache_wechsel() -> void:
	_speichern()
	TranslationServer.set_locale("en" if TranslationServer.get_locale().begins_with("de") else "de")
	get_tree().reload_current_scene()


func _neu_beginnen() -> void:
	var d := ConfirmationDialog.new()
	d.theme = _thema()
	d.dialog_text = tr("Wirklich neu beginnen? Alle Wesen gehen verloren.")
	d.confirmed.connect(func(): _neue_welt(rng.randi()))
	hud.get_parent().add_child(d)
	d.popup_centered()


# ---------------------------------------------------------------- save / load

func _speichern() -> void:
	seit_autosave = 0.0
	if not speichern_an or alle_wesen.is_empty() and objekte.is_empty():
		return
	var d := {"version": 3, "grummel": grummel.map(func(g): return g.speichern()),
		"timer": [frucht_timer, pilz_timer, kraut_timer, grummel_timer, grummel_naechster], "zeit": zeit, "naechste_id": naechste_id, "stammbaum": stammbaum,
		"auswahl": auswahl.id if auswahl else -1, "wesen": [], "objekte": [], "sprache": TranslationServer.get_locale()}
	for w in alle_wesen:
		d["wesen"].append(w.speichern())
	for o in objekte:
		var daten := {}
		if o.kat == C.K_EI:
			daten = o.daten.duplicate()
			daten["genom"] = o.daten["genom"].speichern()
		d["objekte"].append([o.kat, o.position.x, o.position.y, daten])
	var f := FileAccess.open_compressed(speicher_pfad, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f:
		f.store_var(d)
		f.close()


func _laden() -> bool:
	if not FileAccess.file_exists(speicher_pfad):
		return false
	var f := FileAccess.open_compressed(speicher_pfad, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return false
	var d = f.get_var()
	f.close()
	if typeof(d) != TYPE_DICTIONARY or not d.get("version", 0) in [2, 3]:
		return false  # saves from v0.1 are not compatible
	var alte_kat: int = 7 if d["version"] == 2 else C.KATEGORIEN
	_neue_welt(0)
	for o in objekte:
		o.queue_free()
	objekte.clear()
	for w in alle_wesen:
		w.queue_free()
	alle_wesen.clear()
	auswahl = null
	zeit = d["zeit"]
	naechste_id = d["naechste_id"]
	stammbaum = d["stammbaum"]
	for wd in d["wesen"]:
		var w := Wesen.new()
		w.spiel = self
		w.laden(wd)
		w.position.y = welt.boden_y(w.position.x)
		add_child(w)
		alle_wesen.append(w)
		if w.id == d["auswahl"]:
			auswahl = w
	for od in d["objekte"]:
		var o := _objekt(od[0], Vector2(od[1], od[2]))
		if od[0] == C.K_EI:
			o.daten = od[3].duplicate()
			o.daten["genom"] = Genom.aus(od[3]["genom"], alte_kat)
	for gd in d.get("grummel", []):
		var g := _neuer_grummel()
		g.laden(gd)
		g.position.y = welt.boden_y(g.position.x)
	if d.has("timer"):
		frucht_timer = d["timer"][0]
		pilz_timer = d["timer"][1]
		kraut_timer = d["timer"][2]
		grummel_timer = d["timer"][3]
		grummel_naechster = d["timer"][4]
	if not _args().has("sprache"):
		TranslationServer.set_locale(d.get("sprache", "de"))
	return true
