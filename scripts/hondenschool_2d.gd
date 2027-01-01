class_name Hondenschool2D
extends Node2D
## De hondenschool van bovenaf. Het veld wordt een keer getekend; latten, geur, ringen en de rest elk beeldje.

const PX := Wereld2D.PX

var spel: Spel
var _beweegt := Node2D.new()                ## in eigen meters
var _boven := Node2D.new()
var _los := Node2D.new()                    ## in wereldmeters, op de grond
var _lucht := Node2D.new()                  ## in wereldmeters, boven alles


func _ready() -> void:
	position = Hondenschool.MIDDEN * PX
	rotation = Hondenschool.HOEK
	_beweegt.draw.connect(_teken_beweegt)
	add_child(_beweegt)
	_boven.z_index = 1
	_boven.draw.connect(_teken_boven)
	add_child(_boven)
	for q: Array in [[_los, _teken_los, 0], [_lucht, _teken_lucht, 2]]:
		var n: Node2D = q[0]
		n.top_level = true
		n.z_index = q[2]
		n.draw.connect(q[1])
		add_child(n)


func _process(_dt: float) -> void:
	var dichtbij := spel.speler_pos().distance_to(Hondenschool.MIDDEN) < 130.0
	_beweegt.visible = dichtbij
	_boven.visible = dichtbij
	_los.visible = spel.hondenles.bezig()
	_lucht.visible = spel.hondenles.bezig() or spel.hondenles.cape()
	if dichtbij:
		_beweegt.queue_redraw()
		_boven.queue_redraw()
	if _los.visible:
		_los.queue_redraw()
	if _lucht.visible:
		_lucht.queue_redraw()


func _vlak(op: Node2D, r: Rect2, kleur: Color) -> void:
	op.draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


func _tekst(op: Node2D, p: Vector2, tekst: String, groot: int, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	op.draw_set_transform(p * PX, -Hondenschool.HOEK)
	var q := Vector2(-f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot).x * 0.5, groot * 0.35)
	op.draw_string_outline(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 5, Color(0.05, 0.1, 0.2))
	op.draw_string(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, kleur)
	op.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	_vlak(self, Hondenschool.PAD, Hondenschool.TEGELS)
	for laag in 3:
		for v: Array in Hondenschool.vlakken():
			if v[2] == laag:
				_vlak(self, v[0], v[1])
	for i in 3:
		draw_circle(Hondenschool.DOEL * PX, Hondenschool.DOEL_RINGEN[i] * PX, [Hondenschool.WIT, Hondenschool.BLAUW, Hondenschool.ROOD][i])
	for h: Array in Hondenschool.hekken():
		draw_line(h[0] * PX, h[1] * PX, Hondenschool.WIT, 2.5)
	var r := Hondenschool.SCHOOL.grow(0.3)
	_vlak(self, r, Color(0.3, 0.35, 0.43))
	_vlak(self, Rect2(r.position, Vector2(r.size.x * 0.5, r.size.y)), Color(0.24, 0.28, 0.36))
	_vlak(self, Rect2(Hondenschool.KRIJTBORD - Vector2(1.7, 0.15), Vector2(3.4, 0.3)), Color(0.1, 0.25, 0.18))
	var kleuren := [Color(0.9, 0.86, 0.78), Color(0.3, 0.24, 0.2), Color(0.82, 0.56, 0.28)]
	for i in 3:
		var p: Vector2 = Hondenschool.KLAS[i]
		_vlak(self, Rect2(p - Vector2(0.6, 1.1), Vector2(1.2, 0.6)), Color(0.85, 0.65, 0.4))
		draw_circle(p * PX, 2.6, kleuren[i])
		draw_rect(Rect2(p * PX - Vector2(0.9, 4.4), Vector2(1.8, 2.4)), kleuren[i])
		for o: float in [-2.9, 1.5]:
			draw_rect(Rect2(p * PX + Vector2(o, -1.2), Vector2(1.4, 2.6)), (kleuren[i] as Color).darkened(0.3))
	for i in Hondenschool.PROEVEN.size():
		var p := Hondenschool.plek_van(i)
		if Hondenschool.PROEVEN[i][0] == Hondenschool.Proef.PAAL:
			draw_circle(p * PX, 2.2, Hondenschool.BLAUW)
			draw_circle(p * PX, 1.2, Hondenschool.GEEL)
		elif Hondenschool.PROEVEN[i][0] == Hondenschool.Proef.LAT:
			for k: float in [-2.65, 2.65]:
				draw_circle((p + Vector2(0, k)) * PX, 2.0, Hondenschool.BLAUW)


