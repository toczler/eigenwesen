extends Node2D
## Persistent furniture that creatures can investigate and learn to use.

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")
const Werkbild = preload("res://skripte/handwerk_bild.gd")
const Nahrung = preload("res://skripte/nahrung.gd")
const Klang = preload("res://skripte/klang.gd")

var spiel: Node
var kat := C.K_HERD
var ebene := 0
var getragen := false  # fixtures are never picked up
var aktiv := true
const VORRAT_MAX := 5
var vorrat := 4
var nachschub := 0.0
var wasser := 1.0
var arbeit := 0.0
var pause := 0.0
var klang := 0.0
var phase := 0.0
var nutzungen := 0
var brennstoff := 600.0


func sim(dt: float) -> void:
	var vorher := int(phase * 4)
	phase += dt
	if kat == C.K_HERD and aktiv:
		brennstoff = maxf(0, brennstoff - dt)
		if brennstoff <= 0: aktiv = false
	pause = maxf(0, pause - dt)
	klang = maxf(0, klang - dt * 0.6)
	# 12.12.2026: basin and pantry no longer refill by themselves; creatures refill the basin
	# with raw water and store gathered fruit in the pantry (wesen.gd care tasks).
	if int(phase * 4) != vorher:
		queue_redraw()


func verfuegbar() -> bool:
	return kat != C.K_VORRAT or vorrat > 0


func treffer(p: Vector2) -> bool:
	var hoehe := 108.0 if kat in [C.K_GLOCKE, C.K_VORRAT] else 70.0
	return Rect2(-42, -hoehe, 84, hoehe + 8).has_point(p - position)


func hinweis() -> String:
	match kat:
		C.K_HERD:
			return tr("Herd · Brennzeit %d s · Klick: Feuer an / aus") % int(brennstoff)
		C.K_BECKEN:
			return tr("Waschbecken · Lindert Vergiftung · Klick: auffüllen")
		C.K_WERKBANK:
			return tr("Werkbank · Klangkugeln fertigen · Klick: mitarbeiten")
		C.K_GLOCKE:
			return tr("Glocke · Ein Ruf gegen die Einsamkeit · Klick: läuten")
		C.K_VORRAT:
			return tr("Vorrat: %d / %d · Klick: Frucht entnehmen") % [vorrat, VORRAT_MAX]
	return ""


func _klang() -> void:
	if pause > 0:
		return
	pause = 12
	klang = 1
	Klang.ton("glocke", position + Vector2(0, -80), randf_range(0.98, 1.02))
	nutzungen += 1
	for w in spiel.alle_wesen:
		if not w.tot and w.ebene == ebene and absf(w.position.x - position.x) < 360:
			w.triebe[C.EINSAM] = maxf(0, w.triebe[C.EINSAM] - 0.16)
			w.stoffe[C.ADRENALIN] = maxf(0, w.stoffe[C.ADRENALIN] - 0.1)
			w.blick = signf(position.x - w.position.x) if position.x != w.position.x else w.blick
			w._sagen(tr("Ein Ruf…"))
	queue_redraw()


## 13.12.2026 sound: one tap per swing of the work gesture (at the peak of sin(t*5), where the
## drawings show the hit), so blows and sounds line up.
var _letzter_schlag := -1
func _schlag(t: float, name: String, hoehe := 1.0, lautst := 1.0) -> void:
	var k := floori((t * 5.0 - PI * 0.5) / TAU)
	if k != _letzter_schlag:
		if _letzter_schlag != -1: Klang.ton(name, position + Vector2(0, -30), hoehe * randf_range(0.95, 1.05), lautst)
		_letzter_schlag = k


func _fertigen() -> bool:
	if arbeit < 1 or pause > 0:
		return false
	var kugeln := 0
	for o in spiel.objekte:
		if o.kat == C.K_BALL and o.ebene == ebene and absf(o.position.x - position.x) < 160:
			kugeln += 1
	if kugeln >= 2:
		return false
	var o = spiel._objekt(C.K_BALL, Vector2(position.x + 42, position.y - 36), ebene)
	o.geschw = Vector2(30, -40)
	Klang.ton("kugel", position + Vector2(0, -50), 1.0, 0.5)
	arbeit -= 1
	pause = 45
	nutzungen += 1
	queue_redraw()
	return true


