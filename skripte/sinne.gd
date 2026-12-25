extends RefCounted
## The senses of a creature that thinks with the local model (geist.gd), 25.12.2026.
##
## Sight   reaches far by day, less at night and in rain; nothing is seen through walls and floors.
## Hearing catches sounds and speech, also from behind walls, with the direction they came from.
## Smell   finds food and the Grummel close by, even in the dark.
## Touch   tells warmth, frost, rain, strokes and slaps; taste comes with eating.
## Memory  of places keeps where things were seen, and watching others shows what a thing does.
##
## Everything here is described the way someone would perceive it who knows no names yet. Without a
## model (`an` = false) nothing is recorded, so the ordinary game is untouched.

const C = preload("res://skripte/konst.gd")
const Tageslicht = preload("res://skripte/tageslicht.gd")
const Wortschatz = preload("res://skripte/wortschatz.gd")

const WEIT := 1200.0  # sight by day
const NASE := 280.0
const OHR := 1100.0
const STIMME := 420.0
const FRISCH := 45.0  # seconds an impression stays in mind
const MERKEN := 7  # impressions kept

## How a thing looks to someone who does not know it. No names, no purposes.
const AUSSEHEN := ["", "etwas Rundes mit glatter Schale am Boden", "ein bräunlicher Hut auf einem Stiel", "eine glatte, glänzende Kugel", "ein flaches Gestell mit weicher Decke",
	"eine große fremde Hand in der Luft", "jemand wie ich", "ein helles Pflänzchen mit gezackten Blättern", "eine große, dunkle, zottige Gestalt", "ein kleines, gestreiftes Grabetier",
	"ein steinerner Kasten mit etwas Flackerndem darin", "eine Schale auf einem Fuß, es glitzert darin", "eine Holzplatte mit kleinen Geräten", "ein hängendes, goldbraunes Metallding", "ein hoher Holzschrank",
	"ein junger Baum, daneben eine Schneide", "ein runder Steinring mit Seil und Eimer", "ein dicker Klotz mit einer Schneide darin", "ein Stapel trockener Hölzer", "ein bauchiger Metallkessel", "ein Trichter voller Steinchen",
	"ein Krug mit Henkel", "eine Kanne mit langem Schnabel", "ein kleiner Tisch mit einer Tasse", "ein Beet mit goldenen Halmen", "zwei runde Steine mit Kurbel", "eine Holzwanne mit etwas Weichem", "eine Höhle aus Stein mit flacher Platte",
	"ein Brett mit etwas Braunem, Knusprigem", "ein Beet, aus dem dicke Knollen schauen", "ein Topf, in dem es brodelt", "eine Schale mit etwas Dampfendem", "ein Beet mit kleinen grünen Blättern", "eine Steinschale mit Stößel", "ein Tisch mit einem Tiegel voll Weichem",
	"hohes, zähes Gras", "ein Rahmen mit gespannten Fäden", "ein Korb mit Nadel und Faden", "ein rundes Ding mit straff gespannter Decke", "ein langes Messingrohr auf drei Beinen, es zeigt zum Himmel"]
const GERUCH := {C.K_FRUCHT: "etwas Süßes", C.K_PILZ: "etwas Dumpfes, Erdiges", C.K_KRAUT: "etwas Würziges", C.K_GRUMMEL: "etwas Scharfes, Muffiges", C.K_HERD: "Rauch",
	C.K_VORRAT: "Essen", C.K_ARBEIT + 7: "etwas Duftendes, Warmes", C.K_ARBEIT + 13: "frisch Gebackenes", C.K_ARBEIT + 15: "etwas Kräftiges, Gekochtes", C.K_ARBEIT + 17: "etwas Würziges"}
const GESCHMACK := {C.K_FRUCHT: "süß und saftig", C.K_PILZ: "erdig und bitter", C.K_KRAUT: "scharf und frisch", C.K_VORRAT: "mild"}
## The same for things that can only be looked at (C.SCHAU).
const SCHAU_AUSSEHEN := ["ein rötliches Tier mit buschigem Schwanz", "ein kleines, flinkes Tier mit großem Schwanz", "ein Vogel mit großen runden Augen", "ein Vogel mit spitzen Flügeln", "ein winziges, summendes Ding mit Streifen",
	"ein geflochtener Korb, in dem es summt", "ein buntes, flatterndes Ding", "ein schwebender Lichtpunkt", "das große, warme Licht am Himmel", "das große, blasse Licht am Himmel"]
