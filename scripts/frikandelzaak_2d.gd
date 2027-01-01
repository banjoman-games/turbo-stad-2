class_name Frikandelzaak2D
extends Node2D
## De Frikandellenroof van bovenaf: sausplassen, dozen en tekens boven de verdachten.

const PX := Wereld2D.PX

var spel: Spel
var _boven := Node2D.new()


func _ready() -> void:
	_boven.z_index = 2
	_boven.draw.connect(_teken_boven)
	add_child(_boven)


func _process(_dt: float) -> void:
	visible = spel.hondenles.zaak.bezig()
	if visible:
		queue_redraw()
		_boven.queue_redraw()


func _draw() -> void:
	var z := spel.hondenles.zaak
	for q in z.plassen:
		Voetgangers2D.rondje(self, q.pos * PX, 10.0 * clampf(q.tijd * 4.0, 0.1, 1.0), q.kleur)
		Voetgangers2D.rondje(self, q.pos * PX + Vector2(7, 5), 4.0, q.kleur)
	for d in z.dozen:
		draw_rect(Rect2(d.pos * PX - Vector2(3.5, 2.5), Vector2(7, 5)), Color(0.95, 0.93, 0.88))
		for i in 3:
			draw_rect(Rect2(d.pos * PX + Vector2(i * 2 - 2.5, -1.8), Vector2(1, 3.6)), Color(0.45, 0.24, 0.12))


func _teken_boven() -> void:
	var z := spel.hondenles.zaak
	if z.deel == Frikandelzaak.Deel.RIJ:
		for i in z.rij.size():
			_teken(z.rij[i].pos, "✗" if z.geroken[i] else "?", Color(0.75, 0.75, 0.75) if z.geroken[i] else Color(1.0, 0.85, 0.3))
	elif z.rover:
		_teken(z.rover.pos, "!", Color(1.0, 0.3, 0.2))


func _teken(p: Vector2, tekst: String, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	var q := p * PX + Vector2(8, -5)
	_boven.draw_string_outline(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color.BLACK)
	_boven.draw_string(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, kleur)
