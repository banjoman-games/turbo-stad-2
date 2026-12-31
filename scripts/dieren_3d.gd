class_name Dieren3D
extends Node3D
## De dieren in 3D: per soort één MultiMesh (dus hoogstens één tekenopdracht per soort in beeld).
## De shader zwaait de poten en vleugels, net als bij de voetgangers.
##
## In het model: UV = plek van het scharnier (x, y), UV2.x = wat beweegt er (0 niets, -1/1 poot, 2 vleugel),
## UV2.y = kleurnummer (0 = de kleur van het dier zelf, anders PALET).

const PALET: Array[Color] = [Color.WHITE, Color(0.1, 0.1, 0.11), Color(0.95, 0.94, 0.9), Color(0.95, 0.6, 0.12), Color(0.95, 0.68, 0.66),
	Color(0.16, 0.42, 0.25), Color(0.32, 0.22, 0.14), Color(0.35, 0.37, 0.42), Color(0.5, 0.26, 0.1)]
const ZWART := 1
const WIT := 2
const ORANJE := 3
const ROZE := 4
const GROEN := 5
const BRUIN := 6
const GRIJS := 7
const MANEN := 8
const MAX := 24
const HOOG := [0.75, 0.48, 0.3, 0.4, 0.5, 1.5, 1.0, 1.7, 0.83, 2.2, 2.6, 2.7, 1.1, 0.9]      ## per Dieren.Soort, van poot tot rug (m)
const SHADER := """
shader_type spatial;
uniform vec3 palet[9] : source_color;

void vertex() {
	float hoek = sin(INSTANCE_CUSTOM.x) * INSTANCE_CUSTOM.y;
	if (UV2.x > 1.5) {                                  // vleugel: op en neer, opgevouwen als hij zit
		float kant = sign(VERTEX.z);
		float dicht = INSTANCE_CUSTOM.z;
		float h = mix(hoek * kant, -1.35 * kant, dicht);
		vec2 q = vec2(VERTEX.y - UV.y, VERTEX.z * mix(1.0, 0.45, dicht));
		VERTEX.y = UV.y + q.x * cos(h) + q.y * sin(h);
		VERTEX.z = q.y * cos(h) - q.x * sin(h);
	} else if (abs(UV2.x) > 0.5) {
		float h = hoek * UV2.x;
		vec2 p = VERTEX.xy - UV;
		VERTEX.xy = UV + vec2(p.x * cos(h) - p.y * sin(h), p.x * sin(h) + p.y * cos(h));
	}
	if (INSTANCE_CUSTOM.w > 0.0) VERTEX.y = max(VERTEX.y, INSTANCE_CUSTOM.w);   // in de auto: alleen wat boven het portier uitkomt
	int nr = int(UV2.y + 0.5);
	if (nr > 0) COLOR.rgb = palet[nr];
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
}
"""

var spel: Spel
var _soorten := {}            ## Dieren.Soort -> MultiMeshInstance3D (pas gemaakt als hij nodig is)
var _materiaal := _verf()
var _ballonnen := {}          ## Dier -> Label3D


func start(s: Spel) -> void:
	spel = s


func _soort(nr: int) -> MultiMeshInstance3D:
	if not _soorten.has(nr):
		var mi := MultiMeshInstance3D.new()
		mi.name = (Dieren.Soort.keys()[nr] as String).capitalize()
		mi.multimesh = _leeg(nr, MAX)
		mi.multimesh.visible_instance_count = 0
		mi.material_override = _materiaal
		mi.custom_aabb = AABB(Vector3(0, -50, 0), Vector3(Terrein.BREED, 300, Terrein.GROOTTE))
		add_child(mi)
		_soorten[nr] = mi
	return _soorten[nr]


func _process(_dt: float) -> void:
	if spel == null:
		return
	var aantal := {}
	for d in spel.dieren.lijst:
		var mm := _soort(d.soort).multimesh
		var n: int = aantal.get(d.soort, 0)
		if n >= MAX:
			continue
		aantal[d.soort] = n + 1
		zet(mm, n, d)
	for nr: int in _soorten:
		var mi: MultiMeshInstance3D = _soorten[nr]
		mi.multimesh.visible_instance_count = aantal.get(nr, 0)
		mi.visible = aantal.has(nr)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Instellingen.schaduwen else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_werk_ballonnen_bij()


