extends RefCounted
## Innate calls and terse reactions. These are expressions, not learned vocabulary.

const C = preload("res://skripte/konst.gd")
const JUNGE_LAUTE := ["kh…", "rrh…", "eh…", "ah…"]


static func ungelehrt(aktion: int, ziel: int, triebe: PackedFloat32Array, alarm: float) -> String:
	if ziel == C.K_GRUMMEL or alarm > 0.3:
		return "Nicht näher."
	if triebe[C.SCHMERZ] > 0.4:
		return "Es brennt."
	if triebe[C.HUNGER] > 0.7:
		return "Es zehrt."
	if triebe[C.MUEDE] > 0.75:
		return "Schwere Glieder."
	if triebe[C.EINSAM] > 0.65:
		return "Bleib hier."
	match aktion:
		C.A_ESSEN:
			return "Nahrung."
		C.A_RUHEN, C.A_WARTEN:
			return "Stille…"
		C.A_WEG:
			return "Fort von hier."
		C.A_KUSCHELN:
			return "Bleib."
		C.A_SPIELEN:
			return "Es regt sich."
	return "Was liegt dort?"


static func gelernt(nomen: String, verb: String) -> String:
	# Preserve the exact words taught by the player, in any language.
	var teile := PackedStringArray()
	if not nomen.is_empty():
		teile.append(nomen)
	if not verb.is_empty():
		teile.append(verb)
	return " … ".join(teile) + "." if not teile.is_empty() else ""


static func reaktion(art: String) -> String:
	match art:
		"mampf":
			return "Der Hunger weicht."
		"bah":
			return "Bitter."
		"hatschi":
			return "[heiseres Husten]"
		"?":
			return "Was…?"
		"au":
			return "Es brennt."
	return art


static func grummel(plan: String, flieht: bool, wut: float) -> String:
	if flieht:
		return "Fort…"
	if wut > 0.3:
		return "Zurück."
	match plan:
		"frucht":
			return "Meins."
		"jagen":
			return "Stillhalten."
		"aergern":
			return "WEG."
	return "Khrr…"
