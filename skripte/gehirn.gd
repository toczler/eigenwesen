extends RefCounted
## The creature's brain: a single-layer network.
##
## Input: the current drives together with the category of the object the creature
## is looking at (drive x category, one weight per action).
## Output: a score for every action. The creature picks the best (object, action) pair.
## Learning: when an action ends, the reward is how much the drives went down plus
## any petting (+) or slapping (-) by the player. The weights that took part in the
## decision move towards that reward, in proportion to how strong each drive was.

const C = preload("res://skripte/konst.gd")

var w := PackedFloat32Array()
var lernrate := 0.35
var neugier := 0.12  # random noise added to scores (exploration)


func _init() -> void:
	w.resize(C.TRIEBE * C.KATEGORIEN * C.AKTIONEN)


static func idx(t: int, k: int, a: int) -> int:
	return (t * C.KATEGORIEN + k) * C.AKTIONEN + a


func gewicht(t: int, k: int, a: int) -> float:
	return w[idx(t, k, a)]


## Innate starting weights: a weak urge to eat things, rest when tired and play when bored.
## Everything else starts near zero and must be learned.
func instinkte(rng: RandomNumberGenerator) -> void:
	for i in w.size():
		w[i] = rng.randf_range(-0.04, 0.04)
	for k in [C.K_FRUCHT, C.K_PILZ, C.K_BALL]:
		w[idx(C.HUNGER, k, C.A_ESSEN)] += 0.25
	for k in C.KATEGORIEN:
		w[idx(C.MUEDE, k, C.A_RUHEN)] += 0.25
		w[idx(C.LANGEWEILE, k, C.A_SPIELEN)] += 0.15
	w[idx(C.LANGEWEILE, C.K_NICHTS, C.A_UMHER)] += 0.2
	w[idx(C.SCHMERZ, C.K_HAND, C.A_WEG)] += 0.1
	w[idx(C.EINSAM, C.K_HAND, C.A_SPIELEN)] += 0.1


func bewertung(triebe: PackedFloat32Array, k: int, a: int) -> float:
	var s := 0.0
	for t in C.TRIEBE:
		s += triebe[t] * w[idx(t, k, a)]
	return s


## Reinforce the decision (category k, action a) that was made with drives `triebe_vorher`.
func lernen(triebe_vorher: PackedFloat32Array, k: int, a: int, belohnung: float) -> void:
	var summe := 0.0
	for t in C.TRIEBE:
		summe += triebe_vorher[t]
	if summe < 0.001:
		return
	for t in C.TRIEBE:
		var i := idx(t, k, a)
		w[i] = clampf(w[i] + lernrate * belohnung * triebe_vorher[t] / summe, -1.0, 1.0)
