class_name Skipiste2D
extends Node2D
## De skipiste van bovenaf: piste, lift en gevechtsveld worden één keer getekend, stoeltjes, Oma en sneeuwballen elk beeldje.

const PX := Wereld2D.PX

var spel: Spel
var _beweegt := Node2D.new()
var _boven := Node2D.new()
var _vast := Node2D.new()
var _oma := Poppetje.new()


func _ready() -> void:
	position = Skipiste.O * PX
	_oma.haar = Color(0.85, 0.85, 0.88)
	_oma.shirt = Color(0.6, 0.3, 0.7)
	_beweegt.draw.connect(_teken_beweegt)
	add_child(_beweegt)
	_vast.z_index = 1
	_vast.draw.connect(_teken_vast)
	add_child(_vast)
	_boven.z_index = 1
	_boven.draw.connect(_teken_boven)
	add_child(_boven)


func _process(_dt: float) -> void:
	visible = spel.speler_pos().distance_to(Skipiste.plek(Vector2(40, -80))) < 300.0
	if visible:
		_beweegt.queue_redraw()
		_boven.queue_redraw()


func _vlak(op: Node2D, r: Rect2, kleur: Color) -> void:
	op.draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


func _tekst(op: Node2D, p: Vector2, tekst: String, groot: int, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	var q := p * PX + Vector2(-f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot).x * 0.5, groot * 0.35)
	op.draw_string_outline(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 5, Color(0.06, 0.1, 0.2))
	op.draw_string(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, kleur)


func _strook(s: float, half: float, lang: float, kleur: Color) -> void:
	draw_line(Skipiste.op(s, -half) * PX, Skipiste.op(s, half) * PX, kleur, lang * PX)


func _draw() -> void:
	var lijn := PackedVector2Array()
	for i in int(Skipiste.lengte) + 1:
		lijn.append(Skipiste.op(i, 0.0) * PX)
	draw_polyline(lijn, Color(0.55, 0.68, 0.85), (Skipiste.HALF * 2.0 + 1.0) * PX)
	draw_polyline(lijn, Skipiste.SNEEUW, Skipiste.HALF * 2.0 * PX)
	for i in range(4, int(Skipiste.lengte), 6):       # pijlen naar beneden: welke kant is omlaag?
		var p := Skipiste.op(i, 0.0) * PX
		var r := Vector2.from_angle(Skipiste.richting(i))
		draw_polyline(PackedVector2Array([p - r * 8.0 + r.orthogonal() * 7.0, p, p - r * 8.0 - r.orthogonal() * 7.0]), Color(0.72, 0.82, 0.95), 2.0)
	for x: float in Skipiste.SCHANSEN:
		_strook(x + Skipiste.SCHANS_LANG * 0.5, Skipiste.SCHANS_HALF, Skipiste.SCHANS_LANG, Color(0.6, 0.78, 1.0))
		_strook(x + Skipiste.SCHANS_LANG, Skipiste.SCHANS_HALF, 0.5, Skipiste.BLAUW)
	_strook(2.0, Skipiste.HALF, 0.6, Skipiste.BLAUW)
	_strook(Skien.eind(), Skipiste.HALF, 0.8, Skipiste.ROOD)
	for r: Array in Skipiste.MUREN:
		_vlak(self, Rect2(r[0] - r[1] * 0.5 + Vector2(0.15, 0.2), r[1]), Color(0.4, 0.5, 0.65, 0.5))
		_vlak(self, Rect2(r[0] - r[1] * 0.5, r[1]), Color.WHITE)
	draw_rect(Rect2(Skipiste.VELD.position * PX, Skipiste.VELD.size * PX), Color(0.25, 0.75, 0.95), false, 2.0)
	draw_dashed_line(Vector2(Skipiste.VELD.position.x, Skipiste.STREEP - 0.5) * PX, Vector2(Skipiste.VELD.end.x, Skipiste.STREEP - 0.5) * PX, Skipiste.BLAUW, 2.0, 14.0)
	_vlak(self, Skipiste.HUT.grow(0.3), Color(0.8, 0.86, 0.94))
	_vlak(self, Rect2(Skipiste.HUT.position - Vector2(0.3, 0.3), Vector2(Skipiste.HUT.size.x + 0.6, Skipiste.HUT.size.y * 0.5 + 0.3)), Color(0.95, 0.97, 1.0))
	_vlak(self, Rect2(Skipiste.HUT.position.x + 0.8, Skipiste.HUT.position.y - 0.7, 3.4, 0.5), Skipiste.HOUT)


