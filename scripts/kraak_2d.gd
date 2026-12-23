class_name Kraak2D
extends Node2D
## De eindmissie van bovenaf: de grot (stenen, fakkels, kluis), de uitbarsting, het team en het feest.
## Leest alleen uit spel.kraak. Drie lagen: deze node (op de grond), `_gloed` (licht, optellend) en
## `_boven` (vuur, rook, vallende brokken en confetti: over daken en boomkruinen heen).
## Is er niets van in beeld, dan wordt er niets getekend.

const PX := Wereld2D.PX
const VUURBALLEN := 46
const ROOKWOLKEN := 16
const VOET := Color(0.86, 0.84, 0.8)

var spel: Spel
var _gloed := Node2D.new()
var _boven := Node2D.new()
var _leeg := true
var _tijd := 0.0
var _zicht := Rect2()                ## wat er in beeld is (m)
var _grot_dichtbij := false
var _fel := Color.WHITE              ## maakt een kleur 's nachts feller, tegen het donker van Lichten2D in
var _standen := {}                   ## zie Kraak3D.rolstand()
var _kei := Kraak3D.rots_vlakken(80)
var _brokje := Kraak3D.rots_vlakken(20)
var _licht_tex := Lichten3D.vlek_textuur()
var _vuur_tex := _rondje([0.0, 0.35, 0.7, 0.92, 1.0], [Color(1.0, 0.95, 0.6), Color(1.0, 0.8, 0.25), Color(1.0, 0.42, 0.05), Color(0.8, 0.12, 0.02), Color(0.8, 0.12, 0.02, 0.0)])
var _rook_tex := _rondje([0.0, 0.6, 0.85, 1.0], [Color.WHITE, Color(0.8, 0.8, 0.8), Color(0.7, 0.7, 0.7, 0.6), Color(0.7, 0.7, 0.7, 0.0)])
var _feest_was := 0.0
var _feest_tijd := 0.0


func start(s: Spel) -> void:
	spel = s
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_gloed.name = "Gloed"
	_gloed.material = mat
	_gloed.draw.connect(_teken_gloed)
	add_child(_gloed)
	_boven.name = "Boven"
	_boven.z_index = 2
	_boven.draw.connect(_teken_boven)
	add_child(_boven)


func _process(dt: float) -> void:
	if spel == null:
		return
	var k := spel.kraak
	if k.feest > _feest_was + 0.5:             # een nieuw feestje
		_feest_tijd = 0.0
	_feest_was = k.feest
	_feest_tijd += dt
	_tijd += dt
	var z := get_canvas_transform().affine_inverse() * get_viewport_rect()
	_zicht = Rect2(z.position / PX, z.size / PX)
	_grot_dichtbij = _zicht.grow(8.0).intersects(Rect2(Kraak.GROT - Vector2(8, 6), Vector2(16, 22)))
	var leeg := not (_grot_dichtbij or _vulkaan_in_beeld() or not k.brokken.is_empty() or not k.maats.is_empty()
			or ((k.feest > 0.0 or k.schat == 2) and _zicht.grow(14.0).has_point(k.feest_plek)))
	if not leeg or not _leeg:                  # ook nog één keer om alles weg te vegen
		queue_redraw()
		_gloed.queue_redraw()
		_boven.queue_redraw()
	_leeg = leeg
	if not leeg:
		_gloed.modulate = _tegen_donker()
		_boven.modulate = _gloed.modulate
		_fel = Color.WHITE.lerp(_gloed.modulate, 0.75)


func _vulkaan_in_beeld() -> bool:
	return spel.kraak.uitbarsting > 0.01 and _zicht.grow(110.0).has_point(Eilanden.HOED)


