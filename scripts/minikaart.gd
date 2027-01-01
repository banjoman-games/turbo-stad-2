class_name Minikaart
extends Control
## Ronde minikaart linksonder. In 3D draait hij mee (jouw rijrichting is boven), in 2D is het noorden boven.

const MAAT := 190.0
const STRAAL := 130.0               ## zoveel meter zie je om je heen

const SHADER := """
shader_type canvas_item;
uniform sampler2D kaart : filter_linear, repeat_disable;
uniform vec2 midden;                // in meters
uniform float draai;
uniform float straal;
uniform float grootte;
uniform vec2 oorsprong;

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	float c = cos(draai);
	float s = sin(draai);
	vec2 p = (midden + vec2(q.x * c - q.y * s, q.x * s + q.y * c) * straal - oorsprong) / grootte;
	vec3 kleur = texture(kaart, p).rgb;
	if (p.x < 0.0 || p.y < 0.0 || p.x > 1.0 || p.y > 1.0) kleur = vec3(0.1, 0.3, 0.55);
	kleur = mix(kleur, vec3(0.08), smoothstep(0.93, 0.95, r));
	COLOR = vec4(kleur, 0.95 * (1.0 - smoothstep(0.98, 1.0, r)));
}
"""

var spel: Spel
var _mat := ShaderMaterial.new()
var _tekens := Control.new()
var _draai := 0.0
var _hud: Hud
var _land := -1


func start(s: Spel, hud: Hud) -> void:
	spel = s
	_hud = hud
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	offset_left = 18.0
	offset_right = 18.0 + MAAT
	offset_top = -18.0 - MAAT
	offset_bottom = -18.0
	var vlak := ColorRect.new()
	vlak.set_anchors_preset(PRESET_FULL_RECT)
	vlak.mouse_filter = MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	_mat.set_shader_parameter("straal", STRAAL)
	vlak.material = _mat
	add_child(vlak)
	_tekens.set_anchors_preset(PRESET_FULL_RECT)
	_tekens.mouse_filter = MOUSE_FILTER_IGNORE
	_tekens.draw.connect(_teken)
	add_child(_tekens)


func _process(_dt: float) -> void:
	if spel == null or not is_visible_in_tree():
		return
	if _land != VerreLanden.van(spel.speler_pos()):
		_land = VerreLanden.van(spel.speler_pos())
		var kaart := _hud.kaart(_land)
		_mat.set_shader_parameter("kaart", kaart.get_texture())
		_mat.set_shader_parameter("grootte", kaart.gebied.size.x)
		_mat.set_shader_parameter("oorsprong", kaart.gebied.position)
	var kijk := spel.speler.hoek if spel.te_voet else spel.auto.hoek
	_draai = 0.0 if spel.van_boven else kijk + PI * 0.5
	_mat.set_shader_parameter("midden", spel.speler_pos())
	_mat.set_shader_parameter("draai", _draai)
	_tekens.queue_redraw()


## Waar op de minikaart ligt p? Te ver weg: op de rand.
func _plek(p: Vector2, op_de_rand := false) -> Vector2:
	var q := (p - spel.speler_pos()).rotated(-_draai) / STRAAL
	if op_de_rand and q.length() > 0.88:
		q = q.normalized() * 0.88
	return (q * 0.5 + Vector2(0.5, 0.5)) * MAAT


