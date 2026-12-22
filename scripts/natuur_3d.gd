class_name Natuur3D
extends Node3D
## Bomen, struiken, bloemen en bankjes in 3D. Per chunk en per soort één MultiMesh: de videokaart
## tekent dan alle bomen van die soort in één opdracht. Dichtbij een mooi model, verder weg een
## model met heel weinig driehoeken.
##
## De modellen maken we in code. De vertex-kleur bepaalt de kleur; staat de alpha op 1, dan is het
## blad en wordt de kleur vermenigvuldigd met de eigen tint van de boom (INSTANCE_CUSTOM).

const SHADER := """
shader_type spatial;
render_mode cull_back;
uniform vec3 camera_pos;
uniform float afstand = 200.0;
global uniform float sneeuw_dek;

void vertex() {
	// Blaadjes wuiven in de wind: hoe hoger, hoe meer. Elke boom op zijn eigen moment.
	VERTEX.xz += vec2(1.0, 0.6) * sin(TIME * 1.6 + MODEL_MATRIX[3].x * 0.4 + MODEL_MATRIX[3].z * 0.3) * VERTEX.y * 0.018 * COLOR.a;
	COLOR.rgb *= mix(vec3(1.0), INSTANCE_CUSTOM.rgb, COLOR.a);
	COLOR.rgb = mix(COLOR.rgb, vec3(0.85, 0.89, 0.95), smoothstep(0.1, 0.7, NORMAL.y) * sneeuw_dek * 0.85);
	// Aan de rand van het zicht krimpt een boom weg (in plaats van ineens te verdwijnen),
	// en vlak voor de camera ook, zodat je de auto altijd ziet.
	float d = distance(MODEL_MATRIX[3].xz, camera_pos.xz);
	VERTEX *= (1.0 - smoothstep(afstand * 0.8, afstand, d)) * smoothstep(1.5, 4.5, d);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
"""

const DICHTBIJ := 70.0          ## tot hier de mooie modellen
const ALLEEN_DICHTBIJ := [Natuur.Soort.BLOEMEN, Natuur.Soort.BANK]
const BLAD := Color(1, 1, 1, 1)
const STAM := Color(0.36, 0.25, 0.16, 0.0)

var natuur: Natuur
var focus := Vector2.ZERO
var camera_pos := Vector3.ZERO
var _materiaal: ShaderMaterial
var _mooi: Array[Mesh] = []     ## per Soort
var _simpel: Array[Mesh] = []   ## per Soort; null = ver weg niet tekenen
var _chunks := {}               ## Vector2i -> Array[MultiMeshInstance3D]
var _te_doen: Array[Vector2i] = []   ## chunks die nog gemaakt moeten worden, dichtstbij eerst
var _nagekeken := Vector2.INF        ## waar de auto was toen we de chunks voor het laatst nakeken
var _lader: ChunkLader


func start(n: Natuur) -> void:
	natuur = n
	_lader = ChunkLader.new(_reken, "natuur3d-chunk")
	var sh := Shader.new()
	sh.code = SHADER
	_materiaal = ShaderMaterial.new()
	_materiaal.shader = sh
	_mooi = [_loofboom(true), _den(true), _struik(true), _bloemen(), _bank(), _palm(true), _cactus(true)]
	_simpel = [_loofboom(false), _den(false), _struik(false), null, null, _palm(false), _cactus(false)]
	Instellingen.veranderd.connect(_pas_instellingen_toe)
	_pas_instellingen_toe()


func _pas_instellingen_toe() -> void:
	_materiaal.set_shader_parameter("afstand", Instellingen.boom_afstand)
	for c in _chunks:
		_kies_model(c)
	_nagekeken = Vector2.INF


func _exit_tree() -> void:
	if _lader:
		_lader.stop()