## 's Nachts maakt Lichten2D alles donker; vuur moet dan juist fel blijven.
func _tegen_donker() -> Color:
	var kl := spel.klimaat
	var c := Color.WHITE.lerp(Lichten2D.SCHEMER_KLEUR, kl.schemer() * 0.8).lerp(Lichten2D.NACHT_KLEUR, kl.nacht())
	return Lichten2D._feller(Color.WHITE, c)


# ---------------------------------------------------------------- op de grond

func _draw() -> void:
	if spel == null or _leeg:
		return
	var k := spel.kraak
	for b in k.brokken:
		_teken_vlek(b)
	if _grot_dichtbij:
		_teken_kluis(k)
		_teken_stenen(k)
		for f in Kraak3D.FAKKELS:
			var p := (Kraak.GROT + Vector2(f.x, f.z)) * PX
			draw_circle(p + Vector2(2, 2), 3.2, Color(0, 0, 0, 0.3))
			draw_circle(p, 3.0, Color(0.2, 0.2, 0.22))
	if k.schat == 2:
		_teken_goud(k.feest_plek * PX, 3.4)
	for m in k.maats:
		Voetgangers2D.teken(self, m, m.pos * PX, m.hoek)


## Vaste rand = daarbinnen word je geraakt; de rode vlek groeit tot de klap.
func _teken_vlek(b: Kraak.Brok) -> void:
	var p := b.pos * PX
	var r := Kraak.RAAK * PX
	if b.tijd < Kraak.VAL_TIJD:
		var f := b.tijd / Kraak.VAL_TIJD
		draw_circle(p, r, Color(0.95, 0.06, 0.03, 0.25) * _fel)
		draw_circle(p, r * f, Color(0.95, 0.08, 0.04, 0.7) * _fel)
		draw_arc(p, r, 0.0, TAU, 28, Color(1.0, 0.3, 0.1, 0.75 + 0.25 * sin(f * f * 50.0)) * _fel, 2.0)
		return
	var na := (b.tijd - Kraak.VAL_TIJD) / 2.5
	draw_circle(p, r * 0.75, Color(0.1, 0.05, 0.04, 0.5 * (1.0 - na)))


func _teken_kluis(k: Kraak) -> void:
	var m := Kraak.KLUIS * PX
	var r := Kraak3D.KLUIS_STRAAL * PX
	var staal := Kraak3D.STAAL
	# Het gat in de ring, met de rand eromheen.
	draw_rect(Rect2(m.x - r - 5.5, m.y - 6.0, r * 2.0 + 11.0, 10.0), staal.darkened(0.25))
	draw_rect(Rect2(m.x - r, m.y - 6.0, r * 2.0, 8.5), Color(0.07, 0.06, 0.07))
	if k.schat == 0 and k.kluis_open > 0.3:
		_teken_goud(m + Vector2(0, -1.5), 0.8)
	# De deur, van bovenaf een dikke balk aan een scharnier, met het wiel erop.
	var om := Kraak3D.deur_hoek(k.kluis_open)
	draw_set_transform(m + Vector2(r + 1.0, -6.0), om)
	draw_rect(Rect2(-r * 2.0 - 1.0, -3.4, r * 2.0 + 1.0, 3.6), staal)
	draw_rect(Rect2(-r * 1.74 - 1.0, -4.6, r * 1.48, 1.4), staal.lightened(0.2))
	draw_rect(Rect2(-r - 8.2, -6.6, 14.4, 1.5), Color(0.85, 0.62, 0.22))
	var spaak := cos(minf(k.kluis_open / 0.35, 1.0) * TAU * 1.25) * 9.0          # zo zie je het wiel draaien
	draw_circle(Vector2(-r - 1.0 + spaak, -5.9), 1.3, Color(1.0, 0.82, 0.4))
	draw_circle(Vector2(0, -1.5), 2.4, staal.darkened(0.45))
	draw_set_transform(Vector2.ZERO)


