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
const TRIEB_FARBEN := [Color("e8a33d"), Color("7c8fd6"), Color("5cbf8a"), Color("e05555"), Color("c77dd1"), Color("e889b0")]

# Object categories the creature can pay attention to
const K_NICHTS := 0
const K_FRUCHT := 1
const K_PILZ := 2
const K_BALL := 3
const K_NEST := 4
const K_HAND := 5
const K_WESEN := 6  # another creature
const KATEGORIEN := 7
const KAT_NAMEN := ["nichts", "Frucht", "Pilz", "Ball", "Nest", "Hand", "Wesen"]
const K_EI := 100  # eggs are objects, but creatures do not attend to them

# Actions
const A_WARTEN := 0
const A_UMHER := 1
const A_ESSEN := 2
const A_SPIELEN := 3
const A_RUHEN := 4
const A_WEG := 5
const A_KUSCHELN := 6
const AKTIONEN := 7
const AKT_NAMEN := ["warten", "umhergehen", "essen", "spielen", "ruhen", "weggehen", "kuscheln"]

const MAX_WESEN := 8  # young and adult creatures + eggs; above this nobody becomes pregnant
const MAX_GESAMT := 12  # hard limit including old creatures

const UMRISS := Color("2a2233")
