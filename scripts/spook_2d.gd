class_name Spook2D
extends Node2D
## De binnenkant van het spookhuis van bovenaf. Alleen wat dicht bij het karretje is, krijgt licht. Leest alleen uit Spookrit.

const PX := Wereld2D.PX
const LICHT := 11.0                  ## zo ver schijnt de lamp (m)

var spel: Spel
var trilling: Trilling
var _camera := Camera2D.new()


func start(s: Spel) -> void:
	spel = s
	add_child(_camera)
	zet_actief(false)


func zet_actief(aan: bool) -> void:
	visible = aan
	_camera.enabled = aan
	process_mode = Node.PROCESS_MODE_INHERIT if aan else Node.PROCESS_MODE_DISABLED
	if aan:
		_camera.make_current()
		_process(0.0)
		_camera.reset_smoothing()


func _process(_dt: float) -> void:
	if not spel.spook.bezig:
		return
	_camera.zoom = Vector2.ONE * get_viewport_rect().size.y / (17.0 * PX)
	_camera.position = _p(spel.spook.s + 1.5, 0.0)
	_camera.offset = trilling.duw() * 12.0 / _camera.zoom.x
	queue_redraw()


static func _p(m: float, opzij: float) -> Vector2:
	var t := Spookrit.stand(m)
	return Vector2(t.origin.x + t.basis.z.x * opzij, t.origin.z + t.basis.z.z * opzij) * PX


func _licht(m: float) -> float:
	return clampf(1.15 - absf(m - spel.spook.s - 1.5) / LICHT, 0.0, 1.0)


func _tint(k: Color, m: float) -> Color:
	return Color(0.02, 0.01, 0.04).lerp(k, _licht(m))


func _draw() -> void:
	var r := spel.spook
	if not r.bezig:
		return
	var mid := _camera.position
	draw_rect(Rect2(mid - Vector2(900, 900), Vector2(1800, 1800)), Color(0.02, 0.01, 0.04))
	const B := Spookrit.BREED
	for i in range(floori(r.s - LICHT), ceili(r.s + LICHT + 3.0)):
		var m := i + 0.5
		draw_colored_polygon([_p(i, -B), _p(i + 1.03, -B), _p(i + 1.03, B), _p(i, B)], _tint(Spook3D.vloerkleur(m), m))
		for kant: float in [-B, B]:
			draw_line(_p(i, kant), _p(i + 1.03, kant), _tint(Spook3D.muurkleur(m).lightened(0.15), m), 5.0)
		for kant: float in [-0.4, 0.4]:
			draw_line(_p(i, kant), _p(i + 1.03, kant), _tint(Color(0.6, 0.6, 0.65), m), 1.0)
		if posmod(i - 2, 6) == 0:                              # kaarsen
			var c := _p(i, 2.6 if posmod((i - 2) / 6, 2) else -2.6)
			draw_circle(c, 6.0, Color(1.0, 0.7, 0.2, 0.18 * _licht(m)))
			draw_circle(c, 1.4, _tint(Color(1.0, 0.8, 0.3), m))
	for m: float in Spookrit.DEUREN:
		if absf(m - r.s) < LICHT:
			var open := clampf((r.s + 1.9 - m) / 0.8, 0.0, 1.0) * (1.0 - smoothstep(m + 3.0, m + 6.0, r.s))
			for kant: float in [-1.0, 1.0]:
				var scharnier := _p(m, B * kant)
				var dicht := _p(m, 0.05 * kant) - scharnier
				draw_line(scharnier, scharnier + dicht.rotated(kant * open * 1.45), _tint(Color(0.6, 0.2, 0.2), m), 3.0)
	_skelet(Spookrit.SKELET, false, r)
	_skelet(Spookrit.SKELET_TERUG, r.terug, r)
	for m: float in Spookrit.HOOFD_OP:
		draw_set_transform(_p(m, -2.5), Spookrit.stand(m).basis.get_euler().y * -1.0)
		draw_rect(Rect2(-5.5, -4.0, 11.0, 8.0), _tint(Spook3D.HOUT.lightened(0.15), m))
		draw_set_transform(Vector2.ZERO)
	if not r.hoofd:
		_schedel(_p(r.hoofd_op, -2.3), r.hoofd_op)
	_kar(r)
	for i in Spookrit.SPOKEN.size():
		_spook(i, r)


