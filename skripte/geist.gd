extends Node
## A mind for the creatures from a language model on this computer (25.12.2026, off by default).
##
## The model does not steer from above: it is one creature at a time. It gets only what that creature
## sees, hears, smells and feels (sinne.gd), what it went through itself (`erfahrung`, `tagebuch`),
## what it saw others do, where it remembers things to be, and the words it knows. Unknown things are
## described by their looks, never by their use. It answers with an intention, a thought, a few known words and
## sometimes a name for a thing it has tried out. The intention is a strong nudge for the ordinary
## decision, so hunger, fear and exhaustion still win, and the creature's own brain learns from the
## result as always. Names spread to others who hear them.
##
## Only addresses on this machine are allowed; nothing is ever sent over the network.

const C = preload("res://skripte/konst.gd")
const Tageslicht = preload("res://skripte/tageslicht.gd")
const Wortschatz = preload("res://skripte/wortschatz.gd")
const Sinne = preload("res://skripte/sinne.gd")
const Sternkunde = preload("res://skripte/sternkunde.gd")

const WESENHEIT := "Du bist %s, ein kleines, neugieriges Wesen auf einer schwebenden Insel. Du bist kein Mensch und keine Maschine. Du weißt nur, was du siehst, hörst, riechst, fühlst und selbst erlebt hast. Du willst satt, ausgeruht und nicht allein sein, und du probierst gern Neues aus. Was dir geschadet hat, meidest du. Was du nicht kennst, erkundest du, solange es dir gut geht. Hörst du ein Wort und siehst, worum es geht, merk es dir.\nAntworte auf Deutsch als JSON:\nwahl: Nummer dessen, was du jetzt tun willst.\ngedanke: dein Gedanke dazu, höchstens zehn einfache Wörter.\nworte: ein bis drei Wörter, die du laut sagst, nur aus deinen Wörtern; sonst leer.\nname: Hast du ein Ding schon ausprobiert und noch kein Wort dafür, gib dem gewählten Ding ein einzelnes passendes Wort; sonst leer."
const DATEI := "user://ki.cfg"
const KONTEXT := 4096
const TAKT := 5.0  # real seconds between two thoughts
const HOECHSTENS := 24  # choices offered at once

const TUN := ["warten", "umhergehen", "in den Mund stecken", "ausprobieren und benutzen", "dort ausruhen", "weglaufen", "sich ankuscheln"]

var spiel: Node
var modell := ""  # empty = off
var adresse := standard(OS.get_environment("OLLAMA_HOST"))
var modelle: PackedStringArray = []
var status := ""
var geladen := false  # the model sits in memory and answers quickly
var tempo := 0.0  # tokens per second of the last answers, smoothed
var groessen := {}  # model -> size in GB
var _lader: HTTPRequest
var _laedt_seit := -1  # ms ticks while the model is being loaded, else -1
var gedanken := 0  # answers used so far
var _http: HTTPRequest
var _liste: HTTPRequest
var _pause := 2.0
var _wer: Node2D = null
var _optionen: Array = []
var _reihe := 0
signal modelle_da


func _exit_tree() -> void:
	Sinne.an = false
	Sinne.spiel = null


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 90.0  # the first answer has to load the model
	_http.request_completed.connect(_antwort)
	add_child(_http)
	_lader = HTTPRequest.new()
	_lader.timeout = 300.0
	_lader.request_completed.connect(_geladen)
	add_child(_lader)
	_liste = HTTPRequest.new()
	_liste.timeout = 4.0
	_liste.request_completed.connect(_modelle_antwort)
	add_child(_liste)
	if spiel.speichern_an:
		var cfg := ConfigFile.new()
		if cfg.load(DATEI) == OK:
			modell = str(cfg.get_value("ki", "modell", ""))
			var eigene := str(cfg.get_value("ki", "adresse", ""))
			if eigene != "" and eigene != standard(""): adresse = eigene
	if not lokal(adresse):
		push_warning("Only a model on this computer is allowed: " + adresse)
		adresse = standard("")


## Where Ollama answers on this computer: its usual port, or the one set in OLLAMA_HOST.
static func standard(umgebung: String) -> String:
	var r := RegEx.create_from_string("^(?:http://)?(?:[^:/]*):(\\d{1,5})/?$").search(umgebung.strip_edges())
	return "http://127.0.0.1:" + (r.get_string(1) if r else "11434")


