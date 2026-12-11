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
##   --koerper                open the body view (chemistry, genes, island)

const C = preload("res://skripte/konst.gd")
const Welt = preload("res://skripte/welt.gd")
const Wesen = preload("res://skripte/wesen.gd")
const Objekt = preload("res://skripte/objekt.gd")
const Hud = preload("res://skripte/hud.gd")
const Sprache = preload("res://skripte/sprache.gd")
const Genom = preload("res://skripte/genom.gd")
const Grummel = preload("res://skripte/grummel.gd")
const Kulisse = preload("res://skripte/kulisse.gd")
const Pflanze = preload("res://skripte/pflanze.gd")
const Einrichtung = preload("res://skripte/einrichtung.gd")
const Tier = preload("res://skripte/tier.gd")

const SPEICHER := "user://spielstand.dat"
const AUTOSAVE := 300.0
const SCHRITT := 0.05  # fixed simulation step in game seconds
const BRUTZEIT := 120.0  # young leaves its birth sac after this many game seconds
const TOT_WEG := 30.0  # a dead body disappears after this

var welt: Node2D
var alle_wesen: Array = []
var auswahl: Node2D = null  # creature shown in the panel and followed by the camera
var objekte: Array = []
var moebel: Array = []
var moebel_knoten: Node2D
var feld_timer := 0.0
var menue: Control
var menue_pause := false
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
var pflanzen: Array = []
var tiere: Array = []
var pflanzen_knoten: Node2D  # bushes are drawn behind everything else
var vorrat_timer := 0.0
var tier_timer := 0.0  # time without hoppers
var samen_timer := 0.0  # time without bushes
var verlauf: Array = []  # [game time, creatures, hoppers, bushes] every VERLAUF_TAKT
var verlauf_timer := 0.0
const VERLAUF_TAKT := 30.0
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
	pflanzen_knoten = Node2D.new()
	add_child(pflanzen_knoten)
	moebel_knoten = Node2D.new()
	add_child(moebel_knoten)
	kamera = Camera2D.new()
	kamera.limit_top = -400
	kamera.limit_bottom = 1000
	kamera.limit_left = int(welt.links) - 300
	kamera.limit_right = int(welt.rechts) + 300
	kamera.position_smoothing_enabled = true
	add_child(kamera)
	var kulisse := Kulisse.new()
	kulisse.kamera = kamera
	add_child(kulisse)
	move_child(kulisse, 0)
	_oberflaeche()
	var vorherige_sprache := TranslationServer.get_locale()
	if not (speichern_an and _laden()):
		_neue_welt(rng.randi())
	if vorherige_sprache != TranslationServer.get_locale():
		_oberflaeche_neu()
	if args.has("gehirn"):
		hud.gehirn_sichtbar = true
	if args.has("stammbaum"):
		hud.stammbaum_sichtbar = true
	if args.has("koerper"):
		hud.koerper_sichtbar = true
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
	kamera.position = Vector2(auswahl.position.x if auswahl else 1000.0, 355)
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
	getragen = null
	rest = 0.0
	for m in moebel:
		m.queue_free()
	moebel.clear()
	frucht_timer = 0
	pilz_timer = 0
	kraut_timer = 0
	feld_timer = 0
	vorrat_timer = 0
	tier_timer = 0
	samen_timer = 0
	verlauf_timer = 0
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
	for p in pflanzen:
		p.queue_free()
	pflanzen.clear()
	for t in tiere:
		t.queue_free()
	tiere.clear()
	verlauf.clear()
	auswahl = null
	stammbaum.clear()
	naechste_id = 1
	zeit = 0.0
	rng.seed = saat
	_objekt(C.K_NEST, Vector2(1080, 0), 1)
	_objekt(C.K_NEST, Vector2(1300, 0), 1)
	_objekt(C.K_BALL, Vector2(1150, 0), 2)
	_objekt(C.K_BALL, Vector2(1700, 0))
	for x in [470.0, 560.0, 610.0]:
		_objekt(C.K_FRUCHT, Vector2(x, 0))
	for x in [1830.0, 2170.0]:
		_objekt(C.K_PILZ, Vector2(x, 0))
	_standard_moebel()
	_objekt(C.K_NEST, Vector2(1560, 0), 1)
	_objekt(C.K_NEST, Vector2(3770, 0))
	for x in [2680.0, 3650.0]:
		_objekt(C.K_FRUCHT, Vector2(x, 0))
		_objekt(C.K_KRAUT, Vector2(x + 110, 0))
	_hain_bevoelkern()
	# a female and a male to start with
	for i in 2:
		var g = Genom.zufall(rng)
		g.gene["geschlecht"] = float(i)
		_neues_wesen(g, [-1, -1], 1, 900.0 + i * 200.0)