func _tekst(p: Vector2, tekst: String, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	var regels := tekst.split("\n")
	draw_set_transform(p, 0.0, Vector2.ONE / _camera.zoom)
	for i in regels.size():
		var q := Vector2(-f.get_string_size(regels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x * 0.5, i * 26.0)
		draw_string_outline(f, q, regels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, Color(0.1, 0.02, 0.15))
		draw_string(f, q, regels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, kleur)
	draw_set_transform(Vector2.ZERO)


func _schedel(p: Vector2, m: float) -> void:
	draw_circle(p, 2.4, _tint(Spook3D.BOT, m))
	for x: float in [-0.9, 0.9]:
		draw_circle(p + Vector2(x, 0.4), 0.6, Color.BLACK)


func _skelet(m: float, met_hoofd: bool, r: Spookrit) -> void:
	if absf(m - r.s) > LICHT:
		return
	var p := _p(m, -1.9)
	draw_line(p - Vector2(3.5, 0), p + Vector2(3.5, 0), _tint(Spook3D.BOT, m), 1.6)
	draw_line(p - Vector2(0, 1.5), p + Vector2(0, 1.5), _tint(Spook3D.BOT, m), 1.6)
	if met_hoofd:
		_schedel(p, m)
	if r.s > m - 7.5 and r.s < m + 0.5:
		_tekst(p - Vector2(0, 14), r.skelet_zegt(m == Spookrit.SKELET), Color.WHITE)


func _kar(r: Spookrit) -> void:
	var t := Spookrit.stand(r.s)
	draw_set_transform(Vector2(t.origin.x, t.origin.z) * PX, atan2(t.basis.x.z, t.basis.x.x))
	draw_colored_polygon([Vector2(9, -5), Vector2(75, -26), Vector2(75, 26), Vector2(9, 5)], Color(1.0, 0.9, 0.6, 0.08))
	draw_rect(Rect2(-9, -6, 18, 12), Color(0.45, 0.15, 0.6))
	draw_rect(Rect2(-6.5, -4.5, 9, 9), Color(0.7, 0.1, 0.2))
	var p := r.loper
	draw_rect(Rect2(-5, -3, 3, 6), p.shirt)
	for kant: float in [-3.0, 3.0]:
		draw_line(Vector2(-3.5, kant), Vector2(-1.5 if p.juicht else 2.0, kant * (1.6 if p.juicht else 0.8)), p.huid, 1.3)
	draw_circle(Vector2(-3.5, 0), 2.0, p.haar)
	if r.hoofd and not r.terug:
		draw_circle(Vector2(6.0, 3.0), 2.0, Spook3D.BOT)
	draw_set_transform(Vector2.ZERO)
	if r.tijd - r.boe < 0.5 and not r.loper == null:
		_tekst(Vector2(t.origin.x, t.origin.z) * PX - Vector2(0, 11), "BOE!", Color(1.0, 0.85, 0.2))


func _spook(i: int, r: Spookrit) -> void:
	var q: Array = Spookrit.SPOKEN[i]
	var m: float = q[1]
	var bang := r.weg[i] >= 0.0
	var u := clampf((r.tijd - r.weg[i]) / 0.9, 0.0, 1.0) if bang else 0.0
	if r.op[i] < 0.0 or u >= 1.0 or r.s > m + 7.0:
		return
	var op := clampf((r.tijd - r.op[i]) / 0.3, 0.0, 1.0)
	var kant: float = q[2]
	var p := _p(m, kant * (lerpf(3.4, 1.6, op) + u * 2.0))
	var k := (1.0 - u * 0.7) * (op if kant == 0.0 else 1.0)
	var t := Time.get_ticks_msec() * 0.001
	draw_circle(p, 16.0, Color(q[3], 0.15))
	draw_set_transform(p, u * 9.0 + sin(t * 8.0) * 0.1, Vector2.ONE * maxf(k, 0.05))
	match q[0]:
		Spookrit.Soort.SPOOK:
			_laken(4.5)
		Spookrit.Soort.REUS:
			_laken(10.0)
		Spookrit.Soort.SPIN:
			for a in 8:
				draw_line(Vector2.ZERO, Vector2.from_angle(a * TAU / 8.0 + 0.4) * 11.0, Color(0.9, 0.3, 0.5), 1.3)
			draw_circle(Vector2.ZERO, 4.6, Color(0.3, 0.18, 0.36))
			_ogen(1.4, Color(1.0, 0.2, 0.2))
		Spookrit.Soort.VLEERMUIS:
			for b in 7:
				var c := Vector2(sin(b * 1.3) * 13.0, cos(b * 2.1) * 11.0)
				var w := 5.0 * (0.4 + absf(sin(t * 14.0 + b)))
				draw_colored_polygon([c - Vector2(w, 1.5), c + Vector2(0, 1.5), c + Vector2(w, -1.5), c - Vector2(0, 1.0)], Color(0.45, 0.3, 0.6))
		_:
			var lijf: Color = {Spookrit.Soort.VAMPIER: Color(0.25, 0.05, 0.12), Spookrit.Soort.MUMMIE: Color(0.9, 0.87, 0.76), Spookrit.Soort.ZOMBIE: Color(0.45, 0.3, 0.2)}.get(q[0], Color(0.85, 0.65, 0.2))
			var kop: Color = {Spookrit.Soort.VAMPIER: Color(0.82, 0.85, 0.9), Spookrit.Soort.MUMMIE: Color(0.8, 0.77, 0.66)}.get(q[0], Spook3D.GROEN)
			draw_rect(Rect2(-4.5, -2.5, 9, 5), lijf)
			for x: float in [-3.6, 3.6]:
				draw_line(Vector2(x, 0), Vector2(x, 7), kop, 1.6)
			draw_circle(Vector2.ZERO, 2.8, kop)
			_ogen(1.0, Color(1.0, 0.3, 0.2))
	draw_set_transform(Vector2.ZERO)
	if r.s < m + 1.0 or bang:
		_tekst(p - Vector2(0, 18.0 if q[0] != Spookrit.Soort.REUS else 24.0), q[5] if bang else q[4], Color(1.0, 0.9, 0.3) if bang else Color.WHITE)


func _laken(straal: float) -> void:
	for a in 8:
		draw_circle(Vector2.from_angle(a * TAU / 8.0) * straal * 0.75, straal * 0.42, Spook3D.WIT.darkened(0.1))
	draw_circle(Vector2.ZERO, straal * 0.85, Spook3D.WIT)
	_ogen(straal * 0.3, Color.BLACK)


func _ogen(x: float, kleur: Color) -> void:
	for kant: float in [-x, x]:
		draw_circle(Vector2(kant, x * 0.6), x * 0.55, kleur)
