extends SceneTree
## Integration checks for furniture, eastern traversal, menu state and v4 saves.

const C = preload("res://skripte/konst.gd")
const G = preload("res://skripte/genom.gd")
var fehler := 0

func _init() -> void:
	_lauf.call_deferred()

func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok:
		fehler += 1

func alt(v: PackedFloat32Array) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(C.TRIEBE * 10 * C.AKTIONEN)
	for t in C.TRIEBE:
		for k in 10:
			for h in C.AKTIONEN:
				a[(t * 10 + k) * C.AKTIONEN + h] = v[G.idx(t, k, h)]
	return a

func _lauf() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main._neue_welt(5)
	main.speicher_pfad = "user://test_einrichtung.dat"
	var w = main.alle_wesen[0]
	var pantry = main.moebel[0]
	w.position = pantry.position
	w.ebene = pantry.ebene
	w.triebe[C.HUNGER] = 0.8
	w.ziel = pantry
	w.ziel_kat = C.K_VORRAT
	w.aktion = C.A_ESSEN
	w.aktion_zeit = 0
	w.gesamt_zeit = 0
	w.am_ziel = true
	w.angekommen = true
	w.triebe_vorher = w.triebe.duplicate()
	var gewicht: float = w.gehirn.gewicht(C.HUNGER, C.K_VORRAT, C.A_ESSEN)
	for i in 30:
		w._ausfuehren(0.05)
	pruefe(pantry.vorrat == 3 and w.triebe[C.HUNGER] < 0.5, "a pantry meal is consumed once through the creature action system")
	pruefe(w.gehirn.gewicht(C.HUNGER, C.K_VORRAT, C.A_ESSEN) > gewicht, "successful furniture use is learned")
	pantry.vorrat = 0
	pruefe(not w._kandidaten().any(func(k): return k[0] == pantry), "empty pantries are excluded from creature targets")
	pantry.sim(120)
	pruefe(pantry.vorrat == 0, "pantry no longer refills by itself (12.12.2026: creatures store fruit)")
	var herd = main.moebel[1]
	w.triebe[C.MUEDE] = 0.6
	w.position = herd.position
	w.ebene = herd.ebene
	herd.benutzen(w, C.A_RUHEN, 4)
	pruefe(w.triebe[C.MUEDE] < 0.4, "a lit hearth restores tired creatures")
	herd.beruehren()
	pruefe(not herd.benutzen(w, C.A_RUHEN, 1), "an extinguished hearth grants no warmth")
	var becken = main.moebel[2]
	w.stoffe[C.GIFT] = 0.5
	w.position = becken.position
	w.ebene = becken.ebene
	becken.benutzen(w, C.A_SPIELEN, 4)
	pruefe(w.stoffe[C.GIFT] < 0.3 and becken.wasser < 1, "washing removes poison and consumes water")
	var werkbank = main.moebel[3]
	w.position = werkbank.position
	w.ebene = werkbank.ebene
	var kugeln: int = main._zaehle(C.K_BALL)
	for i in 20:
		werkbank.benutzen(w, C.A_SPIELEN, 1)
	pruefe(main._zaehle(C.K_BALL) == kugeln + 1, "workbench activity crafts a physical resonance orb")
	var glocke = main.moebel[4]
	w.position = glocke.position
	w.ebene = glocke.ebene
	w.triebe[C.EINSAM] = 0.7
	glocke.beruehren()
	glocke.beruehren()
	pruefe(is_equal_approx(w.triebe[C.EINSAM], 0.54), "bell calls soothe nearby creatures with a cooldown")
	main.hand_pos = becken.position - Vector2(0, 25)
	main.hand_zuletzt = main.zeit
	pruefe(main._gezeigt() == C.K_BECKEN, "furniture can be pointed at for language teaching")
	# Traverse the new terrain through the real movement function.
	w.ebene = 0
	w.schwebt = false
	w.position = Vector2(2380, main.welt.boden_y(2380))
	for i in 2000:
		w._gehe_zu(4050, 0.05, 0)
		w.position.y = main.welt.boden_y(w.position.x)
	pruefe(w.position.x > 4000 and main.welt.gebiet(w.position.x) == "Ruinen", "creatures can walk from the old island through the cistern to the ruins")
	main.pause = false
	main._menue_wechsel()
	pruefe(main.pause and main.menue.visible, "opening the menu pauses the world")
	main._menue_wechsel()
	pruefe(not main.pause, "closing the menu restores running state")
	main.pause = true
	main._menue_wechsel()
	main._menue_wechsel()
	pruefe(main.pause, "closing the menu preserves an existing pause")
	main._ansicht("gehirn")
	main._stammbaum_wechsel()
	pruefe(main.hud.stammbaum_sichtbar and not main.hud.gehirn_sichtbar, "family tree and detail views do not overlap")
	main._menue_wechsel()
	var ids: Array = main.alle_wesen.map(func(x): return x.id)
	main._sprache_wechsel()
	pruefe(main.alle_wesen.map(func(x): return x.id) == ids and main.pause, "switching language preserves the population and prior pause")
	main.neues_ei()
	main.speichern_an = true
	main._speichern()
	var zustand: Array = main.moebel.map(func(m): return m.speichern())
	main._neue_welt(99)
	pruefe(main._laden() and main.moebel.map(func(m): return m.speichern()) == zustand, "furniture stocks, work, water and fire survive save/load")
	# A real v4-format payload: ten categories in brains and birth-sac genomes.
	var f := FileAccess.open_compressed(main.speicher_pfad, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var d: Dictionary = f.get_var()
	f.close()
	d["version"] = 4
	d.erase("moebel")
	for wd in d["wesen"]:
		wd["kategorien"] = 10
		wd["w"] = alt(wd["w"])
		wd["genom"]["instinkte"] = alt(wd["genom"]["instinkte"])
		if wd["vater_genom"] != null:
			wd["vater_genom"]["instinkte"] = alt(wd["vater_genom"]["instinkte"])
	for od in d["objekte"]:
		if od[0] == C.K_EI:
			od[3]["genom"]["instinkte"] = alt(od[3]["genom"]["instinkte"])
	var vorher: float = d["wesen"][0]["w"][(C.HUNGER * 10 + C.K_FRUCHT) * C.AKTIONEN + C.A_ESSEN]
	f = FileAccess.open_compressed(main.speicher_pfad, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var(d)
	f.close()
	pruefe(main._laden() and main.moebel.size() == 37, "v4 saves receive default furniture")
	pruefe(is_equal_approx(main.alle_wesen[0].gehirn.gewicht(C.HUNGER, C.K_FRUCHT, C.A_ESSEN), vorher), "old brain weights retain their category meaning")
	var sac = main.objekte.filter(func(o): return o.kat == C.K_EI)[0]
	pruefe(sac.daten["genom"].instinkte.size() == C.TRIEBE * C.KATEGORIEN * C.AKTIONEN, "old birth-sac genomes expand to all current categories")
	pruefe(sac.daten["genom"].instinkte[G.idx(C.HUNGER, C.K_VORRAT, C.A_ESSEN)] == 0, "new categories do not overwrite inherited old instincts")
	main.speichern_an = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.speicher_pfad))
	main.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