func _teken() -> void:
	# De route naar het missiedoel
	var midden := Vector2.ONE * MAAT * 0.5
	var lijn := PackedVector2Array()
	for p in (spel.missies.route if spel.missies.actief or not spel.treintje.rijdt_zelf() else spel.treintje.route):
		var q := _plek(p)
		if q.distance_to(midden) < MAAT * 0.455:
			lijn.append(q)
		else:
			if lijn.size() > 1:
				_tekens.draw_polyline(lijn, Color(0.75, 0.2, 1.0), 4.0)
			lijn.clear()
	if lijn.size() > 1:
		_tekens.draw_polyline(lijn, Color(0.75, 0.2, 1.0), 4.0)
	for h in spel.buslijn.haltes:
		var p := _plek(h.pos)
		if p.distance_to(Vector2.ONE * MAAT * 0.5) < MAAT * 0.45:
			_tekens.draw_circle(p, 4.0, Color.WHITE)
			_tekens.draw_circle(p, 3.0, Buslijn.KLEUR)
	if _land == VerreLanden.Land.THUIS:
		teken_letter(_tekens, _plek(spel.gebouwen.winkelcentrum.pos, true), "P", Color(0.9, 0.2, 0.35))
		if spel.gezond.ziekenhuis_pos.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(spel.gezond.ziekenhuis_pos, true), "Z", Color(0.8, 0.1, 0.15))
		if Circuit.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			var vera := _plek(Circuit.plek(Circuit.VERA), true)
			teken_letter(_tekens, vera, "Q", Circuit.LETTER)
			for c in spel.races.rijders:
				if c.nr > 0:
					_tekens.draw_circle(_plek(c.auto.pos, false), 3.5, Circuit.KLEUREN[c.nr])
		if Dierentuin.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Dierentuin.MIDDEN, true), "O", Dierentuin.LETTER)
		if Camping.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Camping.MIDDEN, true), "Δ", Camping.LETTER)
		if Knalplein.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Knalplein.MIDDEN, true), "★", Knalplein.LETTER)
		if spel.optocht.te_zien():                 # de hele stoet als gekleurde stipjes
			for l in spel.optocht.stoet:
				_tekens.draw_circle(_plek(l.pop.pos, false), 2.0, Optocht.LETTER)
			if spel.optocht.pech != "":
				teken_letter(_tekens, _plek(spel.optocht.pechplek(), true), "!", Color(0.85, 0.15, 0.1))
		if Ontsnapping.PAD.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Ontsnapping.PAD, true), "C", Color(0.3, 0.3, 0.33))
		for q: Array in spel.ontsnapping.sporen():  # hier ergens zit er een
			var r: float = q[1] / STRAAL * MAAT * 0.5
			if r > 0.0:
				var p := _plek(q[0], true)
				_tekens.draw_circle(p, r, Color(1.0, 0.55, 0.1, 0.35))
				_tekens.draw_arc(p, r, 0.0, TAU, 24, Color(1.0, 0.7, 0.2), 1.5)
			else:
				_tekens.draw_circle(_plek(q[0], true), 5.0, Color(1.0, 0.25, 0.1))
		for st in spel.treintje.stations:          # het pretparktreintje
			if st.perron.distance_to(spel.speler_pos()) < 400.0:
				teken_letter(_tekens, _plek(st.perron, true), "S", Treintje.LETTER)
		for w in spel.treintje.wagons:
			_tekens.draw_circle(_plek(w.pos, false), 2.5, w.kleur) if w.pos.distance_to(spel.speler_pos()) < STRAAL * 0.85 else null
		if spel.hondenles.zaak.baas.sta.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(spel.hondenles.zaak.baas.sta, true), "E", Color(0.75, 0.4, 0.1))
		if Kraam.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Kraam.MIDDEN, true), "Ψ", Kraam.LETTER)
		if Zeepkist.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Zeepkist.MIDDEN, true), "#", Zeepkist.LETTER)
		if Boomhut.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Boomhut.MIDDEN, true), "♣", Boomhut.LETTER)
			for q in spel.boomhut.planken:
				_tekens.draw_circle(_plek(Vector2(q.x, q.y), true), 3.0, Color(1.0, 0.85, 0.25))
		if spel.schatjacht.baas.sta.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(spel.schatjacht.baas.sta, true), "?", Schatjacht.LETTER)
		if Hondenschool.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Hondenschool.MIDDEN, true), "D", Hondenschool.LETTER)
		if Hondenshow.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Hondenshow.MIDDEN, true), "Y", Hondenshow.LETTER)
		if Achtbaan.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Achtbaan.MIDDEN, true), "U", Achtbaan.LETTER)
		if Zwembad.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Zwembad.MIDDEN, true), "L", Zwembad.LETTER)
		if Kermis.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Kermis.MIDDEN, true), "R", Kermis.LETTER)
		if Kazerne.MIDDEN.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(Kazerne.MIDDEN, true), "K", Color(0.75, 0.25, 0.05))
		for b in [[spel.vuilnisdienst.baas, "F", GroteKaart.FRED], [spel.taxidienst.baas, "X", GroteKaart.TAXI], [spel.havendienst.baas, "M", GroteKaart.HAVEN], [spel.bezorgdienst.baas, "J", GroteKaart.JAN], [spel.busdienst.baas, "1", Buslijn.KLEUR], [spel.treindienst.baas, "N", GroteKaart.TRUUS]]:
			if b[0].plek[0].distance_to(spel.speler_pos()) < 400.0:
				teken_letter(_tekens, _plek(b[0].plek[0], true) + (Vector2(0, 14) if b[1] == "J" else Vector2.ZERO), b[1], b[2])      # J: naast de Å van Shitea
	for b in spel.bureaus.lijst:
		if b.pos.distance_to(spel.speler_pos()) < STRAAL * 0.85:
			teken_letter(_tekens, _plek(b.pos), "B", Color(0.15, 0.3, 0.8))
	for s in spel.gebouwen.steigers:
		if s.eind.distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(s.eind, true), "H", Color(0.1, 0.25, 0.5))
	for s in spel.spoor.stations:
		if spel.spoor.pos(s.s).distance_to(spel.speler_pos()) < 400.0:
			teken_letter(_tekens, _plek(spel.spoor.pos(s.s), true), "T", Color(0.75, 0.5, 0.0))
	if Vliegveld.TERMINAL.distance_to(spel.speler_pos()) < 700.0:
		teken_letter(_tekens, _plek(Vliegveld.TERMINAL, true), "V", Color(0.1, 0.45, 0.55))
	elif _land != VerreLanden.Land.THUIS:
		if _land == VerreLanden.Land.BRRRLAND:
			teken_letter(_tekens, _plek(Skipiste.plek(Skipiste.LIFT_IN), true), "S", Skipiste.LETTER)
			teken_letter(_tekens, _plek(Sledebaan.plek(Sledebaan.BAAS), true), "G", Sledebaan.LETTER)
		else:
			teken_letter(_tekens, _plek(Kamelenbaan.plek(Kamelenbaan.BAAS), true), "K", Kamelenbaan.LETTER)
			teken_letter(_tekens, _plek(Kamelenbaan.voor_de_poort(), true), "P", Piramide.KLEUR)
		teken_letter(_tekens, _plek(VerreLanden.balie(_land), true), "V", Color(0.1, 0.45, 0.55))
	for w in spel.winkels.winkels:
		if w.pos.distance_to(spel.speler_pos()) < STRAAL * 0.85:
			teken_letter(_tekens, _plek(w.pos), w.letter, w.kleur)
	for v in spel.hulp.dienst.vuren:                # de brand van jouw dienst
		if spel.hulp.dienst.staat > Dienst.Staat.SLAAP:
			_tekens.draw_circle(_plek(v.pos, true), 5.0, Color(1.0, 0.85, 0.3))
			_tekens.draw_circle(_plek(v.pos, true), 3.5, Color(0.95, 0.35, 0.05))
	for w in spel.politie.wagens:
		_tekens.draw_circle(_plek(w.auto.pos, true), 5.0, Color.WHITE)
		_tekens.draw_circle(_plek(w.auto.pos, true), 4.0, Color(0.15, 0.3, 1.0))
	if spel.politie.versperring:
		var p := _plek(spel.politie.versperring.pos, true)
		_tekens.draw_rect(Rect2(p - Vector2(7, 3), Vector2(14, 6)), Color.WHITE)
		_tekens.draw_rect(Rect2(p - Vector2(6, 2), Vector2(12, 4)), Color(0.85, 0.12, 0.1))
	for v in spel.lucht.vluchten:                  # andere vliegtuigen: een wit vliegtuigje
		var p := _plek(v.auto.pos)
		if p.distance_to(Vector2.ONE * MAAT * 0.5) < MAAT * 0.46:
			var r := Vector2.from_angle(v.auto.hoek - _draai) * 6.0
			_tekens.draw_line(p - r, p + r, Color.WHITE, 2.5)
			_tekens.draw_line(p - r.orthogonal(), p + r.orthogonal(), Color.WHITE, 2.0)
	if spel.politie.heli:
		var p := _plek(spel.politie.heli.auto.pos, true)
		for d: Vector2 in [Vector2(7, 7), Vector2(7, -7)]:
			_tekens.draw_line(p - d, p + d, Color.WHITE, 4.0)
			_tekens.draw_line(p - d, p + d, Color(0.15, 0.3, 1.0), 2.0)
		_tekens.draw_circle(p, 3.5, Color(0.15, 0.3, 1.0))
	if spel.te_voet and VerreLanden.van(spel.auto.pos) == _land:
		teken_letter(_tekens, _plek(spel.auto.pos, true), "A", spel.auto.kleur.darkened(0.1))
	if spel.missies.actief and spel.missies.wijs() != Vector2.INF:
		teken_letter(_tekens, _plek(spel.missies.wijs(), true), "!", Color(0.85, 0.6, 0.0))
	var kijk := spel.speler.hoek if spel.te_voet else spel.auto.hoek
	teken_pijl(_tekens, Vector2.ONE * MAAT * 0.5, kijk - _draai, 9.0)
	_tekens.draw_string_outline(ThemeDB.fallback_font, _plek(spel.speler_pos() + Vector2(0, -STRAAL * 0.86)) + Vector2(-5, 5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color.BLACK)
	_tekens.draw_string(ThemeDB.fallback_font, _plek(spel.speler_pos() + Vector2(0, -STRAAL * 0.86)) + Vector2(-5, 5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15)


static func teken_pijl(op: CanvasItem, p: Vector2, hoek: float, maat: float) -> void:
	var punten := PackedVector2Array([Vector2(1.2, 0), Vector2(-0.8, 0.8), Vector2(-0.4, 0), Vector2(-0.8, -0.8)])
	for i in 4:
		punten[i] = p + punten[i].rotated(hoek) * maat
	op.draw_colored_polygon(punten, Color(1.0, 0.95, 0.2))
	punten.append(punten[0])
	op.draw_polyline(punten, Color.BLACK, 1.5, true)


static func teken_letter(op: CanvasItem, p: Vector2, letter: String, kleur: Color) -> void:
	op.draw_circle(p, 9.0, Color.WHITE)
	op.draw_circle(p, 7.5, kleur)
	op.draw_string(ThemeDB.fallback_font, p + Vector2(-4.5, 5), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
