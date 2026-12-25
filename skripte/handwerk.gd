extends RefCounted
## Recipe catalogue shared by AI, workplaces, supplies UI and save migration.
const C = preload("res://skripte/konst.gd")
const GRENZE := 40
const NAMEN := {"wood": "Stammholz", "firewood": "Brennholz", "raw_water": "Rohwasser", "filtered_water": "Filterwasser", "clean_water": "Sauberwasser", "tea": "Tee", "grain": "Korn", "flour": "Mehl", "dough": "Teig", "bread": "Brot", "vegetables": "Wurzeln", "soup": "Suppe", "herbs": "Kräuter", "salve": "Salbe", "reeds": "Fasern", "cloth": "Tuch"}
const REZEPTE := [
	{
		"id": "woodcut",
		"name": "Holzschlag",
		"en": "Coppice",
		"verb": "fällen",
		"dauer": 10,
		"kosten": {},
		"ertrag": {
			"wood": 3
		},
		"art": "tree",
		"x": -1640,
		"ebene": 0,
		"erneuern": 120,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "water",
		"name": "Schöpfbrunnen",
		"en": "Draw well",
		"verb": "schöpfen",
		"dauer": 4,
		"kosten": {},
		"ertrag": {
			"raw_water": 3
		},
		"art": "well",
		"x": 2500,
		"ebene": 0,
		"erneuern": 35,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "split",
		"name": "Spaltblock",
		"en": "Splitting block",
		"verb": "spalten",
		"dauer": 6,
		"kosten": {
			"wood": 1
		},
		"ertrag": {
			"firewood": 3
		},
		"art": "split",
		"x": -1280,
		"ebene": 0,
		"erneuern": 0,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "stoke",
		"name": "Holzlege",
		"en": "Firewood rack",
		"verb": "nachlegen",
		"dauer": 4,
		"kosten": {
			"firewood": 1
		},
		"ertrag": {},
		"art": "fire",
		"x": 3260,
		"ebene": 0,
		"erneuern": 0,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "boil",
		"name": "Siedekessel",
		"en": "Boiling kettle",
		"verb": "abkochen",
		"dauer": 8,
		"kosten": {
			"raw_water": 1
		},
		"ertrag": {
			"clean_water": 1
		},
		"art": "kettle",
		"x": 3450,
		"ebene": 0,
		"erneuern": 0,
		"hitze": true,
		"effekt": {}
	},
	{
		"id": "filter",
		"name": "Kiesfilter",
		"en": "Gravel filter",
		"verb": "filtern",
		"dauer": 7,
		"kosten": {
			"raw_water": 1
		},
		"ertrag": {
			"filtered_water": 1
		},
		"art": "filter",
		"x": 2740,
		"ebene": 0,
		"erneuern": 0,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "drink",
		"name": "Trinkkrug",
		"en": "Drinking jug",
		"verb": "trinken",
		"dauer": 3,
		"kosten": {
			"clean_water": 1
		},
		"ertrag": {},
		"art": "jug",
		"x": 2980,
		"ebene": 0,
		"erneuern": 0,
		"hitze": false,
		"effekt": {
			"pain": -0.08,
			"adrenaline": -0.12,
			"tired": -0.04
		}
	},
	{
		"id": "brew",
		"name": "Teekessel",
		"en": "Tea kettle",
		"verb": "aufbrühen",
		"dauer": 6,
		"kosten": {
			"clean_water": 1,
			"herbs": 1
		},
		"ertrag": {
			"tea": 2
		},
		"art": "tea",
		"x": 1630,
		"ebene": 0,
		"erneuern": 0,
		"hitze": true,
		"effekt": {}
	},
	{
		"id": "tea",
		"name": "Teetisch",
		"en": "Tea table",
		"verb": "Tee trinken",
		"dauer": 4,
		"kosten": {
			"tea": 1
		},
		"ertrag": {},
		"art": "cup",
		"x": 1480,
		"ebene": 1,
		"erneuern": 0,
		"hitze": false,
		"effekt": {
			"pain": -0.12,
			"tired": -0.08,
			"cold": -60,
			"lonely": -0.06
		}
	},
	{
		"id": "grain",
		"name": "Kornbeet",
		"en": "Grain bed",
		"verb": "Korn ernten",
		"dauer": 8,
		"kosten": {},
		"ertrag": {
			"grain": 3
		},
		"art": "grain",
		"x": -400,
		"ebene": 0,
		"erneuern": 100,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "mill",
		"name": "Handmühle",
		"en": "Hand mill",
		"verb": "mahlen",
		"dauer": 6,
		"kosten": {
			"grain": 1
		},
		"ertrag": {
			"flour": 2
		},
		"art": "mill",
		"x": 1170,
		"ebene": 2,
		"erneuern": 0,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "knead",
		"name": "Teigtrog",
		"en": "Kneading trough",
		"verb": "kneten",
		"dauer": 7,
		"kosten": {
			"flour": 1,
			"clean_water": 1
		},
		"ertrag": {
			"dough": 2
		},
		"art": "knead",
		"x": 1450,
		"ebene": 0,
		"erneuern": 0,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "bake",
		"name": "Backplatte",
		"en": "Baking slab",
		"verb": "backen",
		"dauer": 10,
		"kosten": {
			"dough": 1
		},
		"ertrag": {
			"bread": 2
		},
		"art": "oven",
		"x": 1250,
		"ebene": 0,
		"erneuern": 0,
		"hitze": true,
		"effekt": {}
	},
	{
		"id": "bread",
		"name": "Brotbrett",
		"en": "Bread board",
		"verb": "Brot essen",
		"dauer": 3,
		"kosten": {
			"bread": 1
		},
		"ertrag": {},
		"art": "bread",
		"x": 920,
		"ebene": 1,
		"erneuern": 0,
		"hitze": false,
		"effekt": {
			"hunger": -0.5,
			"sugar": 0.3
		}
	},
	{
		"id": "vegetables",
		"name": "Wurzelbeet",
		"en": "Root bed",
		"verb": "Wurzeln ernten",
		"dauer": 8,
		"kosten": {},
		"ertrag": {
			"vegetables": 3
		},
		"art": "garden",
		"x": 3130,
		"ebene": 0,
		"erneuern": 90,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "soup",
		"name": "Suppentopf",
		"en": "Soup pot",
		"verb": "Suppe kochen",
		"dauer": 8,
		"kosten": {
			"vegetables": 1,
			"clean_water": 1
		},
		"ertrag": {
			"soup": 2
		},
		"art": "soup",
		"x": 3650,
		"ebene": 0,
		"erneuern": 0,
		"hitze": true,
		"effekt": {}
	},
	{
		"id": "eat_soup",
		"name": "Suppenschale",
		"en": "Soup bowl",
		"verb": "Suppe essen",
		"dauer": 4,
		"kosten": {
			"soup": 1
		},
		"ertrag": {},
		"art": "bowl",
		"x": 4040,
		"ebene": 0,
		"erneuern": 0,
		"hitze": false,
		"effekt": {
			"hunger": -0.4,
			"sugar": 0.18,
			"pain": -0.08
		}
	},
	{
		"id": "herbs",
		"name": "Kräuterbeet",
		"en": "Herb bed",
		"verb": "Kräuter ernten",
		"dauer": 6,
		"kosten": {},
		"ertrag": {
			"herbs": 2
		},
		"art": "herbs",
		"x": 350,
		"ebene": 0,
		"erneuern": 75,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "salve",
		"name": "Mörser",
		"en": "Mortar",
		"verb": "Salbe mahlen",
		"dauer": 7,
		"kosten": {
			"herbs": 2
		},
		"ertrag": {
			"salve": 2
		},
		"art": "mortar",
		"x": 930,
		"ebene": 2,
		"erneuern": 0,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "heal",
		"name": "Salbentisch",
		"en": "Salve table",
		"verb": "einreiben",
		"dauer": 4,
		"kosten": {
			"salve": 1
		},
		"ertrag": {},
		"art": "salve",
		"x": 1450,
		"ebene": 2,
		"erneuern": 0,
		"hitze": false,
		"effekt": {
			"pain": -0.3,
			"adrenaline": -0.08
		}
	},
	{
		"id": "reeds",
		"name": "Fasergras",
		"en": "Fibre grass",
		"verb": "Fasern schneiden",
		"dauer": 7,
		"kosten": {},
		"ertrag": {
			"reeds": 3
		},
		"art": "reeds",
		"x": -650,
		"ebene": 0,
		"erneuern": 90,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "weave",
		"name": "Webrahmen",
		"en": "Loom",
		"verb": "weben",
		"dauer": 10,
		"kosten": {
			"reeds": 2
		},
		"ertrag": {
			"cloth": 1
		},
		"art": "loom",
		"x": 1250,
		"ebene": 2,
		"erneuern": 0,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "mend",
		"name": "Flickkorb",
		"en": "Mending basket",
		"verb": "Liegen flicken",
		"dauer": 8,
		"kosten": {
			"cloth": 1
		},
		"ertrag": {},
		"art": "sew",
		"x": 1400,
		"ebene": 1,
		"erneuern": 0,
		"hitze": false,
		"effekt": {}
	},
	{
		"id": "drum",
		"name": "Hauttrommel",
		"en": "Hide drum",
		"verb": "trommeln",
		"dauer": 5,
		"kosten": {},
		"ertrag": {},
		"art": "drum",
		"x": -1000,
		"ebene": 0,
		"erneuern": 0,
		"hitze": false,
		"effekt": {
			"bored": -0.25,
			"lonely": -0.2,
			"happy": 0.08
		}
	},
	{
		"id": "stars",
		"name": "Teleskop",
		"en": "Telescope",
		"verb": "Sterne beobachten",
		"dauer": 9,
		"kosten": {},
		"ertrag": {},
		"art": "telescope",
		"x": 4130,
		"ebene": 0,
		"erneuern": 0,
		"hitze": false,
		"effekt": {
			"bored": -0.25,
			"lonely": -0.05,
			"happy": 0.15
		}
	}
]

static func rezept(kat: int) -> Dictionary:
	return REZEPTE[kat - C.K_ARBEIT]

static func startvorrat() -> Dictionary:
	var d := {}
	for k in NAMEN: d[k] = 0
	d.clean_water = 6
	d.bread = 4
	return d

static func text(d: Dictionary) -> String:
	var t := PackedStringArray()
	for k in d: t.append("%d %s" % [d[k], TranslationServer.translate(NAMEN[k])])
	return ", ".join(t)

static func kategorie(id: String) -> int:
	for i in REZEPTE.size():
		if REZEPTE[i].id == id: return C.K_ARBEIT + i
	return -1
