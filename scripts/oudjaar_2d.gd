class_name Oudjaar2D
extends Node2D
## Het Knalplein van bovenaf (één keer getekend) en het vuurwerk (elk beeldje, optellend over het donker heen).

const PX := Wereld2D.PX

var spel: Spel
var _beweegt := Node2D.new()
var _lucht := Node2D.new()
var _lampjes := Node2D.new()               ## één keer getekend; `modulate` maakt ze 's nachts feller
var _stand := []
var _vormen := []
var _leeg := true


func _ready() -> void:
	_beweegt.draw.connect(_teken_plein)
	add_child(_beweegt)
	_lampjes.draw.connect(_teken_lampjes)
	add_child(_lampjes)
	_lucht.z_index = 3
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lucht.material = m
	_lucht.draw.connect(_teken_lucht)
	add_child(_lucht)
	for soort in Oudjaar.Soort.size():
		var v := PackedVector2Array()
		if soort < Oudjaar.Soort.HART:                    # van bovenaf: twee kringen van stralen
			for i in 24:
				v.append(Vector2.from_angle(i * TAU / 24.0) * (1.0 if i % 2 == 0 or soort == Oudjaar.Soort.RING else 0.6))
		else:
			for p in Oudjaar3D.punten(soort):
				v.append(Vector2(p.x, -p.y))
		_vormen.append(v)


func _process(_dt: float) -> void:
	var o := spel.oudjaar
	var leeg := o.sterren.is_empty() and o.pijlen.is_empty()
	if not leeg or not _leeg:
		_lucht.queue_redraw()
	_leeg = leeg
	_beweegt.visible = spel.speler_pos().distance_to(Knalplein.MIDDEN) < 120.0
	_lampjes.visible = _beweegt.visible
	if not _beweegt.visible:
		return
	var donker := _donker()
	_lampjes.modulate = Lichten2D._feller(Color.WHITE, donker)
	_beweegt.modulate = _lampjes.modulate
	var stand := [o.klok(), o.fase, o.lonten.duplicate()]
	if stand != _stand:                                 # alleen opnieuw tekenen als er iets verandert
		_stand = stand
		_beweegt.queue_redraw()


func _draw() -> void:
	draw_set_transform(Knalplein.MIDDEN * PX)
	_vlak(self, Knalplein.PAD, Color(0.57, 0.52, 0.48))
	_vlak(self, Knalplein.TERREIN, Color(0.62, 0.56, 0.52))
	for i in 6:
		_vlak(self, Rect2(-13.1 + i * 5.0, -20.0, 1.2, 27.0), Color(0.69, 0.64, 0.61))
	_vlak(self, Rect2(-14.0, 7.3, 28.0, 10.6), Color(0.45, 0.42, 0.42))
	for h: Array in Knalplein.hekken():
		draw_line(h[0] * PX, h[1] * PX, Color(0.95, 0.8, 0.15), 2.5)
	for i in Knalplein.DOZEN.size():
		var p: Vector2 = Knalplein.DOZEN[i]
		_vlak(self, Rect2(p - Vector2(0.6, 0.45), Vector2(1.2, 0.9)), Oudjaar.KLEUREN[i % 6].darkened(0.2))
		for k in 6:
			_stip((p + Vector2(-0.36 + (k % 3) * 0.36, -0.2 + (k / 3) * 0.4)) * PX, 1.2, Color(0.15, 0.13, 0.15))
	var r := Knalplein.KRAAM
	for i in 5:
		_vlak(self, Rect2(r.position + Vector2(0, i), Vector2(r.size.x + 0.5, 1.0)), Color(0.85, 0.25, 0.2) if i % 2 == 0 else Color(0.97, 0.95, 0.9))
	var t := Knalplein.TAFEL
	_vlak(self, t, Color(0.97, 0.95, 0.9))
	for x: float in [-2.0, 0.0, 1.8]:
		for i in 5:
			_stip((t.get_center() + Vector2(x, 0) + Vector2.from_angle(i * TAU / 5.0) * 0.25) * PX, 1.7, Color(0.68, 0.42, 0.18))
	for p: Vector2 in Knalplein.PALEN:
		_stip(p * PX, 2.0, Color(0.25, 0.25, 0.28))
	_vlak(self, Rect2(Knalplein.KLOK - Vector2(3.7, 1.3), Vector2(7.4, 2.6)), Color(0.08, 0.07, 0.1))
	_tekst(self, Vector2(r.get_center().x + 0.4, r.position.y - 0.9) * PX, "OLIEBOLLEN", 13, Color(1.0, 0.92, 0.7))
	_tekst(self, Vector2(t.get_center().x, t.end.y + 0.8) * PX, "WIE EET DE MEESTE?", 10, Color(1.0, 0.92, 0.7))


