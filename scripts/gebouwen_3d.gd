class_name Gebouwen3D
extends Node3D
## De gebouwen in 3D: per chunk van 64 m één mesh met alle gebouwen erin (één tekenopdracht).
## Muren en daken krijgen hun kleur via de vertex-kleur; de ramen tekent de shader erop
## (UV = meters langs de muur en omhoog, UV2.x = soort ramen). Dat kost geen extra driehoeken.

const SHADER := """
shader_type spatial;
render_mode cull_back;
uniform float nacht = 0.0;
global uniform float sneeuw_dek;
varying float wit;

void vertex() {
	wit = smoothstep(0.35, 0.7, NORMAL.y);      // alleen op daken
}

uniform vec3 glas : source_color = vec3(0.16, 0.22, 0.32);

void fragment() {
	vec3 c = COLOR.rgb;
	float soort = UV2.x;
	if (soort > 0.5) {
		// cel = afstand tussen ramen (m), raam = deel van de cel dat glas is
		vec2 cel = vec2(3.0, 3.4);
		vec2 raam = vec2(0.62, 0.55);
		float vanaf = 0.8;                    // geen ramen vlak boven de grond
		if (soort > 1.5 && soort < 2.5) {     // huis
			cel = vec2(3.2, 3.0);
			raam = vec2(0.36, 0.4);
			vanaf = 0.6;
		} else if (soort > 2.5) {             // winkel: grote etalages
			cel = vec2(4.5, 11.0);
			raam = vec2(0.86, 0.36);
			vanaf = 0.0;
		}
		vec2 f = UV / cel;
		vec2 b = fwidth(f);
		vec2 rand = (1.0 - raam) * 0.5;
		vec2 in_raam = smoothstep(rand - b, rand + b, fract(f)) * (1.0 - smoothstep(1.0 - rand - b, 1.0 - rand + b, fract(f)));
		float r = in_raam.x * in_raam.y * step(vanaf, UV.y);
		// Ver weg (veel ramen per pixel): het gemiddelde, anders gaat het flikkeren.
		float ver = clamp(max(b.x, b.y) * 2.0 - 0.4, 0.0, 1.0);
		r = mix(r, raam.x * raam.y * 0.8, ver);
		c = mix(c, glas, r * 0.85);
		// 's Nachts brandt in een deel van de ramen licht (elk gebouw anders, door de muurkleur).
		if (nacht > 0.01) {
			vec2 nr = floor(f) + floor(COLOR.rg * 97.0);
			float toeval = fract(sin(dot(nr, vec2(12.9898, 78.233))) * 43758.5453);
			float brandt = mix(step(toeval, soort > 2.5 ? 1.0 : 0.42), 0.42, ver);
			EMISSION = mix(vec3(1.0, 0.62, 0.25), vec3(0.95, 0.8, 0.55), fract(toeval * 7.0)) * r * brandt * nacht * 0.75;
		}
	}
	ALBEDO = mix(c, vec3(0.85, 0.89, 0.95), wit * sneeuw_dek * 0.92);
	ROUGHNESS = 0.85;
}
"""

const ROND_STUKKEN := 16
const OVERSTEEK := 0.4          ## zo ver steekt een puntdak over de muur uit

var _materiaal: ShaderMaterial
var _chunks: Array[MeshInstance3D] = []


func zet_nacht(n: float) -> void:
	_materiaal.set_shader_parameter("nacht", n)


func start(gebouwen: Gebouwen) -> void:
	var sh := Shader.new()
	sh.code = SHADER
	_materiaal = ShaderMaterial.new()
	_materiaal.shader = sh
	for cy in Terrein.CHUNKS:
		for cx in Terrein.CHUNKS_X:
			var lijst := gebouwen.in_chunk(Vector2i(cx, cy))
			if lijst.is_empty():
				continue
			var m := _Bouwer.new()
			for g: Gebouwen.Gebouw in lijst:
				_bouw(m, g)
			var mi := MeshInstance3D.new()
			mi.name = "Gebouwen_%d_%d" % [cx, cy]
			mi.mesh = m.mesh(_materiaal)
			add_child(mi)
			_chunks.append(mi)
	if gebouwen.winkelcentrum:
		_maak_bord(gebouwen)
	Instellingen.veranderd.connect(_pas_instellingen_toe)
	_pas_instellingen_toe()


