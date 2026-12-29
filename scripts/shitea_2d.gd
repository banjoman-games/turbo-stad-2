class_name Shitea2D
extends Node2D
## De parkeerplaats van Shitea van bovenaf (één keer getekend) en het logo op het dak.

const PX := Wereld2D.PX

var spel: Spel
var _logo := Node2D.new()             ## het dak boven de weg, met het logo: weg als je eronder rijdt
var _brug := Node2D.new()             ## het dak van de loopbrug: weg als je erop loopt
var _brugvloer := Node2D.new()


func _ready() -> void:
	position = Shitea.MIDDEN * PX
	rotation = Shitea.HOEK
	var dak := Node2D.new()
	dak.z_index = 1
	_logo.z_index = 1
	_logo.draw.connect(func():
		var m := Shitea.HAL.get_center() * PX
		_logo.draw_rect(Rect2(Shitea.ONDER.position * PX, Shitea.ONDER.size * PX), Shitea.GOLF)
		_logo.draw_rect(Rect2(Shitea.HAL.position * PX, Shitea.HAL.size * PX), Shitea.GEEL, false, 8.0)
		_logo.draw_set_transform(m, 0.0, Vector2(1.0, 0.38))
		_logo.draw_circle(Vector2.ZERO, 165.0, Shitea.GEEL)
		_logo.draw_set_transform(Vector2.ZERO)
		_logo.draw_string(ThemeDB.fallback_font, m + Vector2(-160, 28), "SHITEA", HORIZONTAL_ALIGNMENT_CENTER, 320, 78, Shitea.BLAUW))
	add_child(_logo)
	_brugvloer.draw.connect(func():
		_brugvloer.draw_rect(Rect2(Shitea.BRUG.position * PX, Shitea.BRUG.size * PX), Color(0.6, 0.6, 0.58))
		_brugvloer.draw_rect(Rect2(Shitea.BRUG.position * PX, Shitea.BRUG.size * PX), Shitea.BLAUW, false, 2.0)
		_brugvloer.draw_rect(Rect2(Shitea.BRUG.position * PX + Vector2(0, 4), Vector2(3, 22)), Shitea.GEEL))
	add_child(_brugvloer)
	_brug.z_index = 1
	_brug.draw.connect(func():
		_brug.draw_rect(Rect2(Shitea.BRUG.position * PX, Shitea.BRUG.size * PX), Color(0.72, 0.71, 0.68))
		_brug.draw_rect(Rect2(Shitea.BRUG.position * PX, Shitea.BRUG.size * PX), Shitea.BLAUW, false, 2.0))
	add_child(_brug)
	dak.draw.connect(func():
		dak.draw_rect(Rect2((Shitea.ZUIL - Vector2(4.7, 1.3)) * PX, Vector2(94, 26)), Shitea.BLAUW)
		dak.draw_rect(Rect2((Shitea.ZUIL - Vector2(4.7, 1.3)) * PX, Vector2(94, 26)), Shitea.GEEL, false, 3.0)
		for x in Shitea.BOMEN:
			dak.draw_circle(Vector2(x, Shitea.BOOM_Y) * PX, 15.0, Color(0.3, 0.5, 0.18, 0.9))
			dak.draw_circle(Vector2(x - 0.3, Shitea.BOOM_Y - 0.3) * PX, 9.0, Color(0.38, 0.6, 0.22, 0.9))
		var i := 0
		for p in Shitea.masten():
			dak.draw_rect(Rect2(p * PX, Vector2(26, 9)), Shitea.GEEL if i % 2 else Shitea.BLAUW)
			i += 1)
	add_child(dak)
	var garage := Garage2D.new()
	garage.spel = spel
	add_child(garage)


func _process(_dt: float) -> void:
	var p := spel.speler_pos()
	var h := spel.speler.hoogte if spel.te_voet else spel.auto.hoogte
	var hoog := absf(h - Shitea.VLOER - Shitea.BRUG_HOOG) < 1.0
	_logo.visible = not (Shitea.onder(p, h) and not hoog)
	_brugvloer.visible = hoog and (Shitea.op_brug(p, h) or Garage.binnen(p, h))
	_brug.visible = not _brugvloer.visible


func _draw() -> void:
	draw_rect(Rect2(Shitea.OPRIT.position * PX - Vector2(0, 25), Shitea.OPRIT.size * PX + Vector2(0, 25)), Shitea.ASFALT)
	for v in Shitea.vlakken():
		var r: Rect2 = v[0]
		draw_rect(Rect2(r.position * PX, r.size * PX), v[1])
	for m in Shitea.muren():
		if m[1] == 0.0:
			draw_rect(Rect2(m[0].position * PX, m[0].size * PX), Color(0.1, 0.11, 0.14) if m[3] == 1 else Garage.BETON.darkened(0.2))
	for r in Shitea.heggen():
		draw_rect(Rect2(r.position * PX, r.size * PX), Color(0.22, 0.42, 0.18))