func _process(_dt: float) -> void:
	if natuur == null:
		return
	_materiaal.set_shader_parameter("camera_pos", camera_pos)
	# Nakijken wat weg kan en wat erbij moet hoeft alleen als de auto een stukje verder is.
	if focus.distance_to(_nagekeken) > 6.0:
		_nagekeken = focus
		_kijk_na()
	for k in _lader.werk_bij(_te_doen):
		_te_doen.erase(k[0])
		if not _chunks.has(k[0]):
			_plaats(k[0], k[1])


func _kijk_na() -> void:
	var ver := Instellingen.boom_afstand
	for c in _chunks.keys():
		if ChunkLader.afstand(c, focus) > ver + 20.0:     # marge: niet steeds laden en weggooien
			for mi in _chunks[c]:
				mi.queue_free()
			_chunks.erase(c)
		else:
			_kies_model(c)
	_te_doen = ChunkLader.rond(focus, ver + 6.0).filter(func(c): return not _chunks.has(c))


## Meteen maken wat vlak om de auto staat (bij het wisselen naar 3D); de rest volgt vanzelf.
func laad_dichtbij() -> void:
	for c in ChunkLader.rond(focus, 60.0):
		if not _chunks.has(c):
			_plaats(c, _reken(c))


## Per soort een lijst getallen voor de MultiMesh: 12 voor plek/draaiing/maat, 4 voor een
## witte kleur (zonder die leest de Compatibility-renderer de tint verkeerd), 4 voor de tint.
func _reken(c: Vector2i) -> Array:
	var s := natuur.stuk(c)
	var uit := []
	for soort in Natuur.Soort.size():
		uit.append(PackedFloat32Array())
	for i in s.pos.size():
		var m := s.maat[i]
		var co := cos(s.draai[i]) * m
		var si := sin(s.draai[i]) * m
		var t := s.tint[i]
		uit[s.soort[i]].append_array(PackedFloat32Array([
			co, 0.0, si, s.pos[i].x,
			0.0, m, 0.0, s.hoogte[i] - 0.05,
			-si, 0.0, co, s.pos[i].y,
			1.0, 1.0, 1.0, 1.0,
			t.r, t.g, t.b, 1.0]))
	return uit


func _plaats(c: Vector2i, buffers: Array) -> void:
	var nodes: Array[MultiMeshInstance3D] = []
	for soort in buffers.size():
		var buffer: PackedFloat32Array = buffers[soort]
		if buffer.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _mooi[soort]
		mm.instance_count = buffer.size() / 20
		mm.buffer = buffer
		var mi := MultiMeshInstance3D.new()
		mi.name = "Natuur_%d_%d_%d" % [c.x, c.y, soort]
		mi.multimesh = mm
		mi.material_override = _materiaal
		mi.set_meta("soort", soort)
		add_child(mi)
		nodes.append(mi)
	_chunks[c] = nodes
	_kies_model(c)


## Dichtbij het mooie model (met schaduw), ver weg het simpele.
func _kies_model(c: Vector2i) -> void:
	var dichtbij := ChunkLader.afstand(c, focus) < DICHTBIJ
	for mi: MultiMeshInstance3D in _chunks[c]:
		var soort: int = mi.get_meta("soort")
		var mesh := _mooi[soort] if dichtbij else _simpel[soort]
		mi.visible = mesh != null
		if mesh and mi.multimesh.mesh != mesh:
			mi.multimesh.mesh = mesh
		var schaduw := dichtbij and Instellingen.schaduwen and soort != Natuur.Soort.BLOEMEN
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if schaduw else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- modellen
# Alles bestaat uit "tollen": ringen met een straal en een hoogte, met elkaar verbonden.