## The grove starts with a few grown bushes and four hoppers.
func _moebel(kat: int, x: float, e := 0) -> Node2D:
	var m := Einrichtung.new()
	m.spiel = self
	m.kat = kat
	m.ebene = e
	m.position = Vector2(x, welt.boden_y(x, e))
	moebel_knoten.add_child(m)
	moebel.append(m)
	return m


func _standard_moebel() -> void:
	for d in [[C.K_VORRAT, 1000, 0], [C.K_HERD, 1360, 0], [C.K_BECKEN, 1570, 0],
		[C.K_WERKBANK, 1070, 2], [C.K_GLOCKE, 1420, 2], [C.K_BECKEN, 2820, 0],
		[C.K_HERD, 3370, 0], [C.K_VORRAT, 3530, 0], [C.K_GLOCKE, 3990, 0]]:
		_moebel(d[0], d[1], d[2])


func _hain_bevoelkern() -> void:
	for x in [-1650.0, -1380.0, -1120.0, -860.0, -560.0]:
		var p := _neue_pflanze(x + rng.randf_range(-40, 40))
		p.alter = rng.randf_range(Pflanze.WACHSEN, 1500.0)
	for i in 4:
		_neues_tier(rng.randf_range(-1600, -500), 600.0)


func _neue_pflanze(x: float) -> Node2D:
	var p := Pflanze.new()
	p.spiel = self
	p.lebensdauer = rng.randf_range(3000.0, 6000.0)
	p.naechste = rng.randf_range(30.0, 80.0)
	p.position = Vector2(x, welt.boden_y(x) + 2.0)
	pflanzen_knoten.add_child(p)
	pflanzen.append(p)
	return p


func _neues_tier(x: float, alter := 0.0) -> Node2D:
	var t := Tier.new()
	t.spiel = self
	t.alter = alter
	t.lebensdauer = rng.randf_range(1800.0, 3000.0)
	t.farbe = Color.from_hsv(rng.randf_range(0.08, 0.14), rng.randf_range(0.45, 0.65), rng.randf_range(0.8, 0.95))
	t.position = Vector2(x, welt.boden_y(x))
	t.ziel_x = x
	add_child(t)
	tiere.append(t)
	return t


## A bush drops a berry at p.
func beere(p: Vector2) -> void:
	var o := _objekt(C.K_FRUCHT, p)
	o.daten = {"beere": true, "alter": 0.0}
	o.geschw = Vector2(rng.randf_range(-30, 30), 0)


## An uneaten berry has rotted: sometimes its seed takes root.
func verrottet(o: Node2D) -> void:
	var x: float = o.position.x
	entfernen(o)
	if rng.randf() < 0.35:
		samen(x)


## A seed lands at x (dropped by a hopper or from a rotten berry): a bush grows if there is room.
func samen(x: float) -> void:
	if pflanzen.size() >= C.MAX_PFLANZEN or not welt.pflanze_erlaubt(x):
		return
	for p in pflanzen:
		if absf(p.position.x - x) < 90.0:
			return
	_neue_pflanze(x)


