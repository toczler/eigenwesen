extends SceneTree
## Headless test: a world runs for 8 game hours. Creatures must grow up, breed and hatch a second
## generation, and must not die out; the population must stay within the limit.
## Run: godot --headless --path . -s tests/bevoelkerung_test.gd -- --keinspeichern

const C = preload("res://skripte/konst.gd")


func _init() -> void:
	_lauf.call_deferred()


func _lauf() -> void:
	var fehler := 0
	for saat in [11, 12, 13]:
		var main = load("res://main.tscn").instantiate()
		root.add_child(main)
		main.speichern_an = false
		main._neue_welt(saat)
		var max_n := 0
		var eier_max := 0
		for i in int(8 * 3600.0 / main.SCHRITT):
			main._sim(main.SCHRITT)
			if i % 200 == 0:
				max_n = maxi(max_n, main.lebende() + main._zaehle(C.K_EI))
				eier_max = maxi(eier_max, main._zaehle(C.K_EI))
		var gen := 1
		var tode := {}
		for e in main.stammbaum:
			gen = maxi(gen, e["generation"])
			if e["gestorben"] >= 0.0:
				tode[e["ursache"]] = tode.get(e["ursache"], 0) + 1
		var ok: bool = gen >= 3 and max_n <= C.MAX_GESAMT and main.lebende() > 0
		print("seed %d: ever %d, alive %d, max %d, generations %d, deaths %s  %s" % [
			saat, main.stammbaum.size(), main.lebende(), max_n, gen, tode, "OK" if ok else "FAIL"])
		if not ok:
			fehler += 1
		main.free()
	print("RESULT %d/3 failed" % fehler)
	quit(1 if fehler else 0)