## De stenen zijn dezelfde keien als in 3D: we tekenen de driehoeken die naar boven kijken.
func _teken_stenen(k: Kraak) -> void:
	var punten := PackedVector2Array()
	var kleuren := PackedColorArray()
	for s in k.stenen:
		if s.stuk <= 0.0:
			draw_circle(s.pos * PX + Vector2(3, 3), s.straal * PX, Color(0, 0, 0, 0.3))
			_kei_erbij(punten, kleuren, _kei, Kraak3D.rolstand(_standen, s), s.pos, s.straal)
			continue
		for i in Kraak3D.SCHERVEN:
			var c := Kraak3D.scherf(s, i)
			var hoog := (c.y - s.hoogte) * 0.12
			_kei_erbij(punten, kleuren, _brokje, Basis(Vector3(sin(i * 2.0), cos(i * 3.0), 0.5).normalized(), i + s.stuk * 6.0), Vector2(c.x, c.z), c.w * (1.0 + hoog))
	if k.stenen.is_empty():
		_standen.clear()
	if punten.is_empty():
		return
	var nummers := PackedInt32Array(range(punten.size()))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), nummers, punten, kleuren)


func _kei_erbij(punten: PackedVector2Array, kleuren: PackedColorArray, vlakken: Array, stand: Basis, pos: Vector2, straal: float) -> void:
	if straal < 0.02:
		return
	for d in vlakken:
		var a: Vector3 = stand * d[0]
		var b: Vector3 = stand * d[1]
		var c: Vector3 = stand * d[2]
		var n := (b - a).cross(c - a).normalized()
		if n.dot(a) < 0.0:
			n = -n
		if n.y <= 0.0:
			continue
		var licht := 0.62 + 0.55 * maxf(0.0, n.dot(Vector3(-0.45, 0.7, -0.55)))
		var kleur := Color(0.6, 0.51, 0.48) * licht
		kleur.a = 1.0
		for q: Vector3 in [a, b, c]:
			punten.append((pos + Vector2(q.x, q.z) * straal) * PX)
			kleuren.append(kleur)


## De Gouden Frikandel op zijn voetstuk, langzaam draaiend.
func _teken_goud(p: Vector2, maat: float) -> void:
	var s := maat * PX
	if maat > 1.0:
		draw_rect(Rect2(p + Vector2(4, 4) - Vector2.ONE * 0.36 * s, Vector2.ONE * 0.72 * s), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(p - Vector2.ONE * 0.36 * s, Vector2.ONE * 0.72 * s), VOET.darkened(0.15))
		draw_rect(Rect2(p - Vector2.ONE * 0.3 * s, Vector2.ONE * 0.6 * s), VOET)
		draw_rect(Rect2(p - Vector2.ONE * 0.24 * s, Vector2.ONE * 0.48 * s), Color(0.62, 0.1, 0.16))
	var x := Vector2.from_angle(-_tijd * 0.9) if maat > 1.0 else Vector2.from_angle(sin(_tijd * 0.9) * 0.25)
	var boog := x.orthogonal() * 0.015 * s
	var lijn := PackedVector2Array([p - x * 0.46 * s + boog, p - x * 0.2 * s - boog * 0.4, p + x * 0.2 * s - boog * 0.4, p + x * 0.46 * s + boog])
	for laag in [[0.34, Color(0.62, 0.33, 0.04), 0.0], [0.27, Kraak3D.GOUD, 0.0], [0.07, Color(1.0, 0.95, 0.65), -0.06]]:
		var dik: float = laag[0] * s
		var l := PackedVector2Array()
		for q in lijn:
			l.append(q + Vector2(1, 1) * laag[2] * s)
		draw_polyline(l, laag[1] * _fel, dik)
		for q in l:
			draw_circle(q, dik * 0.5, laag[1] * _fel)


# ---------------------------------------------------------------- licht (optellend)

