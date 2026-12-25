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

const Tageslicht = preload("res://skripte/tageslicht.gd")
const Sinne = preload("res://skripte/sinne.gd")
const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")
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
const Handwerk = preload("res://skripte/handwerk.gd")
const Arbeitsplatz = preload("res://skripte/arbeitsplatz.gd")
const Arbeitsfenster = preload("res://skripte/arbeitsfenster.gd")
const Tier = preload("res://skripte/tier.gd")
const Klang = preload("res://skripte/klang.gd")
const Wortschatz = preload("res://skripte/wortschatz.gd")

const SPEICHER := "user://spielstand.dat"
const AUTOSAVE := 300.0
const SCHRITT := 0.05  # fixed simulation step in game seconds
const BRUTZEIT := 120.0  # young leaves its birth sac after this many game seconds
const TOT_WEG := 300.0  # a dead body disappears after this (12.12.2026: 30 s → 300 s, time to bury it)
const FRIEDHOF_X := 200.0  # small graveyard west of the tree
const GRAEBER_MAX := 8
## 12.12.2026: fence at the island end of the bridge keeps burrowers in the grove while intact.
const ZAUN_X := 140.0
const ZAUN_DICHT := 0.3

var welt: Node2D
var alle_wesen: Array = []
var auswahl: Node2D = null  # creature shown in the panel and followed by the camera
var objekte: Array = []
var moebel: Array = []
var moebel_knoten: Node2D
var graeber: Array = []  # [name, generation] of buried creatures, newest last
var grab_knoten: Node2D
## 12.12.2026: frost spells. Creatures outside the house, away from a fire and without a cloak freeze.
var kaelte := 0.0  # 0..1, follows the frost with a slow ramp
var frost_timer := 0.0
var frost_naechster := 1500.0
var frost_rest := 0.0
var tageslicht: Node2D
var frost_farbe: CanvasModulate
var wetter: Node2D  # snow and rain on screen
var bienen: Node2D  # skeps, foragers and honey deliveries
var geist: Node = null  # optional mind from a local language model
var waldtiere: Node2D  # squirrels, owl, falcon and fox
var falter: Node2D  # butterflies and fireflies
var zaun := 0.0  # fence condition 0..1 (0 = not built); wears out, creatures repair it with timber
var vorratslager: Dictionary = Handwerk.startvorrat()
var arbeitsfenster: Control
var arbeit_pause := false
var feld_timer := 0.0
var menue: Control
var menue_pause := false
var stammbaum: Array = []  # every creature ever: {id, name, farbe, eltern, generation, geboren, gestorben, ursache, weiblich}
var naechste_id := 1
var speicher_pfad := SPEICHER
var hud: Control
var klang: Node2D = null
var kamera: Camera2D
var rng := RandomNumberGenerator.new()

var hand_pos := Vector2(-9999, -9999)
var hand_zuletzt := -100.0
var getragen: Node2D = null
var trage_geschw := Vector2.ZERO
var zeit := 0.0
var pflege_zaehler := {}  # completed care tasks by type (statistics/tests)
var letzte_empfaengnis := -1.0e9  # game time of the last conception (birth spacing)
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
var wortleiste: HBoxContainer  # 13.12.2026: word suggestions above the text box
var wort_vorschlaege := []  # entry numbers of the word list, or own words (String) the creature knows
var zeige_ziel := {}  # what the hand rested on last {"kat", "pos", "t"}, real time
var _zeige_kand := {}
var lehr_ziel := {}  # frozen when the text box opens: what the player is showing while typing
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
	var front := preload("res://skripte/brueckenfront.gd").new()
	front.welt = welt
	front.spiel = self
	front.z_index = 10
	add_child(front)
	pflanzen_knoten = Node2D.new()
	add_child(pflanzen_knoten)
	moebel_knoten = Node2D.new()
	add_child(moebel_knoten)
	frost_farbe = CanvasModulate.new()
	add_child(frost_farbe)
	grab_knoten = Node2D.new()
	grab_knoten.draw.connect(_graeber_zeichnen)
	add_child(grab_knoten)
	# 13.12.2026: sounds and songs, synthesized in code; not in headless runs (tests stay fast)
	if DisplayServer.get_name() != "headless":
		klang = Klang.new()
		klang.spiel = self
		add_child(klang)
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
	tageslicht = Tageslicht.new()
	tageslicht.spiel = self
	tageslicht.kulisse = kulisse
	add_child(tageslicht)
	wetter = preload("res://skripte/wetter.gd").new()
	wetter.spiel = self
	wetter.welt = welt
	add_child(wetter)
	bienen = preload("res://skripte/bienen.gd").new()
	bienen.spiel = self
	add_child(bienen)
	waldtiere = preload("res://skripte/waldtiere.gd").new()
	waldtiere.spiel = self
	add_child(waldtiere)
	falter = preload("res://skripte/falter.gd").new()
	falter.spiel = self
	add_child(falter)
	if DisplayServer.get_name() != "headless" or args.has("ki"):
		geist = preload("res://skripte/geist.gd").new()
		geist.spiel = self
		add_child(geist)
		if args.has("ki"): geist.modell = args["ki"]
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
	vorratslager = Handwerk.startvorrat()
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
	grummel_naechster = 900.0
	welt.hoehlenaugen = false
	welt.hoehlen.clear()
	welt.queue_redraw()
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
	pflege_zaehler = {}
	graeber = []
	zaun = 0.0
	kaelte = 0.0
	frost_timer = 0.0
	frost_naechster = 1500.0
	frost_rest = 0.0
	if grab_knoten: grab_knoten.queue_redraw()
	letzte_empfaengnis = -1.0e9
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
	bienen.neu(saat)
	waldtiere.neu(saat)
	_objekt(C.K_NEST, Vector2(1560, 0), 1)
	_objekt(C.K_NEST, Vector2(3880, 0))
	for x in welt.FRUCHTWURZELN:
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
	var m = Arbeitsplatz.new() if kat >= C.K_ARBEIT else Einrichtung.new()
	m.spiel = self
	m.kat = kat
	m.ebene = e
	m.position = Vector2(x, welt.boden_y(x, e))
	moebel_knoten.add_child(m)
	moebel.append(m)
	return m