## A well-fed hopper has a young one.
func tier_geboren(mutter: Node2D) -> void:
	if tiere.size() < C.MAX_TIERE:
		_neues_tier(mutter.position.x - mutter.blick * 14.0)


func _neues_wesen(g: RefCounted, eltern: Array, gen: int, x: float, ebene := 0) -> Node2D:
	var w := Wesen.new()
	w.spiel = self
	w.schluepfen(g, naechste_id, eltern, gen, rng.randi())
	naechste_id += 1
	var namen := stammbaum.map(func(e): return e["name"])
	while w.name_text in namen:
		w.name_text = Genom.name_neu(w.rng)
	w.ebene = ebene
	w.position = Vector2(x, welt.boden_y(x, ebene))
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
			eier += 1  # a birth sac on the way
	return jung + eier < C.MAX_WESEN and lebende() + eier < C.MAX_GESAMT


func ei_legen(mutter: Node2D) -> void:
	if mutter.vater_genom == null:
		return
	var o := _objekt(C.K_EI, Vector2(mutter.position.x - mutter.blick * 30.0, 0), mutter.ebene)
	o.daten = {"genom": Genom.kreuzen(mutter.genom, mutter.vater_genom, rng),
		"eltern": [mutter.id, mutter.vater_id],
		"generation": maxi(mutter.generation, _eintrag(mutter.vater_id).get("generation", 1)) + 1, "brut": 0.0}
	mutter.vater_genom = null
	hud.zeige(tr("%s hat ein Junges geboren") % mutter.name_text)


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
	for m in moebel:
		if m.treffer(hand_pos):
			return m.kat
	for g in grummel:
		if g.treffer(hand_pos):
			return C.K_GRUMMEL
	for t in tiere:
		if t.treffer(hand_pos):
			return C.K_TIER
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
	var x := rng.randf_range(welt.BRUT_X - 60.0, welt.BRUT_X + 60.0)
	var o := _objekt(C.K_EI, Vector2(x, 0), 1)  # under the warming lamp
	o.daten = {"genom": Genom.zufall(rng), "eltern": [-1, -1], "generation": 1, "brut": 0.0}


func _objekt(kat: int, p: Vector2, ebene := 0) -> Node2D:
	var o := Objekt.new()
	o.kat = kat
	o.ebene = ebene
	o.welt = welt
	o.spiel = self
	o.position = Vector2(p.x, welt.boden_y(p.x, ebene) - o.radius() if p.y == 0 else p.y)
	add_child(o)
	objekte.append(o)
	return o


## Birth sacs under the warming lamp in the bedroom develop faster.
func unter_brutlampe(o: Node2D) -> bool:
	return o.ebene == 1 and absf(o.position.x - welt.BRUT_X) < 110.0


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
	for m in moebel:
		m.sim(dt)
	feld_timer += dt
	if feld_timer >= 50:
		feld_timer = 0
		for x in [2680.0, 3650.0]:
			var nah := 0
			for o in objekte:
				if o.kat == C.K_FRUCHT and absf(o.position.x - x) < 200:
					nah += 1
			if nah < 2:
				_objekt(C.K_FRUCHT, Vector2(x, welt.boden_y(x) - 85))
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
			o.daten["brut"] += dt * (1.6 if unter_brutlampe(o) else 1.0)
			if o.daten["brut"] >= BRUTZEIT:
				var w := _neues_wesen(o.daten["genom"], o.daten["eltern"], o.daten["generation"], o.position.x, o.ebene)
				hud.zeige(tr("%s atmet zum ersten Mal") % w.name_text)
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
		_objekt(C.K_PILZ, Vector2(rng.randf_range(1810, 2180), 0))
	# healing herbs grow by the pond
	kraut_timer += dt
	if kraut_timer > 120.0 and _zaehle(C.K_KRAUT) < 2:
		kraut_timer = 0.0
		_objekt(C.K_KRAUT, Vector2(rng.randf_range(1800, 1880), 0))
	# the pantry in the kitchen fills up slowly
	vorrat_timer += dt
	if vorrat_timer > 150.0 and moebel.is_empty():
		vorrat_timer = 0.0
		var da := 0
		for o in objekte:
			if o.kat == C.K_FRUCHT and o.ebene == 0 and absf(o.position.x - welt.VORRAT_X) < 120.0:
				da += 1
		if da < 2:
			var o := _objekt(C.K_FRUCHT, Vector2(welt.VORRAT_X + rng.randf_range(-10, 10), welt.HAUS_Y - 60.0))
			o.geschw = Vector2(rng.randf_range(40, 90), -120)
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
	_oekosystem(dt)


