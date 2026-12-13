extends Node2D
## Near bridge ropes and the hand's aiming guide draw in front of inhabitants.
var welt: Node2D
var spiel: Node2D
func _process(_dt: float) -> void:
	queue_redraw()
func _draw() -> void:
	welt._bruecke_gelaender(self, 5.0)
	spiel._wurfbogen(self)