static func lokal(url: String) -> bool:
	var r := RegEx.create_from_string("^http://(127\\.0\\.0\\.1|localhost|\\[::1\\])(:\\d{1,5})?$")
	return r.search(url) != null


func waehlen(name: String) -> void:
	if name != modell:
		_http.cancel_request()
		_wer = null
		_lader.cancel_request()
		if modell != "" and (geladen or _laedt_seit >= 0): _entladen(modell)
		geladen = false
		_laedt_seit = -1
	modell = name
	tempo = 0.0
	status = ""
	_pause = 0.0
	if not spiel.speichern_an: return
	var cfg := ConfigFile.new()
	cfg.set_value("ki", "modell", modell)
	cfg.set_value("ki", "adresse", adresse)
	cfg.save(DATEI)


## Loads the model before the first thought, also while the menu is open, so the wait is visible.
func _laden() -> void:
	status = ""
	if _lader.request(adresse + "/api/generate", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify({"model": modell, "keep_alive": "5m", "options": {"num_ctx": KONTEXT}})) == OK: _laedt_seit = Time.get_ticks_msec()
	else: _gestoert()


func _geladen(ergebnis: int, code: int, _kopf: PackedStringArray, _inhalt: PackedByteArray) -> void:
	_laedt_seit = -1
	if ergebnis != HTTPRequest.RESULT_SUCCESS or code != 200:
		_gestoert()
		return
	geladen = true
	_pause = 0.5
	spiel.hud.zeige(_t("KI bereit: %s") % modell)
	_einmal("/api/ps", HTTPClient.METHOD_GET, "", _speicher_pruefen)


## A model that does not fit on the graphics card leaves no room for the game and makes it stutter.
func _speicher_pruefen(d) -> void:
	if not d is Dictionary or not d.get("models") is Array: return
	for m in d.models:
		if str(m.get("name", "")) == modell and float(m.get("size_vram", 0)) < float(m.get("size", 0)) * 0.999:
			spiel.hud.zeige(_t("%s ist zu groß für die Grafikkarte. Das Spiel kann ruckeln, ein kleineres Modell hilft.") % modell)
			spiel.hud.meldung_zeit = 9.0


## Frees the memory of a model the game no longer needs.
func _entladen(name: String) -> void:
	_einmal("/api/generate", HTTPClient.METHOD_POST, JSON.stringify({"model": name, "keep_alive": 0}), func(_d): pass)


func _einmal(pfad: String, art: int, text: String, danach: Callable) -> void:
	var h := HTTPRequest.new()
	h.timeout = 10.0
	add_child(h)
	h.request_completed.connect(func(_e, _c, _k, inhalt):
		danach.call(JSON.parse_string(inhalt.get_string_from_utf8()) if not inhalt.is_empty() else null)
		h.queue_free())
	if h.request(adresse + pfad, ["Content-Type: application/json"], art, text) != OK: h.queue_free()


func _gestoert() -> void:
	geladen = false
	status = "Keine Verbindung"
	_pause = 20.0


## One short line for the label beside the clock; empty when the mind is off.
func anzeige() -> String:
	if modell == "": return ""
	if _laedt_seit >= 0: return _t("KI lädt … %d s") % ((Time.get_ticks_msec() - _laedt_seit) / 1000)
	if status != "": return _t("KI: keine Verbindung")
	if not geladen: return _t("KI wartet")
	var text: String = _t("KI denkt: %s") % _wer.name_text if is_instance_valid(_wer) else _t("KI bereit")
	return text + (_t(" · %d Token/s") % roundi(tempo) if tempo > 0.0 else "")


func modelle_suchen() -> void:
	if _liste.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED: _liste.request(adresse + "/api/tags")


func _modelle_antwort(_ergebnis: int, code: int, _kopf: PackedStringArray, inhalt: PackedByteArray) -> void:
	modelle.clear()
	var d = JSON.parse_string(inhalt.get_string_from_utf8()) if code == 200 else null
	if d is Dictionary and d.get("models") is Array:
		for m in d.models:
			var name := str(m.get("name", ""))
			if name == "" or name.contains("embed"): continue
			modelle.append(name)
			groessen[name] = float(m.get("size", 0)) / 1.0e9
		# small general models first: they fit beside the game, coding models make poor creatures
		var liste := Array(modelle)
		liste.sort_custom(func(a, b): return groessen[a] + (1000.0 if a.contains("code") else 0.0) < groessen[b] + (1000.0 if b.contains("code") else 0.0))
		modelle = PackedStringArray(liste)
	modelle_da.emit()


