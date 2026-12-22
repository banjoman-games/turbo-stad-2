class_name Voetgangers3D
extends MultiMeshInstance3D
## Alle voetgangers in één MultiMesh = één tekenopdracht. De shader zwaait de armen en benen en
## kiest de kleuren. Per persoon sturen we alleen plek, shirtkleur, looppas en kleurnummers mee.
##
## In het model: UV.x = welke kleur (0 shirt, 1 broek, 2 huid, 3 haar, 4 donker),
## UV2 = (zwaairichting, hoogte van het scharnier); zwaairichting 0 = zit vast.

const SHADER := """
shader_type spatial;
uniform vec3 broeken[6] : source_color;
uniform vec3 huiden[5] : source_color;
uniform vec3 haren[7] : source_color;

void vertex() {
	float hoek = sin(INSTANCE_CUSTOM.x) * INSTANCE_CUSTOM.y * UV2.x;
	float c = cos(hoek);
	float s = sin(hoek);
	vec2 p = VERTEX.xy - vec2(0.0, UV2.y);
	VERTEX.xy = vec2(p.x * c - p.y * s, p.x * s + p.y * c) + vec2(0.0, UV2.y);
	NORMAL.xy = vec2(NORMAL.x * c - NORMAL.y * s, NORMAL.x * s + NORMAL.y * c);
	int nr = int(INSTANCE_CUSTOM.z + 0.5);       // broek + 8 x huid + 64 x haar
	int deel = int(UV.x + 0.5);
	if (deel == 1) COLOR.rgb = broeken[nr % 8];
	else if (deel == 2) COLOR.rgb = huiden[(nr / 8) % 8];
	else if (deel == 3) COLOR.rgb = haren[nr / 64];
	else if (deel == 4) COLOR.rgb = vec3(0.012);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
}
"""

var spel: Spel
var _ballonnen := {}          ## Voetganger -> Label3D


func start(s: Spel) -> void:
	spel = s
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("broeken", PackedColorArray(Voetganger.BROEKEN))
	mat.set_shader_parameter("huiden", PackedColorArray(Voetganger.HUIDEN))
	mat.set_shader_parameter("haren", PackedColorArray(Voetganger.HAREN))
	material_override = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = _model()
	multimesh.instance_count = 64
	multimesh.visible_instance_count = 0
	# Ze staan overal om je heen: niet per beeldje de omtrek laten uitrekenen.
	custom_aabb = AABB(Vector3(0, -50, 0), Vector3(Terrein.GROOTTE, 300, Terrein.GROOTTE))


func _process(_dt: float) -> void:
	if spel == null:
		return
	var lijst := spel.voetgangers.mensen
	var n := mini(lijst.size(), multimesh.instance_count)
	var buffer := PackedFloat32Array()
	buffer.resize(multimesh.instance_count * 20)
	for i in n:
		var v := lijst[i]
		var b := Basis(Vector3.UP, -v.hoek).scaled(Vector3.ONE * v.maat)
		var y := v.hoogte
		if v.staat == Voetganger.Staat.LIGT:
			b = b * Basis(Vector3.BACK, PI * 0.5)        # op zijn rug
			y += 0.2
		var kleur := v.shirt.srgb_to_linear()
		var snel := absf(v.snelheid)
		var uitslag := 0.0 if snel < 0.2 else 0.35 + minf(snel / 5.5, 1.0) * 0.6
		if v.staat == Voetganger.Staat.BOOS or v.in_lucht:
			uitslag = 0.8
		var pas := v.stap * Poppetje3D.PAS + (v.tijd * 14.0 if v.staat == Voetganger.Staat.BOOS else 0.0)
		var getallen := [b.x.x, b.y.x, b.z.x, v.pos.x, b.x.y, b.y.y, b.z.y, y, b.x.z, b.y.z, b.z.z, v.pos.y,
			kleur.r, kleur.g, kleur.b, 1.0, fposmod(pas, TAU), uitslag, v.broek_nr + 8 * v.huid_nr + 64 * v.haar_nr, 0.0]
		for k in 20:
			buffer[i * 20 + k] = getallen[k]
	multimesh.buffer = buffer
	multimesh.visible_instance_count = n
	cast_shadow = SHADOW_CASTING_SETTING_ON if Instellingen.schaduwen else SHADOW_CASTING_SETTING_OFF
	_werk_ballonnen_bij(lijst)


func _werk_ballonnen_bij(lijst: Array[Voetganger]) -> void:
	for v in _ballonnen.keys():
		if v.roep == "" or not lijst.has(v):
			_ballonnen[v].queue_free()
			_ballonnen.erase(v)
	for v in lijst:
		if v.roep == "" or v.pos.distance_squared_to(spel.speler_pos()) > 1600.0:
			continue
		if not _ballonnen.has(v):
			var l := Label3D.new()
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.font_size = 48
			l.outline_size = 14
			l.pixel_size = 0.009
			l.no_depth_test = true
			add_child(l)
			_ballonnen[v] = l
		_ballonnen[v].text = v.roep
		_ballonnen[v].position = Vector3(v.pos.x, v.hoogte + 2.3, v.pos.y)


# ---------------------------------------------------------------- model (zelfde maten als Poppetje3D)

func _model() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for kant: float in [-1.0, 1.0]:
		var been := Vector2(kant, 0.85)
		_blok(st, Vector3(0.18, 0.78, 0.18), Vector3(0, 0.46, kant * 0.12), 1, been)
		_blok(st, Vector3(0.3, 0.1, 0.18), Vector3(0.05, 0.05, kant * 0.12), 4, been)
		var arm := Vector2(-kant, 1.38)
		_blok(st, Vector3(0.14, 0.3, 0.13), Vector3(0, 1.25, kant * 0.31), 0, arm)
		_blok(st, Vector3(0.11, 0.32, 0.11), Vector3(0, 0.96, kant * 0.31), 2, arm)
	_blok(st, Vector3(0.26, 0.6, 0.48), Vector3(0, 1.13, 0), 0)
	_blok(st, Vector3(0.28, 0.3, 0.27), Vector3(0.01, 1.6, 0), 2)
	_blok(st, Vector3(0.31, 0.1, 0.3), Vector3(-0.01, 1.77, 0), 3)
	_blok(st, Vector3(0.08, 0.26, 0.3), Vector3(-0.13, 1.64, 0), 3)
	return st.commit()


func _blok(st: SurfaceTool, maat: Vector3, m: Vector3, kleur_nr: int, zwaai := Vector2.ZERO) -> void:
	st.set_uv(Vector2(kleur_nr, 0))
	st.set_uv2(zwaai)
	var box := BoxMesh.new()
	box.size = maat
	var a := box.get_mesh_arrays()
	var punten: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normalen: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in a[Mesh.ARRAY_INDEX]:
		st.set_normal(normalen[i])
		st.add_vertex(punten[i] + m)
