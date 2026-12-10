extends RefCounted
## English translation table. German texts are the keys (fallback locale is "de").

const EN := {
	"Hunger": "Hunger", "Müdigkeit": "Tiredness", "Langeweile": "Boredom", "Schmerz": "Pain", "Einsamkeit": "Loneliness",
	"Sehnsucht": "Longing",
	"nichts": "nothing", "Frucht": "fruit", "Pilz": "mushroom", "Ball": "ball", "Nest": "nest", "Hand": "hand", "Wesen": "creature",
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
	"Linksklick: wählen, streicheln, tragen · Rechtsklick: klapsen · Tab: nächstes Wesen · A/D: Kamera · Leertaste: Pause · B: Gehirn · T: Stammbaum":
		"Left click: select, pet, carry · Right click: slap · Tab: next creature · A/D: camera · Space: pause · B: brain · T: family tree",
	"mampf": "munch", "bah": "yuck",
	"Alter: %d min": "Age: %d min", "Gehirn": "Brain", "Sprache": "Language", "Neues Ei": "New egg",
	"Gehirn – was würde es jetzt tun?": "Brain – what would it do now?",
	"Gewichte je Trieb (Zeile = Gegenstand, Spalte = Handlung)": "Weights per drive (row = object, column = action)",
	"Letzte Belohnung: %+.2f": "Last reward: %+.2f",
	"Gespeichert": "Saved", "Pause": "Paused", "Kamera folgt": "Camera follows",
}


static func registrieren() -> void:
	var t := Translation.new()
	t.locale = "en"
	for k in EN:
		t.add_message(k, EN[k])
	TranslationServer.add_translation(t)
