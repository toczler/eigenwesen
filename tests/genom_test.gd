extends SceneTree
## Headless test: genome crossing stays in range and inherits from both parents;
## a world survives a save/load round trip.
## Run: godot --headless --path . -s tests/genom_test.gd -- --keinspeichern

const C = preload("res://skripte/konst.gd")
const Genom = preload("res://skripte/genom.gd")


func _init() -> void:
	_lauf.call_deferred()


func _lauf() -> void:
	var fehler := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var von_mutter := 0
	var von_vater := 0
	for i in 200:
		var m = Genom.zufall(rng)
		var v = Genom.zufall(rng)
		var k = Genom.kreuzen(m, v, rng)
		for n in Genom.BEREICH:
			var b: Array = Genom.BEREICH[n]
			if k.gene[n] < b[0] or k.gene[n] > b[1]:
				print("FAIL gene %s out of range: %f" % [n, k.gene[n]])
				fehler += 1
			if n != "geschlecht":
				if k.gene[n] == m.gene[n]:
					von_mutter += 1
				elif k.gene[n] == v.gene[n]:
					von_vater += 1
		if k.instinkte.size() != m.instinkte.size():
			fehler += 1
	var anteil := float(von_mutter) / (von_mutter + von_vater)
	print("genes from mother %d, from father %d (share %.2f)" % [von_mutter, von_vater, anteil])
	if anteil < 0.4 or anteil > 0.6:
		print("FAIL inheritance is one-sided")
		fehler += 1

	# weights from v0.2 (7 categories) keep their meaning after conversion
	var alt := PackedFloat32Array()
	alt.resize(C.TRIEBE * 7 * C.AKTIONEN)
	for i in alt.size():
		alt[i] = i
	var neu := C.umbauen(alt, 7)
	var umbau_ok := neu.size() == C.TRIEBE * C.KATEGORIEN * C.AKTIONEN
	for t in C.TRIEBE:
		for k in 7:
			for a in C.AKTIONEN:
				if neu[Genom.idx(t, k, a)] != alt[(t * 7 + k) * C.AKTIONEN + a]:
					umbau_ok = false
		for a in C.AKTIONEN:
			if neu[Genom.idx(t, C.K_GRUMMEL, a)] != 0.0:
				umbau_ok = false
	print("conversion of v0.2 weights: %s" % ("ok" if umbau_ok else "FAIL"))
	if not umbau_ok:
		fehler += 1

	# save and load a running world
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.pause = true
	main.speicher_pfad = "user://test_genom.dat"
	main.speichern_an = true
	main._neue_welt(3)
	for i in int(2400.0 / main.SCHRITT):
		main._sim(main.SCHRITT)
		if i % 200 == 0: await process_frame
	main.neues_ei()
	var vorher := []
	for w in main.alle_wesen:
		vorher.append([w.id, w.name_text, w.alter, w.gehirn.w, w.genom.gene.duplicate()])
	var eier_vorher: int = main._zaehle(C.K_EI)
	main._speichern()
	main._neue_welt(99)
	if not main._laden():
		print("FAIL load")
		fehler += 1
	var nachher := []
	for w in main.alle_wesen:
		nachher.append([w.id, w.name_text, w.alter, w.gehirn.w, w.genom.gene.duplicate()])
	if str(vorher) != str(nachher) or main._zaehle(C.K_EI) != eier_vorher:
		print("FAIL save/load differs")
		fehler += 1
	else:
		print("save/load: %d creatures, %d eggs identical" % [nachher.size(), eier_vorher])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_genom.dat"))
	main.free()
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