func _process(delta: float) -> void:
	Sinne.an = modell != ""
	Sinne.spiel = spiel
	if modell == "" or _laedt_seit >= 0: return
	if not geladen:
		_pause -= delta
		if _pause <= 0.0: _laden()
		return
	if spiel.pause or _wer != null: return
	_pause -= delta
	if _pause > 0.0: return
	_pause = TAKT
	var wache: Array = spiel.alle_wesen.filter(func(w): return not w.tot and not w.arbeitsauftrag and w.pflege.is_empty() and not w.schwebt and not (w.aktion == C.A_RUHEN and w.am_ziel))
	if wache.is_empty(): return
	_reihe += 1
	# the selected creature thinks every other time, the others take turns
	var w: Node2D = spiel.auswahl if _reihe % 2 == 0 and spiel.auswahl in wache else wache[(_reihe / 2) % wache.size()]
	denken(w)


func denken(w: Node2D) -> void:
	_optionen = optionen(w)
	var frage := {
		"model": modell, "stream": false, "think": false, "keep_alive": "5m",
		"messages": [{"role": "system", "content": _wesenheit(w)}, {"role": "user", "content": wahrnehmung(w, _optionen)}],
		"options": {"temperature": 0.8, "num_predict": 220, "num_ctx": KONTEXT},
		"format": {"type": "object", "required": ["wahl", "gedanke", "worte", "name"], "properties": {
			"wahl": {"type": "integer"}, "gedanke": {"type": "string"},
			"worte": {"type": "array", "items": {"type": "string"}, "maxItems": 3}, "name": {"type": "string"}}},
	}
	if _http.request(adresse + "/api/chat", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(frage)) == OK: _wer = w
	else: _gestoert()


func _antwort(ergebnis: int, code: int, _kopf: PackedStringArray, inhalt: PackedByteArray) -> void:
	var w = _wer
	_wer = null
	if ergebnis != HTTPRequest.RESULT_SUCCESS or code != 200:
		_gestoert()
		return
	status = ""
	var d = JSON.parse_string(inhalt.get_string_from_utf8())
	if not d is Dictionary or not d.get("message") is Dictionary: return
	if float(d.get("eval_duration", 0)) > 0.0:
		var neu := float(d.get("eval_count", 0)) * 1.0e9 / float(d.eval_duration)
		tempo = neu if tempo == 0.0 else lerpf(tempo, neu, 0.3)
	if not is_instance_valid(w) or w.tot or not w in spiel.alle_wesen: return
	anwenden(w, _optionen, JSON.parse_string(str(d.message.get("content", ""))))


# ---------------------------------------------------------------- what the creature perceives

