extends SceneTree
## Senses, the local mind (with made-up answers, no model needed) and astronomy at the telescope.
const C = preload("res://skripte/konst.gd")
const Sinne = preload("res://skripte/sinne.gd")
const Geist = preload("res://skripte/geist.gd")
const Sternkunde = preload("res://skripte/sternkunde.gd")
const Sprache = preload("res://skripte/sprache.gd")
var fehler := 0
func _init() -> void: lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func hoert(w, teil: String) -> bool: return w.eindruecke.any(func(e): return teil in e[0])
func lauf() -> void:
	for u in ["http://127.0.0.1:11434", "http://localhost:80", "http://[::1]:11434"]: pruefe(Geist.lokal(u), "local: " + u)
	for u in ["http://example.org", "http://127.0.0.1.example.org", "http://localhost@example.org", "https://example.org:11434", "http://192.168.0.5:11434", "http://127.0.0.1:1/x"]: pruefe(not Geist.lokal(u), "refused: " + u)
	pruefe(Geist.standard("") == "http://127.0.0.1:11434" and Geist.standard("0.0.0.0:11500") == "http://127.0.0.1:11500" and Geist.standard("http://box:8080/") == "http://127.0.0.1:8080", "the port follows OLLAMA_HOST, always on this computer")
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.speichern_an = false
	m.pause = true
	m._neue_welt(5)
	TranslationServer.set_locale("de")
	pruefe(m.geist == null and not Sinne.an, "without a model nothing listens")
	var g = Geist.new()
	g.spiel = m
	m.add_child(g)
	g.modell = "test"
	g.geladen = true
	m.geist = g
	Sinne.an = true
	Sinne.spiel = m
	var w = m.alle_wesen[0]
	var x = m.alle_wesen[1]
	for v in [w, x]:
		v.ebene = 0
		v.aktion = -1
	w.position = Vector2(2600, m.welt.boden_y(2600))
	x.position = Vector2(2700, m.welt.boden_y(2700))
	# sight
	m.zeit = 0.0
	var tag: float = Sinne.sichtweite(w)
	m.zeit = 1260.0
	pruefe(Sinne.sichtweite(w) < tag * 0.6, "it sees less far at night")
	m.zeit = 0.0
	var opt: Array = g.optionen(w)
	pruefe(opt.all(func(o): return o[0] == null or Sinne.sieht(w, o[0]) or Sinne.riecht(w, o[0], o[1])), "only things within reach of the senses are offered")
	pruefe(m.moebel.any(func(f): return m.welt.im_haus(f.position.x) and not Sinne.sieht(w, f)), "walls hide the furniture")
	pruefe(w.orte.size() > 0, "it remembers where things were seen")
	var text: String = g.wahrnehmung(w, opt)
	pruefe(not "Teleskop" in text and not "Brunnen" in text and not "Mühle" in text, "unknown things have no names")
	# hearing
	w.eindruecke.clear()
	Sinne.geraeusch("glocke", w.position + Vector2(-500, 0))
	pruefe(hoert(w, "Schlag") and hoert(w, "links"), "a sound is heard with its direction")
	x.ziel_kat = C.K_FRUCHT
	x.aktion = C.A_ESSEN
	x._sagen("Beere")
	pruefe(hoert(w, "Beere") and hoert(w, "etwas Rundes"), "speech is heard with what it is about")
	w.streicheln()
	pruefe(hoert(w, "streicht"), "it feels a stroke")
	# learning by watching
	Sinne.vorgemacht(x, C.K_FRUCHT * 10 + C.A_ESSEN, "Hunger sank")
	pruefe(w.abgeschaut.has(C.K_FRUCHT * 10 + C.A_ESSEN), "it learns by watching")
	# answers
	pruefe(not g.anwenden(w, opt, null) and not g.anwenden(w, opt, {"wahl": 999}) and not g.anwenden(w, opt, {"wahl": "x"}) and not g.anwenden(w, opt, []), "nonsense is refused")
	pruefe(g.anwenden(w, opt, {"wahl": 2, "gedanke": "Dort war ich noch nie.", "worte": ["Universum"], "name": 5}) and w.innere_stimme == "Dort war ich noch nie.", "a thought arrives")
	pruefe(not "Universum" in w.sprechblase, "it cannot say words it does not know")
	for t in C.TRIEBE: w.triebe[t] = 0.1
	w.aktion = -1
	w._entscheiden()
	pruefe(w.aktion == C.A_UMHER and w.reise and absf(w.ziel_x - opt[2][3]) < 40.0, "the intention becomes the action")
	g.anwenden(w, opt, {"wahl": 2, "gedanke": "", "worte": [], "name": ""})
	w.triebe[C.HUNGER] = 0.95
	w._entscheiden()
	pruefe(w.futtersuche or w.aktion == C.A_ESSEN, "real hunger still wins")
	w.erfahrung[C.K_BALL * 10 + C.A_SPIELEN] = [1, 0.1, "Langeweile sank"]
	pruefe(g.anwenden(w, [[null, C.K_BALL, C.A_SPIELEN]], {"wahl": 0, "gedanke": "", "worte": [], "name": "Klimper"}) and w._wort_fuer(w.nomen, C.K_BALL) != "", "it names a thing it has tried")
	pruefe("limper" in g._beschreibung(w, [null, C.K_BALL, C.A_SPIELEN]), "and uses the name from then on")
	# telescope
	var tele = m.moebel.filter(func(f): return f.has_method("rezept") and f.rezept().id == "stars")[0]
	pruefe(tele.hindernis() != "", "no stars by day")
	m.zeit = 1260.0
	pruefe(tele.hindernis() == "", "stars at night: " + tele.hindernis())
	w.position = tele.position
	x.position = tele.position + Vector2(90, 0)
	for v in [w, x]: v.ebene = tele.ebene
	tele._sternstunde(w)
	pruefe(w.sternkunde == 1 and x.sternkunde == 1, "the observer and the friend beside it learn")
	x.position.x += 900
	for i in 20: tele._sternstunde(w)
	pruefe(w.sternkunde == Sternkunde.LEHRE.size() and x.sternkunde == 1, "knowledge grows up to the last lesson")
	pruefe("Galaxie" in g.wahrnehmung(w, opt), "the sky words belong to its language")
	# saving
	var d = bytes_to_var(var_to_bytes(w.speichern()))
	pruefe(d.sternkunde == w.sternkunde and d.erfahrung.has(C.K_BALL * 10 + C.A_SPIELEN) and d.orte.size() == w.orte.size(), "what it learned is saved")
	# the model goes away while playing
	g.adresse = "http://127.0.0.1:9"
	g.denken(w)
	for i in 300:
		if g._wer == null: break
		await create_timer(0.02).timeout
	pruefe(g._wer == null and g.status != "" and g._pause >= 10.0, "without a connection it waits before asking again")
	pruefe(g.anzeige() == "KI: keine Verbindung", "the label says so")
	g._laedt_seit = Time.get_ticks_msec()
	pruefe(g.anzeige().begins_with("KI lädt"), "loading is shown")
	g._laedt_seit = -1
	g._modelle_antwort(0, 200, [], JSON.stringify({"models": [{"name": "big-coder", "size": 5e9}, {"name": "large", "size": 2e10}, {"name": "embed", "size": 1e9}, {"name": "small", "size": 9e9}]}).to_utf8_buffer())
	pruefe(g.modelle == PackedStringArray(["small", "large", "big-coder"]), "small general models come first")
	w.aktion = -1
	w.vorsatz = {}
	w._entscheiden()
	pruefe(w.aktion >= 0, "and the creature decides on its own")
	# English
	Sprache.registrieren()
	TranslationServer.set_locale("en")
	w.eindruecke.clear()  # stored sentences keep the language they were heard in
	w.tagebuch.clear()
	w.erfahrung.clear()
	var englisch: String = g._wesenheit(w) + g.wahrnehmung(w, g.optionen(w))
	pruefe(RegEx.create_from_string("[äöüßÄÖÜ]|\\b(nicht|etwas|dich|nach|eine)\\b").search(englisch) == null, "no German left in the English senses")
	for t in Sinne.AUSSEHEN.slice(1) + Sinne.GERUCH.values() + Sinne.GESCHMACK.values() + Geist.TUN: pruefe(TranslationServer.translate(t) != t or t == "mild", "translated: " + t)
	for l in Sternkunde.LEHRE: pruefe(str(TranslationServer.translate(l[1])) != l[1], "translated: " + l[0])
	pruefe(Sinne.AUSSEHEN.size() == C.KATEGORIEN, "every category has a look")
	Sinne.an = false
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