## Bushes and hoppers live and die; if one kind dies out, a few come back after a while.
func _oekosystem(dt: float) -> void:
	for p in pflanzen.duplicate():
		p.sim(dt)
		if p.welk:
			pflanzen.erase(p)
			p.queue_free()
	for t in tiere.duplicate():
		t.sim(dt)
		if t.tot:
			tiere.erase(t)
			t.queue_free()
	tier_timer = tier_timer + dt if tiere.is_empty() else 0.0
	if tier_timer > 900.0:
		tier_timer = 0.0
		for i in 2:
			_neues_tier(welt.links + 60.0 + i * 30.0, 400.0)
		hud.zeige(tr("Zwei Wühler sind in den Hain gekommen"))
	samen_timer = samen_timer + dt if pflanzen.size() < 2 else 0.0
	if samen_timer > 600.0:
		samen_timer = 0.0
		samen(rng.randf_range(welt.links + 100.0, welt.B_RECHTS - 100.0))
	verlauf_timer += dt
	if verlauf_timer >= VERLAUF_TAKT:
		verlauf_timer = 0.0
		verlauf.append([zeit, lebende(), tiere.size(), pflanzen.size()])
		if verlauf.size() > 240:
			verlauf.pop_front()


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
	if not eingabe.has_focus() and not menue.visible:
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
	kamera.position.x = clampf(kamera.position.x, welt.links + 280.0, welt.rechts - 280.0)
	if getragen:
		getragen.position = hand_pos
	seit_autosave += delta
	if seit_autosave > AUTOSAVE:
		_speichern()


# ---------------------------------------------------------------- input

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		_menue_wechsel()
		return
	if menue and menue.visible:
		return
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
				if getragen == null:
					for m in moebel:
						if m.treffer(hand_pos):
							hud.zeige(m.beruehren())
							break
		elif not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and getragen:
			getragen.getragen = false
			getragen.ebene = welt.ebene_bei(getragen.position)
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
				_ansicht("gehirn")
			KEY_K:
				_ansicht("koerper")
			KEY_T:
				_stammbaum_wechsel()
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
	# Rasterise the world before the HUD so text and controls stay readable.
	var raster := CanvasLayer.new()
	raster.layer = 0
	add_child(raster)
	var bild := ColorRect.new()
	bild.set_anchors_preset(Control.PRESET_FULL_RECT)
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var raster_material := ShaderMaterial.new()
	raster_material.shader = preload("res://skripte/pixel_world.gdshader")
	bild.material = raster_material
	raster.add_child(bild)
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
	leiste.position = Vector2(12, 12)
	leiste.add_theme_constant_override("separation", 6)
	ebene.add_child(leiste)
	_knopf(leiste, tr("Menü"), _menue_wechsel)
	knopf_tempo = _knopf(leiste, "1×", _tempo_wechsel)
	_knopf(leiste, tr("Gehirn"), _ansicht.bind("gehirn"))
	_knopf(leiste, tr("Körper"), _ansicht.bind("koerper"))
	_knopf(leiste, tr("Stammbaum"), _stammbaum_wechsel)
	var geburt_knopf := _knopf(leiste, tr("Neue Fruchtblase"), neues_ei)
	geburt_knopf.tooltip_text = tr("Durchscheinende Fruchtblase")
	var orte := OptionButton.new()
	orte.focus_mode = Control.FOCUS_NONE
	for ort in ["Orte", "Hain", "Haus", "Zisterne", "Ruinen"]:
		orte.add_item(tr(ort))
	orte.item_selected.connect(func(i):
		if i > 0:
			folgen = false
			kamera.position.x = [-1050, 1260, 2850, 3850][i - 1]
		orte.select(0))
	leiste.add_child(orte)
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
	_menue_bauen(ebene, thema)


