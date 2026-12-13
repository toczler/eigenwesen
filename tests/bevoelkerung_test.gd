extends SceneTree
## Headless test: a world runs for 8 game hours. Creatures must grow up, breed and hatch a second
## generation, and must not die out; the population must stay within the limit.
## Run: godot --headless --path . -s tests/bevoelkerung_test.gd -- --keinspeichern

const C = preload("res://skripte/konst.gd")


func _init() -> void:
	_lauf.call_deferred()


func _lauf() -> void:
	var fehler := 0
	var saaten := [11, 12, 13]
	var stunden := 8.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saat="): saaten = [int(a.trim_prefix("--saat="))]
		if a.begins_with("--stunden="): stunden = float(a.trim_prefix("--stunden="))
	for saat in saaten:
		var main = load("res://main.tscn").instantiate()
		root.add_child(main)
		main.pause = true
		main.speichern_an = false
		main._neue_welt(saat)
		var max_n := 0
		var eier_max := 0
		for i in int(stunden * 3600.0 / main.SCHRITT):
			main._sim(main.SCHRITT)
			if i % 200 == 0: await process_frame
			if i % 72000 == 0: print("progress seed %d: %.1f h, %d alive" % [saat, i * main.SCHRITT / 3600, main.lebende()])
			if i % 200 == 0:
				max_n = maxi(max_n, main.lebende() + main._zaehle(C.K_EI))
				eier_max = maxi(eier_max, main._zaehle(C.K_EI))
		var gen := 1
		var tode := {}
		for e in main.stammbaum:
			gen = maxi(gen, e["generation"])
			if e["gestorben"] >= 0.0:
				tode[e["ursache"]] = tode.get(e["ursache"], 0) + 1
		var gruender_hunger := false
		for e in main.stammbaum:
			if e["id"] <= 2:
				print("founder seed %d: id %d, death %s, time %.1f" % [saat, e["id"], e["ursache"], e["gestorben"]])
				if e["ursache"] == "Hunger": gruender_hunger = true
		# 12.12.2026: stricter. Any hunger death fails (not only founders), and in full runs
		# all 24 work activities must really be used (before they were only printed).
		var aktivitaeten := {}
		for m in main.moebel:
			if m.has_method("rezept") and m.nutzungen > 0:
				var name: String = m.rezept().id
				aktivitaeten[name] = aktivitaeten.get(name, 0) + m.nutzungen
		var voll := stunden >= 8.0
		var ok: bool = not gruender_hunger and not tode.has("Hunger") and max_n <= C.MAX_GESAMT and main.lebende() > 0
		if voll: ok = ok and gen >= 3 and aktivitaeten.size() == 24
		print("seed %d: ever %d, alive %d, max %d, generations %d, deaths %s, activities %d/24  %s" % [
			saat, main.stammbaum.size(), main.lebende(), max_n, gen, tode, aktivitaeten.size(), "OK" if ok else "FAIL"])
		if not ok:
			fehler += 1
		print("work seed %d: %s" % [saat, aktivitaeten])
		print("supplies seed %d: %s" % [saat, main.vorratslager])
		print("care seed %d: %s" % [saat, main.pflege_zaehler])
		main.free()
	print("RESULT %d/%d failed" % [fehler, saaten.size()])
	quit(1 if fehler else 0)