## sound -> [what it is like, how far it carries as a share of OHR]
const KLAENGE := {"grummel": ["ein tiefes Knurren", 1.0], "glocke": ["einen hellen, langen Schlag", 1.0], "kugel": ["ein feines Klingen", 0.4], "tropfen": ["ein Plätschern", 0.3],
	"eule": ["ein dunkles Huhu aus der Höhe", 1.0], "falke": ["einen hellen Schrei aus der Luft", 1.0]}
const ARBEITSKLANG := "ein Klopfen und Schaben"

static var an := false
static var spiel: Node = null


static func _t(text: String) -> String:
	return TranslationServer.translate(text)


# ---------------------------------------------------------------- impressions as they happen

static func eindruck(w: Node2D, text: String) -> void:
	if not an: return
	if not w.eindruecke.is_empty() and w.eindruecke[-1][0] == text:
		w.eindruecke[-1][1] = w.alter
		return
	w.eindruecke.append([text, w.alter])
	if w.eindruecke.size() > MERKEN: w.eindruecke.pop_front()


static func _wach(w: Node2D) -> bool:
	return not w.tot and not (w.aktion == C.A_RUHEN and w.am_ziel)


## A sound in the world; called from Klang.ton, whether or not it is audible for the player.
static func geraeusch(name: String, wo: Vector2) -> void:
	if not an or not is_instance_valid(spiel) or name == "schritt": return
	var art: Array = KLAENGE.get(name, [ARBEITSKLANG, 0.35])
	for w in spiel.alle_wesen:
		var weg: float = w.position.distance_to(wo)
		if weg < 70.0 or weg > OHR * art[1] or not _wach(w): continue  # its own noise is no news
		eindruck(w, _t("Du hörst %s%s.") % [_t(art[0]), richtung(w, wo.x)])


## Speech is heard with what the speaker is turning to: that is how a word gets its meaning.
static func rede(wer: Node2D, text: String) -> void:
	if not an or not is_instance_valid(spiel): return
	var dabei := ""
	if wer.aktion >= 0 and wer.ziel_kat != C.K_NICHTS and wer.ziel_kat < AUSSEHEN.size(): dabei = _t(" und wendet sich dabei zu: ") + _t(AUSSEHEN[wer.ziel_kat])
	for w in spiel.alle_wesen:
		if w != wer and _wach(w) and absf(w.position.x - wer.position.x) < STIMME:
			eindruck(w, _t("%s sagt „%s“%s.") % [wer.name_text, text, dabei])


static func grosse_stimme(text: String, wo_x: float, zeigt := -1) -> void:
	if not an or not is_instance_valid(spiel): return
	for w in spiel.alle_wesen:
		if _wach(w) and (w == spiel.auswahl or absf(w.position.x - wo_x) < 400.0):
			eindruck(w, _t("Eine große, freundliche Stimme sagt „%s“%s.") % [text.left(60), _t(" und die Hand zeigt auf: ") + _t(aussehen(zeigt)) if zeigt > 0 else ""])


## Someone did something and it had an effect: those who see it learn from watching.
static func vorgemacht(wer: Node2D, schl: int, wirkung: String) -> void:
	if not an or wirkung == "" or not is_instance_valid(spiel): return
	for w in spiel.alle_wesen:
		if w != wer and _wach(w) and absf(w.position.x - wer.position.x) < 420.0 and sieht(w, wer): w.abgeschaut[schl] = [wer.name_text, wirkung]


# ---------------------------------------------------------------- senses asked on demand

static func richtung(w: Node2D, x: float) -> String:
	var d: float = x - w.position.x
	if absf(d) < 60.0: return _t(" ganz nah")
	return _t(" rechts" if d > 0.0 else " links") + _t(", nah" if absf(d) < 250.0 else (", ein Stück entfernt" if absf(d) < 700.0 else ", weit weg"))


static func _drin(o) -> bool:
	return spiel.welt.im_haus(o.position.x)


