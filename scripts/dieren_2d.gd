class_name Dieren2D
extends Node2D
## De dieren van bovenaf. Eén node voor de dieren op de grond en één (`lucht`) voor de vogels boven de bomen.

const PX := Wereld2D.PX
const ZWART := Color(0.1, 0.1, 0.11)
const WIT := Color(0.95, 0.94, 0.9)
const ORANJE := Color(0.95, 0.6, 0.12)
const BRUIN := Color(0.32, 0.22, 0.14)

var spel: Spel
var focus := Vector2.ZERO
var bereik := 100.0
var lucht := Node2D.new()


func start(s: Spel) -> void:
	spel = s
	lucht.name = "Vogels"
	lucht.z_index = 2
	add_child(lucht)
	draw.connect(_teken.bind(self, false))
	lucht.draw.connect(_teken.bind(lucht, true))


func _process(_dt: float) -> void:
	queue_redraw()
	lucht.queue_redraw()


func _teken(op: Node2D, vliegend: bool) -> void:
	if spel == null:
		return
	var font := ThemeDB.fallback_font
	var kracht := spel.huisdier.kracht
	if not vliegend:
		for y in kracht.ijs:                       # de ijsbaan van je pinguïn
			op.draw_circle(y.pos * PX, Dierkracht.IJS_STRAAL * PX * clampf(y.tijd / 2.0, 0.05, 1.0), Color(0.72, 0.9, 1.0))
	for d in spel.dieren.lijst:
		if d.in_lucht() != vliegend or d.pos.distance_squared_to(focus) > bereik * bereik:
			continue
		var p := d.pos * PX
		if vliegend:
			var ver := minf(d.hoogte - d.grond, 20.0)
			op.draw_set_transform(p + Vector2(2, 2) + Vector2.ONE * ver * 1.5, d.hoek)
			op.draw_rect(Rect2(-1.5, -6, 3, 12), Color(0, 0, 0, 0.18))
		_teken_dier(op, d, p)
		if kracht.buit > 0.0 and d == spel.huisdier.dier and not d.mee:      # een stuk broek
			op.draw_set_transform(p, d.hoek)
			op.draw_rect(Rect2(6.5 * d.maat, -2, 2.5, 4), Voetganger.BROEKEN[1].lightened(0.2))
		op.draw_set_transform(Vector2.ZERO)
		if d.roep != "":
			var breed := font.get_string_size(d.roep, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var q := p + Vector2(-breed * 0.5, -14)
			op.draw_string_outline(font, q, d.roep, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color.BLACK)
			op.draw_string(font, q, d.roep, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.35, 0.45) if d.roep == "♥" else Color.WHITE)