func _teken_beweegt() -> void:
	var o := spel.hondenles
	var baan := o.bezig() and o.les == Hondenles.Les.BAAN
	for i in Hondenschool.PROEVEN.size():
		if Hondenschool.PROEVEN[i][0] != Hondenschool.Proef.LAT:
			continue
		var p := Hondenschool.plek_van(i) * PX
		var half := Vector2(0, 25).rotated(0.45 if baan and o.om.has(i) else 0.0)
		_beweegt.draw_line(p - half, p + half, Hondenschool.WIT, 2.0)
		_beweegt.draw_line(p - half * 0.4, p + half * 0.4, Hondenschool.ROOD, 2.0)


func _teken_boven() -> void:
	var o := spel.hondenles
	var t := Hondenschool.TUNNEL
	for i in 10:
		var w := (t.y - t.x) / 10.0
		_vlak(_boven, Rect2(t.x + i * w, Hondenschool.RIJ_2 - 1.25, w, 2.5), Hondenschool.ROOD if i % 2 == 0 else Hondenschool.GEEL)
	_vlak(_boven, Rect2(Hondenschool.POORT - Vector2(2.9, 0.3), Vector2(5.8, 0.6)), Hondenschool.WIT)
	_tekst(_boven, Hondenschool.POORT + Vector2(0, 1.5), "HONDENSCHOOL", 14, Hondenschool.GEEL)
	_tekst(_boven, Vector2(-20.4, Hondenschool.RIJ_1 + 3.6), "START", 11, Hondenschool.WIT)
	_tekst(_boven, Vector2(Hondenschool.FINISH, Hondenschool.RIJ_2 - 3.6), "FINISH", 11, Hondenschool.WIT)
	var id := o.leerling()
	for i in 3:
		_tekst(_boven, Hondenschool.TEGEL[i] - Vector2(0, 1.7), ["SPEUREN", "BAAN", "PARACHUTE"][i], 7, Hondenschool.WIT)
		_tekst(_boven, Hondenschool.TEGEL[i] - Vector2(0, 2.6), Hondenles.teken_botjes(o.botjes(id, i)), 8, Hondenschool.GEEL)
	if not o.zweeft():
		_ballon(_boven, Hondenschool.BALLON * PX)
	var v := o.volgende()
	if v != Vector2.INF and o.fase != Hondenles.Fase.UIT:
		var p := v * PX
		_boven.draw_arc(p, 8.0 + sin(Time.get_ticks_msec() * 0.006) * 1.5, 0.0, TAU, 20, Hondenschool.GEEL, 2.5)


func _ballon(op: Node2D, p: Vector2) -> void:
	for i in 10:
		var a := i * TAU / 10.0
		op.draw_colored_polygon(PackedVector2Array([p, p + Vector2.from_angle(a) * 26.0, p + Vector2.from_angle(a + TAU / 10.0) * 26.0]), Color(Hondenschool.ROOD if i % 2 == 0 else Hondenschool.GEEL, 0.9))
	Voetgangers2D.rondje(op, p, 6.0, Hondenschool.BLAUW)


