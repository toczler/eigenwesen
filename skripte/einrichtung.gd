extends Node2D
## Persistent furniture that creatures can investigate and learn to use.

const C = preload("res://skripte/konst.gd")
const S = preload("res://skripte/stimmung.gd")
const Nahrung = preload("res://skripte/nahrung.gd")

var spiel: Node
var kat := C.K_HERD
var ebene := 0
var getragen := false  # fixtures are never picked up
var aktiv := true
var vorrat := 4
var nachschub := 0.0
var wasser := 1.0
var arbeit := 0.0
var pause := 0.0
var klang := 0.0
var phase := 0.0
var nutzungen := 0


func sim(dt: float) -> void:
	var vorher := int(phase * 4)
	phase += dt
	pause = maxf(0, pause - dt)
	klang = maxf(0, klang - dt * 0.6)
	wasser = minf(1, wasser + dt * 0.006)
	if kat == C.K_VORRAT:
		nachschub += dt
		if nachschub >= 120:
			nachschub -= 120
			vorrat = mini(4, vorrat + 1)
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
			return tr("Herd · Wärme und Ruhe · Klick: Feuer an / aus")
		C.K_BECKEN:
			return tr("Waschbecken · Lindert Vergiftung · Klick: auffüllen")
		C.K_WERKBANK:
			return tr("Werkbank · Klangkugeln fertigen · Klick: mitarbeiten")
		C.K_GLOCKE:
			return tr("Glocke · Ein Ruf gegen die Einsamkeit · Klick: läuten")
		C.K_VORRAT:
			return tr("Vorrat: %d / 4 · Klick: Frucht entnehmen") % vorrat
	return ""


func _klang() -> void:
	if pause > 0:
		return
	pause = 12
	klang = 1
	nutzungen += 1
	for w in spiel.alle_wesen:
		if not w.tot and w.ebene == ebene and absf(w.position.x - position.x) < 360:
			w.triebe[C.EINSAM] = maxf(0, w.triebe[C.EINSAM] - 0.16)
			w.stoffe[C.ADRENALIN] = maxf(0, w.stoffe[C.ADRENALIN] - 0.1)
			w.blick = signf(position.x - w.position.x) if position.x != w.position.x else w.blick
			w._sagen(tr("Ein Ruf…"))
	queue_redraw()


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
	arbeit -= 1
	pause = 45
	nutzungen += 1
	queue_redraw()
	return true


func benutzen(w: Node, aktion: int, dt: float) -> bool:
	if aktion == C.A_ESSEN and kat == C.K_VORRAT and vorrat > 0:
		vorrat -= 1
		nutzungen += 1
		w.triebe[C.HUNGER] = maxf(0, w.triebe[C.HUNGER] - 0.4)
		w._stoff(C.ZUCKER, 0.3)
		w._effekt("mampf")
		queue_redraw()
		return true
	if aktion == C.A_RUHEN and kat == C.K_HERD and aktiv:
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
			aktiv = not aktiv
			queue_redraw()
			return tr("Das Feuer brennt.") if aktiv else tr("Das Feuer ruht.")
		C.K_BECKEN:
			wasser = 1
			klang = 1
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
			return tr("Vorrat: %d / 4") % vorrat
	return ""


func speichern() -> Dictionary:
	return {"kat": kat, "x": position.x, "ebene": ebene, "aktiv": aktiv, "vorrat": vorrat,
		"nachschub": nachschub, "wasser": wasser, "arbeit": arbeit, "pause": pause, "nutzungen": nutzungen}


func laden(d: Dictionary) -> void:
	for n in ["aktiv", "vorrat", "nachschub", "wasser", "arbeit", "pause", "nutzungen"]:
		if d.has(n):
			set(n, d[n])
	queue_redraw()


func _form(p: PackedVector2Array, f: Color) -> void:
	draw_colored_polygon(p, f)
	draw_polyline(p + PackedVector2Array([p[0]]), S.UMRISS, 2)