func _loofboom(mooi: bool) -> Mesh:
	var st := _begin()
	if mooi:
		_tol(st, [Vector2(0.32, 0.0), Vector2(0.2, 3.0)], 5, STAM)
		_tol(st, [Vector2(0.0, 2.3), Vector2(1.9, 3.1), Vector2(2.2, 4.5), Vector2(1.3, 5.9), Vector2(0.0, 6.4)], 7, BLAD)
		_tol(st, [Vector2(0.0, 2.2), Vector2(1.2, 3.0), Vector2(0.9, 4.0), Vector2(0.0, 4.4)], 5, BLAD, Vector3(1.7, 0, 0.6))
	else:
		_tol(st, [Vector2(0.3, 0.0), Vector2(0.2, 3.0)], 3, STAM)
		_tol(st, [Vector2(0.0, 2.3), Vector2(2.3, 4.0), Vector2(0.0, 6.4)], 5, BLAD)
	return st.commit()


func _den(mooi: bool) -> Mesh:
	var st := _begin()
	if mooi:
		_tol(st, [Vector2(0.25, 0.0), Vector2(0.2, 1.6)], 5, STAM)
		_tol(st, [Vector2(0.4, 1.7), Vector2(2.0, 1.4), Vector2(0.7, 3.8)], 7, BLAD)
		_tol(st, [Vector2(0.4, 3.4), Vector2(1.6, 3.1), Vector2(0.5, 5.4)], 7, BLAD)
		_tol(st, [Vector2(0.3, 5.0), Vector2(1.1, 4.8), Vector2(0.0, 7.6)], 7, BLAD)
	else:
		_tol(st, [Vector2(0.25, 0.0), Vector2(0.2, 1.6)], 3, STAM)
		_tol(st, [Vector2(0.0, 1.5), Vector2(1.8, 1.4), Vector2(0.0, 7.6)], 5, BLAD)
	return st.commit()


## Palm: een dunne stam met hangende bladeren (van beide kanten zichtbaar).
func _palm(mooi: bool) -> Mesh:
	var st := _begin()
	_tol(st, [Vector2(0.24, 0.0), Vector2(0.15, 5.0)], 5 if mooi else 3, Color(0.5, 0.38, 0.24, 0.0))
	var bladeren := 8 if mooi else 5
	for i in bladeren:
		var d := Vector3(cos(i * TAU / bladeren), 0.0, sin(i * TAU / bladeren))
		var opzij := Vector3(-d.z, 0.0, d.x) * (0.45 if mooi else 0.7)
		var hart := Vector3(0, 4.9, 0)
		var knik := d * 1.5 + Vector3(0, 5.6 - 0.25 * (i % 2), 0)
		var punt := d * 3.0 + Vector3(0, 4.3 - 0.4 * (i % 2), 0)
		for v in [[hart, knik - opzij, knik + opzij], [knik - opzij, punt, knik + opzij]]:
			_driehoek(st, v[0], v[1], v[2], BLAD, BLAD, BLAD)
			_driehoek(st, v[0], v[2], v[1], BLAD, BLAD, BLAD)
	return st.commit()


## Een cactus: een stam met twee armen omhoog.
func _cactus(mooi: bool) -> Mesh:
	var st := _begin()
	var kanten := 7 if mooi else 4
	_tol(st, [Vector2(0.32, 0.0), Vector2(0.36, 2.6), Vector2(0.22, 3.3), Vector2(0.0, 3.5)], kanten, BLAD)
	for kant: float in [-1.0, 1.0]:
		var y := 1.3 if kant > 0.0 else 0.9
		_doos(st, Vector3(kant * 0.6, y, 0), Vector3(0.75, 0.32, 0.32), Color(0.85, 0.85, 0.85, 1.0))
		_tol(st, [Vector2(0.0, y - 0.18), Vector2(0.21, y - 0.1), Vector2(0.22, y + 1.0), Vector2(0.0, y + 1.25)], kanten, BLAD, Vector3(kant * 0.95, 0, 0))
	return st.commit()


func _struik(mooi: bool) -> Mesh:
	var st := _begin()
	if mooi:
		_tol(st, [Vector2(1.2, 0.0), Vector2(1.5, 0.9), Vector2(0.9, 1.8), Vector2(0.0, 2.1)], 7, BLAD)
	else:
		_tol(st, [Vector2(1.4, 0.0), Vector2(1.3, 1.2), Vector2(0.0, 2.1)], 5, BLAD)
	return st.commit()


