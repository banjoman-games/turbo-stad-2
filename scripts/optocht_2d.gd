class_name Optocht2D
extends Node2D
## De grote optocht van bovenaf. Onder de mensen: de wagens en de kaas. Erboven (`boven`): ballonnen, hoedjes, snoep en confetti.

const PX := Wereld2D.PX

var spel: Spel
var boven := Node2D.new()
var _leeg := true
var _beeld := Rect2()                    ## wat je nu ziet (pixels van de wereld)
var _snippers := []                      ## [plek in het beeld (0..1), kleur, toeval]


func _ready() -> void:
	boven.z_index = 1
	boven.draw.connect(_teken_boven)
	add_child(boven)
	var rng := RandomNumberGenerator.new()
	rng.seed = 100
	for i in 60:
		_snippers.append([Vector2(rng.randf(), rng.randf()), Oudjaar.KLEUREN[i % 6], rng.randf()])


func _process(_dt: float) -> void:
	var o := spel.optocht
	var leeg := not o.te_zien() and o.baas == null
	_beeld = get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	if not leeg or not _leeg:
		queue_redraw()
		boven.queue_redraw()
	_leeg = leeg
	if not leeg:                                    # ook in het donker goed te zien
		var donker := Color.WHITE.lerp(Lichten2D.NACHT_KLEUR, spel.klimaat.nacht())
		modulate = Color.WHITE.lerp(Lichten2D._feller(Color.WHITE, donker), 0.6)


## Is deze plek (bijna) in beeld? Wat je niet ziet, tekenen we niet.
func _ziet(p: Vector2, marge := 1.5) -> bool:
	return _beeld.grow(marge * PX).has_point(p * PX)


func _vak(x: float, y: float, b: float, h: float, kleur: Color) -> void:
	draw_rect(Rect2(x * PX, y * PX, b * PX, h * PX), kleur)


func _draw() -> void:
	var o := spel.optocht
	if o.baas:
		draw_set_transform(Knalplein.plek(Optocht.STAAT + Vector2(1.6, -0.9)) * PX)
		_vak(-0.1, -1.3, 0.25, 2.6, Optocht.LETTER.darkened(0.25))
	if not o.te_zien():
		return
	for deel: String in Optocht.WAGENS:
		var w := o.wagen(deel)
		if not _ziet(w[0], 5.0):
			continue
		var half: Vector2 = Optocht.WAGENS[deel]
		draw_set_transform(w[0] * PX + Vector2(5, 6), w[1])
		_vak(-half.x, -half.y, half.x * 2.0, half.y * 2.0, Color(0, 0, 0, 0.25))
		draw_set_transform(w[0] * PX, w[1])
		_vak(-half.x, -half.y, half.x * 2.0, half.y * 2.0, {"taart": Optocht3D.ROZE, "monster": Color(0.15, 0.35, 0.65), "team": Color(0.95, 0.75, 0.1)}[deel])
		_vak(-half.x + 0.2, -half.y + 0.2, half.x * 2.0 - 0.4, half.y * 2.0 - 0.4, {"taart": Optocht3D.PAARS, "monster": Color(0.3, 0.65, 0.85), "team": Color(0.8, 0.15, 0.15)}[deel])
		if deel == "taart":
			for q: Array in [[1.08, Optocht3D.ROZE], [0.8, Optocht3D.ROOM], [0.52, Optocht3D.ROZE]]:
				draw_circle(Vector2(0.2, 0) * PX, q[0] * PX, q[1])
			_vak(2.0, -0.6, 1.4, 1.2, Color(1.0, 0.85, 0.15))
			_vak(2.8, -0.4, 0.8, 0.8, Color(1.0, 0.9, 0.3))
			_vak(3.5, -0.22, 0.4, 0.44, Color(1.0, 0.5, 0.1))
			_vak(-3.3, -0.95, 1.6, 1.9, Color(0.25, 0.5, 0.85))
		elif deel == "monster":
			var groen := Color(0.25, 0.6, 0.42)
			for i in 3:
				draw_circle(Vector2(0.2 - i * 1.3, 0) * PX, (0.75 - i * 0.12) * PX, groen.darkened(0.1 + i * 0.05))
			_vak(0.9, -0.55, 1.6, 1.1, groen)
			_vak(0.8, -0.55, 0.9, 1.1, Color(0.85, 0.15, 0.2))
			for y: float in [-0.3, 0.3]:
				draw_circle(Vector2(2.0, y) * PX, 2.2, Color.WHITE)
				draw_circle(Vector2(2.1, y) * PX, 1.1, Color.BLACK)
			draw_line(Vector2(1.5, -0.6) * PX, Vector2(2.9, -1.3) * PX, Color(0.15, 0.15, 0.17), 1.5)
			_vak(2.8, -1.8, 0.25, 1.0, Color(0.45, 0.75, 0.95))
	var s := o.waar("kaas")                          # de kaas van boven: een geel blok met een rode rand
	draw_set_transform(o.op(s, o.kaas_kant()) * PX, o.richting(s))
	_vak(-1.2, -0.45, 2.4, 0.9, Optocht3D.KAAS)
	for i in 4:
		_vak(-1.1 + fposmod(i * 0.6 + s * 0.8, 2.2), -0.3 + (i % 2) * 0.35, 0.2, 0.2, Color(0.78, 0.55, 0.12))
	for l in o.stoet:
		var p := l.pop
		if not _ziet(p.pos, 6.0 if l.deel == "mummie" else 1.5):
			continue
		if not p is Voetganger:
			Voetgangers2D.teken(self, p, p.pos * PX, p.hoek)
		draw_set_transform(p.pos * PX, p.hoek)
		match l.deel:
			"mummie":
				var lang := 5.5 if o.pech != "mummie" else 9.5 * (1.0 - o.pech_keer / 9.0) + 0.5
				for i in int(lang * 2.0):
					_vak(-0.8 - i * 0.5, sin(i * 0.9) * 0.14 - 0.08, 0.5, 0.16, Color(0.96, 0.95, 0.9))
			"oma":
				_vak(0.4, -0.3, 0.35, 0.6, Color(0.85, 0.2, 0.3))
				if o.v > 0.5 and o.pech != "oma":
					_vak(-1.0, 0.25, 0.6, 0.2, Color(1.0, 0.6, 0.1))
			"kanon":
				_vak(0.7, -0.45, 0.9, 0.9, Color(0.75, 0.15, 0.2))
				_vak(0.9, -0.22, 1.4, 0.44, Color(0.2, 0.2, 0.25))


