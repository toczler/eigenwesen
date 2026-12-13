extends Node2D
## Changing parts of the world (burrows, the cave eyes) on their own canvas item, so digging
## or the warning eyes do not redraw the whole hand-drawn island every frame (12.12.2026).
var welt: Node2D
func _draw() -> void:
	welt._hoehlen_zeichnen(self)
	if welt.hoehlenaugen:
		welt._hoehlenaugen_zeichnen(self)
