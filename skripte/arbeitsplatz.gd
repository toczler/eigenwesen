extends "res://skripte/einrichtung.gd"
## A learnable workplace. Recipes consume shared supplies atomically on completion.
## Interrupted work persists; depleted harvest sites visibly regrow instead of yielding forever.
const H = preload("res://skripte/handwerk.gd")
const Bild = preload("res://skripte/handwerk_bild.gd")
const Tageslicht = preload("res://skripte/tageslicht.gd")
const Sternkunde = preload("res://skripte/sternkunde.gd")
var bestand := 1
var wachstum := 0.0
var taetig := 0.0
var gestenzeit := 0.0
## 12.12.2026: growing beds can be watered once per cycle (1 raw water): faster regrowth.
## Unwatered beds grow at 2/3 speed, watered at 1.5x.
var gegossen := false
func giessbar() -> bool:
	return rezept().erneuern > 0 and bestand <= 0 and not gegossen
func wachstempo() -> float:
	return 1.5 if gegossen else 0.67

func rezept() -> Dictionary:
	return H.rezept(kat)

## Click the visible tool or crown, rather than only the old seventy-pixel base box.
func treffer(p: Vector2) -> bool:
	var art: String = rezept().art
	var hoehe: float = {"tree":120.0,"well":91.0,"loom":88.0,"oven":83.0,"filter":85.0,"kettle":82.0,"tea":82.0,"soup":82.0,"mortar":82.0,"sew":81.0,"telescope":104.0}.get(art,70.0)
	var breite := 52.0 if art=="tree" else 42.0
	return Rect2(-breite,-hoehe,breite*2,hoehe+8).has_point(p-position)

func dauer() -> float:
	# Filtering trades extra work at the filter for six fewer seconds of fire use.
	if rezept().id == "boil" and kosten().has("filtered_water"): return 2.0
	return float(rezept().dauer)

func kosten() -> Dictionary:
	if rezept().id == "boil" and spiel.vorratslager.get("filtered_water", 0) > 0:
		return {"filtered_water": 1}
	return rezept().kosten

func herd() -> Node:
	var nah: Node = null
	for m in spiel.moebel:
		if m.kat == C.K_HERD and m.ebene == ebene and absf(m.position.x - position.x) <= 360:
			if nah == null or absf(m.position.x - position.x) < absf(nah.position.x - position.x): nah = m
	return nah

func liege() -> Node:
	var nah: Node = null
	for o in spiel.objekte:
		if o.kat == C.K_NEST and o.ebene == ebene and not o.getragen and absf(o.position.x - position.x) < 280:
			if nah == null or float(o.daten.get("polster", 0)) < float(nah.daten.get("polster", 0)): nah = o
	return nah

func hindernis() -> String:
	var d := rezept()
	if d.erneuern > 0 and bestand <= 0:
		return tr("Wächst nach: %d s") % ceili((float(d.erneuern) - wachstum) / wachstempo())
	for k in kosten():
		if int(spiel.vorratslager.get(k, 0)) < int(kosten()[k]):
			return tr("Fehlt: %s") % tr(H.NAMEN[k])
	for k in d.ertrag:
		if int(spiel.vorratslager.get(k, 0)) + int(d.ertrag[k]) > H.GRENZE: return tr("Vorrat voll")
	var feuer = herd()
	if d.hitze and (feuer == null or not feuer.aktiv or feuer.brennstoff <= 0): return tr("Feuer fehlt")
	if d.id == "stars":
		if Tageslicht.nacht(spiel.zeit) < 0.6: return tr("Zu hell für Sterne")
		if spiel.wetter and spiel.wetter.staerke() > 0.15: return tr("Wolken verdecken den Himmel")
	if d.id == "stoke":
		if feuer == null: return tr("Feuer fehlt")
		if feuer.brennstoff >= 1000: return tr("Feuer versorgt")
	if d.id == "mend":
		var bett = liege()
		if bett == null: return tr("Keine Liege in der Nähe")
		if float(bett.daten.get("polster", 0)) >= 0.9: return tr("Liege bereits geflickt")
	return ""

func verfuegbar() -> bool:
	return pause <= 0 and hindernis().is_empty()