func _draw() -> void:
	var holz := Color("66503f")
	var stein := Color("62534c")
	var metall := Color("453b3b")
	match kat:
		C.K_HERD:
			_form(PackedVector2Array([Vector2(-38, 0), Vector2(-36, -53), Vector2(-27, -68), Vector2(28, -68), Vector2(37, -52), Vector2(39, 0)]), stein)
			draw_rect(Rect2(-27, -49, 54, 43), Color("241d23"))
			for i in 4:
				draw_rect(Rect2(-32 + i * 18, -65, 12, 4), stein.lightened(0.15))
			draw_line(Vector2(-22, -9), Vector2(19, -14), holz, 6)
			if aktiv:
				for i in 3:
					var x := -13.0 + i * 12
					var h := 22.0 + sin(phase * 5 + i) * 5
					draw_colored_polygon(PackedVector2Array([Vector2(x - 7, -13), Vector2(x, -13 - h), Vector2(x + 6, -13)]), Color("b66b3c"))
					draw_line(Vector2(x, -15), Vector2(x, -22), Color("e4b46a"), 3)
				S.glimmen(self, Vector2(0, -25), 27, Color("d78a45"))
		C.K_BECKEN:
			draw_rect(Rect2(-25, -24, 50, 24), stein.darkened(0.2))
			_form(PackedVector2Array([Vector2(-38, -40), Vector2(37, -40), Vector2(30, -23), Vector2(-28, -23)]), stein)
			draw_rect(Rect2(-28, -40, 56, 8), Color("292a29"))
			if wasser > 0.05:
				draw_rect(Rect2(-26, -39, 52 * wasser, 4), S.WASSER)
				draw_line(Vector2(-16, -38), Vector2(10, -38), S.WASSER_HELL, 1)
			draw_polyline(PackedVector2Array([Vector2(12, -43), Vector2(12, -63), Vector2(1, -67), Vector2(-6, -63)]), metall, 5)
			draw_circle(Vector2(15, -56), 5, holz)
		C.K_WERKBANK:
			for x in [-29.0, 28.0]:
				draw_line(Vector2(x, -38), Vector2(x - 3, 0), S.UMRISS, 9)
				draw_line(Vector2(x, -38), Vector2(x - 3, 0), holz, 5)
			_form(PackedVector2Array([Vector2(-42, -46), Vector2(40, -46), Vector2(42, -35), Vector2(-41, -35)]), holz)
			draw_rect(Rect2(-31, -42, 48, 2), holz.lightened(0.25))
			draw_rect(Rect2(10, -60, 16, 16), metall)
			draw_line(Vector2(-20, -47), Vector2(-9, -64), holz.lightened(0.2), 3)
			draw_line(Vector2(-14, -65), Vector2(-4, -59), stein.lightened(0.3), 5)
			draw_rect(Rect2(-30, -27, 60 * arbeit, 3), S.AKZENT)
		C.K_GLOCKE:
			for x in [-29.0, 29.0]:
				draw_rect(Rect2(x - 4, -104, 8, 104), S.UMRISS)
				draw_rect(Rect2(x - 2, -101, 4, 101), holz)
			draw_line(Vector2(-34, -104), Vector2(34, -104), holz, 8)
			var dx := sin(phase * 7) * 7 * klang
			_form(PackedVector2Array([Vector2(-8 + dx, -94), Vector2(8 + dx, -94), Vector2(15 + dx, -69), Vector2(23 + dx, -61), Vector2(-22 + dx, -61), Vector2(-14 + dx, -69)]), Color("94784e"))
			draw_line(Vector2(-15 + dx, -65), Vector2(15 + dx, -65), Color("c4a572"), 2)
			draw_line(Vector2(dx, -61), Vector2(dx, -20), holz.lightened(0.3), 2)
			draw_circle(Vector2(dx, -57), 3, metall)
		C.K_VORRAT:
			_form(PackedVector2Array([Vector2(-34, 0), Vector2(-34, -98), Vector2(33, -98), Vector2(35, 0)]), holz)
			draw_rect(Rect2(-28, -89, 55, 75), holz.darkened(0.4))
			for i in 3:
				draw_line(Vector2(-28, -21 - i * 23), Vector2(27, -21 - i * 23), holz.lightened(0.15), 3)
			for i in vorrat:
				Nahrung.frucht(self, Vector2(-14 + i % 2 * 27, -32 - int(i / 2) * 25), 0.6)
			draw_line(Vector2(-35, -101), Vector2(35, -101), S.UMRISS, 5)
