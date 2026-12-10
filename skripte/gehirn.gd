extends RefCounted
## The creature's brain: a single-layer network.
##
## Input: the current drives together with the category of the object the creature
## is looking at (drive x category, one weight per action).
## Output: a score for every action. The creature picks the best (object, action) pair.
## Learning: when an action ends, each drive's weight learns from how much that drive went down.
## Harm (a drive going up), the player's petting (+) or slapping (-) and a small effort cost
## are shared out among the drives in proportion to how strong they were at the decision.
## So "hungry -> cuddle" is not rewarded just because cuddling felt good for another drive.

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


## Starting weights come from the instinct genes (plus a little noise); learning rate and curiosity too.
func von_genom(g: RefCounted, rng: RandomNumberGenerator) -> void:
	for i in w.size():
		w[i] = g.instinkte[i] + rng.randf_range(-0.02, 0.02)
	lernrate = g.gene["lernrate"]
	neugier = g.gene["neugier"]


func bewertung(triebe: PackedFloat32Array, k: int, a: int) -> float:
	var s := 0.0
	for t in C.TRIEBE:
		s += triebe[t] * C.TRIEB_DRANG[t] * w[idx(t, k, a)]
	return s


## Reinforce the decision (category k, action a) made with drives `vorher`, which are now `nachher`.
## Returns the total reward (for display).
func lernen(vorher: PackedFloat32Array, nachher: PackedFloat32Array, k: int, a: int, extern: float, aufwand: float) -> float:
	var summe := 0.0
	var geteilt := extern - aufwand
	var gesamt := extern - aufwand
	for t in C.TRIEBE:
		summe += vorher[t]
		var d := vorher[t] - nachher[t]
		gesamt += d
		if d < 0.0:
			geteilt += d  # harm is blamed on every active drive
	if summe < 0.001:
		return gesamt
	for t in C.TRIEBE:
		var eigen := maxf(0.0, vorher[t] - nachher[t])
		var i := idx(t, k, a)
		w[i] = clampf(w[i] + lernrate * (eigen + geteilt * vorher[t] / summe), -1.0, 1.0)
	return gesamt
