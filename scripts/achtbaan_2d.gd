class_name Achtbaan2D
extends Node2D
## De Maagomkeerder van bovenaf. Het station is de vloer, de baan ligt overal overheen (z_index); hoe hoger de baan,
## hoe verder zijn schaduw ernaast ligt.

const PX := Wereld2D.PX

var spel: Spel
var _schaduw := Node2D.new()
var _baan := Node2D.new()
var _trein := Node2D.new()
var _dak := Node2D.new()


func _ready() -> void:
	_schaduw.draw.connect(_teken_schaduw)
	_baan.draw.connect(_teken_baan)
	_trein.draw.connect(_teken_trein)
	_dak.draw.connect(_teken_dak)
	_schaduw.z_index = 1
	for n: Node2D in [_baan, _trein, _dak]:
		n.z_index = 2
	for n: Node2D in [_schaduw, _baan, _trein, _dak]:
		add_child(n)


func _process(_dt: float) -> void:
	var p := spel.speler_pos()
	var dichtbij := p.distance_to(Vector2(1140, 380)) < 330.0
	_schaduw.visible = dichtbij
	_baan.visible = dichtbij
	_trein.visible = dichtbij
	_dak.visible = dichtbij
	if dichtbij:
		_trein.queue_redraw()
		var onder := not spel.achtrit.mee and Rect2(-13, -3, 26, 10).has_point(Achtbaan.eigen(p))
		_dak.modulate.a = 0.15 if onder or spel.achtrit.mee and not spel.achtrit.rijdt else 1.0


func _vlak(op: Node2D, r: Rect2, kleur: Color) -> void:
	op.draw_rect(Rect2(Achtbaan.plek(r.position) * PX, r.size * PX), kleur)


func _tekst(op: Node2D, p: Vector2, tekst: String, groot: int, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	var q := Achtbaan.plek(p) * PX - Vector2(f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot).x * 0.5, -groot * 0.35)
	op.draw_string_outline(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 5, Color(0.15, 0.05, 0.22))
	op.draw_string(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, kleur)


func _draw() -> void:
	_vlak(self, Achtbaan.PAD, Achtbaan.TEGELS)
	for v in Achtbaan.vlakken():
		_vlak(self, v[0], v[1])
	_vlak(self, Achtbaan.HELLING, Achtbaan.HOUT.lightened(0.15))
	var p := Achtbaan.PERRON
	for i in int(p.size.x):
		_vlak(self, Rect2(p.position.x + i, p.position.y, 0.95, p.size.y), Achtbaan.HOUT.darkened(0.08 * (i % 3)))
	_vlak(self, Rect2(p.position.x, p.end.y - 0.45, p.size.x, 0.2), Achtbaan.GEEL)
	_vlak(self, Rect2(Achtbaan.IN - Vector2(0.7, 0.6), Vector2(1.4, 1.2)), Achtbaan.GEEL)
	for m: Array in Achtbaan.muren():
		_vlak(self, m[0], Achtbaan.PAARS)
	_vlak(self, Rect2(-0.95, -1.7, 0.7, 0.6), Color(1.0, 0.15, 0.1))
	_vlak(self, Achtbaan.FOTOHOK, Achtbaan.WIT)
	_tekst(self, Achtbaan.FOTOHOK.get_center(), "FOTO'S", 18, Achtbaan.GEEL)
	_tekst(self, Vector2(Achtbaan.PAD.get_center().x, -13.0), "DE MAAGOMKEERDER", 24, Achtbaan.GEEL)


static func _p(t: Transform3D, kant := 0.0) -> Vector2:
	var q := t * Vector3(0, 0, kant)
	return Vector2(q.x, q.z) * PX