## Dark panels with a thin border, amber when hovered or focused.
func _thema() -> Theme:
	var S = preload("res://skripte/stimmung.gd")
	var t := Theme.new()
	var flach := func(hinten: Color, rand: Color) -> StyleBoxFlat:
		var b := StyleBoxFlat.new()
		b.bg_color = hinten
		b.border_color = rand
		b.set_border_width_all(2)
		b.set_corner_radius_all(0)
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


## Brain and body view share the right side: opening one closes the other.
func _ansicht(welche: String) -> void:
	hud.stammbaum_sichtbar = false
	if welche == "gehirn":
		hud.gehirn_sichtbar = not hud.gehirn_sichtbar
		hud.koerper_sichtbar = false
	else:
		hud.koerper_sichtbar = not hud.koerper_sichtbar
		hud.gehirn_sichtbar = false


func _stammbaum_wechsel() -> void:
	hud.stammbaum_sichtbar = not hud.stammbaum_sichtbar
	hud.gehirn_sichtbar = false
	hud.koerper_sichtbar = false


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
	TranslationServer.set_locale("en" if TranslationServer.get_locale().begins_with("de") else "de")
	_speichern()
	_oberflaeche_neu()
	pause = menue_pause


func _oberflaeche_neu() -> void:
	welt.queue_redraw()
	for kind in get_children():
		if kind is CanvasLayer:
			kind.queue_free()
	_oberflaeche()


func _neu_beginnen() -> void:
	var d := ConfirmationDialog.new()
	d.theme = _thema()
	d.dialog_text = tr("Wirklich neu beginnen? Alle Wesen gehen verloren.")
	d.confirmed.connect(func(): _neue_welt(rng.randi()); rest = 0.0)
	hud.get_parent().add_child(d)
	d.popup_centered()


# ---------------------------------------------------------------- save / load

func _speichern() -> void:
	seit_autosave = 0.0
	if not speichern_an or alle_wesen.is_empty() and objekte.is_empty():
		return
	var d := {"version": 5, "moebel": moebel.map(func(m): return m.speichern()), "feld_timer": feld_timer, "grummel": grummel.map(func(g): return g.speichern()),
		"pflanzen": pflanzen.map(func(p): return p.speichern()), "tiere": tiere.map(func(t): return t.speichern()),
		"verlauf": verlauf, "oeko_timer": [tier_timer, samen_timer, verlauf_timer],
		"timer": [frucht_timer, pilz_timer, kraut_timer, grummel_timer, grummel_naechster], "zeit": zeit, "naechste_id": naechste_id, "stammbaum": stammbaum,
		"auswahl": auswahl.id if auswahl else -1, "wesen": [], "objekte": [], "sprache": TranslationServer.get_locale()}
	for w in alle_wesen:
		d["wesen"].append(w.speichern())
	for o in objekte:
		var daten: Dictionary = o.daten.duplicate()
		if o.kat == C.K_EI:
			daten["genom"] = o.daten["genom"].speichern()
		d["objekte"].append([o.kat, o.position.x, o.position.y, daten, o.ebene])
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
	if typeof(d) != TYPE_DICTIONARY or not d.get("version", 0) in [2, 3, 4, 5]:
		return false  # saves from v0.1 are not compatible
	var alte_kat: int = {2: 7, 3: 9, 4: 10}.get(d["version"], C.KATEGORIEN)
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
		w.position.y = welt.boden_y(w.position.x, w.ebene)
		add_child(w)
		alle_wesen.append(w)
		if w.id == d["auswahl"]:
			auswahl = w
	for od in d["objekte"]:
		var o := _objekt(od[0], Vector2(od[1], od[2]), od[4] if od.size() > 4 else 0)
		o.daten = od[3].duplicate()
		if od[0] == C.K_EI:
			o.daten["genom"] = Genom.aus(od[3]["genom"], alte_kat)
	if d.has("pflanzen"):
		for p in pflanzen:
			p.queue_free()
		pflanzen.clear()
		for t in tiere:
			t.queue_free()
		tiere.clear()
		for pd in d["pflanzen"]:
			_neue_pflanze(pd[0]).laden(pd)
		for td in d["tiere"]:
			var t := _neues_tier(td[0])
			t.laden(td)
		verlauf = d["verlauf"]
		tier_timer = d["oeko_timer"][0]
		samen_timer = d["oeko_timer"][1]
		verlauf_timer = d["oeko_timer"][2]
	feld_timer = d.get("feld_timer", 0.0)
	if d.has("moebel"):
		for m in moebel:
			m.queue_free()
		moebel.clear()
		for md in d["moebel"]:
			_moebel(md["kat"], md["x"], md["ebene"]).laden(md)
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