func _teken_beweegt() -> void:
	var k := spel.skien
	for i in k.poortjes.size():
		var p := k.poortjes[i]
		var kleur := Skipiste.ROOD if i % 2 == 0 else Skipiste.BLAUW
		if k.racet() and k.gehaald[i] != 0:
			kleur = Color(0.2, 0.75, 0.3) if k.gehaald[i] > 0 else Color(0.5, 0.5, 0.55)
		var a := Skipiste.op(p.x, p.y - Skien.POORT_HALF) * PX
		var b := Skipiste.op(p.x, p.y + Skien.POORT_HALF) * PX
		_beweegt.draw_line(a, b, Color(kleur, 0.35), 2.0)
		_beweegt.draw_circle(a, 3.5, kleur)
		_beweegt.draw_circle(b, 3.5, kleur)
	if k.racet():
		var o := k.oma()
		var p := Skipiste.op(o.x, o.y) * PX
		_beweegt.draw_set_transform(p, Skipiste.richting(o.x) + (cos(o.x * 0.165) * 0.35 if o.x > 8.0 else 0.0))
		teken_skis(_beweegt)
		_beweegt.draw_rect(Rect2(4, -3.5, 5, 7), Color(0.7, 0.72, 0.76), false, 1.2)
		_beweegt.draw_rect(Rect2(-2, -4, 4, 8), _oma.shirt)
		_beweegt.draw_circle(Vector2.ZERO, 2.6, _oma.haar)
		_beweegt.draw_set_transform(Vector2.ZERO)
	var g := spel.sneeuwballen
	for i in 6:
		var pop: bool = g.fase == Sneeuwballen.Fase.POP if i == 5 else i < g.tegen.size() and g.tegen[i].pop
		if pop:
			var p := Skipiste.eigen(spel.speler.pos if i == 5 else g.tegen[i].v.pos) * PX
			_beweegt.draw_circle(p, 6.5, Color(0.8, 0.87, 0.95))
			_beweegt.draw_circle(p, 5.0, Color.WHITE)
			_beweegt.draw_circle(p, 3.0, Color(0.12, 0.12, 0.14))
			_beweegt.draw_line(p, p + Vector2(0, 7), Color(1.0, 0.5, 0.1), 1.6)


static func teken_skis(op: Node2D) -> void:
	for y: float in [-1.8, 1.8]:
		op.draw_line(Vector2(-7, y), Vector2(9, y), Skipiste.ROOD, 1.4)


func _teken_boven() -> void:
	var k := spel.skien
	var a := Vector2(Skipiste.LIFT_A.x, Skipiste.LIFT_A.z)
	var b := Vector2(Skipiste.LIFT_B.x, Skipiste.LIFT_B.z)
	var hier := Skipiste.eigen(spel.speler_pos()) * PX
	for i in Skipiste.STOELEN:
		var t := Skipiste.stoel(k.stoel_u(i))
		var p := Vector2(t.origin.x, t.origin.z) * PX
		if p.distance_squared_to(hier) > 640000.0:       # ver buiten beeld
			continue
		_boven.draw_set_transform(p, (b - a).angle())
		_boven.draw_rect(Rect2(-3, -7.5, 5, 15), Skipiste.ROOD)
		if i == k.stoel_nr and k.rit == Skien.Rit.LIFT:
			_boven.draw_circle(Vector2.ZERO, 3.2, spel.speler.haar)
		elif i % 2 == 0 and k.stoel_u(i) < Skipiste.lift_lang():
			_boven.draw_circle(Vector2(0, 3), 2.8, Color(0.25, 0.6, 0.85))
	_boven.draw_set_transform(Vector2.ZERO)
	if k.bal > 0.0:
		var p := Skipiste.eigen(spel.speler.pos) * PX
		_boven.draw_circle(p + Vector2(2, 3), k.bal * PX, Color(0.2, 0.3, 0.45, 0.35))
		_boven.draw_circle(p, k.bal * PX, Color(0.97, 0.98, 1.0))
		var r := Vector2.from_angle(k.richting)
		_boven.draw_line(p, p + r * sin(k.tijd * 9.0) * k.bal * PX * 1.3, Skipiste.ROOD, 2.0)
		_boven.draw_circle(p + r * cos(k.tijd * 9.0) * k.bal * PX * 0.7, 2.6, spel.speler.haar)
	for x in spel.sneeuwballen.ballen:
		var p := Skipiste.eigen(x.pos) * PX
		_boven.draw_circle(p + Vector2.ONE * (x.hoogte - Skipiste.VLOER) * 2.0, 1.8, Color(0.2, 0.3, 0.45, 0.35))
		_boven.draw_circle(p, 2.4, Color.WHITE)
		_boven.draw_arc(p, 2.4, 0, TAU, 12, Color(0.45, 0.6, 0.8), 0.7)


## Kabels, palen en borden: één keer.
func _teken_vast() -> void:
	var a := Vector2(Skipiste.LIFT_A.x, Skipiste.LIFT_A.z)
	var b := Vector2(Skipiste.LIFT_B.x, Skipiste.LIFT_B.z)
	var opzij := (b - a).normalized().orthogonal() * Skipiste.LIFT_OPZIJ
	for z: float in [-1.0, 1.0]:
		_vast.draw_line((a + opzij * z) * PX, (b + opzij * z) * PX, Color(0.15, 0.15, 0.18, 0.8), 1.0)
	for p in Skipiste.palen():
		_vast.draw_line((Vector2(p.x, p.z) - opzij * 1.2) * PX, (Vector2(p.x, p.z) + opzij * 1.2) * PX, Skipiste.BLAUW, 3.0)
	_tekst(_vast, Vector2(-41, -45.6), "DE IJSBENDE", 14, Color(0.75, 0.95, 1.0))
	_tekst(_vast, Vector2(-14, -40.0), "DE BLAUWE BIL", 14, Color.WHITE)
	_tekst(_vast, Vector2(-16.5, -14.6), "WARME CHOCO", 11, Color(1.0, 0.9, 0.6))
