class_name Spookschip2D
extends Node2D
## Het spookschip van bovenaf: dek, masten, zeilen, Zwartneus, de spoken en jijzelf. Plus de ligstoel op het strand.

const PX := Wereld2D.PX
const HOUT := Color(0.3, 0.55, 0.48)

var spel: Spel
var _was := false
var _tijd := 0.0
var _vorm := PackedVector2Array()


func _ready() -> void:
	for kant: float in [-1.0, 1.0]:
		var rij := PackedVector2Array()
		for i in 15:
			var u := lerpf(-Spookschip.LANG, Spookschip.LANG, i / 14.0)
			rij.append(Vector2(u, maxf(0.05, Spookschip.halve(u)) * kant) * PX)
		if kant > 0.0:
			rij.reverse()
		_vorm.append_array(rij)


func _process(dt: float) -> void:
	_tijd += dt
	var k := spel.spookschip
	var p := spel.speler_pos()
	var nu := k.er_is() and p.distance_to(k.pos()) < 120.0 or p.distance_to(k.stoel) < 90.0
	if nu or _was:
		queue_redraw()
	_was = nu


func _draw() -> void:
	var k := spel.spookschip
	modulate = Color.WHITE
	draw_set_transform(k.stoel * PX, k._stoel_hoek)
	for i in 6:
		draw_rect(Rect2(-11, -3.6 + i * 1.2, 17, 1.2), Color(0.95, 0.95, 0.9) if i % 2 else Color(0.85, 0.2, 0.2))
	draw_set_transform(Vector2.ZERO)
	if not k.er_is() or spel.speler_pos().distance_to(k.pos()) > 120.0:
		return
	var h := k.richting()
	var midden := k.pos() * PX
	var licht := lerpf(1.0, 2.6, spel.klimaat.nacht())      # het schip geeft zelf licht, ook als het donker is
	modulate = Color(licht, licht * 1.15, licht * 0.72, clampf(1.0 + k.diepte() / 12.0, 0.0, 1.0))
	draw_set_transform(midden, h)
	for i in 3:                                          # kielzog
		draw_line(Vector2(-135 - i * 26, -20 - i * 9), Vector2(-135 - i * 26, 20 + i * 9), Color(0.7, 1.0, 0.9, 0.3 - i * 0.08), 3.0)
	draw_colored_polygon(_vorm, HOUT)
	for i in 7:
		var y := -30.0 + i * 10.0
		draw_line(Vector2(-128, y), Vector2(40 + 85.0 * sqrt(maxf(0.0, 1.0 - pow(y / 36.0, 2.0))), y), HOUT.darkened(0.3), 0.8)
	draw_polyline(_vorm + PackedVector2Array([_vorm[0]]), Color(0.5, 1.0, 0.75), 2.4)
	draw_rect(Rect2(-6, -11, 18, 18), HOUT.darkened(0.45))          # luik
	for i in 3:
		draw_line(Vector2(-3 + i * 6, -11), Vector2(-3 + i * 6, 7), HOUT, 1.0)
	Voetgangers2D.rondje(self, Vector2(76, 13), 6.0, Color(0.5, 0.36, 0.2))
	draw_line(Vector2(-86, -6), Vector2(-86, 6), Color(0.85, 0.7, 0.4), 2.4)      # stuurrad
	draw_rect(Rect2(Spookschip.TOUW.x * PX - 4, 32, 8, 5), Color(1.0, 0.85, 0.4))      # het touw
	if k.boot:
		draw_line(Vector2(Spookschip.TOUW.x * PX, 36), Vector2(-25, 54), Color(0.85, 0.75, 0.5), 1.2)
	draw_set_transform(Vector2.ZERO)
	var z := Spookschip.ZWARTNEUS
	var zp := midden + z.rotated(h) * PX
	var kijkt := h
	if k.aan_dek() and not k.slaapt:
		kijkt = h + (Vector2(k.u, k.y) - z).angle()
	Voetgangers2D.teken(self, k.kapitein, zp, kijkt)
	if k.slaapt:
		Voetgangers2D.rondje(self, zp, 2.4, Color(0.3, 0.45, 0.9))
		_tekst(zp + Vector2(3, -6), "Zzz", 9)
	else:
		var opzij := Vector2.from_angle(kijkt).orthogonal() * 4.0
		draw_line(zp - opzij, zp + opzij, Color(0.05, 0.08, 0.1), 4.0)
	for s in k.spoken:
		if s.groot < 0.05:
			continue
		var q := midden + s.pos.rotated(h) * PX
		var r := 5.5 * s.groot * (1.4 if s.staat == Spookschip.Staat.LACH else 1.0)
		var naar := Vector2.from_angle(h + s.hoek)
		Voetgangers2D.rondje(self, q, r * 1.7, Color(0.5, 1.0, 0.8, 0.25))
		Voetgangers2D.rondje(self, q - naar * 2.0, r, Color(0.6, 0.95, 0.85, 0.9))
		Voetgangers2D.rondje(self, q, r * 0.9, Color(0.95, 1.0, 0.98))
		for kant: float in [-1.0, 1.0]:
			var oog := q + naar * r * 0.5 + naar.orthogonal() * kant * r * 0.4
			Voetgangers2D.rondje(self, oog, 1.9 if s.staat == Spookschip.Staat.SCHAAM else 1.2, Color(1.0, 0.6, 0.7) if s.staat == Spookschip.Staat.SCHAAM else Color(0.05, 0.05, 0.1))
		if s.ding >= 0:
			Voetgangers2D.rondje(self, q - naar * 3.0, 2.2, [Color(0.3, 0.45, 0.9), Color(0.75, 0.35, 0.8), Color(1.0, 0.9, 0.4)][s.ding])
		if s.staat == Spookschip.Staat.LACH:
			_tekst(q + Vector2(-9, -9), "BOE!", 11)
	if k.aan_dek():
		var sp := spel.speler
		if k.fase == Spookschip.Fase.JACHT:               # waar je kijkt
			draw_colored_polygon(PackedVector2Array([sp.pos * PX, sp.pos * PX + Vector2.from_angle(sp.hoek - 0.87) * 80.0, sp.pos * PX + Vector2.from_angle(sp.hoek) * 92.0, sp.pos * PX + Vector2.from_angle(sp.hoek + 0.87) * 80.0]), Color(1.0, 1.0, 0.7, 0.13))
		if k.veilig_tijd <= 0.0 or Time.get_ticks_msec() % 200 < 130:
			Voetgangers2D.teken(self, sp, sp.pos * PX - Vector2(0, k.z * 5.0), sp.hoek)
	# De zeilen hangen over het dek heen; aan boord zie je er bijna doorheen.
	draw_set_transform(midden, h)
	for m: Array in [[45.0, 42.0], [-40.0, 37.0]]:
		var u: float = m[0]
		var half: float = m[1]
		draw_colored_polygon(PackedVector2Array([Vector2(u, -half), Vector2(u + 11, -half * 0.5), Vector2(u + 14, 0), Vector2(u + 11, half * 0.5), Vector2(u, half)]), Color(0.6, 1.0, 0.85, 0.25 if k.aan_dek() else 0.7))
		draw_line(Vector2(u, -half), Vector2(u, half), HOUT.darkened(0.5), 2.0)
		Voetgangers2D.rondje(self, Vector2(u, 0), 3.0, HOUT.darkened(0.5))
	draw_set_transform(Vector2.ZERO)


func _tekst(p: Vector2, t: String, groot: int) -> void:
	draw_string_outline(ThemeDB.fallback_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 3, Color(0.02, 0.15, 0.12))
	draw_string(ThemeDB.fallback_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, Color(0.85, 1.0, 0.92))
