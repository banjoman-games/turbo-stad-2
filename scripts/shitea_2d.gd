class_name Shitea2D
extends Node2D
## De parkeerplaats van Shitea van bovenaf (één keer getekend) en het logo op het dak.

const PX := Wereld2D.PX

var spel: Spel


func _ready() -> void:
	position = Shitea.MIDDEN * PX
	rotation = Shitea.HOEK
	var dak := Node2D.new()
	dak.z_index = 1
	dak.draw.connect(func():
		var m := Shitea.HAL.get_center() * PX
		dak.draw_rect(Rect2(Shitea.HAL.position * PX, Shitea.HAL.size * PX), Shitea.GEEL, false, 8.0)
		dak.draw_rect(Rect2((Shitea.ZUIL - Vector2(4.7, 1.3)) * PX, Vector2(94, 26)), Shitea.BLAUW)
		dak.draw_rect(Rect2((Shitea.ZUIL - Vector2(4.7, 1.3)) * PX, Vector2(94, 26)), Shitea.GEEL, false, 3.0)
		dak.draw_set_transform(m, 0.0, Vector2(1.0, 0.38))
		dak.draw_circle(Vector2.ZERO, 165.0, Shitea.GEEL)
		dak.draw_set_transform(Vector2.ZERO)
		dak.draw_string(ThemeDB.fallback_font, m + Vector2(-160, 28), "SHITEA", HORIZONTAL_ALIGNMENT_CENTER, 320, 78, Shitea.BLAUW)
		var i := 0
		for p in Shitea.masten():
			dak.draw_rect(Rect2(p * PX, Vector2(26, 9)), Shitea.GEEL if i % 2 else Shitea.BLAUW)
			i += 1)
	add_child(dak)
	var garage := Garage2D.new()
	garage.spel = spel
	add_child(garage)


func _draw() -> void:
	draw_rect(Rect2(Shitea.OPRIT.position * PX - Vector2(0, 25), Shitea.OPRIT.size * PX + Vector2(0, 25)), Shitea.ASFALT)
	for v in Shitea.vlakken():
		var r: Rect2 = v[0]
		draw_rect(Rect2(r.position * PX, r.size * PX), v[1])
