class_name Kermis2D
extends Node2D
## De kermis van bovenaf. De grond en de kramen worden één keer getekend, het rad en de botsauto's elk beeldje.

const PX := Wereld2D.PX

var spel: Spel
var _beweegt := Node2D.new()          ## de botsauto's
var _boven := Node2D.new()            ## het rad, de zeilen en de poort: over de mensen heen


func _ready() -> void:
	position = Kermis.MIDDEN * PX
	rotation = Kermis.HOEK
	_beweegt.draw.connect(_teken_autos)
	add_child(_beweegt)
	_boven.z_index = 1
	_boven.draw.connect(_teken_boven)
	add_child(_boven)


func _process(_dt: float) -> void:
	var dichtbij := spel.speler_pos().distance_to(Kermis.MIDDEN) < 130.0
	_beweegt.visible = dichtbij
	_boven.visible = dichtbij
	if dichtbij:
		_beweegt.queue_redraw()
		_boven.queue_redraw()


func _vlak(op: Node2D, r: Rect2, kleur: Color) -> void:
	op.draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


func _draw() -> void:
	_vlak(self, Kermis.PAD, Kermis.TEGELS)
	for v in Kermis.vlakken():
		_vlak(self, v[0], v[1])
	_vlak(self, Kermis.BAAN.grow(0.4), Kermis.GEEL)
	_vlak(self, Kermis.BAAN, Kermis.BAANVLOER)
	for v in Kermis.voeten():
		_vlak(self, Rect2(v - Vector2(0.8, 0.8), Vector2(1.6, 1.6)), Color(0.55, 0.56, 0.58))
	draw_rect(Rect2(Kermis.SHOW_HEK.position * PX, Kermis.SHOW_HEK.size * PX), Color(0.86, 0.88, 0.92), false, 2.0)
	_vlak(self, Rect2(Kermis.SHOW.x - 9.0, -10.2, 18.0, 0.8), Color(0.4, 0.12, 0.62))
	_naam("SHOW TIME", Kermis.SHOW + Vector2(0, -9.8), 18, Color(0.5, 0.1, 0.25))
	_naam("BOTSAUTO'S", Vector2(17, -2.4), 16, Color(0.5, 0.1, 0.25))
	_naam("REUZENRAD", Vector2(-14, -4.0), 16, Color(0.5, 0.1, 0.25))


func _naam(tekst: String, p: Vector2, grootte: int, kleur: Color) -> void:
	draw_string(ThemeDB.fallback_font, p * PX + Vector2(-100, 0), tekst, HORIZONTAL_ALIGNMENT_CENTER, 200, grootte, kleur)


func _teken_autos() -> void:
	var s := spel.attracties
	for i in s.autos.size():
		var a := s.autos[i]
		_beweegt.draw_set_transform(a.pos * PX, a.hoek)
		_beweegt.draw_rect(Rect2(-9.5, -7, 19, 14), Color(0.15, 0.15, 0.17))
		_beweegt.draw_rect(Rect2(-8, -5.5, 16, 11), Kermis.KLEUREN[i])
		_beweegt.draw_rect(Rect2(-5, -4, 7, 8), Color(0.15, 0.15, 0.17))
		if i > 0 or s.rit == Attracties.Rit.BOTS:
			_hoofd(_beweegt, Vector2(-1.5, 0), spel.speler.shirt if i == 0 else Voetganger.SHIRTS[(i * 5 + 1) % Voetganger.SHIRTS.size()], spel.speler.haar if i == 0 else Color(0.25, 0.18, 0.12))
	_beweegt.draw_set_transform(Vector2.ZERO)


func _hoofd(op: Node2D, p: Vector2, shirt: Color, haar: Color) -> void:
	op.draw_rect(Rect2(p - Vector2(1.5, 3.4), Vector2(3, 6.8)), shirt)
	op.draw_circle(p, 2.0, haar)