func _standard_moebel() -> void:
	for d in [[C.K_VORRAT, 1000, 0], [C.K_HERD, 1360, 0], [C.K_BECKEN, 1550, 0],
		[C.K_WERKBANK, 1070, 2], [C.K_GLOCKE, 1330, 2], [C.K_BECKEN, 2845, 0],
		[C.K_HERD, 3370, 0], [C.K_VORRAT, 3530, 0], [C.K_GLOCKE, 4220, 0]]:
		_moebel(d[0], d[1], d[2])
	_arbeitsplaetze_ergaenzen()


func _hain_bevoelkern() -> void:
	for x in [-1650.0, -1380.0, -1120.0, -860.0, -560.0]:
		var px := _pflanzenplatz(x + rng.randf_range(-40, 40))
		if not is_finite(px): continue
		var p := _neue_pflanze(px)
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
	if pflanzen.size() >= C.MAX_PFLANZEN or not _pflanzenplatz_frei(x):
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


## 12.12.2026: adults used to count against the breeding cap, so one same-aged generation
## blocked all births for hours and then died of old age together (seed 12). Now only the
## young and unborn are limited (MAX_KINDER), plus the hard total MAX_GESAMT.
func platz_frei() -> bool:
	var jung := 0
	var eier := _zaehle(C.K_EI)
	for w in alle_wesen:
		if not w.tot and w.lebensphase() in ["Baby", "Kind"]:
			jung += 1
		if not w.tot and w.schwanger >= 0.0:
			eier += 1  # a birth sac on the way
	return jung + eier < C.MAX_KINDER and lebende() + eier < C.MAX_GESAMT


## 12.12.2026: births close together form one same-aged cohort that later dies within an hour
## (seed 12 died out with 11 adults of one age). Conceptions are spaced: the fuller the island,
## the longer the gap (up to BRUTABSTAND when full). Player-made birth sacs are not affected.
const BRUTABSTAND := 900.0
func empfaengnis_erlaubt() -> bool:
	return platz_frei() and zeit - letzte_empfaengnis >= BRUTABSTAND * float(lebende()) / C.MAX_GESAMT


## 12.12.2026: a small population can lose one sex entirely (seed 12: only females left).
## If one sex is missing or two behind among the not-yet-old, the child gets that sex.
func _geschlecht_ausgleich(g) -> void:
	var w := 0
	var m := 0
	for x in alle_wesen:
		if x.tot or x.lebensphase() == "Alt": continue
		if x.weiblich(): w += 1
		else: m += 1
	for o in objekte:
		if o.kat == C.K_EI:
			if o.daten["genom"].weiblich(): w += 1
			else: m += 1
	if m == 0 and w > 0 or w - m >= 2: g.gene["geschlecht"] = 1.0
	elif w == 0 and m > 0 or m - w >= 2: g.gene["geschlecht"] = 0.0


