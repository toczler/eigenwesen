extends RefCounted
## English translation table. German texts are the keys (fallback locale is "de").

const EN := {
	"Hunger": "Hunger", "Müdigkeit": "Tiredness", "Langeweile": "Boredom", "Schmerz": "Pain", "Einsamkeit": "Loneliness",
	"Sehnsucht": "Longing",
	"nichts": "nothing", "Frucht": "fruit", "Pilz": "mushroom", "Ball": "ball", "Nest": "nest", "Hand": "hand", "Wesen": "creature", "Kraut": "herb", "Grummel": "Grummel",
	"warten": "wait", "umhergehen": "wander", "essen": "eat", "spielen": "play", "ruhen": "rest", "weggehen": "go away",
	"kuscheln": "cuddle",
	"Baby": "Baby", "Kind": "Child", "Erwachsen": "Adult", "Alt": "Old", "Alter": "old age",
	"Gesundheit": "Health", "Stammbaum": "Family tree", "Neu": "Restart",
	"Gen. %d · lebt ca. %.1f h · Stoffwechsel %.2f": "Gen. %d · lives about %.1f h · metabolism %.2f",
	"Trägt ein Ei (%d %%)": "Carrying an egg (%d %%)",
	"Lebend: %d · Eier: %d · Generationen: %d": "Alive: %d · Eggs: %d · Generations: %d",
	"%s hat ein Ei gelegt": "%s laid an egg", "%s ist gestorben (%s)": "%s died (%s)", "%s ist geschlüpft": "%s hatched",
	"Die Insel ist voll": "The island is full",
	"Alle Wesen sind gestorben – lege ein neues Ei.": "All creatures have died – lay a new egg.",
	"Wirklich neu beginnen? Alle Wesen gehen verloren.": "Really restart? All creatures will be lost.",
	"mampf": "munch", "bah": "yuck", "hatschi": "achoo", "Krankheit": "illness",
	"Kennt %d Wörter · Gehorsam %d %%": "Knows %d words · obedience %d %%",
	"Erkältet (noch %d min)": "Has a cold (%d min left)",
	"Ein Grummel kommt aus seiner Höhle!": "A Grummel comes out of its cave!",
	"Der Grummel läuft weg!": "The Grummel runs away!",
	"Sprich mit deinem Wesen … (Enter)": "Talk to your creature … (Enter)",
	"Linksklick: wählen, streicheln, tragen · Rechtsklick: klapsen · Enter: sprechen · Tab: nächstes · A/D: Kamera · Leertaste: Pause · B: Gehirn · T: Stammbaum":
		"Left click: select, pet, carry · Right click: slap · Enter: talk · Tab: next · A/D: camera · Space: pause · B: brain · T: family tree",
	"Alter: %d min": "Age: %d min", "Gehirn": "Brain", "Sprache": "Language", "Neues Ei": "New egg",
	"Gehirn – was würde es jetzt tun?": "Brain – what would it do now?",
	"Gewichte je Trieb (Zeile = Gegenstand, Spalte = Handlung)": "Weights per drive (row = object, column = action)",
	"Letzte Belohnung: %+.2f": "Last reward: %+.2f",
	"Hüpfer": "hopper", "Zucker": "Sugar", "Gift": "Poison", "Adrenalin": "Adrenaline", "Glückshormon": "Happy hormone",
	"Abwehrstoff": "Antibodies", "Vergiftung": "poisoning", "Vergiftet": "Poisoned", "Körper": "Body",
	"Körper – Chemie und Gene": "Body – chemistry and genes", "letzte 4 Minuten": "last 4 minutes",
	"Gene (Strich = Mitte des Bereichs)": "Genes (line = middle of the range)",
	"Insel – Bewohner in den letzten 2 Stunden": "Islands – inhabitants over the last 2 hours", "Büsche": "Bushes",
	"Fellfarbe": "Fur colour", "Helligkeit": "Brightness", "Größe": "Size", "Fühler": "Antennae", "Muster": "Pattern",
	"Lebensdauer": "Lifespan", "Stoffwechsel": "Metabolism", "Lernrate": "Learning rate", "Neugier": "Curiosity",
	"Entgiftung": "Detox", "Abwehrkraft": "Immunity",
	"Zwei Hüpfer sind in den Hain gesprungen": "Two hoppers have hopped into the grove",
	"Lebend: %d · Eier: %d · Generationen: %d · Büsche: %d · Hüpfer: %d": "Alive: %d · Eggs: %d · Generations: %d · Bushes: %d · Hoppers: %d",
	"Linksklick: wählen, streicheln, tragen · Rechtsklick: klapsen · Enter: sprechen · Tab: nächstes · A/D: Kamera · Leertaste: Pause · B: Gehirn · K: Körper · T: Stammbaum":
		"Left click: select, pet, carry · Right click: slap · Enter: talk · Tab: next · A/D: camera · Space: pause · B: brain · K: body · T: family tree",
	"Küche": "Kitchen", "Schlafzimmer": "Bedroom", "Spielzimmer": "Playroom",
	"Gespeichert": "Saved", "Pause": "Paused", "Kamera folgt": "Camera follows",
}


static func registrieren() -> void:
	var t := Translation.new()
	t.locale = "en"
	for k in EN:
		t.add_message(k, EN[k])
	TranslationServer.add_translation(t)