## 12.12.2026: need-based supply for self-chosen work only (player orders unaffected).
## Stocked products (>= BEDARF) are not produced further, so labour flows to the meal chain;
## drinking/brewing leave a small clean-water reserve for cooking unless the creature is sick.
const BEDARF := 8
const WASSER_RESERVE := 3
func noetig(w: Node) -> bool:
	var d := rezept()
	if not d.ertrag.is_empty():
		var gedeckt := true
		for k in d.ertrag:
			if int(spiel.vorratslager.get(k, 0)) < BEDARF: gedeckt = false
		if gedeckt: return false
	if d.id == "brew" and int(spiel.vorratslager.get("tea", 0)) == 0 and spiel.alle_wesen.any(func(x): return not x.tot and x.krank > 0.0):
		return true  # 12.12.2026: tea for any sick creature, not only for a sick worker
	if d.id == "drink" or (d.id == "brew" and w.krank <= 0):
		return int(spiel.vorratslager.get("clean_water", 0)) > WASSER_RESERVE
	return true

func sim(dt: float) -> void:
	phase += dt
	pause = maxf(0, pause - dt)
	taetig = maxf(0, taetig - dt)
	if bestand == 0 and rezept().erneuern > 0:
		# 25.12.2026: a proper shower waters the beds under the open sky
		if not gegossen and ebene == 0 and spiel.wetter and spiel.wetter.staerke() > 0.5 and not spiel.welt.im_haus(position.x): gegossen = true
		wachstum += dt * wachstempo()
		if wachstum >= float(rezept().erneuern):
			bestand = 1
			wachstum = 0
			gegossen = false
	# 12.12.2026 frame rate: full rate only while worked; idle stations refresh 8 times a second
	# 13.12.2026: and only near the screen; skipped redraws are caught up in _process
	if arbeitet() or int(phase * 8.0) != int((phase - dt) * 8.0):
		S.neu_zeichnen(self, 420.0)


func _process(_delta: float) -> void:
	S.nachholen(self, 420.0)

func hinweis() -> String:
	var d := rezept()
	var fehlt := hindernis()
	return "%s · %s → %s · %s · %s" % [tr(d.name), H.text(kosten()) if not kosten().is_empty() else tr("Keine Zutaten"), H.text(d.ertrag) if not d.ertrag.is_empty() else tr(d.verb), fehlt if not fehlt.is_empty() else tr("Bereit"), tr("Arbeit: %d %%") % int(arbeit * 100)]

func beruehren() -> String:
	return spiel.arbeitsauftrag(self)

## Physical work needs the correct floor and a reachable tool contact point.
func in_reichweite(w: Node) -> bool:
	return not w.schwebt and w.ebene == ebene and absf(w.position.x - position.x) <= 52.0 * w.groesse()

## Draw activity only while a real worker can still operate this fixture.
func arbeitet() -> bool:
	if taetig <= 0 or not verfuegbar(): return false
	for w in spiel.alle_wesen:
		if not w.tot and w.ziel == self and w.am_ziel and w.aktion == C.A_SPIELEN and in_reichweite(w): return true
	return false

## 12.12.2026: one worker per station. Before, six creatures could work one mill at once
## (six-fold speed, stacked animations). The worker keeps the place while it still targets it,
## e.g. while stepping back after being pushed.
var arbeiter: Node = null
func frei_fuer(w: Node) -> bool:
	if arbeiter == w or not is_instance_valid(arbeiter): return true
	return arbeiter.tot or arbeiter.ziel != self or arbeiter.aktion != C.A_SPIELEN