static func sichtweite(w: Node2D) -> float:
	if _drin(w): return WEIT
	return WEIT * lerpf(1.0, 0.4, Tageslicht.nacht(spiel.zeit)) * (1.0 - 0.35 * clampf(spiel.wetter.staerke(), 0.0, 1.0))


## Same side of the walls, same floor, near enough for the light.
static func sieht(w: Node2D, o) -> bool:
	if o == null: return true
	return _drin(w) == _drin(o) and w._ebene_von(o) == w.ebene and absf(o.position.x - w.position.x) <= sichtweite(w)


static func riecht(w: Node2D, o, k: int) -> bool:
	return o != null and GERUCH.has(k) and o.position.distance_to(w.position) < NASE


## Keeps where things were seen: category -> [x, floor].
static func merken(w: Node2D, kandidaten: Array) -> void:
	if not an: return
	var nah := {}
	for kand in kandidaten:
		var k: int = kand[1]
		if kand[0] == null or k in [C.K_WESEN, C.K_TIER, C.K_HAND, C.K_GRUMMEL] or not sieht(w, kand[0]): continue
		var weg: float = absf(kand[0].position.x - w.position.x)
		if weg < nah.get(k, INF):
			nah[k] = weg
			w.orte[k] = [kand[0].position.x, w._ebene_von(kand[0])]


## What nose, skin and eyes report right now, one short sentence each.
static func jetzt(w: Node2D, kandidaten: Array) -> PackedStringArray:
	var t := PackedStringArray()
	var gerochen := {}
	for kand in kandidaten:
		if riecht(w, kand[0], kand[1]) and not gerochen.has(GERUCH[kand[1]]):
			gerochen[GERUCH[kand[1]]] = true
			t.append(_t("Du riechst %s%s.") % [_t(GERUCH[kand[1]]), richtung(w, kand[0].position.x)])
	var drin := _drin(w)
	var regen: float = spiel.wetter.staerke()
	if regen > 0.1: t.append(_t("Tropfen trommeln auf das Dach.") if drin else _t("Nasse Tropfen fallen dir aufs Fell."))
	if spiel.kaelte > 0.4: t.append(_t("Draußen glitzert alles weiß.") if drin else _t("Die Luft beißt vor Kälte."))
	for kand in kandidaten:
		if kand[1] == C.K_HERD and kand[0] != null and absf(kand[0].position.x - w.position.x) < 160.0 and sieht(w, kand[0]):
			t.append(_t("Warme Luft streicht über deine Haut."))
			break
	if not drin: t.append_array(_landschaft(w, regen))
	return t


static func aussehen(k: int) -> String:
	return SCHAU_AUSSEHEN[k - C.SCHAU_AB] if k >= C.SCHAU_AB else AUSSEHEN[k]


## The living scenery: animals, bees and the sky, by name if it has learned one.
static func _landschaft(w: Node2D, regen: float) -> PackedStringArray:
	var da := []  # [index into C.SCHAU, x]
	var weite := sichtweite(w) * 0.6
	var wald = spiel.waldtiere
	if wald:
		da.append([0, wald.fuchs.x])
		for h in wald.hoernchen: da.append([1, h.x])
		da.append([2, wald.eule_ort().x])
		da.append([3, wald.falke.ort.x])
	for k in spiel.bienen.ORTE: da.append([5, k])
	var t := PackedStringArray()
	var schon := {}
	for d in da:
		if schon.has(d[0]) or absf(d[1] - w.position.x) > weite: continue
		schon[d[0]] = true
		t.append(_t("Du siehst: %s%s.") % [name_oder_aussehen(w, C.SCHAU_AB + d[0]), richtung(w, d[1])])
	if regen < 0.15:
		if Tageslicht.nacht(spiel.zeit) > 0.6: t.append(_t("Am dunklen Himmel stehen viele helle Punkte. Du siehst auch: %s.") % name_oder_aussehen(w, C.SCHAU_AB + 9))
		else: t.append(_t("Über dir: %s.") % name_oder_aussehen(w, C.SCHAU_AB + 8))
	return t


static func name_oder_aussehen(w: Node2D, k: int) -> String:
	var wort: String = w._wort_fuer(w.nomen, k)
	return Wortschatz.zeige(wort) if wort != "" else _t(aussehen(k))
