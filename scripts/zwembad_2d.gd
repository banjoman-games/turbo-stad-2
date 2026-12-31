class_name Zwembad2D
extends Node2D
## Zwembad Lekker Nat van bovenaf. De tegels, baden en gebouwtjes worden één keer getekend; glijbanen, planken, parasols
## en wie er glijdt liggen in `_boven`, over de mensen heen.

const PX := Wereld2D.PX

var spel: Spel
var _golf := Node2D.new()
var _boven := Node2D.new()
var _spetters := 0
var _spat := 9.0


func _ready() -> void:
	position = Zwembad.MIDDEN * PX
	rotation = Zwembad.HOEK
	_golf.draw.connect(_teken_golf)
	add_child(_golf)
	_boven.z_index = 1
	_boven.draw.connect(_teken_boven)
	add_child(_boven)


func _process(dt: float) -> void:
	var dichtbij := spel.speler_pos().distance_to(Zwembad.MIDDEN) < 130.0
	_golf.visible = dichtbij
	_boven.visible = dichtbij
	_spat += dt
	if _spetters != spel.zwempret.spetters:
		_spetters = spel.zwempret.spetters
		_spat = 0.0
	if dichtbij:
		_golf.queue_redraw()
		_boven.queue_redraw()


func _vlak(op: Node2D, r: Rect2, kleur: Color) -> void:
	op.draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


func _tekst(op: Node2D, p: Vector2, tekst: String, groot: int, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	var q := p * PX - Vector2(f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot).x * 0.5, -groot * 0.35)
	op.draw_string_outline(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 5, Color(0.03, 0.15, 0.35))
	op.draw_string(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, kleur)


func _draw() -> void:
	_vlak(self, Zwembad.PAD, Zwembad.TEGEL)
	_vlak(self, Zwembad.TERREIN, Zwembad.TEGEL)
	for v in Zwembad.vlakken():
		if v[2] > 0:
			_vlak(self, v[0], v[1])
	for b: Array in Zwembad.BADEN:
		_vlak(self, b[0], Color(0.45, 0.85, 0.97).lerp(Color(0.05, 0.4, 0.75), clampf(b[1] / 4.0, 0.0, 1.0)))
	for i in 21:
		_vlak(self, Rect2(-0.12, -11.8 + i * 0.76, 0.24, 0.5), Zwembad.ROOD if i % 2 else Zwembad.WIT)
	for h in Zwembad.hek():
		_vlak(self, h, Zwembad.WIT)
	for x: float in [6.0, 8.0, 10.0]:
		_vlak(self, Rect2(x - 0.15, Zwembad.TERREIN.position.y, 0.3, 0.3), Zwembad.ROOD)
	_vlak(self, Zwembad.KLEEDHOK.grow(0.5), Zwembad.BLAUW)
	_tekst(self, Zwembad.KLEEDHOK.get_center(), "KLEEDHOKJES", 20, Zwembad.WIT)
	var k := Zwembad.KRAAM
	for i in 8:
		_vlak(self, Rect2(k.position.x + i, k.position.y, 1.0, k.size.y + 0.7), Zwembad.ORANJE if i % 2 else Zwembad.WIT)
	_tekst(self, k.get_center(), "PATAT", 20, Zwembad.GEEL)
	_vlak(self, Rect2(Zwembad.BANK - Vector2(0.3, 1.0), Vector2(0.6, 2.0)), Color(0.6, 0.4, 0.22))
	for i in Zwembad.BEDDEN.size():
		_vlak(self, Rect2(Zwembad.BEDDEN[i] - Vector2(0.4, 1.0), Vector2(0.8, 2.0)), Zwembad.WIT)
		_vlak(self, Rect2(Zwembad.BEDDEN[i] - Vector2(0.33, 0.6), Vector2(0.66, 1.5)), Zwembad.KLEUREN[i % 3])
	_vlak(self, Rect2(Zwembad.STOEL - Vector2(0.6, 0.6), Vector2(1.2, 1.2)), Zwembad.ROOD)
	var o := Zwembad.OLIFANT
	_vlak(self, o, Color(0.55, 0.65, 0.8))
	_vlak(self, Rect2(19.2, o.position.y - 0.9, 0.5, o.size.y + 1.8), Color(0.65, 0.75, 0.88))


## Lichtvlekjes op het water, en de kringen van een plons.
func _teken_golf() -> void:
	var t := Time.get_ticks_msec() * 0.001
	for b: Array in Zwembad.BADEN:
		var r: Rect2 = b[0]
		for i in int(r.get_area() / 9.0):
			var p := r.position + Vector2(fposmod(i * 3.7 + sin(t * 0.6 + i) * 0.5, r.size.x - 1.4), fposmod(i * 2.3 + i * i * 0.13, r.size.y - 0.3))
			_golf.draw_line(p * PX, (p + Vector2(0.7 + 0.5 * sin(t + i * 1.7), 0.0)) * PX, Color(1, 1, 1, 0.28), 1.2)
	if _spat < 1.2:
		var z := spel.zwempret
		var p := Zwembad.eigen(Vector2(z.spetter.x, z.spetter.y)) * PX
		for i in 3:
			_golf.draw_arc(p, 4.0 + (_spat * 26.0 + i * 6.0) * (0.4 + z.spetter_hard), 0.0, TAU, 24, Color(1, 1, 1, 0.8 * (1.0 - _spat / 1.2)), 2.0)


