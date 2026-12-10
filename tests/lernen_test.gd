extends SceneTree
## Headless test: one creature lives alone for 60 game minutes.
## It must learn that fruit is better to eat than mushrooms, and keep its hunger in check.
## Run: godot --headless --path . -s tests/lernen_test.gd -- --keinspeichern

const C = preload("res://skripte/konst.gd")


func _init() -> void:
	_lauf.call_deferred()


func _lauf() -> void:
	var fehler := 0
	for saat in [1, 2, 3, 4, 5]:
		var main = load("res://main.tscn").instantiate()
		root.add_child(main)
		main.speichern_an = false
		main._neue_welt(saat)
		main.rng.seed = saat
		var hunger_summe := 0.0
		var schritte := int(3600.0 / main.SCHRITT)
		var essen := {C.K_FRUCHT: 0, C.K_PILZ: 0}
		for i in schritte:
			var vorher: int = main.objekte.size()
			var a: int = main.wesen.aktion
			var k: int = main.wesen.ziel_kat
			main._sim(main.SCHRITT)
			if a == C.A_ESSEN and main.objekte.size() < vorher and essen.has(k):
				essen[k] += 1
			hunger_summe += main.wesen.triebe[C.HUNGER]
		var g = main.wesen.gehirn
		var frucht: float = g.gewicht(C.HUNGER, C.K_FRUCHT, C.A_ESSEN)
		var pilz: float = g.gewicht(C.HUNGER, C.K_PILZ, C.A_ESSEN)
		var hunger := hunger_summe / schritte
		var ok := frucht > pilz + 0.2 and hunger < 0.5
		print("seed %d: fruit-eat %.2f  mushroom-eat %.2f  mean hunger %.2f  eaten fruit %d mushroom %d  %s" % [
			saat, frucht, pilz, hunger, essen[C.K_FRUCHT], essen[C.K_PILZ], "OK" if ok else "FAIL"])
		if not ok:
			fehler += 1
		main.free()
	print("RESULT %d/5 failed" % fehler)
	quit(1 if fehler else 0)
