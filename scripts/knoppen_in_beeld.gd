class_name KnoppenInBeeld
extends Control
## Speel je met de controller, dan staat links boven de klok wat A, B, X en Y nu doen (met de kleuren van de knoppen).

const RIJ := 31.0
const KLEUREN := {"A": Color(0.25, 0.68, 0.3), "B": Color(0.85, 0.2, 0.18), "X": Color(0.2, 0.42, 0.88), "Y": Color(0.93, 0.7, 0.1)}

var rijen: Array[Array] = []         ## [knop, wat hij doet], van boven naar beneden


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	position.y -= 262.0


## `hint` = de tekst rechtsonder, nog met de standaardtoets erin ("E = instappen").
func werk_bij(spel: Spel, hint: String) -> void:
	visible = Instellingen.met_controller and spel.mag_sturen()
	if not visible:
		return
	var nieuw: Array[Array] = []
	for r: Array in [["spring", _bij_a(spel)], ["in_uitstappen", _bij_b(spel, hint)], ["kaart", "kaart"], ["telefoon", "telefoon"]]:
		if r[1] != "":
			nieuw.append([Instellingen.toets(r[0]), r[1]])
	if nieuw != rijen:
		rijen = nieuw
		queue_redraw()


static func _bij_a(spel: Spel) -> String:
	if spel.spook.bezig:
		return ""
	if spel.binnen.kamer:
		return "springen"
	if spel.te_voet:
		var s := spel.speler
		if spel.zwempret.plank >= 0:
			return "van de plank!"
		if spel.treinroof.op_dak() or spel.spookschip.aan_dek():
			return "springen"
		return "" if spel.reist() or spel.kamperen.vast() or spel.sneeuwballen.vast() or spel.oudjaar.vast() or s.zwemt or s.klimt or s.in_lucht and not s.springt else "springen"
	return "omhoog" if spel.auto.vliegt else "boost"


static func _bij_b(spel: Spel, hint: String) -> String:
	if not spel.te_voet:
		if spel.spookschip.hint() != "":
			return "aan boord"
		if spel.auto.vliegt and spel.auto.in_lucht:
			return "eruit springen"
		return "uitstappen" if absf(spel.auto.snelheid) <= Spel.UITSTAP_SNELHEID and not spel.auto.in_lucht else "eruit rollen"
	var i := hint.find("E = ")
	if i < 0:
		return ""
	var tekst := hint.substr(i + 4).split("(")[0].split(":")[0].trim_suffix(")").strip_edges()
	return tekst if tekst.length() <= 26 else tekst.left(25) + "…"


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in rijen.size():
		var m := Vector2(36.0, (i - rijen.size() + 0.5) * RIJ)
		var knop: String = rijen[i][0]
		var kleur: Color = KLEUREN.get(knop, Color(0.35, 0.38, 0.45))
		draw_circle(m, 14.0, Color(0.03, 0.04, 0.08, 0.85), true, -1.0, true)
		draw_circle(m, 12.0, kleur, true, -1.0, true)
		var maat := 17 if knop.length() == 1 else 10
		var breed := font.get_string_size(knop, HORIZONTAL_ALIGNMENT_LEFT, -1, maat).x
		draw_string(font, m + Vector2(-breed * 0.5, maat * 0.36), knop, HORIZONTAL_ALIGNMENT_LEFT, -1, maat)
		var p := m + Vector2(22.0, 7.0)
		draw_string_outline(font, p, rijen[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color.BLACK)
		draw_string(font, p, rijen[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
