extends RefCounted
## Shared constants: drives, object categories and actions.
## Identifiers are German; see README.

# Drives (0 = satisfied, 1 = urgent)
const HUNGER := 0
const MUEDE := 1
const LANGEWEILE := 2
const SCHMERZ := 3
const EINSAM := 4
const LIEBE := 5  # wish for a partner, adults only
const TRIEBE := 6
const TRIEB_NAMEN := ["Hunger", "Müdigkeit", "Langeweile", "Schmerz", "Einsamkeit", "Sehnsucht"]
# How urgent each drive is when deciding (hunger and pain come first, boredom last)
const TRIEB_DRANG := [1.6, 1.0, 0.6, 1.4, 0.7, 0.8]
const TRIEB_FARBEN := [Color("c49b58"), Color("85869b"), Color("819078"), Color("ae645b"), Color("a0889a"), Color("ae8580")]

# Object categories the creature can pay attention to
const K_NICHTS := 0
const K_FRUCHT := 1
const K_PILZ := 2
const K_BALL := 3
const K_NEST := 4
const K_HAND := 5
const K_WESEN := 6  # another creature
const K_KRAUT := 7  # healing herb
const K_GRUMMEL := 8  # the rival species
const K_TIER := 9  # burrower, a small animal
const K_HERD := 10
const K_BECKEN := 11
const K_WERKBANK := 12
const K_GLOCKE := 13
const K_VORRAT := 14
const K_ARBEIT := 15
const KATEGORIEN := 40
const KAT_NAMEN := ["nichts", "Frucht", "Pilz", "Klangkugel", "Ruhestatt", "Hand", "Wesen", "Kraut", "Grummel", "Wühler", "Herd", "Waschbecken", "Werkbank", "Glocke", "Vorrat"] + ["Holzschlag", "Schöpfbrunnen", "Spaltblock", "Holzlege", "Siedekessel", "Kiesfilter", "Trinkkrug", "Teekessel", "Teetisch", "Kornbeet", "Handmühle", "Teigtrog", "Backplatte", "Brotbrett", "Wurzelbeet", "Suppentopf", "Suppenschale", "Kräuterbeet", "Mörser", "Salbentisch", "Fasergras", "Webrahmen", "Flickkorb", "Hauttrommel", "Teleskop"]
## Things to look at and to name, but not to act on: they are no input of the brain, so they cost no
## weights and change no saved creature. Concept number = SCHAU_AB + index.
const SCHAU_AB := 200
const SCHAU := ["Fuchs", "Eichhörnchen", "Eule", "Falke", "Biene", "Bienenkorb", "Schmetterling", "Glühwürmchen", "Sonne", "Mond"]
const K_EI := 100  # birth sacs; stored category ID retained, creatures do not attend to them

# Body chemistry: substances in the blood (0..1). They change slowly and act on the drives.
const ZUCKER := 0  # from food; burnt slowly, keeps hunger down
const GIFT := 1  # from mushrooms; causes pain, broken down by the gene "entgiftung"
const ADRENALIN := 2  # fright (hits, the Grummel nearby); faster, but tires
const GLUECK := 3  # petting, playing, cuddling; eases pain and boredom
const ABWEHR := 4  # immune response; rises during an illness and ends it
const STOFFE := 5
const STOFF_NAMEN := ["Zucker", "Gift", "Adrenalin", "Glückshormon", "Abwehrstoff"]
const STOFF_FARBEN := [Color("b87f2a"), Color("6c8538"), Color("b04f42"), Color("a3608a"), Color("4c7d9c")]  # inks that read on paper

# Actions
const A_WARTEN := 0
const A_UMHER := 1
const A_ESSEN := 2
const A_SPIELEN := 3
const A_RUHEN := 4
const A_WEG := 5
const A_KUSCHELN := 6
const AKTIONEN := 7
const AKT_NAMEN := ["warten", "umhergehen", "essen", "nutzen", "ruhen", "weggehen", "binden"]

const MAX_KINDER := 4  # babies, children and birth sacs at once (12.12.2026: adults no longer block births)
const MAX_GESAMT := 12  # hard limit including old creatures
const MAX_TIERE := 10  # burrowers
const MAX_PFLANZEN := 14  # berry bushes


## Weights/instincts saved with fewer categories (older versions): new categories are appended
## at the end, so every old (drive, category, action) keeps its value and the new ones start at 0.
static func umbauen(alt: PackedFloat32Array, alte_kat: int) -> PackedFloat32Array:
	var neu := PackedFloat32Array()
	neu.resize(TRIEBE * KATEGORIEN * AKTIONEN)
	if alte_kat == KATEGORIEN:
		return alt
	for t in TRIEBE:
		for k in alte_kat:
			for a in AKTIONEN:
				neu[(t * KATEGORIEN + k) * AKTIONEN + a] = alt[(t * alte_kat + k) * AKTIONEN + a]
	return neu