## Eén dier op zijn plek in een MultiMesh (ook voor Binnen3D).
static func zet(mm: MultiMesh, n: int, d: Dieren.Dier) -> void:
	var b := Basis(Vector3.UP, -d.hoek).scaled(Vector3.ONE * d.maat)
	var vliegt := d.in_lucht()
	var pas := d.stap if vliegt else d.stap * _pas(d.soort)
	if d.soort == Dieren.Soort.PINGUIN:
		b = b * Basis(Vector3.RIGHT, sin(pas) * 0.18 * minf(d.snelheid, 1.0))       # waggelen
	elif vliegt:
		b = b * Basis(Vector3.RIGHT, 0.25)                                             # schuin in de bocht
	var plek := Vector3(d.pos.x, d.hoogte, d.pos.y)
	var rolt := d.staat == Dieren.Staat.ROL
	if rolt or d.rol != 0.0 or d.kantel > 1.2:                                       # om zijn lengteas, met het midden van zijn lijf als draaipunt
		var half: float = HOOG[d.soort] * 0.5 * d.maat
		b = b * Basis(Vector3.BACK, d.kantel) * Basis(Vector3.RIGHT, d.rol)
		plek += Vector3(0, half, 0) - b.y.normalized() * half
	elif d.kantel != 0.0:                          # zitten: zijn achterpoten blijven op de grond
		b = b * Basis(Vector3.BACK, d.kantel)
		plek.y += absf(sin(d.kantel)) * 0.13 * d.maat
	mm.set_instance_transform(n, Transform3D(b, plek))
	mm.set_instance_color(n, d.kleur)
	var uitslag := 0.75 if vliegt or rolt else 0.0 if d.snelheid < 0.1 else 0.35 + minf(d.snelheid / 6.0, 1.0) * 0.45
	mm.set_instance_custom_data(n, Color(fposmod(pas, TAU), uitslag, 0.0 if vliegt else 1.0, HOOG[d.soort] * 0.72 if d.mee and not d.open else 0.0))


## Een los dier met zijn eigen MultiMesh, voor in een kamer.
static func los(soort: int) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _leeg(soort, 1)
	mi.material_override = _verf()
	mi.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 20, 80))
	return mi