func benutzen(w: Node, aktion: int, dt: float) -> bool:
	if aktion != C.A_SPIELEN or not in_reichweite(w) or not verfuegbar() or not frei_fuer(w): return false
	arbeiter = w
	taetig = 0.2
	gestenzeit = w.aktion_zeit
	match rezept().art:
		"split", "tree": _schlag(gestenzeit, "hacken", 1.0, 0.8)
		"drum": _schlag(gestenzeit, "trommel", 1.0, 0.9)
		"mortar": _schlag(gestenzeit, "tock", 0.6, 0.4)
	arbeit = minf(1, arbeit + dt / dauer())
	w.triebe[C.LANGEWEILE] = maxf(0, w.triebe[C.LANGEWEILE] - dt * 0.045)
	w.triebe[C.MUEDE] = minf(1, w.triebe[C.MUEDE] + dt * 0.004)
	if arbeit < 0.99999: return true
	var d := rezept()
	# Recheck and charge only at completion. Shared workers cannot double-spend stock.
	for k in kosten(): spiel.vorratslager[k] -= kosten()[k]
	for k in d.ertrag: spiel.vorratslager[k] += d.ertrag[k]
	if d.erneuern > 0:
		bestand = 0
		wachstum = 0
	if d.id == "stoke":
		var feuer = herd()
		feuer.brennstoff = minf(1200, feuer.brennstoff + 240)
		feuer.aktiv = true
		feuer.queue_redraw()
	if d.id == "mend":
		var bett = liege()
		bett.daten["polster"] = 1.0
		bett.queue_redraw()
	_wirkung(w, d.effekt)
	if d.id == "drum":
		for andere in spiel.alle_wesen:
			if andere != w and not andere.tot and andere.ebene == ebene and absf(andere.position.x - position.x) < 260:
				andere.triebe[C.EINSAM] = maxf(0, andere.triebe[C.EINSAM] - 0.1)
				andere._stoff(C.GLUECK, 0.04)
	if d.id == "stars":
		_sternstunde(w)
		return true
	nutzungen += 1
	pause = 2 if d.id != "drum" else 12
	arbeit = 0
	w._sagen(tr("Fertig: %s") % tr(d.verb))
	if d.id != "drum": Klang.ton("kugel", position + Vector2(0, -45), 1.5, 0.22)  # small chime: done
	queue_redraw()
	return true

## One look through the telescope: the next discovery. Friends standing by learn it too if they
## already know everything before it, so knowledge is passed on.
func _sternstunde(w: Node) -> void:
	nutzungen += 1
	pause = 3
	arbeit = 0
	var neu: int = mini(w.sternkunde, Sternkunde.LEHRE.size() - 1)
	var entdeckt: bool = w.sternkunde <= neu
	for x in spiel.alle_wesen:
		if x == w or x.tot or x.ebene != ebene or absf(x.position.x - position.x) > 180.0: continue
		if x.sternkunde == neu and entdeckt:
			x.sternkunde = neu + 1
			x._sagen(Sternkunde.wort(neu) + "?")
		x.triebe[C.EINSAM] = maxf(0.0, x.triebe[C.EINSAM] - 0.1)
	if entdeckt:
		w.sternkunde = neu + 1
		spiel.hud.zeige(tr("%s entdeckt: %s") % [w.name_text, Sternkunde.wort(neu)])
	w._sagen(Sternkunde.wort(neu) + "!")
	Klang.ton("kugel", position + Vector2(0, -80), 2.0, 0.25)
	queue_redraw()

func _wirkung(w: Node, e: Dictionary) -> void:
	var trieb := {"hunger": C.HUNGER, "tired": C.MUEDE, "pain": C.SCHMERZ, "lonely": C.EINSAM, "bored": C.LANGEWEILE}
	var stoff := {"sugar": C.ZUCKER, "adrenaline": C.ADRENALIN, "happy": C.GLUECK}
	for k in e:
		if trieb.has(k): w.triebe[trieb[k]] = clampf(w.triebe[trieb[k]] + e[k], 0, 1)
		elif stoff.has(k): w._stoff(stoff[k], e[k])
		elif k == "cold" and w.krank > 0:
			w.krank = maxf(0, w.krank + e[k])
			if w.krank <= 0: w.immun = w.IMMUN_DAUER

func speichern() -> Dictionary:
	var d := super.speichern()
	d["bestand"] = bestand
	d["wachstum"] = wachstum
	d["gegossen"] = gegossen
	return d

func laden(d: Dictionary) -> void:
	super.laden(d)
	bestand = d.get("bestand", 1)
	wachstum = d.get("wachstum", 0.0)
	gegossen = d.get("gegossen", false)

func _draw() -> void:
	spiel.welt.sockel_gepuffert(self, 38)
	Bild.zeichnen(self)
	if arbeit > 0:
		draw_rect(Rect2(-30, 8, 60, 4), S.UMRISS)
		draw_rect(Rect2(-30, 8, 60 * arbeit, 4), S.AKZENT)