func _teken_boven() -> void:
	var s := spel.attracties
	# Het rad zie je van boven op zijn kant: hoe hoger een bakje, hoe groter. De onderste eerst.
	var m := Kermis.RAD * PX
	var volgorde := range(Kermis.BAKJES)
	volgorde.sort_custom(func(a, b): return Kermis.bakje(s.bakje_hoek(a)).z < Kermis.bakje(s.bakje_hoek(b)).z)
	for y: float in [-11.0, 11.0]:
		_boven.draw_line(m + Vector2(-140, y), m + Vector2(140, y), Kermis.WIT, 2.5)
	for i: int in volgorde:
		var b := Kermis.bakje(s.bakje_hoek(i))
		var k := 1.0 + b.z * 0.016
		var van_mij := s.rit == Attracties.Rit.RAD and s.bakje == i
		_boven.draw_set_transform(Vector2(b.x, b.y) * PX, 0.0, Vector2.ONE * k)
		_boven.draw_line(Vector2(0, -11 / k), Vector2(0, 11 / k), Color(0.86, 0.88, 0.92), 2.0)
		_boven.draw_rect(Rect2(-9, -7.5, 18, 15), Kermis.KLEUREN[i % Kermis.KLEUREN.size()])
		if van_mij:                                # jouw bakje is open: je ziet jezelf zitten
			_boven.draw_rect(Rect2(-7, -5.5, 14, 11), Color(0.2, 0.2, 0.22))
			_hoofd(_boven, Vector2.ZERO, spel.speler.shirt, spel.speler.haar)
			_boven.draw_rect(Rect2(-10, -8.5, 20, 17), Color.WHITE, false, 1.5)
	_boven.draw_set_transform(Vector2.ZERO)
	_boven.draw_rect(Rect2(m - Vector2(7, 19), Vector2(14, 38)), Kermis.GEEL)
	for q: Array in [[Kermis.SCHIET, Kermis.ROOD, 1.0], [Kermis.SPIN, Kermis.ROZE, -1.0]]:
		var r: Rect2 = q[0]
		for i in roundi(r.size.y):
			_vlak(_boven, Rect2(r.position.x + (0.0 if q[2] > 0.0 else -1.1), r.position.y + i, r.size.x + 1.1, 1.0), q[1] if i % 2 else Kermis.WIT)
	for t: Array in [["EENDJES", Kermis.SCHIET], ["SPIN", Kermis.SPIN]]:
		var c: Vector2 = t[1].get_center() * PX
		_boven.draw_set_transform(c, -PI * 0.5)
		_boven.draw_string_outline(ThemeDB.fallback_font, Vector2(-60, 6), t[0], HORIZONTAL_ALIGNMENT_CENTER, 120, 16, 5, Color(0.3, 0.05, 0.1))
		_boven.draw_string(ThemeDB.fallback_font, Vector2(-60, 6), t[0], HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Kermis.GEEL)
	_boven.draw_set_transform(Vector2.ZERO)
	_teken_spookhuis()
	_teken_show()
	for t in Kermis.TAFELS:                        # parasols
		_vlak(_boven, Rect2(t - Vector2(1.2, 1.2), Vector2(2.4, 2.4)), Kermis.ROOD)
		_vlak(_boven, Rect2(t - Vector2(0.75, 0.75), Vector2(1.5, 1.5)), Kermis.GEEL)
	_vlak(_boven, Rect2(-5.7, Kermis.POORT - 0.5, 11.4, 1.0), Color(0.55, 0.1, 0.3))
	_boven.draw_string(ThemeDB.fallback_font, Vector2(-57, Kermis.POORT * PX + 5), "KERMIS", HORIZONTAL_ALIGNMENT_CENTER, 114, 13, Kermis.GEEL)


