class_name Politie2D
extends Node2D
## Het zoeklicht van de politieheli en de hekjes van een wegversperring, van bovenaf.

const PX := Wereld2D.PX

var spel: Spel
var _leeg := true


func start(s: Spel) -> void:
	spel = s
	for b in s.bureaus.lijst:
		var bord := Label.new()
		bord.text = b.plaats
		bord.add_theme_font_size_override("font_size", 22)
		bord.add_theme_constant_override("outline_size", 8)
		bord.add_theme_color_override("font_outline_color", Color(0.08, 0.12, 0.35))
		add_child(bord)
		bord.position = b.gebouw.pos * PX + Vector2(0, 26) - bord.get_minimum_size() * 0.5


func _process(_dt: float) -> void:
	var leeg := spel == null or (spel.politie.heli == null and spel.politie.versperring == null and not spel.ontsnapping.schijnt())
	if not leeg or not _leeg:              # ook nog één keer om alles weg te vegen
		queue_redraw()
	_leeg = leeg


func _draw() -> void:
	if spel == null:
		return
	var v := spel.politie.versperring
	if v:
		for h in v.hekken:
			draw_set_transform(h.pos * PX, h.hoek)
			for i in 5:
				draw_rect(Rect2(-3.0 if h.om else -1.2, -11.0 + i * 4.4, 9.0 if h.om else 2.4, 4.4), Color(0.85, 0.12, 0.1) if i % 2 == 0 else Color(0.95, 0.95, 0.93))
		draw_set_transform(Vector2.ZERO)
	if spel.ontsnapping.schijnt():
		_lichtvlek(spel.ontsnapping.licht)
	var heli := spel.politie.heli
	if heli:
		var ver := minf(heli.auto.hoogte - maxf(0.0, spel.terrein.hoogte(heli.auto.pos)), 40.0)
		draw_set_transform(heli.auto.pos * PX + Vector2(1, 1) * ver * PX * 0.3, heli.auto.hoek)
		for r in Autos2D.vorm(heli.auto):
			draw_rect(Rect2(r.position * PX, r.size * PX), Color(0, 0, 0, 0.22))
		draw_set_transform(Vector2.ZERO)
		if not heli.weg:
			_lichtvlek(heli.licht)


func _lichtvlek(p: Vector2) -> void:
	draw_circle(p * PX, 50.0, Color(1.0, 0.95, 0.7, 0.16))
	draw_circle(p * PX, 38.0, Color(1.0, 0.95, 0.7, 0.14))