func _teken_los() -> void:
	var o := spel.hondenles
	if o.lijf:                                     # jij, met de helm op
		Voetgangers2D.teken(_los, o.lijf, o.lijf.pos * PX, o.lijf.hoek)
		_los.draw_set_transform(Vector2.ZERO)
		Voetgangers2D.rondje(_los, o.lijf.pos * PX, 2.6, Color(0.75, 0.78, 0.83))
		Voetgangers2D.rondje(_los, o.lijf.pos * PX, 0.9, Hondenschool.ROOD)
	if not o.les in [Hondenles.Les.SPEUREN, Hondenles.Les.ZAAK] or o.les == Hondenles.Les.ZAAK and o.zaak.deel != Frikandelzaak.Deel.SPOOR or o.spoor.is_empty():
		return
	var nu := Time.get_ticks_msec() * 0.001
	var ver := o.zicht()
	var sp := spel.speler.pos
	if o.fase != Hondenles.Fase.UIT:
		for i in range(o.nu + 1, mini(o.spoor.size(), o.nu + 32)):
			if o.te_ruiken(i):
				Voetgangers2D.rondje(_los, o.spoor[i] * PX, 3.2 + sin(nu * 2.0 + i) * 0.8, Color(o.geurkleur(), 0.3 + 0.5 * clampf(2.0 - 2.0 * sp.distance_to(o.spoor[i]) / ver, 0.0, 1.0)))
		if o.worst == 0:
			for p in o.zijspoor:
				if p.distance_to(sp) < ver:
					Voetgangers2D.rondje(_los, p * PX, 3.2, Color(1.0, 0.55, 0.15, 0.7))
	if o.les == Hondenles.Les.ZAAK:
		return
	var q := o.spoor[-1] * PX
	match Hondenles.VONDSTEN[o.vondst][0]:
		"sok":
			_los.draw_rect(Rect2(q - Vector2(1.2, 4), Vector2(2.4, 6)), Color.WHITE)
			_los.draw_rect(Rect2(q + Vector2(-1.2, 1), Vector2(5, 2.2)), Color.WHITE)
			_los.draw_rect(Rect2(q - Vector2(1.2, 4), Vector2(2.4, 1.2)), Hondenschool.ROOD)
		"broodje":
			_los.draw_rect(Rect2(q - Vector2(4, 2.4), Vector2(8, 4.8)), Color(0.35, 0.7, 0.25))
			_los.draw_rect(Rect2(q - Vector2(3.5, 1.8), Vector2(7, 3.6)), Color(0.85, 0.6, 0.3))
		"olaf":
			if not o.gevonden:
				for k: Vector3 in [Vector3(0, 0, 6), Vector3(-3, 3, 4), Vector3(3, -3, 4)]:
					Voetgangers2D.rondje(_los, q + Vector2(k.x, k.y), k.z, Color(0.2, 0.42, 0.16).lightened(0.12 if k.z < 5.0 else 0.0))
	if o.worst == 0 and not o.zijspoor.is_empty():
		_los.draw_rect(Rect2(o.zijspoor[-1] * PX - Vector2(4, 1.2), Vector2(8, 2.4)), Color(0.7, 0.28, 0.16))


func _teken_lucht() -> void:
	var o := spel.hondenles
	if o.cape() and not spel.huisdier.dier.mee:
		var d := spel.huisdier.dier
		_lucht.draw_set_transform(d.pos * PX, d.hoek, Vector2.ONE * d.maat)
		_lucht.draw_colored_polygon(PackedVector2Array([Vector2(2.2, -1.5), Vector2(2.2, 1.5), Vector2(-4.5, 2.6), Vector2(-4.5, -2.6)]), Hondenschool.ROOD)
		_lucht.draw_set_transform(Vector2.ZERO)
	if not o.zweeft() or o.hond == null:
		return
	var h := spel.speler.hoogte
	var font := ThemeDB.fallback_font
	for i in range(o.ringen.size() - 1, -1, -1):   # een ring ver onder je is klein
		var r := o.ringen[i]
		if r[2] != 0:
			continue
		var onder: float = maxf(0.0, h - r[1])
		var groot := Hondenles.RING * PX / (1.0 + onder * 0.018)
		var eerst: bool = i == 0 or o.ringen[i - 1][2] != 0
		_lucht.draw_arc(r[0] * PX, groot, 0.0, TAU, 28, Color(Hondenschool.GEEL if eerst else Color(1.0, 0.6, 0.2), 1.0 if eerst else 0.5), 4.0 if eerst else 2.0)
		if eerst:
			_lucht.draw_string(font, r[0] * PX + Vector2(groot + 4.0, 5.0), "%d m" % roundi(onder), HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	var p := o.hond.pos * PX
	if o.fase == Hondenles.Fase.AF:
		_ballon(_lucht, p)
	if o.scherm and o.geland < 0.0:
		var groot := 12.0 + minf(h - Hondenschool.VLOER, 40.0) * 0.25
		_lucht.draw_set_transform(p, Time.get_ticks_msec() * 0.0003)
		for i in 8:
			var a := i * TAU / 8.0
			_lucht.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a) * groot, Vector2.from_angle(a + TAU / 8.0) * groot]), Color(Hondenschool.ROOD if i % 2 == 0 else Hondenschool.GEEL, 0.75))
		_lucht.draw_set_transform(Vector2.ZERO)