func _pas_instellingen_toe() -> void:
	for mi in _chunks:
		mi.visibility_range_end = Instellingen.kijkafstand
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Instellingen.schaduwen else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _bouw(m: _Bouwer, g: Gebouwen.Gebouw) -> void:
	for k in g.lagen.size():
		var l := g.lagen[k]
		var top := l.top - (g.nok if g.vorm == Gebouwen.Vorm.HUIS else 0.0)
		if l.rond:
			_cilinder(m, l, top, g)
		else:
			_blok(m, l, top, g, g.vorm != Gebouwen.Vorm.HUIS)
		if g.vorm == Gebouwen.Vorm.HUIS:
			_puntdak(m, l, top, g)


## Een laag mag een eigen kleur hebben (containers, schoorstenen).
static func _muur_kleur(l: Gebouwen.Laag, g: Gebouwen.Gebouw) -> Color:
	return g.kleur if l.kleur.a == 0.0 else l.kleur


static func _dak_kleur(l: Gebouwen.Laag, g: Gebouwen.Gebouw) -> Color:
	return g.dak_kleur if l.kleur.a == 0.0 else l.kleur.darkened(0.15)


## Vier muren en (als plat_dak) een dak.
func _blok(m: _Bouwer, l: Gebouwen.Laag, top: float, g: Gebouwen.Gebouw, plat_dak: bool) -> void:
	var h := l.maat * 0.5
	var hoeken: Array[Vector2] = []
	# Zelfde draairichting als bij de cilinder, anders ziet de videokaart de binnenkant.
	for o in [Vector2(-h.x, -h.y), Vector2(-h.x, h.y), Vector2(h.x, h.y), Vector2(h.x, -h.y)]:
		hoeken.append(l.pos + (o as Vector2).rotated(l.hoek))
	for i in 4:
		m.muur(hoeken[i], hoeken[(i + 1) % 4], l.bodem, top, g.basis, _muur_kleur(l, g), g.ramen if l.kleur.a == 0.0 else Gebouwen.Ramen.GEEN)
	if plat_dak:
		m.vlak([_v3(hoeken[3], top), _v3(hoeken[2], top), _v3(hoeken[1], top), _v3(hoeken[0], top)], _dak_kleur(l, g))


func _cilinder(m: _Bouwer, l: Gebouwen.Laag, top: float, g: Gebouwen.Gebouw) -> void:
	var r := l.maat.x * 0.5
	var punten: Array[Vector2] = []
	for i in ROND_STUKKEN:
		punten.append(l.pos + Vector2.from_angle(-i * TAU / ROND_STUKKEN) * r)
	var omtrek := 0.0
	var stuk := TAU * r / ROND_STUKKEN
	for i in ROND_STUKKEN:
		m.muur(punten[i], punten[(i + 1) % ROND_STUKKEN], l.bodem, top, g.basis, _muur_kleur(l, g), g.ramen if l.kleur.a == 0.0 else Gebouwen.Ramen.GEEN, omtrek, true, l.pos)
		omtrek += stuk
	var dak: Array[Vector3] = []
	for i in range(ROND_STUKKEN - 1, -1, -1):
		dak.append(_v3(punten[i], top))
	m.vlak(dak, _dak_kleur(l, g))


## Puntdak met de nok in de lengte (langs de straat), en twee driehoekige topgevels.
func _puntdak(m: _Bouwer, l: Gebouwen.Laag, muur_top: float, g: Gebouwen.Gebouw) -> void:
	var lx := Vector2.from_angle(l.hoek)
	var ly := lx.orthogonal()
	var hx := l.maat.x * 0.5
	var hy := l.maat.y * 0.5
	var nok := muur_top + g.nok
	var p := l.pos
	# Topgevels (muurkleur, zonder ramen)
	var a := p - lx * hx
	var b := p + lx * hx
	m.vlak([_v3(a + ly * hy, muur_top), _v3(a - ly * hy, muur_top), _v3(a, nok)], g.kleur)
	m.vlak([_v3(b - ly * hy, muur_top), _v3(b + ly * hy, muur_top), _v3(b, nok)], g.kleur)
	# Dakvlakken, met overstek
	var ox := lx * (hx + OVERSTEEK)
	var oy := ly * (hy + OVERSTEEK)
	var zak := g.nok * OVERSTEEK / hy
	var rand := muur_top - zak
	m.vlak([_v3(p - ox + oy, rand), _v3(p + ox + oy, rand), _v3(p + ox, nok), _v3(p - ox, nok)], g.dak_kleur)
	m.vlak([_v3(p + ox - oy, rand), _v3(p - ox - oy, rand), _v3(p - ox, nok), _v3(p + ox, nok)], g.dak_kleur.darkened(0.12))


