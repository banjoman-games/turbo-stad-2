class_name Boomhut2D
extends Node2D
## De boomhut van bovenaf. Lagen: de grond (stam, werkbank, glijbaan), de vloer van de hut, het dak en de uitkijkpost. Sta je eronder, dan zijn die doorzichtig.

const PX := Wereld2D.PX
const HOUT := Color(0.66, 0.45, 0.25)

var spel: Spel
var _vloer := Node2D.new()
var _dak := Node2D.new()
var _post := Node2D.new()
var _los := Node2D.new()                    ## planken: in wereldmeters
var _stand := -1


func _ready() -> void:
	position = Boomhut.MIDDEN * PX
	_vloer.draw.connect(_teken_vloer)
	_dak.draw.connect(_teken_dak)
	_post.draw.connect(_teken_post)
	_los.draw.connect(_teken_los)
	for n: Node2D in [_vloer, _dak, _post, _los]:
		add_child(n)
	_los.top_level = true


func _process(dt: float) -> void:
	var b := spel.boomhut
	visible = spel.speler_pos().distance_to(Boomhut.MIDDEN) < 130.0
	_los.visible = visible
	if not visible:
		return
	if _stand != b.gebouwd:
		_stand = b.gebouwd
		queue_redraw()
		for n: Node2D in [_vloer, _dak, _post]:
			n.queue_redraw()
	_los.queue_redraw()
	var h := spel.speler.hoogte - Boomhut.VLOER if spel.te_voet and spel.speler_pos().distance_to(Boomhut.MIDDEN) < 12.0 else -9.0
	# Wat boven je hangt ligt over je heen, en is dan doorzichtig.
	for q: Array in [[_vloer, Boomhut.HOOG], [_dak, Boomhut.HOOG + 2.0], [_post, Boomhut.NEST]]:
		var n: Node2D = q[0]
		var onder: bool = h < float(q[1]) - 0.5
		var dichtbij: bool = onder and h > -5.0
		n.z_index = 1 if onder else 0
		n.modulate.a = move_toward(n.modulate.a, 0.3 if dichtbij else 1.0, dt * 4.0)


func _v(op: Node2D, r: Rect2, kleur: Color) -> void:
	op.draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


func _draw() -> void:
	var g := Color(0.33, 0.5, 0.22)
	Voetgangers2D.rondje(self, Vector2(0, 5) * PX, 30.0, Color(0.55, 0.42, 0.26, 0.5))
	for q: Array in [[Vector2(4.6, -5.6), 2.3], [Vector2(1.4, -6.4), 2.4], [Vector2(-2.3, -5.5), 2.2], [Vector2(6.4, -1.6), 2.0]]:
		Voetgangers2D.rondje(self, (q[0] + Vector2(0.4, 0.4)) * PX, q[1] * PX, Color(0, 0, 0, 0.16))
	Voetgangers2D.rondje(self, Vector2(Boomhut.STAM.x, Boomhut.STAM.y) * PX, 9.5, Color(0.36, 0.25, 0.16))
	Voetgangers2D.rondje(self, Vector2(Boomhut.STAM.x, Boomhut.STAM.y) * PX, 6.5, Color(0.5, 0.36, 0.22))
	_v(self, Rect2(Boomhut.WERKBANK - Vector2(0.9, 0.4), Vector2(1.8, 0.8)), HOUT)
	_v(self, Rect2(Boomhut.WERKBANK + Vector2(0.4, -0.1), Vector2(0.35, 0.25)), Color(0.8, 0.2, 0.15))
	if _stand < 3:
		for q: Array in [[Vector2(4.6, -5.6), 2.3], [Vector2(1.4, -6.4), 2.4], [Vector2(-2.3, -5.5), 2.2]]:
			Voetgangers2D.rondje(self, q[0] * PX, q[1] * PX, Color(g, 0.55))
		return
	for i in 26:
		var r := 0.28 * sqrt(float(i))
		Voetgangers2D.rondje(self, (Boomhut.BLADEREN + Vector2.from_angle(i * 2.4) * r) * PX, 3.6, [Color(0.85, 0.5, 0.15), Color(0.75, 0.3, 0.12), Color(0.9, 0.7, 0.2)][i % 3])
	var lijn := PackedVector2Array()
	for i in 41:
		var p := Boomhut.goot(i / 40.0 * Boomhut.kromme().get_baked_length()).origin
		lijn.append(Vector2(p.x, p.z) * PX)
	draw_polyline(lijn, Color(0.85, 0.25, 0.15), 9.5)
	draw_polyline(lijn, Color(0.97, 0.8, 0.2), 7.0)