func ei_legen(mutter: Node2D) -> void:
	if mutter.vater_genom == null:
		return
	var kind_genom = Genom.kreuzen(mutter.genom, mutter.vater_genom, rng)
	_geschlecht_ausgleich(kind_genom)
	var o := _objekt(C.K_EI, Vector2(mutter.position.x - mutter.blick * 30.0, 0), mutter.ebene)
	o.daten = {"genom": kind_genom,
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
	Klang.ton("grummel", g.position, 1.0, 0.9)
	_hoehlenblick()
	hud.zeige(tr("Ein Grummel kommt aus seiner Höhle!"))
	return g


## The player says something (text box). Pointing at a thing teaches its name to the creatures nearby;
## otherwise words the selected creature knows are a command, unknown words name what it is doing.
## 13.12.2026: the thing shown stays fixed while typing (lehr_ziel), list words count in German and English,
## the nearest learner repeats the word, and the player hears when nobody was close enough.
func sagen(text: String) -> void:
	text = text.strip_edges().to_lower()
	if text == "" or auswahl == null:
		return
	var woerter := Wortschatz.zerlegen(text)
	var kat: int = lehr_ziel["kat"] if not lehr_ziel.is_empty() else _gezeigt()
	var p: Vector2 = lehr_ziel["pos"] if not lehr_ziel.is_empty() else hand_pos
	Sinne.grosse_stimme(text, p.x if kat >= 0 else auswahl.position.x, kat)
	if kat >= 0 and woerter.size() == 1:
		var lerner: Node2D = null
		for w in alle_wesen:
			if not w.tot and absf(w.position.x - p.x) < 400.0 and not (w.aktion == C.A_RUHEN and w.am_ziel):
				w.lernen_nomen(woerter[0], kat)
				if absf(p.x - w.position.x) > 6.0:
					w.blick = signf(p.x - w.position.x)  # looks at what is shown
				if lerner == null or absf(w.position.x - p.x) < absf(lerner.position.x - p.x):
					lerner = w
		var schl := Wortschatz.schluessel(woerter[0], Wortschatz.kat_konzept(kat), "n")
		if lerner == null:
			hud.zeige(tr("Niemand ist nah genug, um zuzuhören."))
			return
		lerner.nachsprechen(schl)
		hud.zeige("„%s“ = %s" % [_mit_uebersetzung(schl), tr(Wortschatz.kat_konzept(kat))])
		return
	var bekannt := false
	for wort in woerter:
		if auswahl.wortstaerke(wort) >= auswahl.WORT_SICHER:
			bekannt = true
	if bekannt or woerter.size() > 1:
		auswahl.befehlen(text)
	elif auswahl.aktion >= 0:
		auswahl.lernen_verb(woerter[0], auswahl.aktion)
		var schl := Wortschatz.schluessel(woerter[0], Wortschatz.akt_konzept(auswahl.aktion), "v")
		auswahl.nachsprechen(schl)
		hud.zeige("„%s“ = %s" % [_mit_uebersetzung(schl), tr(C.AKT_NAMEN[auswahl.aktion])])


## "Apfel (apple)" for list words, own names as they are.
func _mit_uebersetzung(schl: String) -> String:
	var u := Wortschatz.uebersetzung(schl)
	return Wortschatz.zeige(schl) + (" (%s)" % u if u != "" else "")


## What the text box will do with a word, shown above it while typing.
func lehr_hinweis() -> String:
	if not lehr_ziel.is_empty():
		return tr("Du zeigst auf: %s – ein Wort gibt ihm einen Namen") % tr(Wortschatz.kat_konzept(lehr_ziel["kat"]))
	if auswahl and auswahl.aktion >= 0:
		return tr("%s tut gerade: %s – ein neues Wort benennt das, bekannte Wörter sind ein Befehl") % [
			auswahl.name_text, tr(C.AKT_NAMEN[auswahl.aktion])]
	return tr("Zeige mit der Maus auf etwas und drücke Enter, um es zu benennen")


## 13.12.2026: remembers what the hand rests on (0.3 s), so moving to the text box keeps it shown.
func _zeigen_merken() -> void:
	if eingabe == null or eingabe.has_focus() or not hand_aktiv():
		return
	var t := Time.get_ticks_msec() / 1000.0
	var k := _gezeigt()
	if k < 0:
		_zeige_kand = {}
	elif _zeige_kand.get("kat", -1) != k:
		_zeige_kand = {"kat": k, "seit": t}
	elif t - float(_zeige_kand["seit"]) > 0.3:
		zeige_ziel = {"kat": k, "pos": hand_pos, "t": t}


func _eingabe_offen() -> void:
	var k := _gezeigt()
	if k >= 0:
		lehr_ziel = {"kat": k, "pos": hand_pos}
	elif not zeige_ziel.is_empty() and Time.get_ticks_msec() / 1000.0 - float(zeige_ziel["t"]) < 2.5:
		lehr_ziel = zeige_ziel.duplicate()
	else:
		lehr_ziel = {}
	_vorschlaege_neu(eingabe.text)


func _eingabe_zu() -> void:
	lehr_ziel = {}
	zeige_ziel = {}
	wortleiste.visible = false


## Suggestions: list words for the shown thing or action first; with nothing typed in command mode,
## the words the selected creature already knows.
func _vorschlaege_neu(text: String) -> void:
	for b in wortleiste.get_children():
		b.queue_free()
	var teile := text.strip_edges().split(" ", false)
	var anfang: String = teile[-1] if teile.size() > 0 and not text.ends_with(" ") else ""
	var konz := ""
	if not lehr_ziel.is_empty():
		konz = Wortschatz.kat_konzept(lehr_ziel["kat"])
	elif auswahl and auswahl.aktion >= 0 and teile.size() <= 1:
		konz = Wortschatz.akt_konzept(auswahl.aktion)
	wort_vorschlaege = Wortschatz.vorschlaege(anfang, konz, 6)
	if wort_vorschlaege.is_empty() and lehr_ziel.is_empty() and auswahl:
		for w in auswahl.wortliste():
			if anfang == "" or Wortschatz._norm(w).begins_with(Wortschatz._norm(anfang)):
				wort_vorschlaege.append(w)
		wort_vorschlaege = wort_vorschlaege.slice(0, 6)
	for v in wort_vorschlaege:
		var wort: String = v if v is String else Wortschatz.zeige(Wortschatz.eintrag(v)[0].to_lower())
		var anzeige := wort
		if not v is String:
			anzeige += "  · " + Wortschatz.uebersetzung(Wortschatz.eintrag(v)[0].to_lower())
		var b := _knopf(wortleiste, anzeige, _vorschlag_nehmen.bind(wort))
		b.add_theme_font_size_override("font_size", 14)
	wortleiste.visible = eingabe.has_focus() and not wort_vorschlaege.is_empty()


## Replaces the word being typed with the suggestion; teaching a name (one word) says it at once.
func _vorschlag_nehmen(wort: String, sofort := true) -> void:
	var teile := eingabe.text.strip_edges().split(" ", false)
	if teile.size() > 0 and not eingabe.text.ends_with(" "):
		teile.remove_at(teile.size() - 1)
	teile.append(wort.to_lower())
	var neu := " ".join(teile)
	if sofort and not lehr_ziel.is_empty():
		sagen(neu)
		eingabe.clear()
		eingabe.release_focus()
		return
	eingabe.text = neu + " "
	eingabe.caret_column = eingabe.text.length()
	_vorschlaege_neu(eingabe.text)


## Category of the thing the hand points at (-1 = nothing).
func _gezeigt() -> int:
	if not hand_aktiv():
		return -1
	var ding := _objekt_bei(hand_pos, 30, false)
	if ding and ding.kat != C.K_EI: return ding.kat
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
	# animals, bees and lights in the sky have names too
	var s: int = waldtiere.bei(hand_pos)
	if s < 0: s = bienen.bei(hand_pos)
	if s < 0 and falter: s = falter.bei(hand_pos)
	if s < 0 and not welt.im_haus(hand_pos.x): s = tageslicht.kulisse.gestirn_bei(get_canvas_transform() * hand_pos)
	return C.SCHAU_AB + s if s >= 0 else -1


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


## 12.12.2026: a creature buried the body: it leaves the world, a small stone remains.
func grab_platz(i: int) -> float:
	return FRIEDHOF_X - 23.0 + (i % GRAEBER_MAX) * 18.0

func begraben(w: Node2D) -> void:
	graeber.append([w.name_text, w.generation])
	if graeber.size() > GRAEBER_MAX: graeber.pop_front()
	alle_wesen.erase(w)
	if auswahl == w: auswahl = null
	w.queue_free()
	grab_knoten.queue_redraw()

func _frost(dt: float) -> void:
	frost_timer += dt
	if frost_rest > 0.0:
		frost_rest -= dt
		kaelte = move_toward(kaelte, 1.0, dt / 60.0)
		if frost_rest <= 0.0:
			hud.zeige(tr("Die Kälte lässt nach"))
	else:
		kaelte = move_toward(kaelte, 0.0, dt / 60.0)
		if frost_timer > frost_naechster:
			frost_timer = 0.0
			frost_naechster = rng.randf_range(1200.0, 2400.0)
			frost_rest = rng.randf_range(300.0, 480.0)
			hud.zeige(tr("Frost zieht über die Insel"))
	if frost_farbe:
		frost_farbe.color = Tageslicht.weltfarbe(zeit,kaelte)

## Warm enough: inside the house or near a burning hearth on the same floor.
func warm_bei(w: Node2D) -> bool:
	if w.ebene > 0 or welt.im_haus(w.position.x): return true
	for m in moebel:
		if m.kat == C.K_HERD and m.ebene == w.ebene and m.aktiv and m.brennstoff > 0 and absf(m.position.x - w.position.x) < 220.0: return true
	return false

func zaun_dicht() -> bool:
	return zaun > ZAUN_DICHT

func _zaun_zeichnen() -> void:
	if zaun <= 0.0: return
	# 13.12.2026 field book: pointed pickets on two rails, set into the ground (were flat bars)
	var ci: Node2D = grab_knoten
	var holz: Color = S.HOLZ if zaun_dicht() else S.HOLZ_DUNKEL
	var y0: float = welt.boden_y(ZAUN_X)
	if zaun_dicht():
		for ry in [22.0, 10.0]:
			var schiene := PackedVector2Array([Vector2(ZAUN_X - 27, y0 - ry - 1.5), Vector2(ZAUN_X + 27, y0 - ry - 1.5), Vector2(ZAUN_X + 27, y0 - ry + 1.5), Vector2(ZAUN_X - 27, y0 - ry + 1.5)])
			S.lasur(ci, schiene, holz.darkened(0.1))
			ci.draw_polyline(schiene + PackedVector2Array([schiene[0]]), S.UMRISS, 0.9, true)
	for i in 5:
		var x := ZAUN_X - 24.0 + i * 12.0
		var y: float = welt.boden_y(x) + 2.0  # set into the turf
		var h := 30.0 * (0.4 + 0.6 * zaun) if i % 2 == 0 or zaun_dicht() else 12.0
		var latte := PackedVector2Array([Vector2(x - 2.2, y), Vector2(x - 2.2, y - h + 3), Vector2(x, y - h - 1), Vector2(x + 2.2, y - h + 3), Vector2(x + 2.2, y)])
		S.lasur(ci, latte, holz)
		ci.draw_line(Vector2(x + 0.8, y - 1), Vector2(x + 0.8, y - h + 4), Color(S.UMRISS, 0.3), 0.6, true)
		ci.draw_polyline(latte, S.UMRISS, 1.0, true)

func _graeber_zeichnen() -> void:
	_zaun_zeichnen()
	# 13.12.2026 field book: weathered round-headed sandstone, slightly leaning, in a small grass mound
	var ci: Node2D = grab_knoten
	for i in graeber.size():
		var x := grab_platz(i)
		var y: float = welt.boden_y(x)
		var neigung: float = (S.rausch(x * 0.37 + i) - 0.5) * 0.16
		var stein := PackedVector2Array([Vector2(-6, 2), Vector2(-6, -13)])
		for k in 9:
			var a := PI + PI * k / 8.0
			stein.append(Vector2(cos(a) * 6.0, -13.0 + sin(a) * 6.0))
		stein.append(Vector2(6, -13))
		stein.append(Vector2(6, 2))
		var t := Transform2D(neigung, Vector2(x, y))
		var welt_stein := t * stein
		S.lasur(ci, welt_stein, S.FELS.lerp(S.FELS_HELL, 0.25 + S.rausch(x) * 0.2))
		var schatten := t * PackedVector2Array([Vector2(1.5, 2), Vector2(1.5, -14), Vector2(4, -17), Vector2(6, -13), Vector2(6, 2)])
		S.schraffur(ci, schatten, 1.1, 1.8, 0.35)
		ci.draw_polyline(welt_stein, S.UMRISS, 1.1, true)
		# engraved cross
		ci.draw_line(t * Vector2(0, -15), t * Vector2(0, -6), Color(S.UMRISS, 0.75), 1.1, true)
		ci.draw_line(t * Vector2(-3, -12), t * Vector2(3, -12), Color(S.UMRISS, 0.75), 1.1, true)
		# grass mound over the base
		var huegel := PackedVector2Array()
		for k in 13:
			var a := PI + PI * k / 12.0
			huegel.append(Vector2(x + cos(a) * 10.0, y + 2.0 + sin(a) * 3.5))
		S.lasur(ci, huegel, S.GRAS)
		ci.draw_polyline(huegel, Color(S.GRAS_DUNKEL, 0.9), 0.9, true)


func _fruechte_am_baum() -> int:
	var n := 0
	for o in objekte:
		if o.kat == C.K_FRUCHT and o.ebene == 0 and not o.daten.has("honig") and absf(o.position.x - welt.BAUM_X) < 300.0:
			n += 1
	return n


func _sim(dt: float) -> void:
	zeit += dt
	_frost(dt)
	if zaun > 0.0:
		var vorher := zaun_dicht()
		zaun = maxf(0.0, zaun - dt / 2400.0)
		if vorher != zaun_dicht() or int(zaun * 20) != int((zaun + dt / 2400.0) * 20): grab_knoten.queue_redraw()
	for m in moebel:
		m.sim(dt)
	feld_timer += dt
	if feld_timer >= 50:
		feld_timer = 0
		for x in welt.FRUCHTWURZELN:
			var nah := 0
			for o in objekte:
				if o.kat == C.K_FRUCHT and not o.daten.has("honig") and absf(o.position.x - x) < 200:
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
	# 12.12.2026: count only fruit near the tree; far-away food roots and grove berries
	# used to fill the global cap so a lonely survivor got no fruit from the house tree
	if frucht_timer > 20.0 and _fruechte_am_baum() < 3 + n:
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
	_hoehlenblick()
	bienen.sim(dt)
	waldtiere.sim(dt)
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
	if not eingabe.has_focus() and not menue.visible and not (arbeitsfenster and arbeitsfenster.visible):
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
	_zeigen_merken()
	seit_autosave += delta
	if seit_autosave > AUTOSAVE:
		_speichern()


# ---------------------------------------------------------------- input

## Eyes warn during the final 45 seconds before a visit, then leave with the Grummel.
func _hoehlenblick() -> void:
	var sichtbar := grummel.is_empty() and grummel_timer >= maxf(0, grummel_naechster - 45)
	if welt.hoehlenaugen != sichtbar:
		welt.hoehlenaugen = sichtbar
		welt.dynamik_neu()

func _wurfbogen(ci: CanvasItem) -> void:
	if not getragen or getragen.kat != C.K_BALL or not auswahl or auswahl.tot:
		return
	if welt.ebene_bei(getragen.position) != auswahl.ebene:
		return
	var zielpunkt: Vector2 = auswahl.position - Vector2(0, 24)
	var flug := clampf(absf(zielpunkt.x - getragen.position.x) / 420.0, 0.35, 1.2)
	var v: Vector2 = (zielpunkt - getragen.position) / flug - Vector2(0, 450 * flug)
	for i in 21:
		var t := flug * i / 20.0
		ci.draw_circle(getragen.position + v * t + Vector2(0, 450 * t * t), 2, Color("c4a572"), true, -1.0, true)
	ci.draw_arc(zielpunkt, 20, 0, TAU, 24, Color("c4a572"), 2, true)

## Ballistic pass with a readable upward arc; the creature notices the incoming toy.
func _zuwerfen(w: Node2D) -> void:
	var o = getragen
	if welt.ebene_bei(o.position) != w.ebene:
		hud.zeige(tr("Zum Zuwerfen die Kugel auf dieselbe Etage tragen."))
		return
	var zielpunkt: Vector2 = w.position - Vector2(0, o.radius() + 8)
	var flug := clampf(absf(zielpunkt.x - o.position.x) / 420.0, 0.35, 1.2)
	o.ebene = welt.ebene_bei(o.position)
	o.geschw = (zielpunkt - o.position) / flug - Vector2(0, 450 * flug)
	o.getragen = false
	getragen = null
	w._beenden()
	w.triebe_vorher = w.triebe.duplicate()
	w.extern = 0
	w.ziel = o
	w.ziel_kat = C.K_BALL
	w.aktion = C.A_SPIELEN
	w.am_ziel = false
	w.angekommen = false
	w.aktion_zeit = 0
	w.gesamt_zeit = 0
	hud.zeige(tr("Klangkugel zugeworfen."))

## Releasing over a Control must also end a drag; GUI consumption used to strand it.
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		_fallenlassen()

func _fallenlassen() -> void:
	if not is_instance_valid(getragen):
		getragen = null
		return
	getragen.getragen = false
	getragen.ebene = welt.ebene_bei(getragen.position)
	getragen.geschw = trage_geschw.limit_length(900.0)
	getragen = null

func _unhandled_input(e: InputEvent) -> void:
	if hud.stammbaum_sichtbar and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_T]:
		_stammbaum_wechsel()
		return
	if arbeitsfenster and arbeitsfenster.visible:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE, KEY_W]:
			_arbeit_wechsel()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		_menue_wechsel()
		return
	if menue and menue.visible:
		return
	if e is InputEventMouseMotion:
		var neu: Vector2 = get_canvas_transform().affine_inverse()*e.position
		trage_geschw = (neu - hand_pos) / maxf(get_process_delta_time(), 0.001)
		hand_pos = neu
		hand_zuletzt = zeit
	elif e is InputEventMouseButton:
		eingabe.release_focus()
		hand_pos = get_canvas_transform().affine_inverse()*e.position
		hand_zuletzt = zeit
		var w := _wesen_bei(hand_pos)
		if e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and getragen and getragen.kat == C.K_BALL and auswahl and not auswahl.tot:
			_zuwerfen(auswahl)
			return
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
				var o := _objekt_bei(hand_pos)
				if o:
					getragen = o
					o.getragen = true
					trage_geschw = Vector2.ZERO
					if o.kat == C.K_BALL:
						hud.zeige(tr("Rechtsklick: zur ausgewählten Kreatur werfen."))
				var biene: String = bienen.beruehren(hand_pos) if getragen == null else ""
				if biene == "" and getragen == null: biene = waldtiere.beruehren(hand_pos)
				if biene != "": hud.zeige(biene)
				elif getragen == null:
					for m in moebel:
						if m.treffer(hand_pos):
							hud.zeige(m.beruehren())
							break
		elif not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and getragen:
			_fallenlassen()
		elif e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and w:
			w.klapsen()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE:
				_pause()
			KEY_ENTER, KEY_KP_ENTER:
				eingabe.grab_focus()
			KEY_W:
				_arbeit_wechsel()
			KEY_PAGEUP:
				hud.gehirn_seite = posmod(hud.gehirn_seite - 1, 3)
			KEY_PAGEDOWN:
				hud.gehirn_seite = posmod(hud.gehirn_seite + 1, 3)
			KEY_B:
				_ansicht("gehirn")
			KEY_K:
				_ansicht("koerper")
			KEY_H:
				hud.tafel_falten()
			KEY_N:
				if geist and geist.modell != "": _ansicht("sinne")
				else: hud.zeige(tr("Die Sinne zeigt der KI-Geist (Menü)."))
			KEY_T:
				_stammbaum_wechsel()
			KEY_TAB:
				_naechstes()
			KEY_F:
				folgen = true
				hud.zeige(tr("Kamera folgt"))
			KEY_F5:
				_speichern()


