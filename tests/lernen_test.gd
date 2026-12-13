extends SceneTree
## Headless test: the two starting creatures live for 60 game minutes.
## Each must learn that fruit is better to eat than mushrooms, and keep its hunger in check.
## Run: godot --headless --path . -s tests/lernen_test.gd -- --keinspeichern

const C = preload("res://skripte/konst.gd")


func _init() -> void:
	_lauf.call_deferred()


func _lauf() -> void:
	var fehler := 0
	for saat in [1, 2, 3, 4, 5]:
		var main = load("res://main.tscn").instantiate()
		root.add_child(main)
		main.pause = true
		main.speichern_an = false
		main._neue_welt(saat)
		var schritte := int(3600.0 / main.SCHRITT)
		var hunger := {}
		for i in schritte:
			main._sim(main.SCHRITT)
			if i % 200 == 0: await process_frame
			for w in main.alle_wesen:
				hunger[w.id] = hunger.get(w.id, 0.0) + w.triebe[C.HUNGER] / schritte
		var gefunden := 0
		for w in main.alle_wesen:
			if w.id > 2:
				continue  # only the two starters are old enough to judge
			var g = w.gehirn
			var frucht: float = g.gewicht(C.HUNGER, C.K_FRUCHT, C.A_ESSEN)
			var pilz: float = g.gewicht(C.HUNGER, C.K_PILZ, C.A_ESSEN)
			var ok: bool = not w.tot and frucht > pilz + 0.2 and hunger[w.id] < 0.5
			print("seed %d %s: fruit-eat %.2f  mushroom-eat %.2f  mean hunger %.2f  health %.2f  %s" % [
				saat, w.name_text, frucht, pilz, hunger[w.id], w.gesundheit, "OK" if ok else "FAIL"])
			gefunden += 1
			if not ok:
				fehler += 1
		if gefunden < 2:
			print("seed %d: a starting creature died  FAIL" % saat)
			fehler += 2 - gefunden
		main.free()
	print("RESULT %d/10 failed" % fehler)
	quit(1 if fehler else 0)