func _teken_boven() -> void:
	var o := spel.optocht
	if o.baas:
		_hoed(o.baas)
		_tekst(Knalplein.plek(Optocht.STAAT + Vector2(1.6, -3.0)) * PX, "DE GROTE OPTOCHT", 12, Color(1.0, 0.95, 0.75))
	if not o.te_zien():
		return
	for l in o.stoet:
		var p := l.pop
		if not _ziet(p.pos):
			continue
		boven.draw_set_transform(p.pos * PX, p.hoek)
		match l.deel:
			"baas":
				_hoed(p)
			"fanfare":
				boven.draw_rect(Rect2(-1.6, -1.6, 3.2, 3.2), Color(0.75, 0.1, 0.15))
				boven.draw_rect(Rect2(3.0, -1.5, 5.0, 3.0), Optocht3D.KOPER)
			"kaas":
				boven.draw_rect(Rect2(-2.4, -2.4, 4.8, 4.8), Color(0.1, 0.1, 0.12))
			"bezem":
				boven.draw_line(Vector2(1, 2), Vector2(8, 2), Color(0.55, 0.38, 0.2), 1.0)
				boven.draw_rect(Rect2(8, -1, 2.5, 6), Color(0.4, 0.6, 0.2))
	boven.draw_set_transform(Vector2.ZERO)
	for q in o.publiek:
		if q.wie and q.wie.staat == Voetganger.Staat.WACHT and _ziet(q.p):
			var p := q.wie.pos * PX
			boven.draw_rect(Rect2(p - Vector2.ONE * 1.5, Vector2.ONE * 3.0), q.hoed)
			if q.wil:
				boven.draw_line(p, p + Vector2(4, -7), Color(0.9, 0.9, 0.9), 0.6)
				boven.draw_rect(Rect2(p + Vector2(1.0, -12.5), Vector2(6.0, 7.0)), Color(1.0, 0.2, 0.25))
				boven.draw_rect(Rect2(p + Vector2(2.0, -13.5), Vector2(4.0, 9.0)), Color(1.0, 0.3, 0.35))
	for q in o.snoep:
		var p := q.van.lerp(q.naar, q.t)
		var r := 2.0 + sin(q.t * PI) * 1.2
		boven.draw_rect(Rect2(Vector2(p.x, p.z) * PX - Vector2(r, r), Vector2(r, r) * 2.0), q.kleur)
	var w := o.wagen("taart")
	_tekst((w[0] + Vector2(0.2, 0).rotated(w[1])) * PX, "100", 12, Color(1.0, 0.85, 0.3))
	var nu := Time.get_ticks_msec() * 0.001
	if o.pech != "":
		_tekst(o.pechplek() * PX + Vector2(0, -16.0 - absf(sin(nu * 4.0)) * 5.0), "!", 30, Color(1.0, 0.85, 0.15))
		if o.pechplek().distance_to(spel.speler_pos()) > 9.0:      # een pijl om de speler heen
			var hoek := (o.pechplek() - spel.speler_pos()).angle()
			boven.draw_set_transform(spel.speler_pos() * PX, hoek)
			boven.draw_colored_polygon(PackedVector2Array([Vector2(44, 0), Vector2(32, -7), Vector2(32, 7)]), Color(1.0, 0.85, 0.15))
			boven.draw_set_transform(Vector2.ZERO)
	for q: Array in _snippers:
		var p := Vector2(fposmod(q[0].x + sin(nu + q[2] * 9.0) * 0.02 + nu * 0.01, 1.0), fposmod(q[0].y + nu * (0.05 + q[2] * 0.05), 1.0))
		boven.draw_rect(Rect2(_beeld.position + p * _beeld.size, Vector2(2.0, 1.0 + 1.5 * absf(sin(nu * 4.0 + q[2] * 20.0)))), q[1])


func _hoed(p: Poppetje) -> void:
	boven.draw_set_transform(p.pos * PX)
	boven.draw_circle(Vector2.ZERO, 3.2, Color(0.07, 0.07, 0.09))
	boven.draw_arc(Vector2.ZERO, 2.1, 0.0, TAU, 12, Color(0.8, 0.15, 0.2), 0.8)
	boven.draw_set_transform(Vector2.ZERO)


func _tekst(p: Vector2, tekst: String, groot: int, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	p += Vector2(-f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot).x * 0.5, groot * 0.35)
	boven.draw_string_outline(f, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 5, Color(0.25, 0.05, 0.2))
	boven.draw_string(f, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, kleur)
