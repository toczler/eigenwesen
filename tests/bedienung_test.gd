extends SceneTree
## Real GUI input regressions: HUD shielding, releases over UI and tall tool targeting.
const C = preload("res://skripte/konst.gd")
const H = preload("res://skripte/handwerk.gd")
const HUD = preload("res://skripte/hud.gd")
const S = preload("res://skripte/stimmung.gd")
const T = preload("res://skripte/tageslicht.gd")
var fehler := 0
var m: Node
func _init() -> void: lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ")+text)
	if not ok: fehler += 1
func maus(p: Vector2, druck: int) -> void:
	var bewegung := InputEventMouseMotion.new()
	bewegung.position=p
	bewegung.global_position=p
	root.push_input(bewegung,true)
	if druck>=0:
		var klick := InputEventMouseButton.new()
		klick.position=p
		klick.global_position=p
		klick.button_index=MOUSE_BUTTON_LEFT
		klick.pressed=druck==1
		root.push_input(klick,true)
func lauf() -> void:
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause=true
	m._neue_welt(27)
	m.folgen=false
	m.kamera.position=Vector2(1200,400)
	m.kamera.reset_smoothing()
	await process_frame
	await process_frame
	var w=m.auswahl
	w.name_text="Arveshal Vormershal mit einem sehr langen Familiennamen"
	w.krank=120
	w.schwanger=30
	w.stoffe[C.GIFT]=0.5
	await process_frame
	var name_anzeige := HUD.namenszeile(w.name_text)
	pruefe(name_anzeige.ends_with("…") and S.titelschrift().get_string_size(name_anzeige,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x<=248,"long name and gender fit the separate heading row")
	pruefe(HUD.namenszeile("Vesis")=="Vesis","short creature name stays complete")
	pruefe(m.hud.zustandszeilen(w).size()==3 and m.hud.status_rechteck(w).end.y>=442,"cold, pregnancy and poison each have a visible row")
	pruefe(m.hud.status_flaeche.tooltip_text==w.name_text,"hover retains the full unshortened name")
	# folding the creature panel
	await process_frame
	var knopf: Vector2 = m.hud._falten.get_global_rect().get_center()
	maus(knopf,1)
	maus(knopf,0)
	await process_frame
	pruefe(m.hud.tafel_klein and m.hud.status_flaeche.size.y<50 and m.hud.status_flaeche.get_global_rect().encloses(m.hud._falten.get_global_rect()),"the button folds the creature panel to a strip")
	maus(Vector2(30,80),1)
	maus(Vector2(30,80),0)
	await process_frame
	pruefe(not m.hud.tafel_klein,"a click on the strip opens it again")
	var taste := InputEventKey.new()
	taste.keycode=KEY_H
	taste.pressed=true
	m._unhandled_input(taste)
	pruefe(m.hud.tafel_klein,"H folds it as well")
	m._unhandled_input(taste)
	pruefe(not m.hud.tafel_klein,"and H opens it")
	var lokal := Vector2(180,170)
	var weltpunkt: Vector2=m.get_canvas_transform().affine_inverse()*lokal
	var ball=m._objekt(C.K_BALL,weltpunkt,2)
	maus(lokal,1)
	await process_frame
	pruefe(m.getragen==null and not ball.getragen,"click on status panel cannot pick up a world object behind it")
	maus(lokal,0)
	var offen := Vector2(580,450)
	ball.position=m.get_canvas_transform().affine_inverse()*offen
	maus(offen,1)
	await process_frame
	pruefe(m.getragen==ball and ball.getragen,"ordinary world click can still pick up the object")
	maus(lokal,0)
	await process_frame
	pruefe(m.getragen==null and not ball.getragen and ball.geschw.length()<=900.01,"releasing over HUD ends the drag and retains the speed limit")
	m.hud.gehirn_sichtbar=true
	await process_frame
	var detail := Vector2(900,170)
	ball.position=m.get_canvas_transform().affine_inverse()*detail
	maus(detail,1)
	await process_frame
	pruefe(m.getragen==null,"brain panel also blocks clicks into the world")
	maus(detail,0)
	m.hud.gehirn_sichtbar=false
	await process_frame
	ball.position=m.get_canvas_transform().affine_inverse()*offen
	maus(offen,1)
	await process_frame
	pruefe(m.getragen==ball,"world pickup still works after closing the detail panel")
	m._menue_wechsel()
	await process_frame
	maus(Vector2(640,350),0)
	await process_frame
	pruefe(m.getragen==null and not ball.getragen,"releasing over the modal menu also ends the drag")
	m._menue_wechsel()
	for id in ["woodcut","water","filter","weave","bake"]:
		var platz=m.moebel.filter(func(o):return o.kat==H.kategorie(id))[0]
		var hoehe: float={"woodcut":110,"water":84,"filter":79,"weave":83,"bake":75}[id]
		pruefe(platz.treffer(platz.position+Vector2(0,-hoehe)) and not platz.treffer(platz.position+Vector2(0,-180)),"visible upper tool is clickable without claiming empty sky: "+id)
		m.hand_pos=platz.position+Vector2(0,-hoehe)
		m.hand_zuletzt=m.zeit
		pruefe(m._gezeigt()==platz.kat,"pointing at upper tool teaches its actual category: "+id)
	m.zeit=1260
	await process_frame
	pruefe(m.hud.tagesanzeige.text.contains("Nacht") and m.hud.tagesanzeige.text.contains("01:00") and m.hud.tagesanzeige.text.contains("Pause"),"clock shows paused night and the hour")
	TranslationServer.set_locale("en")
	await process_frame
	pruefe(m.hud.tagesanzeige.text.contains("Night") and m.hud.tagesanzeige.text.contains("Paused"),"clock text follows the English locale")
	pruefe(T.phase_name(0)=="Tag" and T.phase_name(900)=="Abend" and T.phase_name(1260)=="Nacht" and T.phase_name(1680)=="Morgen","clock phase names agree with the lighting cycle")
	m.speichern_an=false
	m.queue_free()
	await process_frame
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
