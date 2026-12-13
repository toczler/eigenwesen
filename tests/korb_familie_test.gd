extends SceneTree
const C = preload("res://skripte/konst.gd")
const T = preload("res://skripte/stammtafel.gd")
var fehler := 0
func _init() -> void: _lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ")+text)
	if not ok: fehler += 1
func _lauf() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m._neue_welt(27)
	var w = m.alle_wesen[0]
	w.alter = 1900
	w.position = Vector2(510,m.welt.boden_y(510))
	w.triebe[C.HUNGER] = 0.1
	w.triebe[C.MUEDE] = 0.1
	for o in m.objekte.duplicate():
		if o.kat == C.K_FRUCHT: m.entfernen(o)
	var pantry = m.moebel.filter(func(o): return o.kat == C.K_VORRAT)[0]
	pantry.vorrat = 0
	var obst := []
	for i in 7: obst.append(m._objekt(C.K_FRUCHT,Vector2(510+i*5,m.welt.boden_y(510)-10),0))
	w._pflege_beginnen({"typ":"einlagern","obj":obst[0],"an":pantry,"phase":"holen"})
	w._pflege(0.05)
	pruefe(w.korb.size()==5 and obst.filter(func(o):return o.getragen).size()==5,"basket collects five actual nearby fruits and leaves the rest")
	w.position = pantry.position
	w.ebene = pantry.ebene
	w._pflege(1)
	await process_frame
	pruefe(pantry.vorrat==5 and obst.filter(func(o):return is_instance_valid(o)).size()==2,"five fruits deposited exactly once, capped at pantry capacity")
	pruefe(w.korb.is_empty() and w.traegt==null,"completed delivery releases carrier state")
	# Only two slots remain; collect only what fits.
	pantry.vorrat = 3
	w.position = Vector2(510,m.welt.boden_y(510))
	var f = obst[5]
	w._pflege_beginnen({"typ":"einlagern","obj":f,"an":pantry,"phase":"holen"})
	w._pflege(0.05)
	pruefe(w.korb.size()==2,"collection respects remaining pantry space")
	w._beenden()
	pruefe(not obst[5].getragen and not obst[6].getragen and w.korb.is_empty(),"interruption drops every fruit without losing any")
	w.position = obst[5].position
	w._pflege_beginnen({"typ":"einlagern","obj":obst[5],"an":pantry,"phase":"holen"})
	w._pflege(0.05)
	pantry.vorrat = pantry.VORRAT_MAX
	w.position = pantry.position
	w._pflege(1)
	pruefe(pantry.vorrat==5 and not obst[5].getragen and not obst[6].getragen,"pantry filled during travel preserves all undelivered fruit")
	pantry.vorrat = 3
	w.position = obst[5].position
	w._pflege_beginnen({"typ":"einlagern","obj":obst[5],"an":pantry,"phase":"holen"})
	w._pflege(0.05)
	var anzahl: int = m._zaehle(C.K_FRUCHT)
	m.speicher_pfad = "user://test_korb.dat"
	m.speichern_an = true
	m._speichern()
	var geladen: bool = m._laden()
	await process_frame
	pruefe(geladen and m._zaehle(C.K_FRUCHT)==anzahl and m.objekte.filter(func(o):return o.kat==C.K_FRUCHT).all(func(o):return not o.getragen),"save/load preserves every basket fruit and releases it into the world")
	m.speichern_an = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.speicher_pfad))
	var baum := []
	for g in range(1,21):
		for i in 9:
			var id := (g-1)*9+i+1
			baum.append({"id":id,"generation":g,"eltern":[id-9,id-8] if g>1 else [-1,-1],"name":"Very long creature name " + str(id),"farbe":Color.RED,"weiblich":true,"gestorben":-1.0,"ursache":""})
	for breite in [320.0,1100.0]:
		var p := T.plan(baum,breite)
		var frei := true
		var grenzen := true
		var rects: Array = p.karten.values()
		for i in rects.size():
			grenzen = grenzen and rects[i].position.x>=0 and rects[i].end.x<=breite and rects[i].end.y<=p.hoehe
			for j in range(i+1,rects.size()):
				if rects[i].intersects(rects[j]): frei=false
		pruefe(p.karten.size()==180 and p.zeilen.size()==20,"all people and generations retained at width %.0f"%breite)
		pruefe(frei and grenzen,"fixed cards do not overlap or leave scrollable bounds at width %.0f"%breite)
	m.hud.stammbaum_sichtbar = true
	await process_frame
	await process_frame
	var tafel = m.hud.familientafel
	tafel.fokus = 1
	tafel.familie = true
	tafel.signatur = ""
	tafel.aktualisieren(m)
	pruefe(tafel.visible and tafel.daten.any(func(e):return e.id==1),"family inspector shows the focused individual")
	m.free()
	print("RESULT %d failed"%fehler)
	quit(1 if fehler else 0)
