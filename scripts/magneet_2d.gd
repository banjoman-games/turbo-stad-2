class_name Magneet2D
extends Node2D
## Containers van bovenaf. Twee keer in Wereld2D: `beweegt` = false voor wat stilstaat (onder de auto's),
## true voor de magneet en wat eraan hangt (erboven).

const PX := Wereld2D.PX
const ZICHT := 170.0

var spel: Spel
var beweegt := false
var _stand := -1
var _midden := Vector2.INF


func _process(_dt: float) -> void:
	if spel == null or not is_visible_in_tree():
		return
	var g := spel.magneet
	if beweegt:
		if g.kabel > 0.0 or not spel.havendienst.vlak.is_empty() or not g.beweegt.is_empty() or _stand != 0:
			_stand = 1 if g.kabel > 0.0 or not spel.havendienst.vlak.is_empty() or not g.beweegt.is_empty() else 0      # nog een keer leeg tekenen
			queue_redraw()
	elif g.stand != _stand or spel.speler_pos().distance_to(_midden) > 40.0:
		_stand = g.stand
		_midden = spel.speler_pos()
		queue_redraw()


func _draw() -> void:
	if spel == null:
		return
	var g := spel.magneet
	if not beweegt:
		var lijst := g.bakken.filter(func(b): return not g.beweegt.has(b) and b.laag.pos.distance_to(_midden) < ZICHT)
		lijst.sort_custom(func(a, b): return a.laag.bodem < b.laag.bodem)
		for b: Magneet.Bak in lijst:
			_bak(b.laag, 0.8)
		return
	var vlak := spel.havendienst.vlak
	if not vlak.is_empty():
		var maat := (Vector2(Gebouwen.CONTAINER.x, Gebouwen.CONTAINER.y) + Vector2(1.0, 1.0)) * PX
		draw_set_transform(vlak.pos * PX, vlak.hoek)
		draw_rect(Rect2(-maat * 0.5, maat), Color(1.0, 0.8, 0.1), false, 4.0)
		draw_set_transform(Vector2.ZERO)
	for b in g.beweegt:
		if b.auto:                                    # die tekent Autos2D
			continue
		var hoog := b.laag.bodem - maxf(Terrein.WATER, spel.terrein.hoogte(b.laag.pos))
		_bak(b.laag, 0.8 + clampf(hoog * 0.3, 0.0, 8.0), clampf(b.zinkt / 3.0, 0.0, 1.0) if b.zinkt > 0.0 else 1.0)
	if g.kabel > 0.15:
		var p := g.plek() * PX
		draw_line(spel.auto.pos * PX, p, Color(0.1, 0.1, 0.12), 1.0)
		draw_circle(p, 10.0, Color(0.2, 0.21, 0.24))
		draw_circle(p, 7.5, Color(0.85, 0.15, 0.12))


func _bak(l: Gebouwen.Laag, schaduw: float, zicht := 1.0) -> void:
	var maat := l.maat * PX
	draw_set_transform(l.pos * PX + Vector2(schaduw, schaduw) * PX * 0.6, l.hoek)
	draw_rect(Rect2(-maat * 0.5, maat), Color(0, 0, 0, 0.28 * zicht))
	draw_set_transform(l.pos * PX, l.hoek)
	draw_rect(Rect2(-maat * 0.5, maat), Color(l.kleur.darkened(0.3), zicht))
	draw_rect(Rect2(-maat * 0.5, maat).grow(-2.0), Color(l.kleur, zicht))
	for i in range(1, 8):                         # ribbels
		var x := -maat.x * 0.5 + maat.x * i / 8.0
		draw_line(Vector2(x, -maat.y * 0.5 + 3.0), Vector2(x, maat.y * 0.5 - 3.0), Color(l.kleur.darkened(0.15), zicht), 1.5)
	draw_set_transform(Vector2.ZERO)
