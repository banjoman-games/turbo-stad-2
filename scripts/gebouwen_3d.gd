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
varying flat vec3 deur;                         // x = plek langs de muur (0 = geen deur), y = hoogte van de stoep, z = soort

void vertex() {
	deur = vec3(UV2.y, COLOR.a * 8.0, UV2.x);
	wit = smoothstep(0.35, 0.7, NORMAL.y);      // alleen op daken
}

uniform vec3 glas : source_color = vec3(0.16, 0.22, 0.32);

void fragment() {
	vec3 c = COLOR.rgb;
	float soort = UV2.x;
	float dichtbij = clamp(1.6 - 9.0 * max(fwidth(UV.x), fwidth(UV.y)), 0.0, 1.0);        // fijne lijntjes alleen van dichtbij
	if (soort > 3.5) {                        // dakpannen: rijen, om en om een halve pan verschoven
		vec2 pan = UV / vec2(0.34, 0.42);
		pan.x += 0.5 * mod(floor(pan.y), 2.0);
		vec2 p = fract(pan);
		c *= 1.0 - dichtbij * (0.3 * smoothstep(0.78, 0.98, 1.0 - p.y) + 0.14 * smoothstep(0.36, 0.5, abs(p.x - 0.5)));
		c *= 0.96 + 0.08 * fract(sin(dot(floor(pan), vec2(12.9898, 78.233))) * 437.585);
	} else if (soort > 0.5) {
		// cel = afstand tussen ramen (m), raam = deel van de cel dat glas is
		vec2 cel = vec2(3.0, 3.4);
		vec2 raam = vec2(0.62, 0.55);
		float vanaf = 0.8;                    // geen ramen vlak boven de grond
		if (soort > 1.5 && soort < 2.5) {     // huis
			cel = vec2(3.2, 3.0);
			raam = vec2(0.36, 0.42);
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
		float vrij = 1.0;
		if (deur.x > 0.0) {                    // geen raam achter de deur
			vec2 raam_midden = (floor(f) + 0.5) * cel;
			vec2 naast = abs(raam_midden - vec2(deur.x, deur.y + 1.2)) - (soort > 1.5 ? vec2(1.4, 1.9) : vec2(2.5, 2.4));
			r *= step(0.0, max(naast.x, naast.y));
			vrij = step(0.0, max(naast.x, naast.y));
		}
		if (soort > 1.5 && soort < 2.5) {
			// Muur: stenen of planken, en onderaan een donkere rand.
			float steen = step(0.12, COLOR.r - COLOR.b);
			vec2 s = UV / vec2(mix(40.0, 0.5, steen), mix(0.3, 0.2, steen));
			s.x += 0.5 * mod(floor(s.y), 2.0);
			c *= 1.0 - dichtbij * 0.16 * max(step(0.86, fract(s.y)), steen * step(0.93, fract(s.x)));
			c = mix(c, vec3(0.16, 0.15, 0.15), smoothstep(0.45, 0.4, UV.y));
			// Ramen: wit kozijn met kruis, een vensterbank en gekleurde luiken.
			vec2 w = (fract(f) - 0.5) * cel;                     // meters vanaf het midden van het raam
			vec2 half_raam = raam * cel * 0.5;
			float dak_vrij = vrij * step(vanaf, UV.y + 0.6) * (1.0 - ver);
			float naam = fract(sin(dot(floor(COLOR.rgb * 61.0), vec3(39.3, 11.1, 78.2))) * 43758.5453);
			vec3 luik = naam < 0.25 ? vec3(0.04, 0.16, 0.08) : naam < 0.5 ? vec3(0.05, 0.14, 0.3) : naam < 0.75 ? vec3(0.32, 0.05, 0.04) : vec3(0.75, 0.75, 0.72);
			float lx = abs(w.x) - half_raam.x;
			float op_luik = step(0.1, lx) * step(lx, 0.55) * step(abs(w.y), half_raam.y + 0.04);
			c = mix(c, luik * (0.8 + 0.2 * step(0.3, fract(w.y / 0.16))), op_luik * dak_vrij);
			float in_kozijn = step(lx, 0.1) * step(abs(w.y), half_raam.y + 0.1);
			in_kozijn = max(in_kozijn, step(lx, 0.2) * step(abs(w.y + half_raam.y + 0.12), 0.06));
			c = mix(c, vec3(0.82), in_kozijn * dak_vrij);
			r *= mix(1.0, step(0.035, abs(w.x)) * step(0.035, abs(w.y - 0.12)), dichtbij);
		} else if (soort < 1.5) {
			c *= 1.0 - 0.14 * dichtbij * step(0.93, fract(UV.y / 3.4 + 0.02));                  // een lijst per verdieping
			c = mix(c, c * 0.6, smoothstep(0.65, 0.6, UV.y));
		}
		c = mix(c, glas, r * 0.85);
		c += r * dichtbij * 0.1 * step(0.55, fract((UV.x + UV.y) * 0.45));                       // spiegeling in het glas
		// 's Nachts brandt in een deel van de ramen licht (elk gebouw anders, door de muurkleur).
		if (nacht > 0.01) {
			vec2 nr = floor(f) + floor(COLOR.rg * 97.0);
			float toeval = fract(sin(dot(nr, vec2(12.9898, 78.233))) * 43758.5453);
			float brandt = mix(step(toeval, soort > 2.5 ? 1.0 : 0.42), 0.42, ver);
			EMISSION = mix(vec3(1.0, 0.62, 0.25), vec3(0.95, 0.8, 0.55), fract(toeval * 7.0)) * r * brandt * nacht * 0.75;
		}
	}
	if (deur.x > 0.0) {
		vec2 q = vec2(UV.x - deur.x, UV.y - deur.y);            // meters vanaf het midden onderaan de deur
		vec2 maat = deur.z > 1.5 ? vec2(1.15, 2.15) : deur.z > 0.5 ? vec2(2.6, 2.6) : vec2(4.2, 3.8);
		float rand = deur.z > 0.5 ? 0.14 : 0.22;
		vec2 b = fwidth(q);
		vec2 kozijn = smoothstep(maat * vec2(0.5, 1.0) + rand + b, maat * vec2(0.5, 1.0) + rand - b, vec2(abs(q.x), q.y));
		vec2 blad = smoothstep(maat * vec2(0.5, 1.0) + b, maat * vec2(0.5, 1.0) - b, vec2(abs(q.x), q.y));
		float in_kozijn = kozijn.x * kozijn.y * step(-0.6, q.y);
		float in_deur = blad.x * blad.y * step(0.0, q.y);
		vec3 verf;
		float ruit = 0.0;
		if (deur.z > 1.5) {                                      // huisdeur: elke deur zijn eigen kleur
			float k = fract(sin(dot(floor(COLOR.rgb * 61.0), vec3(12.9898, 78.233, 37.7))) * 43758.5453);
			verf = k < 0.25 ? vec3(0.45, 0.04, 0.04) : k < 0.5 ? vec3(0.03, 0.13, 0.3) : k < 0.75 ? vec3(0.03, 0.2, 0.08) : vec3(0.22, 0.09, 0.03);
			ruit = step(abs(q.x), 0.3) * step(1.35, q.y) * step(q.y, 1.85);
			verf = mix(verf, vec3(0.9, 0.7, 0.2), step(length(q - vec2(0.42, 1.0)), 0.07));       // klink
			verf *= 1.0 - 0.35 * step(abs(abs(q.x) - 0.3), 0.025) * step(0.25, q.y) * step(q.y, 1.1);
		} else if (deur.z > 0.5) {                               // glazen dubbele deur
			verf = vec3(0.09, 0.1, 0.12);
			ruit = step(0.07, abs(q.x)) * step(abs(q.x), 1.2) * step(0.25, q.y) * step(q.y, 2.45);
			ruit *= 1.0 - step(abs(abs(q.x) - 0.2), 0.035) * step(0.9, q.y) * step(q.y, 1.5);    // handgrepen
		} else {                                                 // roldeur
			verf = vec3(0.2, 0.22, 0.25) * (0.75 + 0.25 * step(0.12, fract(q.y / 0.4)));
		}
		verf = mix(verf, glas * 1.3, ruit);
		c = mix(c, vec3(0.8), in_kozijn);
		c = mix(c, verf, in_deur);
		c = mix(c, vec3(0.35), kozijn.x * step(-0.6, q.y) * step(q.y, 0.0));                     // stoepje
		EMISSION = mix(EMISSION, vec3(1.0, 0.75, 0.4) * ruit * nacht * 0.7, in_kozijn);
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
			if m.punten.is_empty():
				continue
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
		if l.bak:                                 # die tekent Magneet3D
			continue
		var top := l.top - (g.nok if g.vorm == Gebouwen.Vorm.HUIS else 0.0)
		if l.rond:
			_cilinder(m, l, top, g)
		else:
			_blok(m, l, top, g, g.vorm != Gebouwen.Vorm.HUIS)
		if g.vorm == Gebouwen.Vorm.HUIS:
			_puntdak(m, l, top, g)
	if Gebouwen.is_woonhuis(g):
		_versier_huis(m, g)
	elif g.soort == Gebouwen.Soort.SCHUUR and g.vorm == Gebouwen.Vorm.HUIS:
		_versier_schuur(m, g)
	elif g.soort in [Gebouwen.Soort.FLAT, Gebouwen.Soort.HOOGBOUW]:
		_versier_flat(m, g)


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
		var u := 0.0
		var u0 := _raam_begin(hoeken[i].distance_to(hoeken[(i + 1) % 4])) if g.ramen == Gebouwen.Ramen.HUIS else 0.0
		if g.deur and l == g.lagen[0] and (hoeken[i] + hoeken[(i + 1) % 4]).distance_to(g.deur.pos * 2.0) < 0.2:
			u = u0 + hoeken[i].distance_to(g.deur.pos)
		m.muur(hoeken[i], hoeken[(i + 1) % 4], l.bodem, top, g.basis, _muur_kleur(l, g), g.ramen if l.kleur.a == 0.0 else Gebouwen.Ramen.GEEN,
				u0, false, Vector2.ZERO, u, 0.0 if u == 0.0 else g.deur.hoogte - g.basis)
	if l.afdak:
		m.vlak([_v3(hoeken[0], l.bodem), _v3(hoeken[1], l.bodem), _v3(hoeken[2], l.bodem), _v3(hoeken[3], l.bodem)], _muur_kleur(l, g).darkened(0.25))
	if plat_dak:
		m.vlak([_v3(hoeken[3], top), _v3(hoeken[2], top), _v3(hoeken[1], top), _v3(hoeken[0], top)], _dak_kleur(l, g))


func _cilinder(m: _Bouwer, l: Gebouwen.Laag, top: float, g: Gebouwen.Gebouw) -> void:
	var r := l.maat.x * 0.5
	var punten: Array[Vector2] = []
	for i in ROND_STUKKEN:
		punten.append(l.pos + Vector2.from_angle(-i * TAU / ROND_STUKKEN) * r)
	var omtrek := 0.0
	var u := 0.0                                 # de deur kan breder zijn dan een van de 16 vlakken
	if g.deur and l == g.lagen[0]:
		for i in ROND_STUKKEN:
			if (punten[i] + punten[(i + 1) % ROND_STUKKEN]).distance_to(g.deur.pos * 2.0) < 0.2:
				u = (i + 0.5) * TAU * r / ROND_STUKKEN
	var stuk := TAU * r / ROND_STUKKEN
	for i in ROND_STUKKEN:
		m.muur(punten[i], punten[(i + 1) % ROND_STUKKEN], l.bodem, top, g.basis, _muur_kleur(l, g), g.ramen if l.kleur.a == 0.0 else Gebouwen.Ramen.GEEN, omtrek, true, l.pos,
				u if absf(omtrek + stuk * 0.5 - u) < stuk * 1.6 else 0.0, 0.0 if u == 0.0 else g.deur.hoogte - g.basis)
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
	m.vlak([_v3(a - ly * hy, muur_top), _v3(a + ly * hy, muur_top), _v3(a, nok)], g.kleur)
	m.vlak([_v3(b + ly * hy, muur_top), _v3(b - ly * hy, muur_top), _v3(b, nok)], g.kleur)
	# Dakvlakken, met overstek
	var ox := lx * (hx + OVERSTEEK)
	var oy := ly * (hy + OVERSTEEK)
	var zak := g.nok * OVERSTEEK / hy
	var rand := muur_top - zak
	m.vlak([_v3(p - ox + oy, rand), _v3(p + ox + oy, rand), _v3(p + ox, nok), _v3(p - ox, nok)], g.dak_kleur, true)
	m.vlak([_v3(p + ox - oy, rand), _v3(p - ox - oy, rand), _v3(p - ox, nok), _v3(p + ox, nok)], g.dak_kleur.darkened(0.12), true)
	# En de onderkant: onder de overstek kijk je anders dwars door het dak heen.
	var hout := g.kleur.lerp(Color(0.45, 0.4, 0.35), 0.5)
	m.vlak([_v3(p + ox + oy, rand), _v3(p - ox + oy, rand), _v3(p - ox, nok), _v3(p + ox, nok)], hout)
	m.vlak([_v3(p - ox - oy, rand), _v3(p + ox - oy, rand), _v3(p + ox, nok), _v3(p - ox, nok)], hout)


## Zo begint de telling van de ramen op een muur, zodat ze netjes in het midden staan en nooit half om de hoek.
static func _raam_begin(lengte: float) -> float:
	var c := Gebouwen.CEL_HUIS
	return c - (lengte - maxf(1.0, roundf(lengte / c)) * c) * 0.5


## Schoorsteen, dakkapel, dakgoot, afdakje en bloembakken. Alles zit in dezelfde mesh en je botst er niet tegen.
func _versier_huis(m: _Bouwer, g: Gebouwen.Gebouw) -> void:
	var l := g.lagen[0]
	var x := Vector2.from_angle(l.hoek)
	var y := x.orthogonal()
	var half := l.maat * 0.5
	var muur_top := l.top - g.nok
	var wit := Color(0.93, 0.92, 0.88)
	for kant: float in [-1.0, 1.0]:                  # dakgoten
		m.kist(l.pos + y * kant * (half.y + OVERSTEEK), Vector2(half.x * 2.0 + OVERSTEEK * 2.0, 0.14), l.hoek, muur_top - g.nok * OVERSTEEK / half.y - 0.1, muur_top - g.nok * OVERSTEEK / half.y + 0.06, wit)
	var s := Gebouwen.schoorsteen(g)
	if s != Vector2.INF:
		var p := l.pos + x * s.x + y * s.y
		m.kist(p, Vector2(0.75, 0.75), l.hoek, l.top - g.nok * 0.4, l.top + 0.7, Color(0.55, 0.3, 0.24))
		m.kist(p, Vector2(0.95, 0.95), l.hoek, l.top + 0.7, l.top + 0.85, Color(0.35, 0.33, 0.33))
	var voor := Gebouwen.voorkant(g)
	for langs in Gebouwen.kapellen(g):
		var p := l.pos + x * langs + y * voor * half.y * 0.62
		var h := muur_top + g.nok * 0.38 - 0.35
		m.kist(p - y * voor * 0.5, Vector2(1.9, 1.9), l.hoek, h, h + 1.45, wit)
		m.kist(p - y * voor * 0.42, Vector2(2.25, 2.3), l.hoek, h + 1.45, h + 1.6, g.dak_kleur.darkened(0.2))
		for ruit: float in [-0.4, 0.4]:
			m.kist(p + y * voor * 0.46 + x * ruit, Vector2(0.68, 0.06), l.hoek, h + 0.45, h + 1.3, Color(0.2, 0.28, 0.4))
	if g.deur == null:
		return
	# Afdakje boven de voordeur, op twee paaltjes.
	var d := g.deur
	var dwars := d.naar.orthogonal()
	var hoek := dwars.angle()
	m.kist(d.pos + d.naar * 0.65, Vector2(2.3, 1.3), hoek, d.hoogte + 2.5, d.hoogte + 2.66, g.dak_kleur)
	m.kist(d.pos + d.naar * 0.6, Vector2(1.6, 1.1), hoek, d.hoogte + 2.66, d.hoogte + 2.8, g.dak_kleur.darkened(0.12))
	for kant: float in [-1.0, 1.0]:
		m.kist(d.pos + d.naar * 1.15 + dwars * kant * 1.0, Vector2(0.12, 0.12), hoek, d.hoogte - 0.4, d.hoogte + 2.5, wit)
	# Bloembakken onder de ramen naast de deur.
	var breed := l.maat.x if voor != 0.0 else l.maat.y
	var c := Gebouwen.CEL_HUIS
	var n := int(maxf(1.0, roundf(breed / c)))
	var bloem: Color = [Color(0.9, 0.25, 0.3), Color(0.98, 0.75, 0.2), Color(0.85, 0.4, 0.75), Color(0.95, 0.95, 0.95)][int(Gebouwen.gok(g, 5) * 4.0)]
	for i in n:
		var langs := (i - (n - 1) * 0.5) * c
		if absf(langs) < 1.4:
			continue
		var p := d.pos + dwars * langs + d.naar * 0.16
		m.kist(p, Vector2(1.25, 0.3), hoek, g.basis + 0.5, g.basis + 0.72, Color(0.42, 0.27, 0.16))
		m.kist(p, Vector2(1.15, 0.24), hoek, g.basis + 0.72, g.basis + 0.84, Color(0.25, 0.5, 0.22))
		for k in 3:
			m.kist(p + dwars * (k - 1) * 0.38, Vector2(0.2, 0.2), hoek, g.basis + 0.8, g.basis + 0.95, bloem)


## Grote staldeuren met een wit kruis in beide zijgevels, en een luik voor het hooi.
func _versier_schuur(m: _Bouwer, g: Gebouwen.Gebouw) -> void:
	var l := g.lagen[0]
	var x := Vector2.from_angle(l.hoek)
	var y := x.orthogonal()
	var wit := Color(0.93, 0.92, 0.88)
	var vloer := l.top - g.nok - 3.8
	for kant: float in [-1.0, 1.0]:
		var p := l.pos + x * kant * (l.maat.x * 0.5 + 0.05)
		m.kist(p, Vector2(0.12, 3.8), l.hoek, g.basis, vloer + 3.2, g.kleur.darkened(0.3))
		for y0: float in [-1.9, 0.0, 1.9]:
			m.kist(p + y * y0, Vector2(0.2, 0.16), l.hoek, g.basis, vloer + 3.2, wit)
		for h: float in [0.5, 1.75, 3.1]:
			m.kist(p, Vector2(0.18, 3.8), l.hoek, vloer + h, vloer + h + 0.16, wit)
		m.kist(p, Vector2(0.16, 1.5), l.hoek, vloer + 4.2, vloer + 5.5, wit)
		m.kist(p, Vector2(0.2, 1.2), l.hoek, vloer + 4.35, vloer + 5.35, Color(0.16, 0.11, 0.09))


## Flats en kantoren: een lijst rond het dak, een luifel boven de deur en soms balkons.
func _versier_flat(m: _Bouwer, g: Gebouwen.Gebouw) -> void:
	for l in g.lagen:
		if not l.rond:
			m.kist(l.pos, l.maat + Vector2(0.5, 0.5), l.hoek, l.top - 0.55, l.top - 0.03, g.kleur.lightened(0.25))
	if g.deur == null:
		return
	var d := g.deur
	var dwars := d.naar.orthogonal()
	var hoek := dwars.angle()
	m.kist(d.pos + d.naar * 0.7, Vector2(3.6, 1.7), hoek, d.hoogte + 2.85, d.hoogte + 3.05, g.kleur.darkened(0.45))
	var voor := Gebouwen.voorkant(g)
	if g.soort != Gebouwen.Soort.FLAT or g.lagen[0].rond or voor == 0.0 or Gebouwen.gok(g, 6) < 0.35:
		return
	var breed := g.lagen[0].maat.x
	var hoogte := g.lagen[0].top - g.basis
	for laag in range(1, int((hoogte - 1.2) / 3.4) + 1):
		for i in range(0, int(breed / 3.0), 2):
			# De shader telt de ramen vanaf de linkerhoek van de muur (van buiten gezien).
			var p := d.pos + d.naar * 0.55 + dwars * (breed * 0.5 - (i + 0.5) * 3.0)
			var h := g.basis + laag * 3.4 + 0.5
			if h + 1.0 > g.lagen[0].top - 0.6:
				continue
			m.kist(p, Vector2(2.3, 1.1), hoek, h, h + 0.14, g.kleur.darkened(0.3))
			m.kist(p + d.naar * 0.5, Vector2(2.3, 0.08), hoek, h + 0.14, h + 0.95, g.kleur.lightened(0.35))
			for kant: float in [-1.0, 1.0]:
				m.kist(p + dwars * kant * 1.11, Vector2(0.08, 1.05), hoek, h + 0.14, h + 0.95, g.kleur.lightened(0.35))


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
			u0 := 0.0, rond := false, midden := Vector2.ZERO, deur := 0.0, stoep := 0.0) -> void:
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
			kleuren.append(Color(kleur, clampf(stoep / 8.0, 0.0, 1.0)))
			uv2.append(Vector2(ramen, deur))
		var v0 := bodem - basis
		var v1 := top - basis
		uv.append_array([Vector2(u0, v0), Vector2(u0 + lengte, v0), Vector2(u0 + lengte, v1), Vector2(u0, v1)])
		indices.append_array([i, i + 2, i + 1, i, i + 3, i + 2])

	## Een los blokje zonder onderkant: schoorsteen, balkon, paaltje...
	func kist(p: Vector2, maat: Vector2, hoek: float, bodem: float, top: float, kleur: Color) -> void:
		var h := maat * 0.5
		var a := p + Vector2(-h.x, -h.y).rotated(hoek)
		var b := p + Vector2(-h.x, h.y).rotated(hoek)
		var c := p + Vector2(h.x, h.y).rotated(hoek)
		var d := p + Vector2(h.x, -h.y).rotated(hoek)
		for v: Array in [[a, b], [b, c], [c, d], [d, a]]:
			muur(v[0], v[1], bodem, top, bodem, kleur, 0)
		vlak([Vector3(d.x, top, d.y), Vector3(c.x, top, c.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y)], kleur)
		# Van onderen zie je luifels en balkons ook.
		if top - bodem < 0.3 and maat.y > 0.5:
			vlak([Vector3(a.x, bodem, a.y), Vector3(b.x, bodem, b.y), Vector3(c.x, bodem, c.y), Vector3(d.x, bodem, d.y)], kleur.darkened(0.25))

	## Een plat vlak (dak, topgevel): punten met de klok mee van boven/buiten gezien.
	## Met `pannen` tekent de shader er dakpannen op (p[0] -> p[1] is dan de dakrand).
	func vlak(p: Array[Vector3], kleur: Color, pannen := false) -> void:
		var i := punten.size()
		var n := (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		for q in p:
			punten.append(q)
			normalen.append(n)
			kleuren.append(kleur)
			if pannen:
				var langs := (p[1] - p[0]).normalized()
				var weg := q - p[0]
				uv.append(Vector2(weg.dot(langs), (weg - langs * weg.dot(langs)).length()))
			else:
				uv.append(Vector2.ZERO)
			uv2.append(Vector2(4.0 if pannen else 0.0, 0.0))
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