func _menue_wechsel() -> void:
	if menue.visible:
		menue.hide()
		pause = menue_pause
	else:
		menue_pause = pause
		pause = true
		eingabe.release_focus()
		menue.show()


func _menue_bauen(eltern: Node, thema: Theme) -> void:
	menue = ColorRect.new()
	menue.color = Color("111014dc")
	menue.set_anchors_preset(Control.PRESET_FULL_RECT)
	menue.theme = thema
	eltern.add_child(menue)
	var rahmen := PanelContainer.new()
	rahmen.set_anchors_preset(Control.PRESET_CENTER)
	rahmen.offset_left = -230
	rahmen.offset_right = 230
	rahmen.offset_top = -267
	rahmen.offset_bottom = 267
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color("252124")
	stil.border_color = Color("9b7955")
	stil.set_border_width_all(2)
	stil.set_content_margin_all(22)
	rahmen.add_theme_stylebox_override("panel", stil)
	menue.add_child(rahmen)
	var liste := VBoxContainer.new()
	liste.add_theme_constant_override("separation", 9)
	rahmen.add_child(liste)
	var titel := Label.new()
	titel.text = "E I G E N W E S E N"
	titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titel.add_theme_font_size_override("font_size", 25)
	liste.add_child(titel)
	var untertitel := Label.new()
	untertitel.text = tr("Zwischen Stein und Atem")
	untertitel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	liste.add_child(untertitel)
	_knopf(liste, tr("Fortsetzen"), _menue_wechsel)
	var speichern := _knopf(liste, tr("Speichern"), func(): _speichern(); hud.zeige(tr("Gespeichert")))
	speichern.disabled = not speichern_an
	var laden := _knopf(liste, tr("Laden"), func():
		if _laden():
			_menue_wechsel()
			_oberflaeche_neu())
	laden.disabled = not speichern_an
	_knopf(liste, tr("Neue Fruchtblase"), neues_ei)
	_knopf(liste, "Deutsch / English", _sprache_wechsel)
	_knopf(liste, tr("Neu"), _neu_beginnen)
	_knopf(liste, tr("Beenden"), func(): _speichern(); get_tree().quit())
	var hilfe := Label.new()
	hilfe.text = tr("Möbel anklicken, um sie zu benutzen.\nZeige auf Dinge und lehre eigene Namen.\nA / D: Kamera · F: Folgen · Esc: Menü")
	hilfe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hilfe.add_theme_font_size_override("font_size", 13)
	liste.add_child(hilfe)
	menue.hide()