func _teken_gloed() -> void:
	if spel == null or _leeg:
		return
	var k := spel.kraak
	var n := spel.klimaat.nacht()
	if _grot_dichtbij:
		for i in Kraak3D.FAKKELS.size():
			var f := Kraak3D.FAKKELS[i]
			var p := Kraak.GROT + Vector2(f.x, f.z)
			var flakker := 0.9 + 0.1 * sin(_tijd * 8.0 + i * 3.0) * sin(_tijd * 5.3 + i)
			_vlek(p, 5.0, Color(1.0, 0.55, 0.2) * lerpf(0.3, 0.55, n) * flakker)
			_vlek(p, 0.75 * flakker, Color(1.0, 0.75, 0.3))
			_vlek(p + Vector2(sin(_tijd * 9.0 + i), cos(_tijd * 7.0 + i)) * 0.08, 0.5 * flakker, Color(1.0, 0.8, 0.4))
		if k.schat == 0 and k.kluis_open > 0.3:
			var open := smoothstep(0.3, 1.0, k.kluis_open)
			_vlek(Kraak.KLUIS + Vector2(0, -0.8), 3.2 * open, Color(1.0, 0.7, 0.15) * 0.6)
			_twinkel(Kraak.KLUIS + Vector2(0, -0.2), 0.8, open)
	if k.schat == 2:
		_vlek(k.feest_plek, 4.0, Color(1.0, 0.7, 0.2) * 0.3)
		_twinkel(k.feest_plek, 2.2, 1.0)
	if _vulkaan_in_beeld():
		var u := k.uitbarsting * (0.92 + 0.08 * sin(_tijd * 5.0) * sin(_tijd * 3.1))
		_vlek(Eilanden.HOED, 105.0 * u, Color(1.0, 0.33, 0.05) * 0.75 * u)
	for b in k.brokken:
		var na := (b.tijd - Kraak.VAL_TIJD) / 2.5
		if na >= 0.0:
			_vlek(b.pos, 3.0, Color(1.0, 0.4, 0.06) * maxf(0.0, 1.0 - na))


func _vlek(p: Vector2, r: float, kleur: Color) -> void:
	_gloed.draw_texture_rect(_licht_tex, Rect2((p - Vector2(r, r)) * PX, Vector2(r, r) * 2.0 * PX), false, Color(kleur.r, kleur.g, kleur.b, 1.0))


func _twinkel(p: Vector2, r: float, sterkte: float) -> void:
	for i in 3:
		var l := maxf(0.0, sin(_tijd * 2.6 + i * 2.1)) * sterkte
		var q := (p + Vector2.from_angle(i * 2.3 + 0.5) * r * 0.6) * PX
		var lang := r * PX * 0.55 * l
		for as_: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			_gloed.draw_line(q - as_ * lang, q + as_ * lang, Color(1.0, 0.92, 0.6) * l, 1.5)


# ---------------------------------------------------------------- boven alles

func _teken_boven() -> void:
	if spel == null or _leeg:
		return
	var k := spel.kraak
	if _vulkaan_in_beeld():
		_teken_uitbarsting(k.uitbarsting)
	for b in k.brokken:
		_teken_brok(b)
	if k.feest > 0.0:
		var plek := k.feest_plek * PX
		for i in Kraak3D.CONFETTI:
			var c := Kraak3D.confetti_plek(Kraak3D.confetti_getallen(i), _feest_tijd, _feest_tijd + k.feest)
			if c == Vector4.INF:
				continue
			var groot := 1.0 + c.z * 0.05                    # hoger = dichter bij de camera
			_boven.draw_set_transform(plek + Vector2(c.x, c.y) * PX, c.w * 0.4 + i, Vector2(groot, groot * (0.25 + 0.75 * absf(cos(c.w)))))
			_boven.draw_rect(Rect2(-2.2, -1.5, 4.4, 3.0), _dof(Kraak3D.CONFETTI_KLEUREN[i % Kraak3D.CONFETTI_KLEUREN.size()], 0.75))
		_boven.draw_set_transform(Vector2.ZERO)


