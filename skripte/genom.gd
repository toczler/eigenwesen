extends RefCounted
## Genome: everything a creature inherits.
##
## Genes are plain numbers in a Dictionary, plus one list of instinct genes (the brain's starting weights).
## Inheritance is haploid: each gene comes whole from the mother or the father. Neighbouring genes tend to
## come from the same parent (crossing over at a few random points). Every gene can mutate a little.

const C = preload("res://skripte/konst.gd")

const MUTATION := 0.03  # chance per gene
const SILBEN := ["ar", "vel", "oth", "mer", "is", "un", "sha", "ren", "ash", "vor", "en", "thal", "sor", "nar", "el", "ves"]

# name -> [min, max] used for random genomes and to clamp mutations
const BEREICH := {
	"farbe": [0.0, 1.0],          # hue
	"helligkeit": [0.75, 1.0],
	"groesse": [0.85, 1.15],
	"ohren": [0.6, 1.4],          # back proportions; stored key retained for save compatibility
	"flecken": [0.0, 1.0],        # fur pattern: plain, spots or stripes
	"lebensdauer": [10800.0, 18000.0],  # game seconds (3-5 h)
	"stoffwechsel": [0.8, 1.2],   # how fast hunger rises
	"lernrate": [0.2, 0.5],
	"neugier": [0.06, 0.2],
	"geschlecht": [0.0, 1.0],     # < 0.5 female, otherwise male
	"entgiftung": [0.004, 0.012], # how fast poison is broken down
	"abwehr": [0.6, 1.4],         # how fast the immune response rises
}
const GEN_NAMEN := {"farbe": "Hautfarbe", "helligkeit": "Helligkeit", "groesse": "Größe", "ohren": "Rückenform", "flecken": "Muster",
	"lebensdauer": "Lebensdauer", "stoffwechsel": "Stoffwechsel", "lernrate": "Lernrate", "neugier": "Neugier",
	"entgiftung": "Entgiftung", "abwehr": "Abwehrkraft"}

var gene := {}
var instinkte := PackedFloat32Array()


static func idx(t: int, k: int, a: int) -> int:
	return (t * C.KATEGORIEN + k) * C.AKTIONEN + a


static func zufall(rng: RandomNumberGenerator) -> RefCounted:
	var g = load("res://skripte/genom.gd").new()
	for n in BEREICH:
		g.gene[n] = rng.randf_range(BEREICH[n][0], BEREICH[n][1])
	g.gene["geschlecht"] = float(rng.randi() % 2)
	g.instinkte.resize(C.TRIEBE * C.KATEGORIEN * C.AKTIONEN)
	for i in g.instinkte.size():
		g.instinkte[i] = rng.randf_range(-0.04, 0.04)
	# a weak urge to eat things, rest when tired, play when bored, seek others when lonely
	for k in [C.K_FRUCHT, C.K_PILZ, C.K_BALL]:
		g.instinkte[idx(C.HUNGER, k, C.A_ESSEN)] += rng.randf_range(0.18, 0.3)
	for k in C.KATEGORIEN:
		g.instinkte[idx(C.MUEDE, k, C.A_RUHEN)] += rng.randf_range(0.18, 0.3)
		g.instinkte[idx(C.LANGEWEILE, k, C.A_SPIELEN)] += rng.randf_range(0.1, 0.2)
	g.instinkte[idx(C.LANGEWEILE, C.K_NICHTS, C.A_UMHER)] += 0.2
	g.instinkte[idx(C.SCHMERZ, C.K_HAND, C.A_WEG)] += 0.1
	g.instinkte[idx(C.EINSAM, C.K_HAND, C.A_SPIELEN)] += 0.1
	g.instinkte[idx(C.EINSAM, C.K_WESEN, C.A_SPIELEN)] += rng.randf_range(0.1, 0.2)
	g.instinkte[idx(C.LIEBE, C.K_WESEN, C.A_KUSCHELN)] += rng.randf_range(0.2, 0.35)
	g.instinkte[idx(C.SCHMERZ, C.K_GRUMMEL, C.A_WEG)] += rng.randf_range(0.1, 0.2)
	g.instinkte[idx(C.SCHMERZ, C.K_KRAUT, C.A_ESSEN)] += rng.randf_range(0.0, 0.1)
	g.instinkte[idx(C.HUNGER, C.K_VORRAT, C.A_ESSEN)] += 0.22
	g.instinkte[idx(C.MUEDE, C.K_HERD, C.A_RUHEN)] += 0.1
	g.instinkte[idx(C.SCHMERZ, C.K_BECKEN, C.A_SPIELEN)] += 0.15
	g.instinkte[idx(C.LANGEWEILE, C.K_WERKBANK, C.A_SPIELEN)] += 0.1
	g.instinkte[idx(C.EINSAM, C.K_GLOCKE, C.A_SPIELEN)] += 0.14
	for k in range(C.K_ARBEIT, C.KATEGORIEN):
		g.instinkte[idx(C.LANGEWEILE, k, C.A_SPIELEN)] += 0.06
	for k in [C.K_ARBEIT + 13, C.K_ARBEIT + 16]:
		g.instinkte[idx(C.HUNGER, k, C.A_SPIELEN)] += 0.26
	return g


static func kreuzen(mutter: RefCounted, vater: RefCounted, rng: RandomNumberGenerator) -> RefCounted:
	var g = load("res://skripte/genom.gd").new()
	var von_mutter := rng.randf() < 0.5
	for n in BEREICH:
		if rng.randf() < 0.3:
			von_mutter = not von_mutter
		var mitte: float = (BEREICH[n][0] + BEREICH[n][1]) / 2.0  # older saves may lack a gene
		g.gene[n] = mutter.gene.get(n, mitte) if von_mutter else vater.gene.get(n, mitte)
		if rng.randf() < MUTATION:
			var b: Array = BEREICH[n]
			g.gene[n] = clampf(g.gene[n] + rng.randfn(0.0, (b[1] - b[0]) * 0.15), b[0], b[1])
	g.gene["geschlecht"] = float(rng.randi() % 2)
	g.instinkte.resize(mutter.instinkte.size())
	for i in g.instinkte.size():
		if rng.randf() < 0.02:
			von_mutter = not von_mutter
		g.instinkte[i] = mutter.instinkte[i] if von_mutter else vater.instinkte[i]
		if rng.randf() < MUTATION:
			g.instinkte[i] = clampf(g.instinkte[i] + rng.randfn(0.0, 0.1), -1.0, 1.0)
	return g


static func name_neu(rng: RandomNumberGenerator) -> String:
	var n: String = SILBEN[rng.randi() % SILBEN.size()]
	n += SILBEN[rng.randi() % SILBEN.size()]
	if rng.randf() < 0.3:
		n += SILBEN[rng.randi() % SILBEN.size()]
	return n.capitalize()


func weiblich() -> bool:
	return gene["geschlecht"] < 0.5


func farbe() -> Color:
	return Color.from_hsv(gene["farbe"], 0.58, gene["helligkeit"] * 0.92)


func speichern() -> Dictionary:
	return {"gene": gene, "instinkte": instinkte}


static func aus(d: Dictionary, alte_kat := C.KATEGORIEN) -> RefCounted:
	var g = load("res://skripte/genom.gd").new()
	g.gene = d["gene"]
	for n in BEREICH:
		if not g.gene.has(n):  # genes added in later versions
			g.gene[n] = (BEREICH[n][0] + BEREICH[n][1]) / 2.0
	g.instinkte = C.umbauen(d["instinkte"], alte_kat)
	return g
