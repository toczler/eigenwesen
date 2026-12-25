extends SceneTree
## Headless test: the word list (German/English) and teaching words by pointing.
## Run: godot --headless --path . -s tests/woerter_test.gd -- --keinspeichern

const C = preload("res://skripte/konst.gd")
const Wortschatz = preload("res://skripte/wortschatz.gd")

var fehler := 0


func _init() -> void:
	_lauf.call_deferred()


func _pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok:
		fehler += 1


func _lauf() -> void:
	TranslationServer.set_locale("de")
	# --- the list itself
	var n := Wortschatz.anzahl()
	_pruefe(n >= 1000, "word list has %d words" % n)
	var keys := {}
	var falsch := []
	for i in n:
		var e: Array = Wortschatz.eintrag(i)
		var k: String = e[0].to_lower()
		if keys.has(k) or e[0] == "" or e[1] == "" or not e[2] in ["n", "v", "a", "w"]:
			falsch.append(e[0])
		keys[k] = true
		if e[3] != "" and not (C.KAT_NAMEN.has(e[3]) or C.AKT_NAMEN.has(e[3]) or C.SCHAU.has(e[3])):
			falsch.append(e[3])
	_pruefe(falsch.is_empty(), "keys unique, kinds and concepts valid %s" % str(falsch))
	var ohne := []
	for k in range(1, C.KAT_NAMEN.size()):
		if Wortschatz.vorschlaege("", C.KAT_NAMEN[k]).is_empty():
			ohne.append(C.KAT_NAMEN[k])
	for n2 in C.SCHAU:
		if Wortschatz.vorschlaege("", n2).is_empty(): ohne.append(n2)
	for a in C.AKT_NAMEN.size():
		if Wortschatz.vorschlaege("", C.AKT_NAMEN[a]).is_empty():
			ohne.append(C.AKT_NAMEN[a])
	_pruefe(ohne.is_empty(), "every thing and action has suggestions %s" % str(ohne))
	_pruefe(Wortschatz.schluessel("apple") == "apfel" and Wortschatz.schluessel("Apfel") == "apfel", "apple and Apfel share a key")
	_pruefe(Wortschatz.schluessel("muehle") == "mühle", "typing without umlauts works")
	_pruefe(Wortschatz.schluessel("Pippo") == "pippo", "own names stay as typed")
	_pruefe(Wortschatz.schluessel("sleep", "ruhen", "v") == "schlafen" and Wortschatz.schluessel("sleep", "", "n") == "schlaf", "sleep: verb or noun by context")
	_pruefe(Array(Wortschatz.zerlegen("good night ball")) == ["good night", "ball"], "phrases stay together: %s" % str(Wortschatz.zerlegen("good night ball")))
	var v := Wortschatz.vorschlaege("", "Frucht")
	_pruefe(v.size() == 6 and Wortschatz.eintrag(v[0])[3] == "Frucht", "fruit suggestions first")
	_pruefe(Wortschatz.eintrag(Wortschatz.vorschlaege("Apf", "")[0])[0] == "Apfel", "prefix suggestion")
	_pruefe(Wortschatz.zeige("apfel") == "Apfel", "shown in German")
	TranslationServer.set_locale("en")
	_pruefe(Wortschatz.zeige("apfel") == "apple" and Wortschatz.uebersetzung("apfel") == "Apfel", "shown in English")
	TranslationServer.set_locale("de")

	# --- teaching in the game
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.speichern_an = false
	main._neue_welt(1)
	for i in int(1900.0 / main.SCHRITT):
		main._sim(main.SCHRITT)
	var w = main.auswahl
	var ball = main.objekte.filter(func(o): return o.kat == C.K_BALL)[0]
	w._beenden()
	w.position.x = ball.position.x + 60.0
	# the hand rested on the orb, then moved to the text box (no longer pointing): the orb stays shown
	main.hand_pos = ball.position
	main.hand_zuletzt = main.zeit
	main._zeigen_merken()
	main._zeige_kand["seit"] = Time.get_ticks_msec() / 1000.0 - 1.0
	main._zeigen_merken()
	main.hand_zuletzt = main.zeit - 10.0
	main._eingabe_offen()
	_pruefe(main.lehr_ziel.get("kat", -1) == C.K_BALL, "orb stays shown while typing: %s" % str(main.lehr_ziel))
	_pruefe(main.lehr_hinweis().contains(tr("Klangkugel")), "hint names the thing: " + main.lehr_hinweis())
	TranslationServer.set_locale("en")
	main.sagen("Ball")
	TranslationServer.set_locale("de")
	_pruefe(w.nomen.has("ball") and w.nomen["ball"][0] == C.K_BALL, "noun learned while the box was open")
	_pruefe(w.sprechblase.ends_with("?") or w.sprechblase.ends_with("!"), "learner repeats the word: " + w.sprechblase)
	main.sagen("Kugel")
	main.sagen("Kugel")
	main._eingabe_zu()
	_pruefe(main.lehr_ziel.is_empty(), "closing the box ends showing")
	_pruefe(w.befehlen("orb"), "taught 'Kugel', understands 'orb'")
	_pruefe(w.befehl.get("k", -1) == C.K_BALL, "command means the orb")

	# a fruit taught in English, commanded in German
	w.lernen_nomen("apple", C.K_FRUCHT, 0.5)
	w.lernen_verb("eat", C.A_ESSEN, 0.5)
	_pruefe(w.nomen.has("apfel") and w.verben.has("essen"), "English words stored under German keys")
	_pruefe(w.befehlen("Apfel essen") and w.befehl["k"] == C.K_FRUCHT and w.befehl["a"] == C.A_ESSEN, "'Apfel essen' understood")
	_pruefe(Array(w.wortliste()).has("Apfel"), "word list shows 'Apfel': %s" % str(w.wortliste()))

	# praise right after speaking makes a word stick, a slap weakens it
	w.nomen["apfel"][1] = 0.4
	w.gesagt = {"n": "apfel", "k": C.K_FRUCHT, "v": "", "a": -1, "zeit": w.alter}
	w.streicheln()
	_pruefe(absf(w.nomen["apfel"][1] - 0.52) < 0.001, "praise strengthens: %.2f" % w.nomen["apfel"][1])
	w.gesagt = {"n": "apfel", "k": C.K_FRUCHT, "v": "", "a": -1, "zeit": w.alter - 9.0}
	w.streicheln()
	_pruefe(absf(w.nomen["apfel"][1] - 0.52) < 0.001, "late praise does nothing")
	w.gesagt = {"n": "apfel", "k": C.K_FRUCHT, "v": "", "a": -1, "zeit": w.alter}
	w.klapsen()
	_pruefe(absf(w.nomen["apfel"][1] - 0.37) < 0.001, "a slap weakens: %.2f" % w.nomen["apfel"][1])

	# animals and the sky can be named, although the brain does not use them
	var gewichte: int = w.gehirn.w.size()
	main.pause = true
	main.waldtiere.fuchs.x = 560.0
	main.waldtiere.fuchs.art = "sitz"
	w._beenden()
	w.position = Vector2(620.0, main.welt.boden_y(620.0))
	w.ebene = 0
	for o in main.objekte.duplicate():
		if absf(o.position.x - 560.0) < 60.0 and o != ball: main.entfernen(o)
	for anderes in main.alle_wesen:
		if anderes != w: anderes.position.x = 1500.0
	for tier in main.tiere: tier.position.x = -1500.0
	main.hand_pos = Vector2(560.0, main.welt.boden_y(560.0) - 16.0)
	main.hand_zuletzt = main.zeit
	main._eingabe_offen()
	_pruefe(main.lehr_ziel.get("kat", -1) == C.SCHAU_AB and main.lehr_hinweis().contains("Fuchs"), "pointing at the fox: " + main.lehr_hinweis())
	_pruefe(not main.wort_vorschlaege.is_empty() and Wortschatz.eintrag(main.wort_vorschlaege[0])[0] == "Fuchs", "'Fuchs' is suggested first")
	main.sagen("fox")
	main.sagen("fox")
	main._eingabe_zu()
	_pruefe(w.nomen.has("fuchs") and w.nomen["fuchs"][0] == C.SCHAU_AB, "the fox has a name")
	w.befehl = {}
	_pruefe(w.befehlen("Fuchs") and w.befehl.is_empty() and w.sprechblase == "Fuchs!", "asked for the fox it answers: " + w.sprechblase)
	var kul = main.tageslicht.kulisse
	kul.gestirne.size = Vector2(1280, 720)
	kul.zeit = 0.0
	kul.regen = 0.0
	_pruefe(kul.gestirn_bei(kul._bahn(0.1 / 0.60, kul.gestirne.size) + kul.gestirne.position) == 8 and kul.gestirn_bei(Vector2(5, 700)) == -1, "the sun can be pointed at")
	w._entscheiden()
	_pruefe(w.gehirn.w.size() == gewichte, "names for the scenery add no weights to the brain")

	# nobody near: nothing is learned
	for o in main.alle_wesen:
		o.position.x = ball.position.x + 2000.0
	main.lehr_ziel = {"kat": C.K_BALL, "pos": ball.position}
	main.sagen("Murmel")
	_pruefe(not w.nomen.has("murmel"), "nobody near, nothing learned")

	# old saves: words typed in English move to the German key
	var alt := {"apple": [C.K_FRUCHT, 0.5], "apfel": [C.K_FRUCHT, 0.7], "Pippo": [C.K_BALL, 0.4]}
	var neu: Dictionary = w._umschreiben(alt, true)
	_pruefe(neu.size() == 2 and neu["apfel"][1] == 0.7 and neu.has("pippo"), "old save words merged: %s" % str(neu))
	_pruefe(w._umschreiben({"hauttrommel": [38, 0.6]}, true).has("trommel") and C.KAT_NAMEN[38] == "Trommel", "the drum keeps its learned word under the new name")
	var d: Dictionary = w.speichern()
	w.laden(d)
	_pruefe(w.nomen.has("apfel") and w.nomen.has("ball"), "save and load keep words")

	print("RESULT %d failed" % fehler)
	quit(1 if fehler > 0 else 0)