func _teken_schaduw() -> void:
	var lijn := PackedVector2Array()
	var n := roundi(Achtbaan.lengte / 3.0)
	for i in n + 1:
		var t := Achtbaan.stand(Achtbaan.lengte * i / n)
		var hoog := maxf(0.0, t.origin.y - maxf(0.0, spel.terrein.bereken(t.origin.x, t.origin.z)))
		lijn.append(_p(t) + Vector2(1, 1) * minf(hoog, 40.0) * 2.5)
	_schaduw.draw_polyline(lijn, Color(0, 0, 0, 0.22), 12.0)
	for p: Array in spel.gebouwen.achtbaan.palen:
		_schaduw.draw_rect(Rect2(p[0] * PX - Vector2(4, 4), Vector2(8, 8)), Achtbaan.WIT)


func _teken_baan() -> void:
	var n := roundi(Achtbaan.lengte / 1.5)
	var balken := PackedVector2Array()
	var rails: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	for i in n + 1:
		var t := Achtbaan.stand(Achtbaan.lengte * i / n)
		balken.append_array([_p(t, -0.8), _p(t, 0.8)])
		for k in 3:
			rails[k].append(_p(t, (k - 1) * 0.6))
	_baan.draw_multiline(balken, Achtbaan.ROOD.darkened(0.25), 2.5)
	_baan.draw_polyline(rails[1], Achtbaan.ROOD, 4.0)
	_baan.draw_polyline(rails[0], Achtbaan.GEEL, 2.0)
	_baan.draw_polyline(rails[2], Achtbaan.GEEL, 2.0)


func _teken_trein() -> void:
	var r := spel.achtrit
	for i in range(Achtbaan.WAGENS - 1, -1, -1):
		var t := r.wagen(i)
		var voor := Vector2(t.basis.x.x, t.basis.x.z)
		_trein.draw_set_transform(Vector2(t.origin.x, t.origin.z) * PX, voor.angle(), Vector2(maxf(0.35, voor.length()), 1.0))
		var kleur := Achtbaan.PAARS if i % 2 else Achtbaan.ROOD
		_trein.draw_rect(Rect2(-13, -8, 26, 16), kleur.darkened(0.3))
		_trein.draw_rect(Rect2(-12, -7, 24, 14), kleur)
		if i == 0:
			_trein.draw_rect(Rect2(12, -7, 8, 14), kleur)
			for kant: float in [-4.0, 4.0]:
				_trein.draw_circle(Vector2(15, kant), 2.4, Color.WHITE)
				_trein.draw_circle(Vector2(16, kant), 1.1, Color.BLACK)
		for kant: int in [-1, 1]:
			var q := Vector2(-3.5, kant * 4.0)
			_trein.draw_rect(Rect2(q - Vector2(4, 3), Vector2(8, 6)), Color(0.16, 0.16, 0.2))
			if i == Achtbaan.WAGENS - 1 and kant == -1:
				if r.mee:
					_wie(q, spel.speler.huid, spel.speler.haar, spel.speler.shirt, r.gilt())
				continue
			var nr := i * 2 + (kant + 1) / 2
			_wie(q, Achtbaan3D.HUID[nr % 4], Color(0.25, 0.16, 0.1), Voetganger.SHIRTS[(nr * 3 + 1) % Voetganger.SHIRTS.size()], r.gilt())
	_trein.draw_set_transform(Vector2.ZERO)


func _wie(p: Vector2, huid: Color, haar: Color, shirt: Color, gilt: bool) -> void:
	_trein.draw_rect(Rect2(p - Vector2(1.4, 2.8), Vector2(2.8, 5.6)), shirt)
	for kant: float in [-2.6, 2.6]:
		_trein.draw_line(p + Vector2(0, kant), p + Vector2(1.5 if gilt else 5.0, kant * (1.5 if gilt else 0.9)), huid, 1.3)
	_trein.draw_circle(p, 1.9, huid)
	_trein.draw_circle(p - Vector2(0.5, 0), 1.7, haar)


func _teken_dak() -> void:
	for i in 12:
		_vlak(_dak, Rect2(-13.0 + i * 2.0, -2.6, 2.0, 8.6), Achtbaan.ROOD if i % 2 else Achtbaan.WIT)
	_tekst(_dak, Vector2(-1, 1.7), "INSTAPPEN", 30, Achtbaan.GEEL)
