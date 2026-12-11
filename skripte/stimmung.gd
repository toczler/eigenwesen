extends RefCounted
## Weathered dusk: umber, old ivory, tarnished ochre and muted crimson.

const UMRISS := Color("171319")

const HIMMEL := [Color("19151e"), Color("231b25"), Color("35262d"), Color("4c3538"), Color("69483f"), Color("89664f"), Color("b18b67")]
const STERN := Color("caba91")
const MOND := Color("c8b58c")
const MOND_DUNKEL := Color("8b7660")
const BERGE := [Color("65534c"), Color("473b3f"), Color("302c35")]  # far, middle, near
const DUNST := Color(0.55, 0.38, 0.31, 0.045)

const FELS := Color("302b2e")
const FELS_HELL := Color("4f4240")
const FELS_DUNKEL := Color("211e25")
const GRAS := Color("555747")
const GRAS_HELL := Color("aaa37a")
const GRAS_DUNKEL := Color("343c36")

const STAMM := Color("3e3434")
const LAUB := [Color("333b36"), Color("515749"), Color("838468")]
const FRUCHT := Color("a95143")
const WASSER := Color("4a5d59")
const WASSER_HELL := Color("a6ab8e")
const HOLZ := Color("685346")
const HOLZ_DUNKEL := Color("392f31")

# user interface
const PANEL := Color(0.075, 0.055, 0.065, 0.96)
const PANEL_RAND := Color("655147")
const AKZENT := Color("bba06a")
const TEXT := Color("e0d1b3")
const TEXT_DUNKEL := Color("a79885")
const BALKEN_LEER := Color("30292e")


## Restrained, stepped light spill; bright cores are drawn by the caller.
static func glimmen(ci: CanvasItem, p: Vector2, r: float, farbe: Color) -> void:
	for i in 2:
		var extent := Vector2(r * (1.0 + i * 0.6), r * 0.65).snapped(Vector2(2, 2))
		ci.draw_rect(Rect2(p.snapped(Vector2(2, 2)) - extent, extent * 2.0), Color(farbe, 0.055 - i * 0.02))
