extends SceneTree
const T = preload("res://skripte/tageslicht.gd")
const C = preload("res://skripte/konst.gd")
var fehler := 0
func _init() -> void: lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ")+text)
	if not ok: fehler += 1
func lauf() -> void:
	pruefe(is_zero_approx(T.nacht(0)) and is_zero_approx(T.nacht(T.DAUER)),"new world and cycle boundary begin in daylight")
	pruefe(T.nacht(900)>0.4 and T.nacht(900)<0.6 and is_equal_approx(T.nacht(1260),1),"dusk transitions into full night")
	pruefe(T.nacht(1680)>0 and T.nacht(1680)<1,"dawn gradually restores daylight")
	var regelmaessig := true
	for i in 200:
		var t := i*17.3
		regelmaessig = regelmaessig and is_equal_approx(T.nacht(t),T.nacht(t+T.DAUER)) and T.nacht(t)>=0 and T.nacht(t)<=1
	pruefe(regelmaessig,"cycle is bounded and periodic across elapsed game time")
	pruefe(T.weltfarbe(1260,1).r<T.weltfarbe(1260,0).r and T.weltfarbe(1260,1).b>0.6,"frost and moonlight combine without erasing either effect")
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause=true
	m._neue_welt(27)
	m.zeit=1260
	m.tageslicht.aktualisieren()
	var vorher: int = m.rng.state
	for i in 20: m.tageslicht.aktualisieren()
	pruefe(m.rng.state==vorher and is_equal_approx(m.zeit,1260),"lighting neither advances the simulation clock nor consumes RNG")
	pruefe(m.tageslicht.lampen.size()==4 and m.tageslicht.lampen.all(func(l):return l.energy>0),"night lights all four fixed room lamps")
	var herd = m.moebel.filter(func(o): return o.kat==C.K_HERD)[0]
	herd.brennstoff=0
	m.tageslicht.aktualisieren()
	pruefe(is_zero_approx(m.tageslicht.herdlichter[herd].energy),"empty hearth emits no night light")
	herd.brennstoff=200
	herd.aktiv=true
	m.tageslicht.aktualisieren()
	pruefe(m.tageslicht.herdlichter[herd].energy>0,"burning hearth illuminates its surroundings")
	await create_timer(0.08).timeout
	pruefe(is_equal_approx(m.zeit,1260) and is_equal_approx(m.tageslicht.kulisse.nacht,1),"pause holds the night phase steady")
	m.speicher_pfad="user://test_tageslicht.dat"
	m.speichern_an=true
	m._speichern()
	m.zeit=0
	var geladen: bool=m._laden()
	await process_frame
	m.tageslicht.aktualisieren()
	pruefe(geladen and is_equal_approx(m.zeit,1260) and is_equal_approx(m.tageslicht.kulisse.nacht,1),"save/load restores the same night phase from game time")
	m._neue_welt(28)
	await process_frame
	await process_frame
	m.tageslicht.aktualisieren()
	pruefe(is_zero_approx(m.tageslicht.kulisse.nacht) and m.tageslicht.lampen.all(func(l):return is_zero_approx(l.energy)),"reset returns to day and removes lights from freed hearths")
	pruefe(m.tageslicht.herdlichter.size()==m.moebel.filter(func(o):return o.kat==C.K_HERD).size(),"repeated world loading keeps one light per hearth")
	m.speichern_an=false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.speicher_pfad))
	m.queue_free()
	await process_frame
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
