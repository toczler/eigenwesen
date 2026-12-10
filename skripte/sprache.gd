extends RefCounted
## English translation table. German texts are the keys (fallback locale is "de").

const EN := {
	"Hunger": "Hunger", "Müdigkeit": "Tiredness", "Langeweile": "Boredom", "Schmerz": "Pain", "Einsamkeit": "Loneliness",
	"nichts": "nothing", "Frucht": "fruit", "Pilz": "mushroom", "Ball": "ball", "Nest": "nest", "Hand": "hand",
	"warten": "wait", "umhergehen": "wander", "essen": "eat", "spielen": "play", "ruhen": "rest", "weggehen": "go away",
	"Baby": "Baby", "Kind": "Child", "Erwachsen": "Adult",
	"mampf": "munch", "bah": "yuck",
	"Alter: %d min": "Age: %d min", "Gehirn": "Brain", "Sprache": "Language", "Neues Ei": "New egg",
	"Gehirn – was würde es jetzt tun?": "Brain – what would it do now?",
	"Gewichte je Trieb (Zeile = Gegenstand, Spalte = Handlung)": "Weights per drive (row = object, column = action)",
	"Letzte Belohnung: %+.2f": "Last reward: %+.2f",
	"Linksklick: streicheln / tragen · Rechtsklick: klapsen · A/D: Kamera · Leertaste: Pause · B: Gehirn":
		"Left click: pet / carry · Right click: slap · A/D: camera · Space: pause · B: brain",
	"Gespeichert": "Saved", "Pause": "Paused", "Kamera folgt": "Camera follows",
	"Wirklich ein neues Ei? Das jetzige Wesen geht verloren.": "Really a new egg? The current creature will be lost.",
}


static func registrieren() -> void:
	var t := Translation.new()
	t.locale = "en"
	for k in EN:
		t.add_message(k, EN[k])
	TranslationServer.add_translation(t)
