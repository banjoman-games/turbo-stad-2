class_name Ontsnapping2D
extends Node2D
## De ontsnapping van bovenaf: de H, de bende met hun vermommingen, de echte spullen en de parachute van de hond.
## Het zoeklicht tekent Politie2D.

const PX := Wereld2D.PX

var spel: Spel
var _was := false
var _pad := Node2D.new()
var _boven := Node2D.new()
var _lamp := Sprite2D.new()


func _ready() -> void:
	_pad.draw.connect(_teken_pad)
	_pad.z_index = -1
	_pad.position = Ontsnapping.PAD * PX
	add_child(_pad)
	_boven.z_index = 2
	_boven.draw.connect(_teken_boven)
	add_child(_boven)
	_lamp.texture = Lichten3D.vlek_textuur()
	_lamp.scale = Vector2.ONE * Ontsnapping.STRAAL * 2.6 * PX / _lamp.texture.get_width()
	_lamp.material = CanvasItemMaterial.new()
	(_lamp.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lamp.visible = false
	add_child(_lamp)


func _process(_dt: float) -> void:
	var nu := not spel.ontsnapping.bende.is_empty()
	_pad.visible = spel.speler_pos().distance_squared_to(Ontsnapping.PAD) < 40000.0
	if nu or _was:
		queue_redraw()
		_boven.queue_redraw()
	_was = nu
	_lamp.visible = spel.ontsnapping.schijnt()
	if _lamp.visible:
		_boven.modulate = Lichten2D._feller(Color.WHITE, Lichten2D.donkerte(spel.klimaat))
		_lamp.position = spel.ontsnapping.licht * PX
		_lamp.modulate = Lichten2D._feller(Color(1.0, 0.95, 0.8) * (0.25 + 0.55 * spel.klimaat.nacht()), Lichten2D.donkerte(spel.klimaat))


func _teken_pad() -> void:
	_pad.draw_rect(Rect2(-55, -55, 110, 110), Color(0.33, 0.34, 0.36))
	_pad.draw_rect(Rect2(-52, -52, 104, 104), Color(0.95, 0.75, 0.15), false, 2.5)
	for k: float in [-1.0, 1.0]:
		_pad.draw_rect(Rect2(k * 13 - 2.5, -22, 5, 44), Color(0.93, 0.93, 0.9))
	_pad.draw_rect(Rect2(-11, -2.5, 22, 5), Color(0.93, 0.93, 0.9))


func _draw() -> void:
	var o := spel.ontsnapping
	if o.bende.is_empty():
		return
	for n in o.nep:
		_ding(n.ding, n.pos * PX, n.hoek, 1.0)
	for b in o.bende:
		if b.staat == Ontsnapping.Staat.WEG:
			continue
		var p := b.v.pos * PX
		if b.staat == Ontsnapping.Staat.VERMOMD:
			if not b.v.bukt:                       # voetjes steken eruit
				var s := sin(b.v.stap * 2.6) * 2.5
				draw_set_transform(p, b.v.hoek)
				Voetgangers2D.rondje(self, Vector2(6.0 + s, -2), 1.6, Color(0.1, 0.1, 0.12))
				Voetgangers2D.rondje(self, Vector2(6.0 - s, 2), 1.6, Color(0.1, 0.1, 0.12))
			_ding(b.ding, p, b.v.hoek + sin(b.v.stap * 2.6) * 0.1, 1.0 + (sin(Time.get_ticks_msec() * 0.05) * 0.04 if b.licht else 0.0))
		else:
			Voetgangers2D.teken(self, b.v, p, b.v.hoek)


func _ding(ding: String, p: Vector2, hoek: float, maat: float) -> void:
	draw_set_transform(p + Vector2(2, 2), hoek, Vector2.ONE * maat)
	draw_rect(Rect2(-5, -5, 10, 10), Color(0, 0, 0, 0.25))
	draw_set_transform(p, hoek, Vector2.ONE * maat)
	match ding:
		"doos":
			draw_rect(Rect2(-5, -5, 10, 10), Color(0.72, 0.54, 0.34))
			draw_rect(Rect2(-5, -0.8, 10, 1.6), Color(0.88, 0.76, 0.56))
			draw_rect(Rect2(-5, -5, 10, 10), Color(0.5, 0.36, 0.2), false, 0.8)
		"struik":
			for q: Vector3 in [Vector3(0, 0, 5.5), Vector3(-3, 2.5, 3.5), Vector3(3, -2.5, 3.5), Vector3(2.5, 3, 3.2)]:
				Voetgangers2D.rondje(self, Vector2(q.x, q.y), q.z, Color(0.2, 0.42, 0.16).lightened(0.12 if q.z < 5.0 else 0.0))
			Voetgangers2D.rondje(self, Vector2(1.5, -1.5), 0.9, Color(0.95, 0.3, 0.45))
		"kliko":
			draw_rect(Rect2(-5, -4.6, 10, 9.2), Color(0.2, 0.45, 0.75))
			draw_rect(Rect2(-6, -3.5, 1.4, 7), Color(0.1, 0.2, 0.14))
			draw_rect(Rect2(-5, -4.6, 10, 9.2), Color(0.1, 0.25, 0.45), false, 0.8)
	draw_set_transform(Vector2.ZERO)


func _teken_boven() -> void:
	var o := spel.ontsnapping
	var font := ThemeDB.fallback_font
	for b in o.bende:
		if b.v.roep != "" and b.staat != Ontsnapping.Staat.WEG:
			var p := b.v.pos * PX + Vector2(-font.get_string_size(b.v.roep, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x * 0.5, -12)
			_boven.draw_string_outline(font, p, b.v.roep, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color.BLACK)
			_boven.draw_string(font, p, b.v.roep, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	if o.hond_staat == Ontsnapping.Hond.VALT:
		var groot := 9.0 + (o.hond.hoogte - o.hond.grond) * 0.3
		_boven.draw_set_transform(o.hond.pos * PX, o.hond_tijd * 0.3)
		for i in 8:
			var a := i * TAU / 8.0
			_boven.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a) * groot, Vector2.from_angle(a + TAU / 8.0) * groot]), Color(0.15, 0.3, 0.75) if i % 2 == 0 else Color(0.95, 0.95, 0.95))
		_boven.draw_set_transform(Vector2.ZERO)
