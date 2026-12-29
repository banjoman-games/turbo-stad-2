class_name Garage2D
extends Node2D
## De garage van Shitea van bovenaf. Hangt onder Shitea2D (eigen meters). Buiten zie je het dak met de velden; rijd je
## naar binnen, dan gaat het dak weg. Auto's op andere verdiepingen verstopt Autos2D.

const PX := Wereld2D.PX

var spel: Spel
var _dak := Node2D.new()
var _ballen := Node2D.new()


func _ready() -> void:
	_dak.draw.connect(_teken_dak)
	add_child(_dak)
	_ballen.draw.connect(func():
		for b in spel.gebouwen.garage.ballen:
			_ballen.draw_circle(b.pos * PX + Vector2(3, 3) * (1.0 + b.hoogte), 3.2, Color(0, 0, 0, 0.25))
			_ballen.draw_circle(b.pos * PX, 3.2 + b.hoogte * 0.5, Color.WHITE)
			_ballen.draw_circle(b.pos * PX, 1.2, Color(0.1, 0.1, 0.12)))
	_dak.add_child(_ballen)


func _process(_dt: float) -> void:
	var p := spel.speler_pos()
	visible = p.distance_squared_to(Shitea.MIDDEN) < 40000.0
	if not visible:
		return
	var h := spel.speler.hoogte if spel.te_voet else spel.auto.hoogte
	_dak.visible = not Garage.binnen(p, h)
	_dak.z_index = 0 if Garage.op_dak(p, h) else 1       # sta je erop, dan ligt het onder je voeten
	_ballen.queue_redraw()


func _vlak(n: Node2D, r: Rect2, kleur: Color) -> void:
	n.draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


func _draw() -> void:                                    ## een parkeerlaag
	_vlak(self, Rect2(29.0, Garage.INRIT.x, 3.2, Garage.INRIT.y - Garage.INRIT.x), Shitea.ASFALT)
	_vlak(self, Garage.VLAK, Color(0.4, 0.41, 0.43))
	for s in Garage.strepen():
		_vlak(self, s[0], s[1])
	_vlak(self, Garage.HELLING, Color(0.5, 0.51, 0.53))
	for k in 5:
		var m := Vector2(Garage.HELLING.get_center().x, 6.0 - k * 3.0) * PX
		draw_polyline([m + Vector2(-9, 5), m + Vector2(0, -4), m + Vector2(9, 5)], Shitea.GEEL, 3.0)
	for m in Garage.muren():
		if m[1] == 0.0:
			_vlak(self, m[0], Color(0.1, 0.11, 0.14) if m[3] == 3 else Garage.BETON.darkened(0.3))


func _teken_dak() -> void:
	_dak.draw_rect(Rect2((Garage.VLAK.position + Vector2(0.8, 0.8)) * PX, Garage.VLAK.size * PX), Color(0, 0, 0, 0.25))
	for v in Garage.lijnen():
		_vlak(_dak, v[0], v[1])
	_vlak(_dak, Garage.HELLING, Color(0.3, 0.31, 0.33))
	_vlak(_dak, Garage.KANTINE, Shitea.GEEL)
	_vlak(_dak, Rect2(Garage.VLAK.position, Vector2(0.45, Garage.VLAK.size.y)), Color.WHITE)
	for r in Garage.VELDEN:
		for x: float in [r.position.x - 0.2, r.end.x - 0.7]:
			_dak.draw_rect(Rect2(Vector2(x, r.get_center().y - 2.5) * PX, Vector2(0.9, 5.0) * PX), Color.WHITE, false, 2.0)
	for l in Garage.hek_lijnen():
		_dak.draw_line(l[0] * PX, l[1] * PX, Color(0.75, 0.77, 0.8), 2.0)
	_dak.draw_rect(Rect2(Garage.VLAK.position * PX, Garage.VLAK.size * PX), Color(0.8, 0.79, 0.76), false, 4.0)
