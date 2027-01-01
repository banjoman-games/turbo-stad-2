class_name Treinroof2D
extends Node2D
## De treinroof van bovenaf: de daken, de Klunsbende, jijzelf, de taarten, de goudkist en de lage balk.

const PX := Wereld2D.PX

var spel: Spel
var _was := false


func _process(_dt: float) -> void:
	var nu := spel.treinroof.op_dak()
	if nu or _was:
		queue_redraw()
	_was = nu


func _draw() -> void:
	var r := spel.treinroof
	if not r.op_dak():
		return
	for w in spel.treintje.wagons:                      # de gestreepte daken, over de passagiers heen
		draw_set_transform(w.pos * PX, w.hoek)
		for i in 8:
			draw_rect(Rect2(-21 + i * 5.25, -9.6, 5.3, 19.2), w.kleur if i % 2 == 0 else Color(0.96, 0.94, 0.88))
		draw_rect(Rect2(-21, -9.6, 42, 19.2), w.kleur.darkened(0.4), false, 1.0)
	draw_set_transform(Vector2.ZERO)
	var gepakt := r.fase == Treinroof.Fase.FEEST or r.fase == Treinroof.Fase.UIT and r._gelukt
	if not gepakt:
		_kist(r.plaats(Treinroof.KIST_U + 0.35, 0.0, 0.0))
	for b in r.bende:
		if b.staat == Treinroof.Staat.WEG:
			continue
		Voetgangers2D.teken(self, b.pop, b.pop.pos * PX, b.pop.hoek)
		_masker(b.pop)
		if b.staat == Treinroof.Staat.DUIZELIG:
			for k in 3:
				var q := b.pop.pos * PX + Vector2.from_angle(Time.get_ticks_msec() * 0.006 + k * TAU / 3.0) * 6.5
				draw_rect(Rect2(q - Vector2(1.2, 1.2), Vector2(2.4, 2.4)), Color(1.0, 0.9, 0.2))
		elif b.staat == Treinroof.Staat.DUW:
			_letter(b.pop.pos * PX + Vector2(-2, -9), "!", 14, Color(1.0, 0.3, 0.2))
	var sp := spel.speler
	if r.veilig_tijd <= 0.0 or Time.get_ticks_msec() % 200 < 130:
		draw_set_transform(sp.pos * PX)
		Voetgangers2D.rondje(self, Vector2(2, 2) * (1.0 + r.z * 3.0), 4.5, Color(0, 0, 0, 0.3))
		Voetgangers2D.teken(self, sp, sp.pos * PX - Vector2(0, r.z * 4.0), sp.hoek)
		if sp.bukt:
			_letter(sp.pos * PX + Vector2(-9, 13), "bukt", 9, Color.WHITE)
		if r.taart_op > 0.0:
			Voetgangers2D.rondje(self, sp.pos * PX + sp.vooruit() * 1.6, 1.8, Color(1, 0.97, 0.92))
	if gepakt:
		_kist(r.plaats(r.u + 0.5, r.y, 2.0))
	for t in r.taarten:
		var q: Vector2 = r.plaats(t.u, t.y, t.z)[0] * PX
		Voetgangers2D.rondje(self, q + Vector2(2, 2), 2.2, Color(0, 0, 0, 0.25))
		Voetgangers2D.rondje(self, q, 2.3, Color(0.85, 0.62, 0.35))
		Voetgangers2D.rondje(self, q, 1.6, Color(1.0, 0.97, 0.92))
		Voetgangers2D.rondje(self, q, 0.6, Color(0.9, 0.1, 0.15))
	if r.balk_u != INF:
		draw_set_transform(Vector2(r.balk_plek.x, r.balk_plek.z) * PX, r.balk_hoek)
		for i in 11:
			draw_rect(Rect2(-1.6, 33.5 - i * 5.0, 3.2, 5.0), Color(0.98, 0.8, 0.1) if i % 2 == 0 else Color(0.1, 0.1, 0.12))
		draw_rect(Rect2(-2.4, 34, 4.8, 4.8), Color(0.35, 0.36, 0.4))
		draw_set_transform(Vector2.ZERO)


func _masker(p: Poppetje) -> void:
	var d := p.vooruit()
	draw_line(p.pos * PX + d * 1.9 - d.orthogonal() * 1.6, p.pos * PX + d * 1.9 + d.orthogonal() * 1.6, Color(0.05, 0.05, 0.07), 1.3)


func _kist(w: Array) -> void:
	draw_set_transform(w[0] * PX, w[2])
	draw_rect(Rect2(-3, -4.4, 6, 8.8), Color(0.45, 0.28, 0.14))
	draw_rect(Rect2(-2.1, -3.5, 4.2, 7), Color(1.0, 0.82, 0.25))
	draw_set_transform(Vector2.ZERO)


func _letter(p: Vector2, t: String, groot: int, kleur: Color) -> void:
	draw_string_outline(ThemeDB.fallback_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 4, Color(0.15, 0.02, 0.02))
	draw_string(ThemeDB.fallback_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, kleur)