## Vierkantjes: die kan de videokaart in een keer tekenen, rondjes niet.
func _stip(p: Vector2, r: float, kleur: Color) -> void:
	draw_rect(Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2.0), kleur)


func _vlak(n: Node2D, r: Rect2, kleur: Color) -> void:
	n.draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


func _tekst(n: Node2D, p: Vector2, tekst: String, groot: int, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	p += Vector2(-f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot).x * 0.5, groot * 0.35)
	n.draw_string_outline(f, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 4, Color(0.2, 0.06, 0.06))
	n.draw_string(f, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, kleur)


func _teken_plein() -> void:
	var o := spel.oudjaar
	_beweegt.draw_set_transform(Knalplein.MIDDEN * PX)
	_tekst(_beweegt, Knalplein.KLOK * PX, o.klok(), 20, Color(1.0, 0.45, 0.3))
	if o.fase == Oudjaar.Fase.AFTELLEN:
		for i in o.lonten.size():
			_beweegt.draw_circle((Knalplein.DOZEN[i] + Vector2(0, -0.8)) * PX, 2.5, Color(0.3, 1.0, 0.35) if o.lonten[i] else Color(1.0, 0.3, 0.2))


func _teken_lampjes() -> void:
	_lampjes.draw_set_transform(Knalplein.MIDDEN * PX)
	for q: Array in [[0, 3], [1, 2], [2, 5], [3, 4]]:
		for i in range(1, 19):
			var p: Vector2 = Knalplein.PALEN[q[0]].lerp(Knalplein.PALEN[q[1]], i / 19.0)
			_lampjes.draw_rect(Rect2(p * PX - Vector2.ONE * 1.2, Vector2.ONE * 2.4), Oudjaar.KLEUREN[(i + q[0]) % 6])


## Het donker maakt alles zwakker: licht tekenen we daarom feller.
func _donker() -> Color:
	return Color.WHITE.lerp(Lichten2D.NACHT_KLEUR, spel.klimaat.nacht())


func _teken_lucht() -> void:
	var o := spel.oudjaar
	var donker := _donker()
	for q in o.pijlen:
		_lucht.draw_circle(q.p * PX, 2.5, Lichten2D._feller(Color(1.0, 0.8, 0.4), donker))
	for s in o.sterren:
		var duur: float = Oudjaar.DUUR[s.soort]
		var licht := 1.0 - smoothstep(duur * 0.45, duur, s.t)
		var r := s.maat * 0.75 * PX * (1.0 - exp(-s.t * 2.4))
		var hier := Vector2(s.p.x, s.p.z) * PX
		var kleur := Lichten2D._feller(s.kleur * licht, donker)
		var lijnen := PackedVector2Array()
		for p: Vector2 in _vormen[s.soort]:
			var a := hier + p * r
			lijnen.append(a)
			lijnen.append(a - (p.normalized() * (r * 0.22 + 2.0) if s.soort < Oudjaar.Soort.HART else Vector2(5.0, 0.0)))
		_lucht.draw_multiline(lijnen, kleur, 3.0 if s.soort < Oudjaar.Soort.HART else 5.0)
		if s.t < 0.25:
			_lucht.draw_circle(hier, 30.0 * (1.0 - s.t * 4.0), Lichten2D._feller(Color(1, 1, 0.9) * 0.6, donker))