## Choices: [thing, category, action] or, for a walk, [null, 0, walk, x, floor, text].
## Only what the senses reach is offered, plus places remembered from earlier.
func optionen(w: Node2D) -> Array:
	var welt = spiel.welt
	var x: float = w.position.x
	var liste := [[null, C.K_NICHTS, C.A_RUHEN], [null, C.K_NICHTS, C.A_UMHER, x - 650.0, 0, "nach links wandern, soweit du kommst"], [null, C.K_NICHTS, C.A_UMHER, x + 650.0, 0, "nach rechts wandern, soweit du kommst"]]
	if welt.im_haus(x):
		if w.ebene < welt.EBENEN - 1: liste.append([null, C.K_NICHTS, C.A_UMHER, x, w.ebene + 1, "nach oben gehen"])
		if w.ebene > 0: liste.append([null, C.K_NICHTS, C.A_UMHER, x, w.ebene - 1, "nach unten gehen"])
	elif minf(absf(x - welt.HAUS_A), absf(x - welt.HAUS_B)) < Sinne.sichtweite(w):
		liste.append([null, C.K_NICHTS, C.A_UMHER, (welt.HAUS_A + welt.HAUS_B) * 0.5, 0, "in das große Gebilde aus Stein und Holz hineingehen"])
	var kandidaten: Array = w._kandidaten()
	Sinne.merken(w, kandidaten)
	var naechste := {}
	for kand in kandidaten:
		var k: int = kand[1]
		if k == C.K_NICHTS or not (Sinne.sieht(w, kand[0]) or Sinne.riecht(w, kand[0], k)): continue
		var weg: float = absf(kand[0].position.x - x) if kand[0] != null else 0.0
		if not naechste.has(k) or weg < naechste[k][1]: naechste[k] = [kand[0], weg]
	var erinnert: Array = w.orte.keys().filter(func(k): return not naechste.has(k))
	# what did it good comes to mind first
	erinnert.sort_custom(func(a, b): return _guete(w, a) > _guete(w, b))
	for k in erinnert.slice(0, 5): liste.append([null, C.K_NICHTS, C.A_UMHER, float(w.orte[k][0]), int(w.orte[k][1]), "", k])
	var sortiert: Array = naechste.keys()
	sortiert.sort_custom(func(a, b): return naechste[a][1] < naechste[b][1])
	for k in sortiert:
		for a in _moegliches(k): liste.append([naechste[k][0], k, a])
		if liste.size() >= HOECHSTENS: break
	return liste


static func _guete(w: Node2D, k: int) -> float:
	var beste := 0.0
	for a in _moegliches(k): beste = maxf(beste, w.erfahrung.get(k * 10 + a, [0, 0.0])[1])
	return beste


static func _moegliches(k: int) -> Array:
	match k:
		C.K_FRUCHT, C.K_PILZ, C.K_KRAUT, C.K_VORRAT: return [C.A_ESSEN]
		C.K_NEST, C.K_HERD: return [C.A_RUHEN]
		C.K_WESEN: return [C.A_SPIELEN, C.A_KUSCHELN]
		C.K_GRUMMEL: return [C.A_WEG]
	return [C.A_SPIELEN]


static func _t(text: String) -> String:
	return TranslationServer.translate(text)


func _wesenheit(w: Node2D) -> String:
	return _t(WESENHEIT) % w.name_text


func wahrnehmung(w: Node2D, wahl: Array) -> String:
	var t := PackedStringArray()
	var gefuehl := PackedStringArray()
	for i in C.TRIEBE:
		var v: float = w.triebe[i]
		gefuehl.append("%s: %s" % [_t(C.TRIEB_NAMEN[i]), _t("gar nicht" if v < 0.1 else ("wenig" if v < 0.35 else ("ziemlich" if v < 0.65 else "sehr stark")))])
	t.append(_t("Du fühlst dich so: %s.") % ", ".join(gefuehl))
	if w.krank > 0.0: t.append(_t("Dein Kopf ist heiß und du musst niesen."))
	var drin: bool = spiel.welt.im_haus(w.position.x)
	t.append("%s %s" % [_t({"Tag": "Es ist hell.", "Abend": "Es wird dunkel.", "Nacht": "Es ist dunkel.", "Morgen": "Es wird hell."}[Tageslicht.phase_name(spiel.zeit)]), _t("Du bist im Haus." if drin else "Du bist draußen.")])
	t.append_array(sinne(w))
	var woerter: PackedStringArray = w.wortliste().slice(0, 40)
	woerter.append_array(Sternkunde.woerter(w.sternkunde))
	t.append(_t("Deine Wörter: %s.") % (", ".join(woerter) if not woerter.is_empty() else _t("noch keine")))
	if w.sternkunde > 0: t.append(_t("Durch das Messingrohr hast du gelernt: %s") % Sternkunde.satz(mini(w.sternkunde, Sternkunde.LEHRE.size()) - 1))
	if not w.tagebuch.is_empty(): t.append(_t("Zuletzt getan: %s.") % " / ".join(PackedStringArray(w.tagebuch)))
	t.append(_t("Das kannst du jetzt tun:"))
	for i in wahl.size(): t.append("%d: %s" % [i, _beschreibung(w, wahl[i])])
	return "\n".join(t)


## The report of all senses, also shown in the senses view (N).
func sinne(w: Node2D) -> PackedStringArray:
	var t := Sinne.jetzt(w, w._kandidaten())
	for e in w.eindruecke:
		if w.alter - e[1] < Sinne.FRISCH: t.append(e[0])
	return t


