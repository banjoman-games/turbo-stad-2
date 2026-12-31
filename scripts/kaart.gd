class_name Kaart
extends SubViewport
## Tekent het hele eiland één keer als plaatje (PIXELS bij PIXELS), voor de minikaart en de grote kaart.
## De hoogtes worden in de achtergrond uitgerekend; tot die tijd is de kaart alleen wegen op groen.

const STAP := 5                     ## meters per hoogte-punt
const PIXELS := 1536                ## zo groot is het plaatje: 0,6 pixel per meter
const PIXELS_VER := 768             ## voor een ver land

var gebied := Rect2(0, 0, Terrein.GROOTTE, Terrein.GROOTTE)    ## dit stuk van de wereld staat erop
var _n := 0                         ## hoogte-punten per rij
var _spel: Spel
var _taak := -1
var _pixels := PackedByteArray()
var _land: ImageTexture
var _tekenaar := Node2D.new()


func start(spel: Spel, land := 0) -> void:
	_spel = spel
	gebied = VerreLanden.GEBIED[land]
	_n = int(gebied.size.x) / STAP
	var zij := PIXELS if land == VerreLanden.Land.THUIS else PIXELS_VER
	size = Vector2i(zij, zij)
	_tekenaar.scale = Vector2.ONE * zij / gebied.size.x
	_tekenaar.position = -gebied.position * _tekenaar.scale
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_tekenaar.draw.connect(_teken)
	add_child(_tekenaar)
	_spel.geheim_veranderd.connect(_opnieuw)
	_taak = WorkerThreadPool.add_task(_reken, false, "kaart")


func _process(_dt: float) -> void:
	if _taak >= 0 and WorkerThreadPool.is_task_completed(_taak):
		WorkerThreadPool.wait_for_task_completion(_taak)
		_taak = -1
		_land = ImageTexture.create_from_image(Image.create_from_data(_n, _n, false, Image.FORMAT_RGB8, _pixels))
		_pixels = PackedByteArray()
		_tekenaar.queue_redraw()
		render_target_update_mode = SubViewport.UPDATE_ONCE
		set_process(false)


func _opnieuw() -> void:
	_tekenaar.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _exit_tree() -> void:
	if _taak >= 0:
		WorkerThreadPool.wait_for_task_completion(_taak)


## In een achtergrond-thread: kleuren net als in de 2D-weergave, met schaduw op de heuvels.
func _reken() -> void:
	var N := _n
	var h := PackedFloat32Array()
	h.resize((N + 1) * (N + 1))
	for j in N + 1:
		for i in N + 1:
			h[j * (N + 1) + i] = _spel.terrein.ruw(gebied.position + Vector2(i, j) * STAP)
	_pixels.resize(N * N * 3)
	for j in N:
		for i in N:
			var k := j * (N + 1) + i
			var hx := (h[k + 1] - h[k]) / STAP
			var hy := (h[k + N + 1] - h[k]) / STAP
			var c: Color
			if h[k] < 0.0:
				c = Color(0.3, 0.62, 0.75).lerp(Color(0.1, 0.3, 0.55), clampf(-h[k] / 6.0, 0.0, 1.0))
			else:
				c = Terrein.kleur_op(gebied.position + Vector2(i, j) * STAP, h[k], Vector2(hx, hy).length()) * clampf(1.05 + (hx * 0.55 + hy * 0.6) * 0.9, 0.55, 1.4)
			_pixels[(j * N + i) * 3] = clampi(int(c.r * 255.0), 0, 255)
			_pixels[(j * N + i) * 3 + 1] = clampi(int(c.g * 255.0), 0, 255)
			_pixels[(j * N + i) * 3 + 2] = clampi(int(c.b * 255.0), 0, 255)


