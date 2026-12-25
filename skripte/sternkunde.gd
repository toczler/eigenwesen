extends RefCounted
## What the creatures learn at the telescope, one discovery after another (25.12.2026).
## Real astronomy in one sentence each; the pictures are drawn for the round eyepiece in the HUD.

const S = preload("res://skripte/stimmung.gd")

## [word, what they find out]
const LEHRE := [
	["Mond", "Der Mond leuchtet nicht selbst. Er wirft das Licht der Sonne zurück."],
	["Mondphase", "Der Mond wechselt seine Gestalt, weil wir seine beleuchtete Hälfte von verschiedenen Seiten sehen."],
	["Krater", "Einschläge von Gesteinsbrocken haben die Krater hinterlassen."],
	["Stern", "Sterne sind ferne Sonnen. Nur der weite Weg macht sie klein."],
	["Sternfarbe", "Blaue Sterne sind heißer als rote."],
	["Planet", "Planeten wandern langsam zwischen den Sternen, denn sie kreisen um die Sonne."],
	["Monde", "Auch andere Planeten haben Monde. Vier helle Punkte wechseln jede Nacht ihren Platz."],
	["Ringe", "Die Ringe eines Planeten bestehen aus unzähligen Brocken aus Eis und Stein."],
	["Doppelstern", "Manche Sterne sind zu zweit und kreisen umeinander."],
	["Sternhaufen", "Sterne entstehen in Gruppen und bleiben lange beisammen."],
	["Nebel", "In leuchtenden Nebeln aus Gas und Staub entstehen neue Sterne."],
	["Galaxie", "Eine Galaxie besteht aus Milliarden Sternen. Ihr Licht war Millionen Jahre unterwegs."],
]


static func wort(i: int) -> String:
	return TranslationServer.translate(LEHRE[i][0])


static func satz(i: int) -> String:
	return TranslationServer.translate(LEHRE[i][1])


## Words of the sky a creature knows after `stand` discoveries.
static func woerter(stand: int) -> PackedStringArray:
	var w := PackedStringArray()
	for i in mini(stand, LEHRE.size()): w.append(wort(i))
	return w