func _ding(w: Node2D, k: int) -> String:
	var wort: String = w._wort_fuer(w.nomen, k)
	return Wortschatz.zeige(wort) if wort != "" else _t(Sinne.AUSSEHEN[k])


func _beschreibung(w: Node2D, o: Array) -> String:
	var k: int = o[1]
	var a: int = o[2]
	if o.size() > 6: return _t("dorthin gehen, wo du es gesehen hast: %s%s") % [_ding(w, o[6]), Sinne.richtung(w, o[3])]
	if o.size() > 3: return _t(o[5])
	if k == C.K_NICHTS: return _t("hier ausruhen")
	var e: Array = w.erfahrung.get(k * 10 + a, [])
	var wissen := _t("noch nie versucht")
	if not e.is_empty():
		wissen = _t("%d-mal getan, %s") % [e[0], _t("tat gut" if e[1] > 0.04 else ("tat nicht gut" if e[1] < -0.06 else "war weder gut noch schlecht"))]
		if str(e[2]) != "": wissen += ": " + str(e[2])
		if w._wort_fuer(w.nomen, k) == "": wissen += _t(", du hast kein Wort dafür")
	elif w.abgeschaut.has(k * 10 + a): wissen = _t("selbst noch nie versucht, aber bei %s gesehen: %s") % w.abgeschaut[k * 10 + a]
	var ort := Sinne.richtung(w, o[0].position.x) if o[0] != null else ""
	if o[0] != null and Sinne.GERUCH.has(k) and not Sinne.sieht(w, o[0]): return _t("dem Geruch nachgehen: %s%s, %s (%s)") % [_t(Sinne.GERUCH[k]), ort, _t(TUN[a]), wissen]
	return "%s%s: %s (%s)" % [_ding(w, k), ort, _t("miteinander spielen" if a == C.A_SPIELEN and k in [C.K_WESEN, C.K_TIER] else TUN[a]), wissen]


# ---------------------------------------------------------------- what becomes of the answer

## Takes over an answer. Everything is checked: only offered choices, known words, one plain name.
func anwenden(w: Node2D, wahl: Array, d) -> bool:
	if not d is Dictionary: return false
	var nr := int(d.get("wahl", -1)) if typeof(d.get("wahl")) in [TYPE_INT, TYPE_FLOAT] else -1
	if nr < 0 or nr >= wahl.size(): return false
	var k: int = wahl[nr][1]
	var a: int = wahl[nr][2]
	gedanken += 1
	w.innere_stimme = str(d.get("gedanke", "")).strip_edges().replace("\n", " ").left(90)
	w.innere_zeit = w.alter
	var name := str(d.get("name", "")).strip_edges()
	if k != C.K_NICHTS and w.erfahrung.has(k * 10 + a) and w._wort_fuer(w.nomen, k) == "" and RegEx.create_from_string("^\\p{L}{2,16}$").search(name) != null:
		w.lernen_nomen(name.to_lower(), k)
		w.nachsprechen(Wortschatz.schluessel(name.to_lower(), Wortschatz.kat_konzept(k), "n"))
	else:
		var gesagt := PackedStringArray()
		var himmel: PackedStringArray = Sternkunde.woerter(w.sternkunde)
		var worte = d.get("worte", [])
		if worte is Array:
			for x in worte.slice(0, 3):
				var wort := str(x).strip_edges()
				if wort != "" and (w.wortstaerke(wort.to_lower()) >= w.WORT_SICHER or wort in himmel): gesagt.append(wort)
		if not gesagt.is_empty(): w._sagen(" … ".join(gesagt) + ".")
	if w.aktion == a and w.ziel_kat == k and k != C.K_NICHTS: return true  # already at it
	w.vorsatz = {"k": k, "a": a, "bis": w.alter + 25.0}
	if wahl[nr].size() > 3: w.vorsatz.merge({"x": wahl[nr][3], "e": wahl[nr][4]})
	if w.aktion >= 0 and w.pflege.is_empty() and not w.arbeitsauftrag and not w.schwebt and (not w.angekommen or w.aktion in [C.A_UMHER, C.A_WARTEN]) and not w.futtersuche and w.aktion != C.A_WEG: w._beenden()
	return true