func _teken() -> void:
	var alles := gebied
	if _land:
		_tekenaar.draw_texture_rect(_land, alles, false)
	else:
		_tekenaar.draw_rect(alles, Color(0.33, 0.52, 0.25))
	if _land and _spel.geheim == 0:                  # nog niet gevonden: gewoon zee
		_tekenaar.draw_circle(Eilanden.GEHEIM, Eilanden.GEHEIM_STRAAL * 1.45, Color8(25, 76, 140))   # precies de zeekleur uit _reken()
	_tekenaar.draw_circle(Eilanden.HOED, Eilanden.LAVA_STRAAL + 4.0, Color(1.0, 0.45, 0.1))
	for keer in 2:                         # eerst alle randen, dan al het wegdek
		for w in _spel.wegen.wegen:
			var hoofd := w.soort == Wegen.Soort.HOOFDWEG
			var kleur := Color(0.2, 0.2, 0.22) if keer == 0 else (Color(1.0, 0.9, 0.55) if hoofd else Color(0.95, 0.95, 0.93))
			_tekenaar.draw_polyline(w.punten, kleur, w.breedte + (5.0 if keer == 0 else 1.0))
		for k in _spel.wegen.kruispunten:
			if keer == 1:
				_tekenaar.draw_circle(k.pos, 5.5, Color(1.0, 0.9, 0.55))
	_tekenaar.draw_polyline(_spel.spoor.punten, Color(0.15, 0.15, 0.2), 11.0)      # de trein: zwart met witte blokjes
	for i in range(0, _spel.spoor.punten.size() - 6, 12):
		_tekenaar.draw_line(_spel.spoor.punten[i], _spel.spoor.punten[i + 5], Color.WHITE, 5.5)
	_tekenaar.draw_rect(Vliegveld.BAAN.grow(2.0), Color(0.2, 0.2, 0.22))
	_tekenaar.draw_dashed_line(Vliegveld.BAAN.get_center() - Vector2(0, 160), Vliegveld.BAAN.get_center() + Vector2(0, 160), Color.WHITE, 3.0, 16.0)
	if gebied.has_point(Circuit.MIDDEN):
		var baan := PackedVector2Array()
		for p in Circuit.lijn:
			baan.append(Circuit.plek(p))
		baan.append(baan[0])
		_tekenaar.draw_polyline(baan, Color(0.95, 0.95, 0.95), 17.0)
		_tekenaar.draw_polyline(baan, Color(0.2, 0.2, 0.22), 12.0)
	if gebied.has_point(Achtbaan.MIDDEN):
		var rail := PackedVector2Array()
		for i in 201:
			var q := Achtbaan.stand(Achtbaan.lengte * i / 200.0).origin
			rail.append(Vector2(q.x, q.z))
		_tekenaar.draw_polyline(rail, Color.WHITE, 7.0)
		_tekenaar.draw_polyline(rail, Achtbaan.ROOD, 4.0)
	if gebied.has_point(Zwembad.MIDDEN):
		_tekenaar.draw_set_transform(Zwembad.MIDDEN, Zwembad.HOEK)
		_tekenaar.draw_rect(Zwembad.TERREIN.grow(1.0), Zwembad.TEGEL)
		for b: Array in Zwembad.BADEN:
			_tekenaar.draw_rect(b[0], Color(0.2, 0.65, 0.95))
		_tekenaar.draw_set_transform(Vector2.ZERO)
	for land in VerreLanden.LANDEN:
		_tekenaar.draw_rect(VerreLanden.vlak(land, VerreLanden.BAAN), Color(0.2, 0.2, 0.22))
	for e in _spel.gebouwen.erven.lijst:
		for v: Array in [[e.wei, Color(0.55, 0.72, 0.36)], [e.akker, Color(0.55, 0.4, 0.24)]]:
			_tekenaar.draw_set_transform(v[0].pos, v[0].hoek)
			_tekenaar.draw_rect(Rect2(-v[0].maat * 0.5, v[0].maat), v[1])
		_tekenaar.draw_set_transform(Vector2.ZERO)
	for g in _spel.gebouwen.gebouwen:
		var kleur := Color(0.9, 0.25, 0.4) if g.soort == Gebouwen.Soort.WINKELCENTRUM else Color(0.62, 0.58, 0.55)
		for l in g.lagen:
			if l.rond:
				_tekenaar.draw_circle(l.pos, l.maat.x * 0.5, kleur)
			else:
				_tekenaar.draw_set_transform(l.pos, l.hoek)
				_tekenaar.draw_rect(Rect2(-l.maat * 0.5, l.maat), kleur)
				_tekenaar.draw_set_transform(Vector2.ZERO)