## Kleuren die zelf geen licht geven: 's nachts wat donkerder (de laag zelf wordt juist opgelicht).
func _dof(c: Color, nacht: float) -> Color:
	var n := lerpf(1.0, nacht, spel.klimaat.nacht())
	return Color(c.r * n, c.g * n, c.b * n, c.a)


## Vuurballen spuiten naar alle kanten, daaroverheen drijft de rook weg naar het oosten.
func _teken_uitbarsting(u: float) -> void:
	for i in VUURBALLEN:
		var c := Kraak3D.confetti_getallen(i)
		var v0 := lerpf(27.0, 50.0, c.a)
		var duur := 2.0 * v0 / 15.0
		var f := fposmod(_tijd / duur + c.r, 1.0)
		var t := f * duur
		var hoog := (v0 * t - 7.5 * t * t) * u
		var p := Eilanden.HOED + Vector2.from_angle(c.g * TAU) * c.b * 12.0 * (t + 0.4) * u
		var r := lerpf(5.5, 2.2, f) * (1.0 + hoog / 70.0) * u
		_boven.draw_texture_rect(_vuur_tex, Rect2((p - Vector2(r, r)) * PX, Vector2(r, r) * 2.0 * PX), false, Color(1.0, lerpf(1.0, 0.6, f), lerpf(1.0, 0.5, f)))
	for i in ROOKWOLKEN:
		var c := Kraak3D.confetti_getallen(i + 60)
		var oud := fposmod(_tijd / 13.0 + i / float(ROOKWOLKEN), 1.0)
		var p := Eilanden.HOED + Vector2.from_angle(c.g * TAU) * c.b * (8.0 + 20.0 * oud) + Vector2(70.0 * oud * oud + 8.0 * oud, -14.0 * oud)
		var r := lerpf(8.0, 32.0, oud) * (0.75 + 0.5 * c.a) * sqrt(u)
		var grijs := Color(0.16, 0.14, 0.14).lerp(Color(0.34, 0.32, 0.32), oud)
		grijs = _dof(grijs, 0.4) + Color(0.5, 0.14, 0.02, 0.0) * pow(1.0 - oud, 4.0)
		grijs.a = 0.62 * smoothstep(0.0, 0.08, oud) * (1.0 - smoothstep(0.5, 1.0, oud)) * u
		_boven.draw_texture_rect(_rook_tex, Rect2((p - Vector2(r, r)) * PX, Vector2(r, r) * 2.0 * PX), false, grijs)


## Een gloeiende brok: hoe hoger, hoe groter (dichter bij de camera); hij komt uit de richting van de krater.
func _teken_brok(b: Kraak.Brok) -> void:
	var f := minf(b.tijd / Kraak.VAL_TIJD, 1.0)
	var na := clampf((b.tijd - Kraak.VAL_TIJD) / 2.5, 0.0, 1.0)
	var van := Kraak3D.val_richting(b)
	for i in range(2 if f < 1.0 else 0, -1, -1):
		var g := maxf(0.0, 1.0 - f + i * 0.045)
		var p := b.pos + van * g * 16.0
		var r: float = [1.0, 0.75, 0.5][i] * (1.0 + g * 1.6) * (1.0 - smoothstep(0.35, 1.0, na))
		var kleur := Color.WHITE.lerp(Color(0.45, 0.2, 0.2), smoothstep(0.0, 0.7, na))
		_boven.draw_texture_rect(_vuur_tex, Rect2((p - Vector2(r, r)) * PX, Vector2(r, r) * 2.0 * PX), false, kleur)


static func _rondje(plekken: Array, kleuren: Array) -> Texture2D:
	var t := GradientTexture2D.new()
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.gradient = Gradient.new()
	t.gradient.offsets = PackedFloat32Array(plekken)
	t.gradient.colors = PackedColorArray(kleuren)
	return t