## Resolve overlapping props by the closest centre, not insertion order.
func _objekt_bei(p: Vector2, zusatz := 8.0, fruchtblasen := true) -> Node2D:
	var nah: Node2D = null
	var abstand := INF
	for o in objekte:
		if o.getragen or not fruchtblasen and o.kat == C.K_EI: continue
		var d: float = o.position.distance_to(p)
		if d < o.radius() + zusatz and d < abstand:
			nah = o
			abstand = d
	return nah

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
	# Keep ink contours at display resolution; the former pixel-grid pass hid fine curves.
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
	_knopf(leiste, tr("Handwerk (W)"), _arbeit_wechsel)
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
	eingabe.focus_entered.connect(_eingabe_offen)
	eingabe.focus_exited.connect(_eingabe_zu)
	eingabe.text_changed.connect(_vorschlaege_neu)
	eingabe.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.keycode == KEY_TAB:
			if not wort_vorschlaege.is_empty():
				var v = wort_vorschlaege[0]
				_vorschlag_nehmen(v if v is String else Wortschatz.zeige(Wortschatz.eintrag(v)[0].to_lower()), false)
			eingabe.accept_event())
	ebene.add_child(eingabe)
	wortleiste = HBoxContainer.new()
	wortleiste.theme = thema
	wortleiste.alignment = BoxContainer.ALIGNMENT_CENTER
	wortleiste.add_theme_constant_override("separation", 6)
	wortleiste.anchor_left = 0.0
	wortleiste.anchor_right = 1.0
	wortleiste.anchor_top = 1.0
	wortleiste.anchor_bottom = 1.0
	wortleiste.offset_top = -134
	wortleiste.offset_bottom = -104
	wortleiste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wortleiste.visible = false
	ebene.add_child(wortleiste)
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
	t.set_color("font_pressed_color", "Button", S.PANEL)
	t.set_color("font_placeholder_color", "LineEdit", S.TEXT_DUNKEL)
	t.set_color("caret_color", "LineEdit", S.AKZENT)
	return t


