class_name Dierentuin2D
extends Node2D
## De dierentuin van bovenaf: alles wordt één keer getekend. De bomen en de poort liggen over de mensen heen.

const PX := Wereld2D.PX

var _boven := Node2D.new()


func _ready() -> void:
	position = Dierentuin.MIDDEN * PX
	rotation = Dierentuin.HOEK
	_boven.z_index = 1
	_boven.draw.connect(_teken_boven)
	add_child(_boven)


func _vlak(op: Node2D, r: Rect2, kleur: Color) -> void:
	op.draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


func _draw() -> void:
	_vlak(self, Dierentuin.PAD, Dierentuin.TEGELS)
	for v: Array in Dierentuin.vlakken():
		_vlak(self, v[0], v[1])
	for r: Array in Dierentuin.ROTSEN:
		_vlak(self, r[0], Dierentuin.ROTS.lightened(r[1] * 0.08))
	for h: Array in Dierentuin.hekken():
		draw_line(h[0] * PX, h[1] * PX, Dierentuin.HOUT, 3.0)
	for h: Dictionary in Dierentuin.HOKKEN:
		var kant := 1.0 if h.voer.y > h.plek.get_center().y else -1.0
		var y: float = (h.plek.end.y if kant > 0.0 else h.plek.position.y) - kant * 1.6
		draw_string_outline(ThemeDB.fallback_font, Vector2(h.voer.x * PX - 100, y * PX + 6), h.bord, HORIZONTAL_ALIGNMENT_CENTER, 200, 17, 5, Color(0.12, 0.22, 0.08))
		draw_string(ThemeDB.fallback_font, Vector2(h.voer.x * PX - 100, y * PX + 6), h.bord, HORIZONTAL_ALIGNMENT_CENTER, 200, 17, Color(1.0, 0.92, 0.55))


func _teken_boven() -> void:
	var r := Dierentuin.KLIMREK
	for i in 9:
		_boven.draw_line(Vector2(r.position.x + 0.6 + i * 1.1, r.position.y) * PX, Vector2(r.position.x + 0.6 + i * 1.1, r.end.y) * PX, Color(0.9, 0.75, 0.2), 1.5)
	_boven.draw_rect(Rect2(r.position * PX, r.size * PX), Dierentuin.HOUT, false, 3.0)
	for i in Dierentuin.BOMEN.size():
		var p: Vector2 = Dierentuin.BOMEN[i] * PX
		_boven.draw_circle(p + Vector2(4, 4), 17.0, Color(0, 0, 0, 0.18))
		_boven.draw_circle(p, 17.0, Dierentuin.BLAD)
		_boven.draw_circle(p - Vector2(4, 4), 10.0, Dierentuin.BLAD.lightened(0.12))
	_vlak(_boven, Rect2(-5.8, Dierentuin.POORT - 0.7, 11.6, 1.4), Color(0.2, 0.36, 0.15))
	_boven.draw_string(ThemeDB.fallback_font, Vector2(-58, Dierentuin.POORT * PX + 5), "DE BEESTENBOEL", HORIZONTAL_ALIGNMENT_CENTER, 116, 12, Color(1.0, 0.92, 0.55))
