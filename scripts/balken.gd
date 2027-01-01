class_name Balken
extends Control
## Rechtsonder: hoeveel leven je hebt, en in een voertuig hoe heel dat nog is.

const MAAT := Vector2(200, 16)

var spel: Spel
var _was := []


func start(s: Spel) -> void:
	spel = s
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _process(_dt: float) -> void:
	if spel == null:
		return
	# Alleen opnieuw tekenen als er iets verandert.
	var nu := [roundi(spel.gezond.leven), roundi(spel.auto.schade), spel.te_voet, ceili(spel.gezond.schrik * 10.0), size, _gadget(), _extra()]
	if nu != _was:
		_was = nu
		queue_redraw()


func _draw() -> void:
	if spel == null:
		return
	if spel.gezond.schrik > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.9, 0.05, 0.05, spel.gezond.schrik * 0.28))
	var hoek := size - Vector2(24, 112)
	var leven := spel.gezond.leven / Gezondheid.MAX
	_balk(hoek, leven, Color(0.9, 0.2, 0.25), "Leven")
	var extra := _van_nu()
	if not extra.is_empty():
		_balk(hoek - Vector2(0, 28 if spel.te_voet else 56), extra[0], extra[1], extra[2])
	var gadget := "" if extra else _gadget()
	if gadget:
		var font := ThemeDB.fallback_font
		var p := hoek - Vector2(font.get_string_size(gadget, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x, 28 if spel.te_voet else 56)
		draw_string_outline(font, p, gadget, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color.BLACK)
		draw_string(font, p, gadget, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.75, 1.0))
	if not spel.te_voet:
		var heel := 1.0 - spel.auto.schade / Auto.KAPOT
		var kleur := Color(0.35, 0.75, 0.95) if heel > 0.5 else Color(0.95, 0.65, 0.15) if heel > 0.2 else Color(0.95, 0.35, 0.1)
		_balk(hoek - Vector2(0, 28), heel, kleur, "Kapot!" if heel <= 0.0 else spel.auto.naam().capitalize())
		var banden := spel.races.balk()
		if not banden.is_empty():
			_balk(hoek - Vector2(0, 56), banden[0], banden[1], banden[2])


## Inbraak, slee, kameel en piramide gebruiken dezelfde plek; er is er hoogstens een bezig.
func _van_nu() -> Array:
	for q: Array in [spel.slee.balk(), spel.kamelen.balk(), spel.oudjaar.balk(), spel.optocht.balk(), spel.treinroof.balk(), spel.boomhut.balk(), spel.zeepkist.balk(), spel.kraam.balk(), spel.ontsnapping.balk(), spel.hondenles.balk(), spel.piramide.balk()]:
		if not q.is_empty():
			return q
	return spel.inbraak.balk()


func _extra() -> Array:
	var b := _van_nu()
	if b.is_empty():
		b = spel.races.balk()
	return [] if b.is_empty() else [roundi(b[0] * 100.0), b[2]]


## Te voet: welk gadget heb je in je hand? In de helikopter: wat doet de magneet?
func _gadget() -> String:
	if spel.magneet.kan() and spel.auto.in_lucht:
		return "%s = %s" % [Instellingen.toets("gadget"), spel.magneet.wat()]
	var g := spel.gadgets
	if not spel.te_voet or g.aantal(g.gekozen) <= 0:
		return ""
	var d: Dictionary = Gadgets.LIJST[g.gekozen]
	return "%s = %s%s" % [Instellingen.toets("gadget"), d.naam, " x%d" % g.aantal(g.gekozen) if d.op else ""]


## `hoek` = rechtsonder van de balk.
func _balk(hoek: Vector2, deel: float, kleur: Color, tekst: String) -> void:
	var r := Rect2(hoek - MAAT, MAAT)
	draw_rect(r.grow(3.0), Color(0.03, 0.04, 0.08, 0.75))
	draw_rect(Rect2(r.position, Vector2(MAAT.x * clampf(deel, 0.0, 1.0), MAAT.y)), kleur)
	var font := ThemeDB.fallback_font
	var p := Vector2(r.position.x - 12.0 - font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x, r.end.y - 1.0)
	draw_string_outline(font, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color.BLACK)
	draw_string(font, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
