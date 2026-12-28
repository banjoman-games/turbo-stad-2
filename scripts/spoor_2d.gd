class_name Spoor2D
extends Node2D
## Het viaduct van bovenaf. Sta je eronder, dan ligt het over jou heen (en wordt het doorzichtig);
## sta je erop of vlieg je erboven, dan ligt het onder je.

const PX := Wereld2D.PX

var spel: Spel
var _wagons := []


func start(s: Spel) -> void:
	spel = s
	var s0 := 0.0
	while s0 < spel.spoor.lengte():
		var s1 := minf(s0 + 45.0, spel.spoor.lengte())
		var van := s0
		_stuk(func(n): _teken_stuk(n, van, s1))
		s0 = s1
	for st in spel.spoor.stations:
		_stuk(func(n): _teken_station(n, st))
	for t in spel.spoor.treinen:
		var rij := []
		for k in Spoor.WAGENS:
			var n := Node2D.new()
			n.draw.connect(_teken_wagon.bind(n, k))
			add_child(n)
			rij.append(n)
		_wagons.append(rij)
	_borden()


func _stuk(teken: Callable) -> void:
	var n := Node2D.new()
	n.draw.connect(func(): teken.call(n))
	add_child(n)


func _borden() -> void:
	for st in spel.spoor.stations:
		var l := Label.new()
		l.text = st.naam
		l.add_theme_font_size_override("font_size", 30)
		l.add_theme_color_override("font_outline_color", Spoor3D.BLAUW)
		l.add_theme_constant_override("outline_size", 10)
		add_child(l)
		l.position = spel.spoor.pos(st.s) * PX - l.get_combined_minimum_size() * 0.5 - Vector2(0, 125)


func _process(dt: float) -> void:
	if spel == null:
		return
	var sp := spel.spoor
	var p := spel.speler_pos()
	var h := spel.speler.hoogte if spel.te_voet else spel.auto.hoogte
	var bij := sp.dichtste_s(p)
	var onder := h < sp.hoogte(bij) - 1.5 and spel.trein == null
	z_index = 2 if onder else 0
	var dichtbij := onder and p.distance_to(sp.pos(bij)) < 14.0
	modulate.a = move_toward(modulate.a, 0.45 if dichtbij else 1.0, dt * 3.0)
	for i in sp.treinen.size():
		for k in Spoor.WAGENS:
			var l := sp.treinen[i].lagen[k]
			var n: Node2D = _wagons[i][k]
			n.position = l.pos * PX
			n.rotation = l.hoek
			n.scale.x = l.maat.x / Spoor.WAGEN.x         # een hangende wagon zie je van boven korter


## Eén stuk van de lijn, van s0 tot s1. Losse stukken: wat buiten beeld ligt, slaat Godot over.
func _teken_stuk(n: Node2D, s0: float, s1: float) -> void:
	var sp := spel.spoor
	var lijnen := [PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	var plek := [0.0, -Spoor.SPOOR - 0.72, -Spoor.SPOOR + 0.72, Spoor.SPOOR - 0.72, Spoor.SPOOR + 0.72, -Spoor.HALF, Spoor.HALF]
	for i in 11:
		for j in 7:
			lijnen[j].append(sp.pos(lerpf(s0, s1, i / 10.0), plek[j]) * PX)
	n.draw_polyline(lijnen[0], Spoor3D.BETON, Spoor.HALF * 2.0 * PX)
	var bielzen := PackedVector2Array()
	var s := s0 + 0.75
	while s < s1:
		for y: float in [-Spoor.SPOOR, Spoor.SPOOR]:
			bielzen.append(sp.pos(s, y - 1.2) * PX)
			bielzen.append(sp.pos(s, y + 1.2) * PX)
		s += 1.5
	n.draw_multiline(bielzen, Spoor3D.GRIND, 3.0)
	for j in range(1, 7):
		n.draw_polyline(lijnen[j], Spoor3D.RAIL.lightened(0.2) if j < 5 else Spoor3D.BETON.darkened(0.4), 1.5 if j < 5 else 3.0)


func _teken_station(n: Node2D, st: Spoor.Station) -> void:
	for l in spel.spoor.station_lagen:
		if l.pos.distance_to(spel.spoor.pos(st.s)) < 60.0:
			n.draw_set_transform(l.pos * PX, l.hoek)
			n.draw_rect(Rect2(-l.maat * 0.5 * PX, l.maat * PX), l.kleur)
	n.draw_set_transform(Vector2.ZERO)


func _teken_wagon(n: Node2D, k: int) -> void:
	var l := Spoor.WAGEN.x * PX
	var b := Spoor.WAGEN.y * PX
	n.draw_rect(Rect2(-l * 0.5 + 4, -b * 0.5 + 4, l, b), Color(0, 0, 0, 0.25))
	n.draw_rect(Rect2(-l * 0.5, -b * 0.5, l, b), Spoor3D.GEEL)
	n.draw_rect(Rect2(-l * 0.48, -b * 0.36, l * 0.96, b * 0.72), Color(0.5, 0.52, 0.56))
	for x in 4:
		n.draw_rect(Rect2(-l * 0.4 + x * l * 0.22, -b * 0.2, l * 0.12, b * 0.4), Color(0.38, 0.4, 0.44))
	n.draw_rect(Rect2(-l * 0.5, -b * 0.5, l, b), Spoor3D.BLAUW, false, 2.0)
	if k != 1:
		n.draw_rect(Rect2(l * 0.47 if k == 2 else -l * 0.5, -b * 0.4, l * 0.03, b * 0.8), Color(0.3, 0.45, 0.6))