func in_reichweite(w: Node) -> bool:
	return not w.schwebt and w.ebene == ebene and absf(w.position.x - position.x) <= 52.0 * w.groesse()

func benutzen(w: Node, aktion: int, dt: float) -> bool:
	if not in_reichweite(w): return false
	if aktion == C.A_ESSEN and kat == C.K_VORRAT and vorrat > 0:
		vorrat -= 1
		nutzungen += 1
		w.triebe[C.HUNGER] = maxf(0, w.triebe[C.HUNGER] - 0.4)
		w._stoff(C.ZUCKER, 0.3)
		w._effekt("mampf")
		queue_redraw()
		return true
	if aktion == C.A_RUHEN and kat == C.K_HERD and aktiv and brennstoff > 0:
		w.triebe[C.MUEDE] -= dt * 0.065
		w.triebe[C.SCHMERZ] -= dt * 0.012
		w.stoffe[C.ADRENALIN] = maxf(0, w.stoffe[C.ADRENALIN] - dt * 0.04)
		return true
	if aktion != C.A_SPIELEN:
		return false
	match kat:
		C.K_BECKEN:
			if wasser <= 0.01:
				return false
			wasser = maxf(0, wasser - dt * 0.05)
			w.stoffe[C.GIFT] = maxf(0, w.stoffe[C.GIFT] - dt * 0.06)
			w.triebe[C.SCHMERZ] -= dt * 0.02
			w.triebe[C.LANGEWEILE] -= dt * 0.035
		C.K_WERKBANK:
			w.triebe[C.LANGEWEILE] -= dt * 0.085
			w.triebe[C.MUEDE] += dt * 0.006
			arbeit = minf(1.0, arbeit + dt / 18.0)
			_schlag(w.aktion_zeit, "tock", 0.9, 0.35)
			_fertigen()
		C.K_GLOCKE:
			w.triebe[C.LANGEWEILE] -= dt * 0.06
			_klang()
		_:
			return false
	return true


func beruehren() -> String:
	match kat:
		C.K_HERD:
			if not aktiv and brennstoff <= 0:
				return tr("Kein Brennholz. Nutze die Holzlege.")
			aktiv = not aktiv
			queue_redraw()
			return tr("Das Feuer brennt.") if aktiv else tr("Das Feuer ruht.")
		C.K_BECKEN:
			wasser = 1
			klang = 1
			Klang.ton("tropfen", position + Vector2(0, -40))
			return tr("Frisches Wasser.")
		C.K_GLOCKE:
			_klang()
			return tr("Ein Ruf…")
		C.K_WERKBANK:
			if pause <= 0:
				arbeit = minf(1, arbeit + 0.2)
				if not _fertigen():
					pause = 1.5
			return tr("Werkbank: %d %%") % int(arbeit * 100)
		C.K_VORRAT:
			if vorrat > 0 and pause <= 0:
				vorrat -= 1
				pause = 2
				spiel._objekt(C.K_FRUCHT, Vector2(position.x + 38, position.y - 44), ebene)
				queue_redraw()
			return tr("Vorrat: %d / %d") % [vorrat, VORRAT_MAX]
	return ""


func speichern() -> Dictionary:
	return {"kat": kat, "x": position.x, "ebene": ebene, "aktiv": aktiv, "vorrat": vorrat,
		"nachschub": nachschub, "wasser": wasser, "arbeit": arbeit, "pause": pause, "nutzungen": nutzungen, "brennstoff": brennstoff}


func laden(d: Dictionary) -> void:
	for n in ["aktiv", "vorrat", "nachschub", "wasser", "arbeit", "pause", "nutzungen", "brennstoff"]:
		if d.has(n):
			set(n, d[n])
	queue_redraw()