static func _leeg(soort: int, aantal: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _model(soort)
	mm.instance_count = aantal
	return mm


static func _verf() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SHADER
	m.set_shader_parameter("palet", PackedColorArray(PALET))
	return m


## Kleine dieren maken meer pasjes per meter.
static func _pas(soort: int) -> float:
	match soort:
		Dieren.Soort.KOE, Dieren.Soort.HERT, Dieren.Soort.KAMEEL:
			return 3.2
		Dieren.Soort.OLIFANT, Dieren.Soort.GIRAF:
			return 2.3
		Dieren.Soort.LEEUW:
			return 4.0
		Dieren.Soort.DUIF, Dieren.Soort.PINGUIN:
			return 11.0
	return 6.0


func _werk_ballonnen_bij() -> void:
	for d in _ballonnen.keys():
		if d.roep == "" or not spel.dieren.lijst.has(d):
			_ballonnen[d].queue_free()
			_ballonnen.erase(d)
	for d in spel.dieren.lijst:
		if d.roep == "" or d.pos.distance_squared_to(spel.speler_pos()) > 1600.0:
			continue
		if not _ballonnen.has(d):
			var l := Label3D.new()
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.font_size = 48
			l.outline_size = 14
			l.pixel_size = 0.009
			l.no_depth_test = true
			add_child(l)
			_ballonnen[d] = l
		_ballonnen[d].text = d.roep
		_ballonnen[d].modulate = Color(1.0, 0.35, 0.45) if d.roep == "♥" else Color.WHITE
		_ballonnen[d].position = Vector3(d.pos.x, d.hoogte + (4.9 if d.soort == Dieren.Soort.GIRAF else 3.2 * d.maat if d.soort == Dieren.Soort.OLIFANT else 2.6 if d.soort == Dieren.Soort.KAMEEL else 1.9 if d.soort in [Dieren.Soort.KOE, Dieren.Soort.HERT] else 1.2), d.pos.y)


# ---------------------------------------------------------------- modellen (neus naar +x)

static func _model(nr: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match nr:
		Dieren.Soort.HOND:
			_poten(st, 0.24, 0.12, 0.34, 0.09, 0)
			_blok(st, Vector3(0.68, 0.26, 0.27), Vector3(0, 0.45, 0), 0)
			_blok(st, Vector3(0.24, 0.25, 0.24), Vector3(0.4, 0.68, 0), 0)
			_blok(st, Vector3(0.16, 0.11, 0.13), Vector3(0.58, 0.63, 0), 0)
			_blok(st, Vector3(0.05, 0.05, 0.07), Vector3(0.67, 0.67, 0), ZWART)
			_blok(st, Vector3(0.05, 0.05, 0.29), Vector3(0.29, 0.57, 0), 3)                         # halsband
			for z: float in [-1.0, 1.0]:
				_blok(st, Vector3(0.09, 0.2, 0.04), Vector3(0.36, 0.7, z * 0.14), BRUIN)
				_blok(st, Vector3(0.02, 0.05, 0.05), Vector3(0.525, 0.73, z * 0.07), ZWART)
			_blok(st, Vector3(0.07, 0.28, 0.07), Vector3(-0.36, 0.66, 0), 0, 1.0, Vector2(-0.34, 0.54))   # staart
		Dieren.Soort.KAT:
			_poten(st, 0.16, 0.07, 0.2, 0.06, 0)
			_blok(st, Vector3(0.44, 0.16, 0.16), Vector3(0, 0.27, 0), 0)
			_blok(st, Vector3(0.17, 0.16, 0.18), Vector3(0.27, 0.39, 0), 0)
			_blok(st, Vector3(0.05, 0.05, 0.08), Vector3(0.36, 0.35, 0), WIT)
			for z: float in [-1.0, 1.0]:
				_blok(st, Vector3(0.05, 0.08, 0.05), Vector3(0.25, 0.5, z * 0.06), 0)
				_blok(st, Vector3(0.02, 0.04, 0.03), Vector3(0.36, 0.42, z * 0.05), GROEN)
			_blok(st, Vector3(0.05, 0.34, 0.05), Vector3(-0.23, 0.46, 0), 0, 1.0, Vector2(-0.22, 0.32))
		Dieren.Soort.DUIF:
			_vogel(st, 0.16, ZWART, GRIJS, 0.32)
		Dieren.Soort.EEND:
			_blok(st, Vector3(0.42, 0.2, 0.26), Vector3(0, 0.08, 0), 0)
			_blok(st, Vector3(0.12, 0.1, 0.16), Vector3(-0.24, 0.17, 0), 0)
			_blok(st, Vector3(0.1, 0.18, 0.1), Vector3(0.16, 0.24, 0), GROEN)
			_blok(st, Vector3(0.17, 0.14, 0.14), Vector3(0.2, 0.36, 0), GROEN)
			_blok(st, Vector3(0.12, 0.04, 0.1), Vector3(0.33, 0.34, 0), ORANJE)
			for z: float in [-1.0, 1.0]:
				_blok(st, Vector3(0.28, 0.12, 0.03), Vector3(-0.03, 0.14, z * 0.14), BRUIN)
		Dieren.Soort.MEEUW:
			_vogel(st, 0.24, ORANJE, GRIJS, 0.85)
		Dieren.Soort.KOE:
			_poten(st, 0.62, 0.24, 0.68, 0.17, 0)
			_blok(st, Vector3(1.75, 0.75, 0.7), Vector3(0, 1.0, 0), 0)
			_blok(st, Vector3(0.6, 0.45, 0.72), Vector3(-0.35, 1.17, 0), ZWART)                       # vlekken
			_blok(st, Vector3(0.36, 0.4, 0.73), Vector3(0.45, 0.95, 0), ZWART)
			_blok(st, Vector3(0.3, 0.16, 0.3), Vector3(-0.42, 0.57, 0), ROZE)                          # uier
			_blok(st, Vector3(0.45, 0.42, 0.36), Vector3(1.05, 1.35, 0), 0)
			_blok(st, Vector3(0.14, 0.24, 0.38), Vector3(1.31, 1.26, 0), ROZE)
			for z: float in [-1.0, 1.0]:
				_blok(st, Vector3(0.08, 0.1, 0.22), Vector3(0.9, 1.5, z * 0.27), ZWART)
				_blok(st, Vector3(0.06, 0.16, 0.06), Vector3(0.95, 1.62, z * 0.13), WIT)
				_blok(st, Vector3(0.05, 0.08, 0.02), Vector3(1.16, 1.43, z * 0.185), ZWART)
			_blok(st, Vector3(0.05, 0.7, 0.05), Vector3(-0.9, 0.98, 0), BRUIN, 1.0, Vector2(-0.9, 1.3))
		Dieren.Soort.SCHAAP:
			_poten(st, 0.3, 0.15, 0.36, 0.1, ZWART)
			_blok(st, Vector3(0.95, 0.52, 0.56), Vector3(0, 0.62, 0), 0)
			_blok(st, Vector3(0.75, 0.12, 0.42), Vector3(0, 0.92, 0), 0)
			_blok(st, Vector3(0.3, 0.27, 0.22), Vector3(0.58, 0.85, 0), ZWART)
			_blok(st, Vector3(0.16, 0.12, 0.26), Vector3(0.5, 1.0, 0), 0)
			for z: float in [-1.0, 1.0]:
				_blok(st, Vector3(0.07, 0.07, 0.16), Vector3(0.52, 0.89, z * 0.17), ZWART)
				_blok(st, Vector3(0.05, 0.05, 0.02), Vector3(0.66, 0.9, z * 0.115), WIT)
		Dieren.Soort.HERT:
			_poten(st, 0.42, 0.14, 0.8, 0.09, 0)
			_blok(st, Vector3(1.15, 0.42, 0.36), Vector3(0, 0.98, 0), 0)
			_blok(st, Vector3(0.18, 0.55, 0.2), Vector3(0.58, 1.32, 0), 0)
			_blok(st, Vector3(0.36, 0.2, 0.2), Vector3(0.72, 1.62, 0), 0)
			_blok(st, Vector3(0.05, 0.07, 0.08), Vector3(0.91, 1.62, 0), ZWART)
			_blok(st, Vector3(0.08, 0.16, 0.14), Vector3(-0.6, 1.08, 0), WIT)
			for z: float in [-1.0, 1.0]:                                                               # gewei
				_blok(st, Vector3(0.05, 0.42, 0.05), Vector3(0.6, 1.92, z * 0.12), BRUIN)
				_blok(st, Vector3(0.05, 0.05, 0.24), Vector3(0.6, 1.95, z * 0.24), BRUIN)
				_blok(st, Vector3(0.05, 0.2, 0.05), Vector3(0.6, 2.05, z * 0.34), BRUIN)
				_blok(st, Vector3(0.05, 0.1, 0.13), Vector3(0.56, 1.72, z * 0.15), 0)
		Dieren.Soort.PINGUIN:
			for z: float in [-1.0, 1.0]:
				_blok(st, Vector3(0.2, 0.06, 0.12), Vector3(0.05, 0.03, z * 0.09), ORANJE, z, Vector2(0, 0.2))
				_blok(st, Vector3(0.12, 0.36, 0.05), Vector3(0, 0.42, z * 0.21), 0, -z, Vector2(0, 0.58))
			_blok(st, Vector3(0.3, 0.55, 0.36), Vector3(0, 0.34, 0), 0)
			_blok(st, Vector3(0.04, 0.44, 0.26), Vector3(0.15, 0.33, 0), WIT)
			_blok(st, Vector3(0.24, 0.22, 0.25), Vector3(0.02, 0.72, 0), 0)
			_blok(st, Vector3(0.03, 0.1, 0.18), Vector3(0.14, 0.72, 0), WIT)
			_blok(st, Vector3(0.13, 0.05, 0.08), Vector3(0.2, 0.7, 0), ORANJE)
			for z: float in [-1.0, 1.0]:
				_blok(st, Vector3(0.02, 0.04, 0.04), Vector3(0.16, 0.75, z * 0.05), ZWART)
		Dieren.Soort.KAMEEL:
			_poten(st, 0.6, 0.2, 1.05, 0.15, 0)
			_blok(st, Vector3(1.6, 0.62, 0.6), Vector3(0, 1.32, 0), 0)
			for x: float in [-0.38, 0.35]:                                                              # twee bulten
				_blok(st, Vector3(0.46, 0.34, 0.42), Vector3(x, 1.75, 0), 0)
				_blok(st, Vector3(0.26, 0.16, 0.26), Vector3(x, 1.98, 0), BRUIN)
			_blok(st, Vector3(0.5, 0.22, 0.24), Vector3(0.95, 1.32, 0), 0)
			_blok(st, Vector3(0.22, 0.85, 0.22), Vector3(1.16, 1.72, 0), 0)
			_blok(st, Vector3(0.5, 0.26, 0.26), Vector3(1.34, 2.18, 0), 0)
			_blok(st, Vector3(0.12, 0.18, 0.24), Vector3(1.6, 2.12, 0), ROZE)
			for z: float in [-1.0, 1.0]:
				_blok(st, Vector3(0.07, 0.1, 0.06), Vector3(1.14, 2.36, z * 0.1), 0)
				_blok(st, Vector3(0.06, 0.06, 0.02), Vector3(1.4, 2.23, z * 0.14), ZWART)
			_blok(st, Vector3(0.05, 0.6, 0.05), Vector3(-0.83, 1.2, 0), BRUIN, 1.0, Vector2(-0.83, 1.5))
		Dieren.Soort.OLIFANT:
			_poten(st, 0.85, 0.45, 1.25, 0.48, 0)
			_blok(st, Vector3(2.5, 1.45, 1.5), Vector3(0, 1.85, 0), 0)
			_blok(st, Vector3(1.9, 0.25, 1.15), Vector3(-0.05, 2.65, 0), 0)
			_blok(st, Vector3(1.05, 1.1, 1.0), Vector3(1.6, 2.25, 0), 0)
			_blok(st, Vector3(0.36, 1.0, 0.36), Vector3(2.2, 1.7, 0), 0, 0.6, Vector2(2.2, 2.2))        # slurf, die zwaait mee
			_blok(st, Vector3(0.28, 0.8, 0.28), Vector3(2.3, 0.85, 0), 0, 0.6, Vector2(2.2, 2.2))
			for z: float in [-1.0, 1.0]:
				_blok(st, Vector3(0.14, 1.15, 0.85), Vector3(1.35, 2.2, z * 0.85), GRIJS)
				_blok(st, Vector3(0.6, 0.12, 0.12), Vector3(2.3, 1.72, z * 0.33), WIT)
				_blok(st, Vector3(0.04, 0.12, 0.1), Vector3(2.13, 2.45, z * 0.36), ZWART)
			_blok(st, Vector3(0.07, 0.9, 0.07), Vector3(-1.28, 1.75, 0), GRIJS, 1.0, Vector2(-1.28, 2.2))
		Dieren.Soort.GIRAF:
			_poten(st, 0.62, 0.25, 1.7, 0.18, 0)
			_blok(st, Vector3(1.6, 0.75, 0.7), Vector3(0, 2.05, 0), 0)
			_blok(st, Vector3(0.38, 2.1, 0.34), Vector3(0.85, 3.2, 0), 0)
			_blok(st, Vector3(0.7, 0.36, 0.36), Vector3(1.1, 4.35, 0), 0)
			_blok(st, Vector3(0.14, 0.24, 0.34), Vector3(1.48, 4.28, 0), WIT)
			_blok(st, Vector3(0.1, 1.9, 0.12), Vector3(0.63, 3.3, 0), MANEN)
			for z: float in [-1.0, 1.0]:                                                               # vlekken, hoorntjes, ogen
				for q: Array in [[-0.5, 2.15, 0.36], [-0.05, 1.95, 0.42], [0.42, 2.18, 0.36], [-0.3, 1.8, 0.22]]:
					_blok(st, Vector3(q[2], q[2] * 0.8, 0.03), Vector3(q[0], q[1], z * 0.35), MANEN)
				for i in 4:
					_blok(st, Vector3(0.24, 0.26, 0.03), Vector3(0.82 + (i % 2) * 0.08, 2.65 + i * 0.44, z * 0.17), MANEN)
				_blok(st, Vector3(0.06, 0.26, 0.06), Vector3(0.95, 4.65, z * 0.1), MANEN)
				_blok(st, Vector3(0.12, 0.1, 0.2), Vector3(0.88, 4.48, z * 0.25), 0)
				_blok(st, Vector3(0.08, 0.08, 0.02), Vector3(1.22, 4.43, z * 0.185), ZWART)
			_blok(st, Vector3(0.06, 0.8, 0.06), Vector3(-0.83, 1.95, 0), MANEN, 1.0, Vector2(-0.83, 2.35))
		Dieren.Soort.LEEUW:
			_poten(st, 0.48, 0.2, 0.55, 0.17, 0)
			_blok(st, Vector3(1.35, 0.5, 0.5), Vector3(0, 0.8, 0), 0)
			_blok(st, Vector3(0.42, 0.92, 0.9), Vector3(0.68, 1.05, 0), MANEN)
			_blok(st, Vector3(0.3, 0.7, 0.68), Vector3(0.86, 1.06, 0), MANEN)
			_blok(st, Vector3(0.36, 0.42, 0.42), Vector3(1.02, 1.08, 0), 0)
			_blok(st, Vector3(0.2, 0.2, 0.26), Vector3(1.26, 0.98, 0), WIT)
			_blok(st, Vector3(0.04, 0.08, 0.13), Vector3(1.37, 1.05, 0), ZWART)
			for z: float in [-1.0, 1.0]:
				_blok(st, Vector3(0.1, 0.16, 0.16), Vector3(0.95, 1.42, z * 0.24), 0)
				_blok(st, Vector3(0.03, 0.07, 0.07), Vector3(1.205, 1.18, z * 0.12), ZWART)
			_blok(st, Vector3(0.07, 0.6, 0.07), Vector3(-0.7, 0.65, 0), 0, 1.0, Vector2(-0.7, 0.95))
			_blok(st, Vector3(0.14, 0.2, 0.14), Vector3(-0.7, 0.32, 0), MANEN, 1.0, Vector2(-0.7, 0.95))
		Dieren.Soort.AAP:
			for z: float in [-1.0, 1.0]:                                                               # korte benen, lange armen
				_blok(st, Vector3(0.13, 0.34, 0.12), Vector3(-0.16, 0.17, z * 0.13), 0, z, Vector2(-0.16, 0.34))
				_blok(st, Vector3(0.11, 0.6, 0.1), Vector3(0.18, 0.3, z * 0.2), 0, -z, Vector2(0.18, 0.6))
			_blok(st, Vector3(0.5, 0.34, 0.34), Vector3(0, 0.52, 0), 0, 0.0)
			_blok(st, Vector3(0.3, 0.32, 0.32), Vector3(0.28, 0.82, 0), 0)
			_blok(st, Vector3(0.05, 0.22, 0.26), Vector3(0.44, 0.79, 0), ROZE)
			_blok(st, Vector3(0.08, 0.1, 0.18), Vector3(0.48, 0.73, 0), ROZE)
			for z: float in [-1.0, 1.0]:
				_blok(st, Vector3(0.06, 0.13, 0.09), Vector3(0.28, 0.85, z * 0.2), ROZE)
				_blok(st, Vector3(0.02, 0.05, 0.05), Vector3(0.47, 0.85, z * 0.06), ZWART)
			_blok(st, Vector3(0.06, 0.55, 0.06), Vector3(-0.3, 0.75, 0), 0, 0.8, Vector2(-0.28, 0.5))
	return st.commit()


## Vier poten die kruislings zwaaien.
static func _poten(st: SurfaceTool, x: float, z: float, lang: float, dik: float, kleur: int) -> void:
	for kx: float in [-1.0, 1.0]:
		for kz: float in [-1.0, 1.0]:
			_blok(st, Vector3(dik, lang, dik), Vector3(x * kx, lang * 0.5, z * kz), kleur, kx * kz, Vector2(x * kx, lang))


static func _vogel(st: SurfaceTool, l: float, snavel: int, vleugel: int, span: float) -> void:
	_blok(st, Vector3(l * 1.9, l * 0.75, l * 0.75), Vector3(0, l * 0.85, 0), 0)
	_blok(st, Vector3(l * 0.6, l * 0.6, l * 0.55), Vector3(l * 1.0, l * 1.5, 0), 0)
	_blok(st, Vector3(l * 0.4, l * 0.16, l * 0.18), Vector3(l * 1.45, l * 1.45, 0), snavel)
	_blok(st, Vector3(l * 0.8, l * 0.15, l * 0.6), Vector3(-l * 1.2, l * 0.95, 0), vleugel)
	for z: float in [-1.0, 1.0]:
		_blok(st, Vector3(l * 0.12, l * 0.5, l * 0.12), Vector3(0, l * 0.25, z * l * 0.2), ORANJE, z, Vector2(0, l * 0.5))
		_blok(st, Vector3(l * 1.1, l * 0.12, span), Vector3(0, l * 1.15, z * (l * 0.35 + span * 0.5)), vleugel, 2.0, Vector2(0, l * 1.15))


static func _blok(st: SurfaceTool, maat: Vector3, m: Vector3, kleur: int, zwaai := 0.0, scharnier := Vector2.ZERO) -> void:
	st.set_uv(scharnier)
	st.set_uv2(Vector2(zwaai, kleur))
	var box := BoxMesh.new()
	box.size = maat
	var a := box.get_mesh_arrays()
	var punten: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normalen: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in a[Mesh.ARRAY_INDEX]:
		st.set_normal(normalen[i])
		st.add_vertex(punten[i] + m)
