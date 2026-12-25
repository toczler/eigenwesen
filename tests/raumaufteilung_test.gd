extends SceneTree
## Regressions for visible fixture overlaps, old-save migration and mature bush clearance.
const C = preload("res://skripte/konst.gd")
const H = preload("res://skripte/handwerk.gd")
var fehler := 0
var m: Node
func _init() -> void: lauf.call_deferred()
func pruefe(ok: bool, text: String) -> void:
	print(("OK    " if ok else "FAIL  ")+text)
	if not ok: fehler += 1
func platz(id: String) -> Node:
	return m.moebel.filter(func(o): return o.kat == H.kategorie(id))[0]
func abstand(a: Node, b: Node, breite_a: float, breite_b: float) -> float:
	return absf(a.position.x-b.position.x)-breite_a-breite_b
func lauf() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.pause = true
	m._neue_welt(27)
	var glocke = m.moebel.filter(func(o): return o.kat==C.K_GLOCKE and o.ebene==2)[0]
	var becken = m.moebel.filter(func(o): return o.kat==C.K_BECKEN and o.ebene==0 and o.position.x<2000)[0]
	pruefe(abstand(glocke,platz("heal"),34,37)>=4,"bell frame clears medicine bench")
	pruefe(abstand(platz("mill"),platz("weave"),37,33)>=4,"mill table clears loom frame")
	pruefe(abstand(becken,platz("brew"),38,37)>=4,"sink clears brewing bench")
	pruefe(abstand(platz("mend"),platz("tea"),37,37)>=4,"sewing bench clears tea bench")
	var bett = m.objekte.filter(func(o): return o.kat==C.K_NEST and o.ebene==1 and o.position.x>1500)[0]
	pruefe(abstand(bett,platz("tea"),35,37)>=4,"tea bench clears eastern bed")
	pruefe(platz("filter").position.x-37-(2680+17)>=4,"fruit root clears filter bench")
	var wurzel: float = m.welt.FRUCHTWURZELN[1]
	pruefe(wurzel-26-(platz("soup").position.x+37)>=4,"eastern fruit root clears soup bench")
	var zisterne = m.moebel.filter(func(o): return o.kat==C.K_BECKEN and o.position.x>2000)[0]
	pruefe(zisterne.position.x-38>=2804 and zisterne.position.x+38<=2886,"cistern basin fits between arch columns")
	pruefe(m.grab_platz(0)-6>=m.ZAUN_X+30 and m.grab_platz(m.GRAEBER_MAX-1)+6<=platz("herbs").position.x-41,"full graveyard clears the bridge fence and herb bed")
	pruefe(not m._pflanzenplatz_frei(m.grab_platz(3)),"bushes leave room for future grave markers")
	pruefe(m.moebel.filter(func(o):return o.kat==H.kategorie("filter")).size()==1,"new world contains one filter station")
	var alle_frei := true
	for seed in range(1,21):
		m._neue_welt(seed)
		alle_frei = alle_frei and m.pflanzen.size()==5
		for p in m.pflanzen: alle_frei = alle_frei and m._pflanzenplatz_frei(p.position.x,p)
		await process_frame
	pruefe(alle_frei,"twenty seeds retain five bushes with mature clearance")
	var n: int = m.pflanzen.size()
	m.samen(platz("woodcut").position.x)
	pruefe(m.pflanzen.size()==n,"new seeds cannot sprout inside a workplace")
	m.samen(m.welt.HOEHLE_X + 20.0)
	pruefe(m.pflanzen.size()==n and m.moebel.all(func(o): return o.ebene!=0 or absf(o.position.x-m.welt.HOEHLE_X)>100),"nothing grows or stands in front of the Grummel's cave")
	var davor = m._neue_pflanze(m.welt.HOEHLE_X - 10.0)
	m._pflanzen_entzerren()
	pruefe(absf(davor.position.x-m.welt.HOEHLE_X)>=125,"a bush from an old save moves away from the cave")
	m.pflanzen.erase(davor)
	davor.free()
	# Recreate actual legacy coordinates and progress, then load through the real file path.
	var regeln := [[C.K_BECKEN,1550,1570,0],[C.K_BECKEN,2845,2820,0],[C.K_GLOCKE,1330,1420,2],[C.K_GLOCKE,4220,3990,0],
		[H.kategorie("filter"),2740,2670,0],[H.kategorie("mill"),1170,1190,2],[H.kategorie("tea"),1480,1470,1],[H.kategorie("eat_soup"),4040,3870,0]]
	for o in m.moebel:
		for regel in regeln:
			if o.kat==regel[0] and o.ebene==regel[3] and is_equal_approx(o.position.x,regel[1]): o.position.x=regel[2]
	platz("filter").arbeit=0.43
	platz("filter").bestand=0
	platz("filter").wachstum=37
	m._moebel(H.kategorie("filter"),3050,0).arbeit=0.21
	for o in m.objekte:
		if o.kat==C.K_NEST and o.ebene==0 and is_equal_approx(o.position.x,3880): o.position.x=3770
	var p = m._neue_pflanze(-1640)
	p.alter=733
	p.frucht_timer=17
	var count: int = m.moebel.size()
	var pflanzenzahl: int = m.pflanzen.size()
	m.speicher_pfad="user://test_raumaufteilung.dat"
	m.speichern_an=true
	m._speichern()
	var geladen: bool = m._laden()
	await process_frame
	pruefe(geladen and m.moebel.size()==count,"legacy save migrates without duplicate workstations")
	var filter = platz("filter")
	pruefe(is_equal_approx(filter.position.x,2740) and is_equal_approx(filter.arbeit,0.43) and filter.bestand==0 and is_equal_approx(filter.wachstum,37),"migration preserves work progress and stock")
	pruefe(m.moebel.any(func(o): return o.kat==H.kategorie("filter") and is_equal_approx(o.position.x,3050) and is_equal_approx(o.arbeit,0.21)),"custom workplace coordinates remain unchanged")
	pruefe(m.pflanzen.size()==pflanzenzahl and m.pflanzen.any(func(o):return is_equal_approx(o.alter,733) and is_equal_approx(o.frucht_timer,17) and m._pflanzenplatz_frei(o.position.x,o)),"overlapping saved bush relocates without losing age or fruit timer")
	pruefe(m.objekte.any(func(o):return o.kat==C.K_NEST and o.ebene==0 and is_equal_approx(o.position.x,3880)),"legacy eastern bed moves clear of the arch columns")
	m._raumaufteilung_migrieren()
	m._arbeitsplaetze_ergaenzen()
	pruefe(m.moebel.size()==count,"migration and supplement are idempotent")
	m.speichern_an=false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.speicher_pfad))
	m.queue_free()
	await process_frame
	print("RESULT %d failed" % fehler)
	quit(1 if fehler else 0)
