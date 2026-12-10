extends RefCounted
## Colour palette: an alien evening. Flat colours, dark outlines, a few glowing details.

const UMRISS := Color("160f1f")

const HIMMEL := [Color("1b1836"), Color("251f48"), Color("3a2a5c"), Color("5a3567"), Color("86436a"), Color("b85b63"), Color("e07f5c")]
const STERN := Color("fff1d0")
const MOND := Color("f3d7ae")
const MOND_DUNKEL := Color("d8b48b")
const BERGE := [Color("7a4a7c"), Color("5a3866"), Color("3a2650")]  # far, middle, near
const DUNST := Color(0.95, 0.55, 0.45, 0.12)

const FELS := Color("2c1f2e")
const FELS_HELL := Color("3e2b3c")
const FELS_DUNKEL := Color("1f1622")
const GRAS := Color("2f8a68")
const GRAS_HELL := Color("68d6a0")
const GRAS_DUNKEL := Color("1f5e4b")

const STAMM := Color("4a2f3f")
const LAUB := [Color("23705f"), Color("2f8f75"), Color("44b08a")]
const FRUCHT := Color("ff7a59")
const WASSER := Color("2aa6bd")
const WASSER_HELL := Color("8eeff2")
const HOLZ := Color("7a4b3a")
const HOLZ_DUNKEL := Color("553226")

# user interface
const PANEL := Color(0.09, 0.075, 0.13, 0.93)
const PANEL_RAND := Color("3c3354")
const AKZENT := Color("f2a541")
const TEXT := Color("efe6d8")
const TEXT_DUNKEL := Color("9d91b0")
const BALKEN_LEER := Color("2b2438")


## A soft glow: a few transparent circles, no gradients.
static func glimmen(ci: CanvasItem, p: Vector2, r: float, farbe: Color) -> void:
	for i in 3:
		ci.draw_circle(p, r * (1.0 + i * 0.6), Color(farbe, 0.16 - i * 0.045))