static func _v3(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x, h, p.y)


## Het bord "City Platzak" op de dakrand boven de ingang.
func _maak_bord(gebouwen: Gebouwen) -> void:
	var g := gebouwen.winkelcentrum
	var top := g.lagen[0].top
	var uit := Vector3(gebouwen.bord_richting.x, 0.0, gebouwen.bord_richting.y)
	var midden := Vector3(gebouwen.bord_pos.x, top + 2.6, gebouwen.bord_pos.y) - uit * 0.6
	var bord := MeshInstance3D.new()
	bord.name = "BordCityPlatzak"
	var doos := BoxMesh.new()
	doos.size = Vector3(26.0, 5.0, 0.8)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.2, 0.35)
	doos.material = mat
	bord.mesh = doos
	add_child(bord)
	bord.look_at_from_position(midden, midden - uit)
	var tekst := Label3D.new()
	tekst.name = "Tekst"
	tekst.text = "City Platzak"
	tekst.font_size = 160
	tekst.outline_size = 24
	tekst.pixel_size = 0.02
	tekst.modulate = Color(1.0, 0.95, 0.5)
	tekst.outline_modulate = Color(0.35, 0.05, 0.12)
	tekst.position = Vector3(0, 0, 0.45)       # net voor de voorkant van het bord
	bord.add_child(tekst)
	# En aan de achterkant ook, dan kun je het vanaf het plein erachter lezen.
	var achter := tekst.duplicate() as Label3D
	achter.position = Vector3(0, 0, -0.45)
	achter.rotation.y = PI
	bord.add_child(achter)


## Verzamelt driehoeken voor één mesh.
class _Bouwer:
	var punten := PackedVector3Array()
	var normalen := PackedVector3Array()
	var kleuren := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()

	## Een muur van a naar b (van buiten gezien van links naar rechts), van bodem tot top.
	## UV = (meters langs de muur, meters boven de grond): daar tekent de shader de ramen op.
	func muur(a: Vector2, b: Vector2, bodem: float, top: float, basis: float, kleur: Color, ramen: int,
			u0 := 0.0, rond := false, midden := Vector2.ZERO) -> void:
		var i := punten.size()
		var lengte := a.distance_to(b)
		var n := (b - a).orthogonal().normalized() * -1.0
		var na := n
		var nb := n
		if rond:
			na = (a - midden).normalized()
			nb = (b - midden).normalized()
		punten.append_array([Vector3(a.x, bodem, a.y), Vector3(b.x, bodem, b.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y)])
		normalen.append_array([Vector3(na.x, 0, na.y), Vector3(nb.x, 0, nb.y), Vector3(nb.x, 0, nb.y), Vector3(na.x, 0, na.y)])
		for k in 4:
			kleuren.append(kleur)
			uv2.append(Vector2(ramen, 0))
		var v0 := bodem - basis
		var v1 := top - basis
		uv.append_array([Vector2(u0, v0), Vector2(u0 + lengte, v0), Vector2(u0 + lengte, v1), Vector2(u0, v1)])
		indices.append_array([i, i + 2, i + 1, i, i + 3, i + 2])

	## Een plat vlak (dak, topgevel): punten tegen de klok in van boven/buiten gezien.
	func vlak(p: Array[Vector3], kleur: Color) -> void:
		var i := punten.size()
		var n := (p[1] - p[0]).cross(p[2] - p[0]).normalized()
		for q in p:
			punten.append(q)
			normalen.append(n)
			kleuren.append(kleur)
			uv.append(Vector2.ZERO)
			uv2.append(Vector2.ZERO)
		for k in range(1, p.size() - 1):
			indices.append_array([i, i + k, i + k + 1])

	func mesh(materiaal: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = punten
		arrays[Mesh.ARRAY_NORMAL] = normalen
		arrays[Mesh.ARRAY_COLOR] = kleuren
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_INDEX] = indices
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		m.surface_set_material(0, materiaal)
		return m