func _teken_boven() -> void:
	var z := spel.zwempret
	for b in 3:
		var lang := Zwembad.lang(b)
		var n := ceili(lang / 1.2)
		var breed := Zwembad.BREED[b] * 2.0 * PX
		var vorig := Vector2.INF
		for i in n + 1:
			var q := Zwembad.kromme(b).sample_baked(lang * i / n, true)
			var p := Vector2(q.x, q.z) * PX
			if vorig != Vector2.INF:
				var kleur: Color = Zwembad.KLEUREN[b] if (i / 4) % 2 else Zwembad.KLEUREN[b].lightened(0.4)
				_boven.draw_line(vorig, p + (p - vorig) * 0.15, kleur, breed)
				_boven.draw_line(vorig, p + (p - vorig) * 0.15, Color(0.65, 0.92, 1.0), breed * 0.45)
			vorig = p
	for i in Zwembad.EENDEN:
		if z.eenden[i]:
			var e := Zwembad.eendje(i)
			var p := Zwembad.in_goot(0, e.x, e.y).origin
			_boven.draw_circle(Vector2(p.x, p.z) * PX, 2.6, Color(1.0, 0.8, 0.1))
			_boven.draw_circle(Vector2(p.x + 0.2, p.z) * PX, 1.2, Color(0.95, 0.4, 0.1))
	_teken_hoog()
	for i in Zwembad.BEDDEN.size():
		if i % 2 == 0:
			_parasol(Zwembad.BEDDEN[i] + Vector2(1.2, -0.6), Zwembad.KLEUREN[(i / 2) % 3])
	for p in Zwembad.PALMEN:
		for k in 7:
			_boven.draw_line(p * PX, (p + Vector2.from_angle(k * TAU / 7.0) * 2.2) * PX, Color(0.2, 0.55 + 0.06 * (k % 2), 0.22), 5.0)
		_boven.draw_circle(p * PX, 3.0, Color(0.45, 0.32, 0.18))
	_vlak(_boven, Rect2(1.8, Zwembad.TERREIN.position.y - 0.2, 12.4, 0.9), Zwembad.BLAUW)
	_tekst(_boven, Vector2(8, Zwembad.TERREIN.position.y + 0.25), "LEKKER NAT", 11, Zwembad.GEEL)
	if z.rit == Zwempret.Rit.GLIJ:
		var t := Zwembad.in_goot(z.baan, z.s, z.kant)
		var p := Vector2(t.origin.x, t.origin.z) * PX
		if z.baan == Zwembad.Baan.WILD:
			_boven.draw_circle(p, 6.5, Zwembad.GEEL)
			_boven.draw_circle(p, 3.0, Color(0.3, 0.6, 0.75))
		_poppetje(p, spel.speler.hoek - Zwembad.HOEK)
	elif z.rit == Zwempret.Rit.BANK:
		_poppetje(Zwembad.BANK * PX, 0.0)


## Trap, toren en duikplanken. Staat de speler erop, dan staat hij er ook op getekend.
func _teken_hoog() -> void:
	var t := Zwembad.TRAP
	for i in 20:
		_vlak(_boven, Rect2(t.position.x, t.position.y + i, t.size.x, 0.9), Color(0.72, 0.5, 0.3).lightened(0.1 * (i % 2)))
	_vlak(_boven, Zwembad.TOREN, Color(0.72, 0.5, 0.3))
	_boven.draw_rect(Rect2(Zwembad.TOREN.position * PX, Zwembad.TOREN.size * PX), Zwembad.ORANJE, false, 3.0)
	for i in 2:
		var p: Array = Zwembad.PLANKEN[i]
		_vlak(_boven, Rect2(p[1].position + Vector2(0.4, 0.4), p[1].size), Color(0, 0, 0, 0.2))
		_vlak(_boven, p[0], Zwembad.WIT)
		_vlak(_boven, p[1], Zwembad.RAND if i == 0 else Zwembad.WIT)
		_vlak(_boven, Rect2(p[1].end.x - 0.4, p[1].position.y, 0.4, p[1].size.y), Zwembad.ROOD)
		_vlak(_boven, Rect2(p[0].position.x - 0.3, p[0].get_center().y - 0.45, 0.3, 0.9), Color(0.6, 0.63, 0.7))
		_tekst(_boven, p[0].get_center(), "%d m" % p[2], 13, Zwembad.GEEL)
	var s := spel.speler
	if spel.te_voet and not spel.reist() and not s.duikt and s.hoogte > Zwembad.VLOER + 0.8:
		_poppetje(Zwembad.eigen(s.pos) * PX, s.hoek - Zwembad.HOEK)


func _poppetje(p: Vector2, hoek: float) -> void:
	Voetgangers2D.teken(_boven, spel.speler, p, hoek)


func _parasol(p: Vector2, kleur: Color) -> void:
	_vlak(_boven, Rect2(p - Vector2(1.2, 1.2), Vector2(2.4, 2.4)), kleur)
	_vlak(_boven, Rect2(p - Vector2(0.75, 0.75), Vector2(1.5, 1.5)), Zwembad.WIT)
	_vlak(_boven, Rect2(p - Vector2(0.3, 0.3), Vector2(0.6, 0.6)), kleur)