func ci_mund(mund: PackedVector2Array) -> void:
	S.lasur(self, mund, Color("4a3a33"))
	S.schraffur(self, mund, 0.9, 2.5, 0.35)
	S.feder(self, mund, S.UMRISS, 1.0, true)


func _form(p: PackedVector2Array, f: Color) -> void:
	S.form(self,p,f,1.0)


func _draw() -> void:
	spiel.welt.sockel_gepuffert(self, 43.0)
	var holz := Color("66503f")
	var stein := Color("62534c")
	var metall := Color("453b3b")
	match kat:
		C.K_HERD:
			# 12.12.2026 field book: rubble-stone hearth with a round mouth and soot wash.
			# 13.12.2026: rounded top only (kurve), a flat base; the rounded corners made it rock on the slope
			var herd := S.kurve(PackedVector2Array([Vector2(-38, 0), Vector2(-36, -53), Vector2(-27, -68), Vector2(28, -68), Vector2(37, -52), Vector2(39, 0)]), 2)
			S.mauerwerk(self, herd, 11.0, 17.0, S.FELS.darkened(0.06), 3.0)  # 13.12.2026: coursed, not pebbles
			var mund := PackedVector2Array([Vector2(-24, -4)])
			mund.append_array(S.bogen(Vector2(-24, -32), 48, 30))
			mund.append(Vector2(24, -4))
			ci_mund(mund)
			S.feder(self, herd, S.UMRISS, 1.2, true)
			draw_polyline(S.kurve(PackedVector2Array([Vector2(-21, -8), Vector2(0, -11), Vector2(18, -13)]), 1), holz, 5.0, true)
			if aktiv:
				for i in 3:
					var x := -13.0 + i * 12
					var h := 22.0 + sin(phase * 5 + i) * 5
					S.lasur(self,S.kurve(PackedVector2Array([Vector2(x - 7, -13), Vector2(x - 4, -13 - h * 0.5), Vector2(x + 1, -13 - h), Vector2(x + 3, -13 - h * 0.45), Vector2(x + 6, -13)]), 2), Color("b66b3c"))
					draw_line(Vector2(x, -15), Vector2(x, -22), Color("e4b46a"), 3, true)
				S.glimmen(self, Vector2(0, -25), 27, Color("d78a45"))
		C.K_BECKEN:
			# 12.12.2026: a stone pedestal of three courses instead of a dark block.
			var fuss := S.kurve(PackedVector2Array([Vector2(-22,0),Vector2(-19,-22),Vector2(-16,-25),Vector2(16,-25),Vector2(19,-22),Vector2(22,0)]), 2)  # flat base
			S.mauerwerk(self, fuss, 8.5, 14.0, S.FELS, 5.0)  # 13.12.2026: coursed, not pebbles
			S.feder(self, fuss, S.UMRISS, 1.0, true)
			_form(S.kurve(PackedVector2Array([Vector2(-38,-40),Vector2(-33,-28),Vector2(-23,-23),Vector2(23,-23),Vector2(33,-28),Vector2(38,-40)])),stein)
			Werkbild.oval(self,Vector2(0,-40),Vector2(37,8),stein.lightened(0.16))
			Werkbild.oval(self,Vector2(0,-40),Vector2(29,5),Color("5d5149"))
			if wasser>0.05:
				Werkbild.oval(self,Vector2(0,-39),Vector2(27,4)*Vector2(1,clampf(wasser,0.2,1)),S.WASSER)
				draw_polyline(S.kurve(PackedVector2Array([Vector2(-15,-39),Vector2(-2,-40),Vector2(11,-39)])),S.WASSER_HELL,0.8,true)
			draw_polyline(S.kurve(PackedVector2Array([Vector2(12,-43),Vector2(12,-63),Vector2(1,-67),Vector2(-6,-63)])),metall,3.5,true)
			draw_circle(Vector2(15,-56),4,holz,true,-1,true)
		C.K_WERKBANK:
			Werkbild.tisch(self,42.0,46.0)
			# Small screw vice: fixed jaw, moving jaw and a cross-handle.
			_form(PackedVector2Array([Vector2(9,-47),Vector2(12,-59),Vector2(19,-59),Vector2(19,-46)]),metall)
			_form(PackedVector2Array([Vector2(24,-46),Vector2(24,-58),Vector2(29,-58),Vector2(31,-46)]),metall.lightened(0.18))
			# 13.12.2026: outlined spindle and T-handle; hammer and nails lie on the bench top
			_form(S.quader(Rect2(16, -52.2, 20, 2.4)), stein.lightened(0.2))
			_form(S.quader(Rect2(35, -58, 2.4, 13)), metall)
			for ky in [-58.5, -44.5]: draw_circle(Vector2(36.2, ky), 1.8, metall.darkened(0.2), true, -1.0, true)
			Werkbild.hammer(self, Vector2(-24, -47))
			for i in 3:
				var nx := -2.0 + i * 5.0
				draw_line(Vector2(nx, -47.6), Vector2(nx + 4.0, -47.6), metall, 1.0, true)
				draw_line(Vector2(nx, -49), Vector2(nx, -46.4), metall.darkened(0.2), 1.4, true)
			draw_rect(Rect2(-30, -27, 60 * arbeit, 3), S.AKZENT)
		C.K_GLOCKE:
			for x in [-29.0, 29.0]:
				var pfosten := PackedVector2Array([Vector2(x - 3.5, 0), Vector2(x - 2.5, -102), Vector2(x + 2.5, -102), Vector2(x + 3.5, 0)])
				draw_colored_polygon(pfosten, holz.lightened(0.12))
				S.schraffur(self, pfosten, PI * 0.5, 2.5, 0.25)
				S.feder(self, pfosten, S.UMRISS, 1.0, true)
			var balken := S.weich(PackedVector2Array([Vector2(-36, -100), Vector2(36, -100), Vector2(34, -108), Vector2(-34, -108)]), 1)
			draw_colored_polygon(balken, holz.lightened(0.12))
			S.feder(self, balken, S.UMRISS, 1.0, true)
			var dx := sin(phase * 7) * 7 * klang
			_form(S.weich(PackedVector2Array([Vector2(-8 + dx, -94), Vector2(8 + dx, -94), Vector2(15 + dx, -69), Vector2(23 + dx, -61), Vector2(-22 + dx, -61), Vector2(-14 + dx, -69)])), Color("94784e"))
			draw_line(Vector2(-15 + dx, -65), Vector2(15 + dx, -65), Color("c4a572"), 2, true)
			draw_line(Vector2(dx, -61), Vector2(dx, -20), holz.lightened(0.3), 2, true)
			draw_circle(Vector2(dx, -57), 3, metall, true, -1.0, true)
		C.K_VORRAT:
			_form(S.weich(PackedVector2Array([Vector2(-34, 0), Vector2(-34, -98), Vector2(33, -98), Vector2(35, 0)]), 1), holz.lightened(0.1))
			var fach := S.weich(PackedVector2Array([Vector2(-28, -14), Vector2(-28, -89), Vector2(27, -89), Vector2(27, -14)]), 1)
			S.lasur(self, fach, holz.darkened(0.15))
			S.schraffur(self, fach, 0.9, 3.5, 0.18)
			for i in 3:
				draw_polyline(S.kurve(PackedVector2Array([Vector2(-28, -21 - i * 23), Vector2(0, -20 - i * 23), Vector2(27, -21 - i * 23)]), 1), holz.lightened(0.2), 3, true)
			for i in vorrat:
				Nahrung.frucht(self, Vector2(-14 + i % 2 * 27, -32 - int(i / 2) * 25), 0.6)
			# 13.12.2026: the top board rests on the cupboard (it floated 2-4 px above it); the rounded cupboard shape stays
			draw_polyline(S.kurve(PackedVector2Array([Vector2(-36, -98), Vector2(0, -99.5), Vector2(36, -98)]), 1), holz.darkened(0.2), 4, true)