## The view through the eyepiece: object i in a circle of radius r around m.
static func zeichnen(ci: CanvasItem, m: Vector2, r: float, i: int, t: float) -> void:
	ci.draw_circle(m, r + 9.0, S.HOLZ_DUNKEL, true, -1.0, true)
	ci.draw_circle(m, r + 6.0, Color("b98f4e"), true, -1.0, true)
	ci.draw_arc(m, r + 9.0, 0, TAU, 64, S.UMRISS, 1.2, true)
	ci.draw_circle(m, r, Color("182036"), true, -1.0, true)
	var drift := Vector2(fmod(t * 1.6, 8.0) - 4.0, sin(t * 0.7) * 1.2)  # the sky turns slowly past
	for k in 34:
		var p := Vector2.from_angle(S.rausch(k * 3.1 + i) * TAU) * sqrt(S.rausch(k * 7.7 + i)) * (r - 6.0) + drift
		if p.length() < r - 3.0: ci.draw_circle(m + p, 0.6 + S.rausch(k + i) * 0.8, Color(0.95, 0.92, 0.80, 0.35 + S.rausch(k * 1.7) * 0.45), true, -1.0, true)
	var c := m + drift
	var hell := Color("ece2bf")
	match i:
		0, 1, 2:
			var gross := r * (0.55 if i < 2 else 0.82)
			ci.draw_circle(c, gross, hell if i != 1 else Color("59627a"), true, -1.0, true)
			if i == 1:
				var form := PackedVector2Array()
				for k in 25: form.append(c + Vector2.from_angle(-PI / 2 + PI * k / 24.0) * gross)
				for k in range(23, 0, -1):
					var w := -PI / 2 + PI * k / 24.0
					form.append(c + Vector2(cos(w) * 0.35, sin(w)) * gross)
				ci.draw_colored_polygon(form, hell)
			else:
				for k in 6:
					var p := Vector2.from_angle(k * 1.3 + 0.4) * gross * (0.25 + S.rausch(k * 2.3) * 0.4)
					ci.draw_circle(c + p, gross * (0.10 + S.rausch(k * 5.1) * 0.12), Color("cdbf94", 0.8), true, -1.0, true)
				for k in (14 if i == 2 else 5):
					var p := Vector2.from_angle(k * 2.4) * gross * (0.15 + 0.7 * S.rausch(k * 9.1))
					var kr := gross * (0.04 + 0.09 * S.rausch(k * 4.7))
					ci.draw_arc(c + p, kr, 0.4, 0.4 + PI, 12, Color("8a7b58"), 1.2, true)
					ci.draw_arc(c + p, kr, 0.4 + PI, 0.4 + TAU, 12, Color("fff8df"), 1.0, true)
		3, 4, 8:
			var sterne := [[Vector2.ZERO, 4.6, Color("fff4d2")]]
			if i == 4: sterne = [[Vector2(-26, 8), 4.6, Color("a9c4ff")], [Vector2(4, -20), 4.2, Color("fff4d2")], [Vector2(26, 16), 4.8, Color("ff9d6e")]]
			if i == 8:
				var a := t * 0.5
				sterne = [[Vector2(cos(a) * 12, sin(a) * 6), 4.8, Color("ffd79a")], [Vector2(-cos(a) * 17, -sin(a) * 8.5), 3.4, Color("a9c4ff")]]
			for s in sterne:
				for k in 4: ci.draw_line(c + s[0] - Vector2.from_angle(k * PI / 4) * s[1] * (3.4 if k % 2 == 0 else 1.8), c + s[0] + Vector2.from_angle(k * PI / 4) * s[1] * (3.4 if k % 2 == 0 else 1.8), Color(s[2], 0.55), 1.0, true)
				ci.draw_circle(c + s[0], s[1], s[2], true, -1.0, true)
		5, 6:
			ci.draw_circle(c, 17, Color("d9a86c"), true, -1.0, true)
			for k in 4: ci.draw_line(c + Vector2(-15 + absf(k - 1.5) * 1.6, -8 + k * 5), c + Vector2(15 - absf(k - 1.5) * 1.6, -8 + k * 5), Color("a87448", 0.8), 2.2, true)
			if i == 6:
				for k in 4: ci.draw_circle(c + Vector2(sin(t * (0.16 - k * 0.03) + [1.3, -1.0, 2.0, -1.7][k]) * (28 + k * 9), 0.5 * k), 1.7, hell, true, -1.0, true)
		7:
			for hinten in [true, false]:
				for k in 3:
					var bahn := PackedVector2Array()
					for v in 25:
						var a := PI * v / 24.0 + (PI if hinten else 0.0)
						bahn.append(c + Vector2(cos(a) * (28 + k * 5), sin(a) * (8 + k * 1.6)).rotated(-0.25))
					ci.draw_polyline(bahn, Color("d8c49a", 0.9 - k * 0.2), 2.6, true)
				if hinten: ci.draw_circle(c, 17, Color("dcb87c"), true, -1.0, true)
		9:
			for k in 26:
				var p := Vector2.from_angle(k * 2.4) * sqrt(k) * 7.0
				ci.draw_circle(c + p, 1.4 + S.rausch(k * 3.0) * 2.0, Color("c9d8ff") if k % 5 else Color("ffc48c"), true, -1.0, true)
		10:
			for k in 16:
				var p := Vector2.from_angle(k * 1.9) * (6.0 + S.rausch(k * 1.3) * 24.0)
				ci.draw_circle(c + p * Vector2(1.2, 0.8), 15.0, Color([Color("c96a7c"), Color("7e8fd0"), Color("d79a6a")][k % 3], 0.13), true, -1.0, true)
			for k in 5: ci.draw_circle(c + Vector2.from_angle(k * 1.4) * 8.0, 1.8, Color("fff4d2"), true, -1.0, true)
		11:
			for k in 90:
				var a := k * 0.115
				var p := (Vector2.from_angle(a + (PI if k % 2 else 0.0)) * (4.0 + a * 4.0) * Vector2(1.0, 0.45)).rotated(-0.4)
				ci.draw_circle(c + p, 2.6 - k * 0.018, Color("b9c4ea", 0.55), true, -1.0, true)
			ci.draw_circle(c, 6.0, Color("ffe9b8", 0.9), true, -1.0, true)
	ci.draw_arc(m, r, 0, TAU, 64, S.UMRISS, 1.6, true)