func _teken_vloer() -> void:
	if _stand < 1:
		return
	_v(_vloer, Rect2(Boomhut.DEK.position + Vector2(0.4, 0.4), Boomhut.DEK.size), Color(0, 0, 0, 0.2))
	for i in 16:
		_v(_vloer, Rect2(Boomhut.DEK.position + Vector2(0, i * 0.4), Vector2(Boomhut.DEK.size.x, 0.37)), HOUT.lightened(0.07 * (i % 3)))
	Voetgangers2D.rondje(_vloer, Vector2(Boomhut.STAM.x, Boomhut.STAM.y) * PX, 7.0, Color(0.36, 0.25, 0.16))
	for r in Boomhut.hekken():
		_v(_vloer, r, HOUT.darkened(0.45))
	for i in 3:                                        # de touwladder
		_v(_vloer, Rect2(Boomhut.LADDER + Vector2(-0.42, 0.02 + i * 0.28), Vector2(0.84, 0.14)), Color(0.9, 0.8, 0.55))
	if _stand > 3:                                     # lampjes langs het hek
		for i in 12:
			Voetgangers2D.rondje(_vloer, Vector2(-3.3 + i * 0.44, 3.35) * PX, 1.5, [Color(1, 0.35, 0.3), Color(1, 0.85, 0.3), Color(0.4, 0.9, 0.45), Color(0.4, 0.7, 1.0)][i % 4])
	if _stand < 2:
		return
	_v(_vloer, Rect2(-1.7, -1.45, 1.6, 1.5), Color(0.75, 0.2, 0.2))
	_v(_vloer, Rect2(-1.45, -1.2, 1.1, 1.0), Color(0.95, 0.8, 0.3))
	_v(_vloer, Rect2(-0.25, -2.5, 0.7, 0.6), HOUT.darkened(0.4))
	for i in 7:
		_v(_vloer, Rect2(Boomhut.HANGMAT + Vector2(-0.38, -1.1 + i * 0.32), Vector2(0.76, 0.32)), Color(0.95, 0.5, 0.15) if i % 2 == 0 else Color(0.95, 0.9, 0.8))
	for r in Boomhut.muren():
		_v(_vloer, r, HOUT.darkened(0.55))


func _teken_dak() -> void:
	if _stand < 2:
		return
	var h := Boomhut.HUT.grow(0.3)
	for i in 6:
		var x := h.position.x + i * h.size.x / 6.0
		_v(_dak, Rect2(x, h.position.y, h.size.x / 6.0, h.size.y), Color(0.62, 0.22, 0.14).lightened(0.1 * absf(i - 2.5) if i < 3 else 0.0))
	_v(_dak, Rect2(h.get_center().x - 0.08, h.position.y, 0.16, h.size.y), Color(0.4, 0.14, 0.1))


func _teken_post() -> void:
	if _stand < 4:
		return
	for i in 6:
		_v(_post, Rect2(Boomhut.NEST_DEK.position + Vector2(0, i * 0.417), Vector2(Boomhut.NEST_DEK.size.x, 0.38)), HOUT.lightened(0.12 + 0.06 * (i % 2)))
	for r in Boomhut.nest_hekken():
		_v(_post, r, HOUT.darkened(0.45))
	_v(_post, Rect2(Boomhut.NEST_LADDER + Vector2(-0.42, -0.05), Vector2(0.84, 0.16)), Color(0.9, 0.8, 0.55))
	_post.draw_line((Boomhut.KIJKER + Vector2(-0.3, 0.2)) * PX, (Boomhut.KIJKER + Vector2(-0.3, -0.6)) * PX, Color(0.8, 0.6, 0.2), 2.2)
	_post.draw_colored_polygon(PackedVector2Array([Vector2(33, -32), Vector2(46, -28), Vector2(33, -24)]), Color(0.9, 0.2, 0.2))


func _teken_los() -> void:
	var b := spel.boomhut
	var t := Time.get_ticks_msec() * 0.004
	for q in b.planken:
		var p := Vector2(q.x, q.y) * PX
		Voetgangers2D.rondje(_los, p, 10.0 + 2.0 * sin(t), Color(1.0, 0.9, 0.3, 0.35))
		_los.draw_line(p - Vector2(9, 3), p + Vector2(9, 3), HOUT.darkened(0.2), 3.2)
		_los.draw_line(p - Vector2(8, -2), p + Vector2(8, -2), HOUT.lightened(0.2), 2.8)
	var sp := spel.speler
	if b.in_hand > 0 and b.doet == Boomhut.Doet.NIETS and spel.te_voet and sp.klimt == null and not spel.reist():
		var n := sp.vooruit()
		_los.draw_line(sp.pos * PX + n * 5.5 - n.orthogonal() * 9.0, sp.pos * PX + n * 5.5 + n.orthogonal() * 9.0, HOUT, 3.0)
	if b.doet == Boomhut.Doet.TIMMER:
		var w := Boomhut.plek(Boomhut.WERKBANK) * PX
		_los.draw_line(w, w + Vector2.from_angle(-PI * 0.5 + b.naald) * 8.0, Color(0.3, 0.3, 0.35), 2.5)
	if b.glijdt():
		Voetgangers2D.teken(_los, sp, sp.pos * PX, sp.hoek + PI, true, Vector2(0.8, 1.0))