## Met de neus naar rechts; de maten zijn die van het 3D-model (10 pixels per meter), kleine dieren iets groter.
static func _teken_dier(op: Node2D, d: Dieren.Dier, p: Vector2) -> void:
	var k := d.kleur
	var zwaai := sin(d.stap * 6.0) * minf(d.snelheid, 1.0)
	var plat := cos(d.rol) if absf(cos(d.rol)) > 0.3 else 0.3        # bij het omrollen zie je hem op zijn kant
	op.draw_set_transform(p, d.hoek, Vector2(maxf(0.35, absf(cos(d.kantel))), plat) * d.maat)
	if d.mee and not d.open:                       # alleen zijn kop steekt uit het raam
		op.draw_circle(Vector2(4.4, 0), 1.7, k)
		op.draw_rect(Rect2(5.6, -0.7, 1.4, 1.4), ORANJE if d.soort == Dieren.Soort.PINGUIN else k.lightened(0.15))
		if d.soort != Dieren.Soort.PINGUIN:
			for y: float in [-1.9, 1.1]:
				op.draw_rect(Rect2(3.4, y, 1.3, 0.8), BRUIN)
		return
	match d.soort:
		Dieren.Soort.HOND:
			op.draw_line(Vector2(-3.5, 0), Vector2(-6.5, zwaai * 1.6), k, 1.0)
			op.draw_rect(Rect2(-4, -1.6, 7.5, 3.2), k)
			op.draw_rect(Rect2(3, -1.6, 3, 3.2), k.lightened(0.08))
			op.draw_rect(Rect2(6, -0.8, 1.6, 1.6), k)
			op.draw_rect(Rect2(2.4, -1.7, 0.7, 3.4), ORANJE)
			for y: float in [-2.2, 1.4]:
				op.draw_rect(Rect2(3.4, y, 1.6, 0.8), BRUIN)
		Dieren.Soort.KAT:
			op.draw_line(Vector2(-2.6, 0), Vector2(-6, zwaai * 1.4), k, 0.8)
			op.draw_rect(Rect2(-3, -1.1, 5.4, 2.2), k)
			op.draw_circle(Vector2(3.2, 0), 1.4, k)
			for y: float in [-1.0, 1.0]:
				op.draw_circle(Vector2(2.9, y), 0.5, k.darkened(0.35))
		Dieren.Soort.DUIF, Dieren.Soort.MEEUW:
			var groot := 1.0 if d.soort == Dieren.Soort.DUIF else 1.9
			if d.in_lucht():
				var slag := (4.0 + 1.6 * absf(sin(d.stap))) * groot
				for y: float in [-1.0, 1.0]:
					op.draw_colored_polygon(PackedVector2Array([Vector2(1.2, 0) * groot, Vector2(-0.6 * groot, y * slag), Vector2(-1.2, 0) * groot]), Color(0.5, 0.52, 0.58))
			op.draw_rect(Rect2(-1.9 * groot, -0.7 * groot, 3.2 * groot, 1.4 * groot), k)
			op.draw_circle(Vector2(1.6 * groot, 0), 0.7 * groot, k)
			op.draw_rect(Rect2(2.1 * groot, -0.2 * groot, 0.7 * groot, 0.4 * groot), ORANJE)
		Dieren.Soort.EEND:
			op.draw_circle(Vector2(-0.5, 0), 3.4 + absf(sin(d.stap * 3.0)) * 0.6, Color(1, 1, 1, 0.16))
			op.draw_rect(Rect2(-2.8, -1.4, 4.6, 2.8), k)
			op.draw_circle(Vector2(2.2, 0), 1.0, Color(0.16, 0.42, 0.25))
			op.draw_rect(Rect2(3.0, -0.5, 1.2, 1.0), ORANJE)
		Dieren.Soort.KOE:
			op.draw_line(Vector2(-8.5, 0), Vector2(-12, zwaai * 2.0), BRUIN, 0.8)
			op.draw_rect(Rect2(-8.8, -3.6, 17.5, 7.2), k)
			op.draw_rect(Rect2(-6.5, -3.6, 6, 4.4), ZWART)
			op.draw_rect(Rect2(2.4, -0.6, 4, 4.2), ZWART)
			op.draw_rect(Rect2(8.2, -1.9, 5, 3.8), k)
			op.draw_rect(Rect2(12.6, -1.9, 1.5, 3.8), Color(0.95, 0.68, 0.66))
			for y: float in [-3.6, 1.9]:
				op.draw_rect(Rect2(8.8, y, 1.0, 1.7), ZWART)
		Dieren.Soort.SCHAAP:
			for x: float in [-3.0, 0.0, 3.0]:
				op.draw_circle(Vector2(x, 0), 3.0, k if x == 0.0 else k.darkened(0.05))
			op.draw_rect(Rect2(4.6, -1.2, 3, 2.4), ZWART)
			for y: float in [-2.4, 1.2]:
				op.draw_rect(Rect2(5.0, y, 0.8, 1.2), ZWART)
		Dieren.Soort.HERT:
			op.draw_rect(Rect2(-5.8, -1.9, 11.4, 3.8), k)
			op.draw_rect(Rect2(-6.6, -0.8, 1.0, 1.6), WIT)
			op.draw_rect(Rect2(5, -1.1, 4.4, 2.2), k.lightened(0.08))
			for y: float in [-1.0, 1.0]:
				op.draw_polyline(PackedVector2Array([Vector2(6, y), Vector2(5.2, y * 4.2), Vector2(7.0, y * 5.0)]), BRUIN, 0.8)
		Dieren.Soort.PINGUIN:
			for y: float in [-1.0, 1.0]:
				op.draw_rect(Rect2(0.6 + zwaai * y * 0.8, y * 0.9 - 0.6, 1.8, 1.2), ORANJE)
			op.draw_circle(Vector2(0.5, 0), 1.7, WIT)
			op.draw_circle(Vector2(-0.4, 0), 2.0, k)
			op.draw_rect(Rect2(1.2, -0.4, 1.4, 0.8), ORANJE)
		Dieren.Soort.KAMEEL:
			op.draw_rect(Rect2(-8, -3, 16, 6), k)
			for x: float in [-3.8, 3.5]:
				op.draw_circle(Vector2(x, 0), 2.5, k.darkened(0.12))
				op.draw_circle(Vector2(x, 0), 1.2, BRUIN)
			op.draw_rect(Rect2(8, -1.1, 4, 2.2), k)
			op.draw_rect(Rect2(11, -1.4, 5, 2.8), k.lightened(0.08))
		Dieren.Soort.OLIFANT:
			op.draw_line(Vector2(-12, 0), Vector2(-17, zwaai * 2.0), k.darkened(0.3), 1.2)
			op.draw_rect(Rect2(-12.5, -7.5, 25, 15), k)
			op.draw_rect(Rect2(-9.5, -5.5, 19, 11), k.lightened(0.06))
			for y: float in [-1.0, 1.0]:
				op.draw_colored_polygon(PackedVector2Array([Vector2(12, y * 4), Vector2(15.5, y * 5), Vector2(12.5, y * 12.5), Vector2(10, y * 11)]), k.darkened(0.2))
				op.draw_rect(Rect2(20, y * 3.3 - 0.6, 6, 1.2), WIT)
			op.draw_rect(Rect2(11, -5, 10.5, 10), k)
			op.draw_line(Vector2(21, 0), Vector2(27, zwaai), k.darkened(0.08), 3.4)
		Dieren.Soort.GIRAF:
			op.draw_rect(Rect2(-8, -3.5, 16, 7), k)
			for q: Vector2 in [Vector2(-5, -1.5), Vector2(-1, 1.6), Vector2(2.5, -1.4), Vector2(5.5, 1.2), Vector2(-5.5, 2.2)]:
				op.draw_rect(Rect2(q - Vector2(1.4, 1.1), Vector2(2.8, 2.2)), Color(0.5, 0.26, 0.1))
			op.draw_rect(Rect2(6.5, -2.2, 5, 4.4), k.lightened(0.05))
			op.draw_rect(Rect2(8.5, -2.6, 9, 5.2), k.lightened(0.12))
			for y: float in [-1.2, 1.2]:
				op.draw_circle(Vector2(10, y), 0.9, Color(0.5, 0.26, 0.1))
		Dieren.Soort.LEEUW:
			op.draw_line(Vector2(-6.5, 0), Vector2(-12, zwaai * 2.0), k, 1.0)
			op.draw_circle(Vector2(-12, zwaai * 2.0), 1.2, Color(0.5, 0.26, 0.1))
			op.draw_rect(Rect2(-7, -2.6, 13.5, 5.2), k)
			op.draw_circle(Vector2(8, 0), 5.0, Color(0.5, 0.26, 0.1))
			op.draw_rect(Rect2(7.5, -2.1, 4.8, 4.2), k)
			op.draw_rect(Rect2(12, -1.3, 1.8, 2.6), WIT)
		Dieren.Soort.AAP:
			op.draw_polyline(PackedVector2Array([Vector2(-2.6, 0), Vector2(-5, zwaai), Vector2(-6, 2.5)]), k, 0.9)
			for y: float in [-1.0, 1.0]:
				op.draw_line(Vector2(1.5, y * 1.8), Vector2(4.2 + zwaai * y, y * 2.6), k, 1.2)
			op.draw_rect(Rect2(-3, -1.8, 5.5, 3.6), k)
			op.draw_circle(Vector2(2.8, 0), 2.0, k.lightened(0.05))
			op.draw_rect(Rect2(3.6, -1.2, 1.3, 2.4), Color(0.95, 0.68, 0.66))