## Brain and body view share the right side: opening one closes the other.
func _ansicht(welche: String) -> void:
	hud.stammbaum_sichtbar = false
	hud.gehirn_sichtbar = welche == "gehirn" and not hud.gehirn_sichtbar
	hud.koerper_sichtbar = welche == "koerper" and not hud.koerper_sichtbar
	hud.sinne_sichtbar = welche == "sinne" and not hud.sinne_sichtbar


func _stammbaum_wechsel() -> void:
	hud.stammbaum_sichtbar = not hud.stammbaum_sichtbar
	if hud.stammbaum_sichtbar and is_instance_valid(hud.familientafel) and auswahl:
		hud.familientafel.fokus = auswahl.id
		hud.familientafel.erstmalig = true
		hud.familientafel.signatur = ""
	hud.gehirn_sichtbar = false
	hud.koerper_sichtbar = false
	hud.sinne_sichtbar = false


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
	arbeitsfenster = null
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
	var d := {"version": 6, "kategorien": C.KATEGORIEN, "vorratslager": vorratslager, "hoehlen": welt.hoehlen, "moebel": moebel.map(func(m): return m.speichern()), "feld_timer": feld_timer, "grummel": grummel.map(func(g): return g.speichern()),
		"pflanzen": pflanzen.map(func(p): return p.speichern()), "tiere": tiere.map(func(t): return t.speichern()),
		"verlauf": verlauf, "oeko_timer": [tier_timer, samen_timer, verlauf_timer],
		"timer": [frucht_timer, pilz_timer, kraut_timer, grummel_timer, grummel_naechster], "zeit": zeit, "letzte_empfaengnis": letzte_empfaengnis, "naechste_id": naechste_id, "stammbaum": stammbaum, "graeber": graeber, "zaun": zaun, "bienen": bienen.speichern(), "frost": [kaelte, frost_timer, frost_naechster, frost_rest],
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
	if typeof(d) != TYPE_DICTIONARY or not d.get("version", 0) in [2, 3, 4, 5, 6]:
		return false  # saves from v0.1 are not compatible
	var alte_kat: int = {2: 7, 3: 9, 4: 10, 5: 15}.get(d["version"], d.get("kategorien", C.KATEGORIEN))
	_neue_welt(0)
	for o in objekte:
		o.queue_free()
	objekte.clear()
	for w in alle_wesen:
		w.queue_free()
	alle_wesen.clear()
	auswahl = null
	vorratslager = d.get("vorratslager", Handwerk.startvorrat())
	welt.hoehlen = d.get("hoehlen", [])
	welt.queue_redraw()
	zeit = d["zeit"]
	letzte_empfaengnis = d.get("letzte_empfaengnis", -1.0e9)
	naechste_id = d["naechste_id"]
	stammbaum = d["stammbaum"]
	graeber = d.get("graeber", [])
	zaun = d.get("zaun", 0.0)
	var fr: Array = d.get("frost", [0.0, 0.0, 1500.0, 0.0])
	kaelte = fr[0]
	frost_timer = fr[1]
	frost_naechster = fr[2]
	frost_rest = fr[3]
	bienen.laden(d.get("bienen", []))
	grab_knoten.queue_redraw()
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
	_raumaufteilung_migrieren()
	_arbeitsplaetze_ergaenzen()
	_pflanzen_entzerren()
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
	_hoehlenblick()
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
	rahmen.offset_top = -300
	rahmen.offset_bottom = 300
	var stil := StyleBoxFlat.new()
	stil.bg_color = preload("res://skripte/stimmung.gd").PANEL
	stil.border_color = preload("res://skripte/stimmung.gd").PANEL_RAND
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
	_knopf(liste, tr("Handwerk & Vorräte (W)"), _arbeit_wechsel)
	_knopf(liste, tr("Neue Fruchtblase"), neues_ei)
	_knopf(liste, "Deutsch / English", _sprache_wechsel)
	if klang:
		_regler(liste, tr("Musik"), klang.musik_lautst, func(v): klang.setze_lautstaerke(v, klang.klang_lautst))
		_regler(liste, tr("Klänge"), klang.klang_lautst, func(v): klang.setze_lautstaerke(klang.musik_lautst, v))
	if geist: _ki_auswahl(liste)
	_knopf(liste, tr("Neu"), _neu_beginnen)
	_knopf(liste, tr("Beenden"), func(): _speichern(); get_tree().quit())
	var hilfe := Label.new()
	hilfe.text = tr("Klangkugel halten + Rechtsklick: zur Auswahl werfen.\nMöbel anklicken, um sie zu benutzen.\nLehren: auf etwas zeigen, Enter, Wort tippen (Tab ergänzt).\nStreicheln gleich nach einem Wort lobt es, ein Klaps berichtigt.\nA / D: Kamera · F: Folgen · H: Tafel · Esc: Menü")
	hilfe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hilfe.add_theme_font_size_override("font_size", 13)
	liste.add_child(hilfe)
	menue.hide()


## Local model for the creatures' minds: off, or one of the models installed on this computer.
func _ki_auswahl(eltern: Node) -> void:
	var zeile := HBoxContainer.new()
	var name := Label.new()
	name.text = tr("KI-Geist")
	name.custom_minimum_size.x = 110
	zeile.add_child(name)
	var wahl := OptionButton.new()
	wahl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wahl.focus_mode = Control.FOCUS_NONE
	zeile.add_child(wahl)
	eltern.add_child(zeile)
	var fuellen := func():
		if not is_instance_valid(wahl): return
		wahl.clear()
		wahl.add_item(tr("aus"))
		wahl.tooltip_text = tr("Das Modell teilt sich die Grafikkarte mit dem Spiel. Lass ihr etwa 3 GB frei, sonst ruckelt es.")
		for m in geist.modelle:
			wahl.add_item("%s · %.0f GB" % [m, geist.groessen.get(m, 0.0)])
			if m == geist.modell: wahl.select(wahl.item_count - 1)
		if geist.modelle.is_empty():
			wahl.add_item(tr("kein lokales Modell (Ollama)"))
			wahl.set_item_disabled(1, true)
			wahl.tooltip_text = tr("Ollama von ollama.com installieren und ein Modell laden, zum Beispiel: ollama pull qwen3:8b")
	fuellen.call()
	geist.modelle_da.connect(fuellen)
	wahl.tree_exiting.connect(func(): if geist.modelle_da.is_connected(fuellen): geist.modelle_da.disconnect(fuellen))
	wahl.item_selected.connect(func(i): geist.waehlen(geist.modelle[i - 1] if i > 0 else ""))
	menue.visibility_changed.connect(func(): if menue.visible: geist.modelle_suchen())


func _regler(eltern: Node, text: String, wert: float, aenderung: Callable) -> void:
	var zeile := HBoxContainer.new()
	var name := Label.new()
	name.text = text
	name.custom_minimum_size.x = 110
	zeile.add_child(name)
	var r := HSlider.new()
	r.min_value = 0.0
	r.max_value = 1.0
	r.step = 0.05
	r.value = wert
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.value_changed.connect(aenderung)
	# book palette: a pen-line groove, the filled part in the accent colour
	var rille := StyleBoxFlat.new()
	rille.bg_color = Color(S.UMRISS, 0.25)
	rille.content_margin_top = 3
	rille.content_margin_bottom = 3
	var voll := StyleBoxFlat.new()
	voll.bg_color = S.AKZENT
	voll.content_margin_top = 3
	voll.content_margin_bottom = 3
	r.add_theme_stylebox_override("slider", rille)
	r.add_theme_stylebox_override("grabber_area", voll)
	r.add_theme_stylebox_override("grabber_area_highlight", voll)
	zeile.add_child(r)
	eltern.add_child(zeile)


func _arbeitsplaetze_ergaenzen() -> void:
	for i in Handwerk.REZEPTE.size():
		var k := C.K_ARBEIT + i
		var d: Dictionary = Handwerk.REZEPTE[i]
		var plaetze := [Vector2(d.x, d.ebene)]
		if d.id == "stoke": plaetze.append(Vector2(1120, 0))
		if d.id == "woodcut": plaetze.append(Vector2(650, 0))
		if d.id == "split": plaetze.append(Vector2(1820, 0))
		for p in plaetze:
			if moebel.any(func(m): return m.kat == k and is_equal_approx(m.position.x, p.x) and m.ebene == int(p.y)): continue
			_moebel(k, p.x, int(p.y))

func arbeitsauftrag(m: Node2D) -> String:
	if not auswahl or auswahl.tot: return tr("Wähle zuerst ein lebendes Wesen.")
	if not m.verfuegbar(): return m.hinweis()
	var w = auswahl
	if m.has_method("frei_fuer") and not m.frei_fuer(w): return tr("Besetzt: %s arbeitet hier") % m.arbeiter.name_text
	w._beenden()
	w.ziel = m
	w.ziel_kat = m.kat
	w.aktion = C.A_SPIELEN
	w.arbeitsauftrag = true
	w.am_ziel = false
	w.angekommen = false
	w.aktion_zeit = 0
	w.gesamt_zeit = 0
	w.extern = 0
	w.triebe_vorher = w.triebe.duplicate()
	w.gedanke = tr(Handwerk.rezept(m.kat).verb)
	return tr("Auftrag: %s") % tr(Handwerk.rezept(m.kat).verb)

func _arbeit_wechsel() -> void:
	if arbeitsfenster and arbeitsfenster.visible:
		arbeitsfenster.hide()
		pause = arbeit_pause
		return
	if menue.visible: _menue_wechsel()
	arbeit_pause = pause
	pause = true
	if not arbeitsfenster:
		arbeitsfenster = Arbeitsfenster.new()
		arbeitsfenster.spiel = self
		hud.get_parent().add_child(arbeitsfenster)
	arbeitsfenster.aufbauen()
	arbeitsfenster.show()


## Only known factory placements migrate; preserve supplies, progress and custom positions.
func _raumaufteilung_migrieren() -> void:
	var regeln := [[C.K_BECKEN,1570,1550,0],[C.K_BECKEN,2820,2845,0],
		[C.K_GLOCKE,1420,1330,2],[C.K_GLOCKE,3990,4220,0],
		[Handwerk.kategorie("filter"),2670,2740,0],[Handwerk.kategorie("mill"),1190,1170,2],
		[Handwerk.kategorie("tea"),1470,1480,1],[Handwerk.kategorie("eat_soup"),3870,4040,0]]
	for m in moebel:
		for regel in regeln:
			if m.kat == regel[0] and m.ebene == regel[3] and is_equal_approx(m.position.x,regel[1]):
				m.position = Vector2(regel[2],welt.boden_y(regel[2],m.ebene))
	for o in objekte:
		if o.kat == C.K_NEST and o.ebene == 0 and not o.getragen and is_equal_approx(o.position.x,3770):
			o.position.x = 3880
			o.position.y = welt.boden_y(3880)-o.radius()


## Conservative mature drawing widths, including table overhangs and tree crowns.
func _platz_halbbreite(m: Node2D) -> float:
	if m.kat >= C.K_ARBEIT:
		return 52.0 if m.rezept().art == "tree" else 42.0
	match m.kat:
		C.K_VORRAT: return 35.0
		C.K_GLOCKE: return 34.0
		C.K_BECKEN: return 38.0
	return 42.0


func _pflanzenplatz_frei(x: float, ausnahme: Node2D = null) -> bool:
	if not welt.pflanze_erlaubt(x) or not bienen.frei(x, 60.0): return false
	if x >= grab_platz(0)-38 and x <= grab_platz(GRAEBER_MAX-1)+38: return false
	for m in moebel:
		if m.ebene == 0 and absf(x-m.position.x) < _platz_halbbreite(m)+38.0: return false
	for o in objekte:
		if o.kat == C.K_NEST and o.ebene == 0 and absf(x-o.position.x) < 73.0: return false
	for wurzel in welt.FRUCHTWURZELN:
		if absf(x-wurzel) < 66.0: return false
	for p in pflanzen:
		if p != ausnahme and absf(x-p.position.x) < 90.0: return false
	return true


func _pflanzenplatz(x: float, ausnahme: Node2D = null) -> float:
	# a coarse look nearby, then a fine one across the island, so narrow gaps are found too
	for raster in [[7, 90.0], [320, 13.0]]:
		for schritt in raster[0]:
			for seite in [-1,1]:
				var kandidat: float = x+schritt*raster[1]*seite
				if _pflanzenplatz_frei(kandidat,ausnahme): return kandidat
	return NAN


func _pflanzen_entzerren() -> void:
	for p in pflanzen:
		if _pflanzenplatz_frei(p.position.x,p): continue
		var x := _pflanzenplatz(p.position.x,p)
		if is_finite(x): p.position = Vector2(x,welt.boden_y(x)+2)
