extends SceneTree
## Self-chosen work follows need: stocked products are not piled up, drinking keeps a cooking reserve.
const C = preload("res://skripte/konst.gd")
const H = preload("res://skripte/handwerk.gd")
var fehler := 0
func _init() -> void: _lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func _platz(m, id: String):
	for x in m.moebel:
		if x.kat == H.kategorie(id): return x
	return null
func _hat(w, platz) -> bool:
	for k in w._kandidaten():
		if k[0] == platz: return true
	return false
func _lauf() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m._neue_welt(3)
	await process_frame
	var w = m.alle_wesen[0]
	var holz = _platz(m, "woodcut")
	var trinken = _platz(m, "drink")
	var tee = _platz(m, "brew")
	w.ebene = holz.ebene
	w.position = Vector2(holz.position.x, m.welt.boden_y(holz.position.x, holz.ebene))
	m.vorratslager.wood = 2
	pruefe(holz.verfuegbar() and _hat(w, holz), "low wood: woodcutting is a free choice")
	m.vorratslager.wood = 8
	pruefe(holz.verfuegbar() and not _hat(w, holz), "stocked wood: no further self-chosen woodcutting")
	pruefe(m.arbeitsauftrag(holz).begins_with(tr("Auftrag")), "player order still works on a stocked product")
	w._beenden()
	w.befehl = {"k": holz.kat, "a": C.A_SPIELEN}
	pruefe(_hat(w, holz), "spoken command still reaches the stocked station")
	w.befehl = {}
	w.ebene = trinken.ebene
	w.position = Vector2(trinken.position.x, m.welt.boden_y(trinken.position.x, trinken.ebene))
	m.vorratslager.clean_water = 3
	pruefe(not _hat(w, trinken), "clean water at cooking reserve: no comfort drinking")
	m.vorratslager.clean_water = 5
	pruefe(_hat(w, trinken), "clean water above reserve: drinking allowed")
	m.vorratslager.clean_water = 3
	m.vorratslager.herbs = 2
	w.krank = 0
	pruefe(not tee.noetig(w), "healthy creature leaves reserve water for cooking instead of tea")
	w.krank = 100
	pruefe(tee.noetig(w), "sick creature may still brew tea from the reserve")
	w.krank = 0
	m.alle_wesen[1].krank = 100
	m.vorratslager.tea = 0
	pruefe(tee.noetig(w), "healthy worker brews tea when another creature is sick and no tea is left")
	m.vorratslager.tea = 2
	pruefe(not tee.noetig(w), "tea in stock: no extra brewing from the reserve")
	m.alle_wesen[1].krank = 0
	# division of labour: freely chosen woodcutting turns into water drawing when clean water runs out
	var brunnen = _platz(m, "water")
	holz.position.x = brunnen.position.x + 60
	holz.ebene = brunnen.ebene
	w.ebene = brunnen.ebene
	w.position = Vector2(brunnen.position.x, m.welt.boden_y(brunnen.position.x, brunnen.ebene))
	w.krank = 0
	m.vorratslager.wood = 0
	m.vorratslager.clean_water = 0
	m.vorratslager.raw_water = 0
	var neu = w._arbeitsteilung([holz, holz.kat, C.A_SPIELEN])
	pruefe(neu[0] == brunnen, "no clean water: free production goes to the well first")
	m.vorratslager.clean_water = 6
	m.vorratslager.bread = 4
	m.vorratslager.firewood = 6
	neu = w._arbeitsteilung([holz, holz.kat, C.A_SPIELEN])
	pruefe(neu[0] == holz, "supplies fine: the learned choice stays")
	m.vorratslager.clean_water = 0
	neu = w._arbeitsteilung([trinken, trinken.kat, C.A_SPIELEN])
	pruefe(neu[0] == trinken, "consuming/comfort choices are not redirected")
	w.befehl = {"k": holz.kat, "a": C.A_SPIELEN}
	neu = w._arbeitsteilung([holz, holz.kat, C.A_SPIELEN])
	pruefe(neu[0] == holz, "spoken command is obeyed, not redirected")
	w.befehl = {}
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
