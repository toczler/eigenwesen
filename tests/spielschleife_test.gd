extends SceneTree
## Real game loop (_process with all speed settings and uneven frame times, real frame frees)
## plus repeated save/load in critical states (pregnancy, half-done work, climbing, hungry search).
const C = preload("res://skripte/konst.gd")
var fehler := 0
func _init() -> void: _lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ") + text)
	if not ok: fehler += 1
func _ids(m) -> Array:
	var a := []
	for w in m.alle_wesen: a.append(w.id)
	return a
func _lauf() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m.speichern_an = true
	m.speicher_pfad = "user://spielschleife_test.sav"
	var saat := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saat="): saat = int(a.trim_prefix("--saat="))
	m.speicher_pfad = "user://spielschleife_test_%d.sav" % saat
	m._neue_welt(saat)
	await process_frame
	m.pause = false
	var deltas := [0.016, 0.033, 0.1, 0.25, 0.5]
	var stufen := [1.0, 2.0, 4.0, 8.0, 16.0]
	var haengt := {}
	var max_haengt := 0.0
	var ladevorgaenge := 0
	var frame := 0
	while m.zeit < 2.0 * 3600.0:
		m.tempo = stufen[(frame / 50) % stufen.size()]
		m._process(deltas[frame % deltas.size()])
		await process_frame
		frame += 1
		# stuck check: same action+target for a long time while alive and not sleeping
		for w in m.alle_wesen:
			if w.tot: continue
			var schl := "%d:%d:%d" % [w.aktion, w.ziel_kat, int(w.position.x / 40)]
			var e = haengt.get(w.id, [schl, m.zeit])
			if e[0] != schl: e = [schl, m.zeit]
			haengt[w.id] = e
			if w.aktion != C.A_RUHEN: max_haengt = maxf(max_haengt, m.zeit - e[1])
		if frame % 900 == 0:
			# critical states right before saving
			var lebend: Array = m.alle_wesen.filter(func(x): return not x.tot)
			if lebend.size() > 0:
				var w = lebend[0]
				w.triebe[C.HUNGER] = 0.9
				if w.weiblich() and w.schwanger < 0 and w.lebensphase() == "Erwachsen":
					w.schwanger = 10.0
					w.vater_genom = w.genom
					w.vater_id = w.id
			for p in m.moebel:
				if p.has_method("rezept") and p.arbeit == 0: p.arbeit = 0.5; break
			var vorher_ids := _ids(m)
			var vorher_lager: Dictionary = m.vorratslager.duplicate()
			var vorher_obj: int = m.objekte.size()
			var vorher_kat := _kats(m)
			var vorher_moebel: int = m.moebel.size()
			m.pause = true  # the engine also calls _process; nothing may grow between save and comparison
			m._speichern()
			pruefe(m._laden(), "load #%d at %.0f s succeeds" % [ladevorgaenge + 1, m.zeit])
			await process_frame
			await process_frame
			ladevorgaenge += 1
			var nach_ids := _ids(m)
			var doppelt := nach_ids.size() != _einmalig(nach_ids)
			pruefe(nach_ids == vorher_ids and not doppelt, "same creatures after load, no duplicates")
			var schwanger_ok := true
			for x in m.alle_wesen:
				if not x.tot and x.schwanger >= 0 and x.vater_genom == null: schwanger_ok = false
			pruefe(schwanger_ok, "pregnancies keep the father's genome after load")
			pruefe(m.vorratslager == vorher_lager, "supplies unchanged by save/load")
			if m.objekte.size() != vorher_obj: print("   objects before %s after %s" % [vorher_kat, _kats(m)])
			pruefe(m.objekte.size() == vorher_obj and m.moebel.size() == vorher_moebel, "objects %d/%d and furniture %d/%d unchanged" % [m.objekte.size(), vorher_obj, m.moebel.size(), vorher_moebel])
			pruefe(m.moebel_knoten.get_child_count() == m.moebel.size(), "no leftover furniture nodes after load")
			haengt.clear()
			m.pause = false
	var tode := {}
	for e in m.stammbaum:
		if e.get("ursache", "") != "": tode[e["ursache"]] = tode.get(e["ursache"], 0) + 1
	print("frames %d, game %.1f h, loads %d, alive %d, deaths %s, longest unchanged action %.0f s" % [frame, m.zeit / 3600.0, ladevorgaenge, m.lebende(), tode, max_haengt])
	pruefe(m.lebende() > 0, "population alive after 2 h real loop")
	pruefe(not tode.has("Hunger") and not tode.has("Krankheit"), "no hunger/illness deaths in real loop")
	pruefe(max_haengt < 400.0, "no creature stuck in the same action for 400 s (max %.0f s)" % max_haengt)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.speicher_pfad))
	m.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
func _einmalig(a: Array) -> int:
	var d := {}
	for x in a: d[x] = true
	return d.size()
func _kats(m) -> Dictionary:
	var d := {}
	for o in m.objekte:
		var k := "%d%s" % [o.kat, " carried" if o.getragen else ""]
		d[k] = d.get(k, 0) + 1
	return d