func _teken_spookhuis() -> void:
	var r := Kermis.SPOOK
	_vlak(_boven, r, Color(0.3, 0.17, 0.38))
	for i in 4:
		_vlak(_boven, r.grow_individual(-i * 0.5, -i * 1.0, -i * 0.5, -i * 1.0), Color(0.16, 0.11, 0.22).lightened(i * 0.05))
	for y: float in [r.position.y + 0.9, r.end.y - 0.9]:
		_vlak(_boven, Rect2(r.position.x - 0.4, y - 1.1, 2.2, 2.2), Color(0.24, 0.13, 0.32))
	for y: float in [Kermis.SPOOK_IN.y, Kermis.SPOOK_UIT.y]:
		_vlak(_boven, Rect2(r.position.x - 0.3, y - 1.1, 0.5, 2.2), Color.BLACK)
	_vlak(_boven, Rect2(r.position.x - 2.2, Kermis.SPOOK_IN.y - 0.6, 1.8, 1.2), Color(0.45, 0.15, 0.6))
	var c := r.get_center() * PX
	_boven.draw_string_outline(ThemeDB.fallback_font, c + Vector2(-60, 24), "SPOOKHUIS", HORIZONTAL_ALIGNMENT_CENTER, 130, 18, 5, Color(0.1, 0.02, 0.15))
	_boven.draw_string(ThemeDB.fallback_font, c + Vector2(-60, 24), "SPOOKHUIS", HORIZONTAL_ALIGNMENT_CENTER, 130, 18, Color(0.6, 1.0, 0.4))
	var q := c + Vector2(4, -10 + sin(Time.get_ticks_msec() * 0.0013) * 4.0)
	_boven.draw_circle(q, 10.0, Color(0.93, 0.95, 1.0))
	for x: float in [-3.5, 3.5]:
		_boven.draw_circle(q + Vector2(x, 2), 2.0, Color.BLACK)


## De Show Time van bovenaf: de schijf schuift heen en weer, wordt groter als hij hoog is en plat als hij schuin hangt.
func _teken_show() -> void:
	var s := spel.attracties
	var as_ := Kermis.SHOW * PX
	var hoek := s.slinger()
	for z: float in [-52.0, 52.0]:
		_boven.draw_line(as_ + Vector2(-68, z * 1.1), as_ + Vector2(68, z * 1.1), Color(0.4, 0.12, 0.62), 7.0)
	var stoelen := []
	for i in Kermis.STOELEN:
		var t := Kermis.stoel(hoek, s.schijf(), i)
		stoelen.append([t.origin, i])
	stoelen.sort_custom(func(a, b): return a[0].y < b[0].y)
	var m := as_ + Vector2(sin(hoek) * Kermis.SHOW_ARM * PX, 0)
	var arm := func(): _boven.draw_line(as_, m, Kermis.WIT, 9.0)
	if absf(hoek) < PI * 0.5:                      # de arm hangt boven de schijf
		_teken_stoelen(stoelen, m)
		arm.call()
	else:
		arm.call()
		_teken_stoelen(stoelen, m)
	_boven.draw_line(as_ + Vector2(0, -56), as_ + Vector2(0, 56), Color(0.86, 0.88, 0.92), 6.0)
	_boven.draw_rect(Rect2(as_ - Vector2(9, 9), Vector2(18, 18)), Color(0.4, 0.12, 0.62))


func _teken_stoelen(stoelen: Array, m: Vector2) -> void:
	var s := spel.attracties
	for q: Array in stoelen:
		var p := Vector2(q[0].x, q[0].z) * PX
		var k: float = 1.0 + q[0].y * 0.02
		var i: int = q[1]
		_boven.draw_line(m, p, Kermis.KLEUREN[i / 4], 3.0)
		_boven.draw_rect(Rect2(p - Vector2(3.6, 3.6) * k, Vector2(7.2, 7.2) * k), Kermis.KLEUREN[i / 4])
		var ik := i == s.stoel
		if not ik or s.rit == Attracties.Rit.SHOW:
			_boven.draw_circle(p, 2.6 * k, spel.speler.shirt if ik else Voetganger.SHIRTS[(i * 5) % Voetganger.SHIRTS.size()])
			_boven.draw_circle(p, 1.7 * k, spel.speler.haar if ik else Color(0.25, 0.18, 0.12))
		if ik and s.rit == Attracties.Rit.SHOW:
			_boven.draw_arc(p, 7.0 * k, 0, TAU, 20, Color.WHITE, 1.5)
	_boven.draw_circle(m, 12.0, Kermis.GEEL)