## Een perkje: groene blaadjes met bloemen in de tint-kleur erboven.
func _bloemen() -> Mesh:
	var st := _begin()
	_tol(st, [Vector2(1.3, 0.0), Vector2(1.0, 0.3), Vector2(0.0, 0.35)], 7, Color(0.2, 0.42, 0.16, 0.0))
	for i in 9:
		var m := Vector2.from_angle(i * 2.4) * (0.35 * sqrt(float(i)))
		_tol(st, [Vector2(0.17, 0.42), Vector2(0.0, 0.6)], 4, BLAD, Vector3(m.x, 0, m.y))
	return st.commit()


## Een houten bankje: zitting, rugleuning en twee poten.
func _bank() -> Mesh:
	var st := _begin()
	_doos(st, Vector3(0, 0.45, 0), Vector3(1.8, 0.08, 0.5), BLAD)
	_doos(st, Vector3(0, 0.8, -0.25), Vector3(1.8, 0.4, 0.07), BLAD)
	for x in [-0.7, 0.7]:
		_doos(st, Vector3(x, 0.22, 0), Vector3(0.1, 0.44, 0.45), Color(0.2, 0.2, 0.22, 0.0))
	return st.commit()


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Ringen van onder naar boven (x = straal, y = hoogte). Straal 0 = een punt.
## Onderaan donkerder: dat lijkt op schaduw in de boom en kost niets.
func _tol(st: SurfaceTool, ringen: Array, kanten: int, kleur: Color, schuif := Vector3.ZERO) -> void:
	var laag: float = ringen[0].y
	var hoog: float = ringen[-1].y
	for r in ringen.size() - 1:
		var a: Vector2 = ringen[r]
		var b: Vector2 = ringen[r + 1]
		var ka := _donkerder(kleur, (a.y - laag) / (hoog - laag))
		var kb := _donkerder(kleur, (b.y - laag) / (hoog - laag))
		for i in kanten:
			var d0 := Vector2.from_angle(i * TAU / kanten)
			var d1 := Vector2.from_angle((i + 1) * TAU / kanten)
			var a0 := schuif + Vector3(d0.x * a.x, a.y, d0.y * a.x)
			var a1 := schuif + Vector3(d1.x * a.x, a.y, d1.y * a.x)
			var b0 := schuif + Vector3(d0.x * b.x, b.y, d0.y * b.x)
			var b1 := schuif + Vector3(d1.x * b.x, b.y, d1.y * b.x)
			if a.x > 0.0:
				_driehoek(st, a0, a1, b0, ka, ka, kb)
			if b.x > 0.0:
				_driehoek(st, a1, b1, b0, ka, kb, kb)


static func _donkerder(kleur: Color, t: float) -> Color:
	var f := lerpf(0.65, 1.1, t)
	return Color(kleur.r * f, kleur.g * f, kleur.b * f, kleur.a)


## Voorkant = met de klok mee gezien (zo wil Godot het). Elke driehoek heeft zijn eigen normaal: low-poly.
func _driehoek(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ka: Color, kb: Color, kc: Color) -> void:
	st.set_normal((c - a).cross(b - a).normalized())
	for v in [[a, ka], [b, kb], [c, kc]]:
		st.set_color(v[1])
		st.add_vertex(v[0])


func _doos(st: SurfaceTool, m: Vector3, maat: Vector3, kleur: Color) -> void:
	for as_nr in 3:
		for kant: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[as_nr] = kant
			var u := Vector3.ZERO
			u[(as_nr + 1) % 3] = 1.0
			var v := n.cross(u)
			var h := maat * 0.5
			var p := [m + (n - u - v) * h, m + (n - u + v) * h, m + (n + u + v) * h, m + (n + u - v) * h]
			_driehoek(st, p[0], p[1], p[2], kleur, kleur, kleur)
			_driehoek(st, p[0], p[2], p[3], kleur, kleur, kleur)
