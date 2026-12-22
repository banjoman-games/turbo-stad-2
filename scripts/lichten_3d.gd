class_name Lichten3D
extends Node3D
## Lantaarns en koplampen. Echte lampen zijn te zwaar voor een oude laptop, dus het licht is een
## lichte vlek op de grond (optellend getekend). Alles samen zijn dit vier tekenopdrachten.

const HOOGTE := 5.0
const WARM := Color(1.0, 0.78, 0.45)
const MAX_BUNDELS := 48

var spel: Spel
var _autos: Autos3D
var _kop_mat := StandardMaterial3D.new()
var _vlek_mat: StandardMaterial3D
var _bundel_mat: StandardMaterial3D
var _vlekken: MultiMeshInstance3D
var _bundels: MultiMeshInstance3D


func start(s: Spel, autos: Autos3D) -> void:
	spel = s
	_autos = autos
	var palen := spel.lantaarns.palen
	var paal_mat := StandardMaterial3D.new()
	paal_mat.albedo_color = Color(0.25, 0.27, 0.3)
	_kop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_vlek_mat = _licht_materiaal(vlek_textuur())
	_bundel_mat = _licht_materiaal(bundel_textuur())
	var m_paal := _multi(_paal_model(paal_mat), palen.size())
	var kop := BoxMesh.new()
	kop.size = Vector3(0.6, 0.1, 0.26)
	kop.material = _kop_mat
	var m_kop := _multi(kop, palen.size())
	var vlek := PlaneMesh.new()
	vlek.size = Vector2(17, 17)
	vlek.material = _vlek_mat
	_vlekken = _multi(vlek, palen.size())
	for i in palen.size():
		var p := palen[i]
		var b := Basis(Vector3.UP, -p.hoek)
		var h := spel.terrein.bereken(p.pos.x, p.pos.y)
		var voet := Vector3(p.pos.x, h, p.pos.y)
		m_paal.multimesh.set_instance_transform(i, Transform3D(b, voet))
		m_kop.multimesh.set_instance_transform(i, Transform3D(b, voet + b * Vector3(1.5, HOOGTE - 0.08, 0)))
		# De vlek ligt onder de lamp en kantelt mee met de grond.
		var q := p.pos + Vector2.from_angle(p.hoek) * 2.0
		var e := 3.0
		var hx := (spel.terrein.bereken(q.x + e, q.y) - spel.terrein.bereken(q.x - e, q.y)) / (2.0 * e)
		var hz := (spel.terrein.bereken(q.x, q.y + e) - spel.terrein.bereken(q.x, q.y - e)) / (2.0 * e)
		var vb := Basis(Vector3(1, hx, 0), Vector3.UP, Vector3(0, hz, 1))
		_vlekken.multimesh.set_instance_transform(i, Transform3D(vb, Vector3(q.x, spel.terrein.bereken(q.x, q.y) + 0.16, q.y)))
	var bundel := PlaneMesh.new()
	bundel.size = Vector2(16, 9)
	bundel.center_offset = Vector3(8, 0, 0)
	bundel.material = _bundel_mat
	_bundels = _multi(bundel, MAX_BUNDELS)
	_bundels.custom_aabb = AABB(Vector3(0, -50, 0), Vector3(Terrein.GROOTTE, 300, Terrein.GROOTTE))


func _process(_dt: float) -> void:
	if spel == null:
		return
	var n := spel.klimaat.nacht()
	var aan := n > 0.02
	_vlekken.visible = aan
	_bundels.visible = aan
	_kop_mat.albedo_color = Color(0.55, 0.55, 0.52).lerp(Color(1.0, 0.93, 0.7), n)
	if not aan:
		return
	_vlek_mat.albedo_color = WARM * (0.95 * n)
	_bundel_mat.albedo_color = Color(1.0, 0.95, 0.8) * (0.95 * n)
	var k := 0
	for a in rijdende_autos(spel):
		if k >= MAX_BUNDELS:
			break
		if not spel.zichtbaar.has(a) and a != spel.auto:
			continue
		var t := _autos.node(a).transform
		_bundels.multimesh.set_instance_transform(k, t * Transform3D(Basis.from_scale(Vector3(0.7, 1, 0.5) if a.tweewieler else Vector3.ONE), Vector3(a.lengte * 0.5 - 0.3, 0.16, 0)))
		k += 1
	_bundels.multimesh.visible_instance_count = k


## Alle auto's met de lichten aan. Ook voor 2D.
static func rijdende_autos(s: Spel) -> Array[Auto]:
	var lijst: Array[Auto] = []
	if not s.te_voet:
		lijst.append(s.auto)
	for w in s.politie.wagens:
		lijst.append(w.auto)
	for b in s.verkeer.bestuurders:
		lijst.append(b.auto)
	return lijst


static func vlek_textuur() -> Texture2D:
	var grad := GradientTexture2D.new()
	grad.width = 64
	grad.height = 64
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(1.0, 0.5)
	grad.gradient = Gradient.new()
	grad.gradient.set_color(0, Color.WHITE)
	grad.gradient.set_color(1, Color.BLACK)
	grad.gradient.add_point(0.5, Color(0.42, 0.42, 0.42))
	return grad


## Twee koplampen die samen een steeds bredere bundel maken; de auto staat links (x = 0).
static func bundel_textuur() -> Texture2D:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	for j in 64:
		for i in 64:
			var x := (i + 0.5) / 64.0
			var y := ((j + 0.5) / 64.0 - 0.5) * 9.0
			var breed := 0.35 + x * 2.0
			var l := 0.0
			for lamp: float in [-0.6, 0.6]:
				l += exp(-pow((y - lamp * (1.0 + x)) / breed, 2.0)) * 0.6
			l *= smoothstep(0.0, 0.06, x) * pow(1.0 - x, 1.3) * smoothstep(4.5, 3.4, absf(y))
			img.set_pixel(i, j, Color(l, l, l))
	return ImageTexture.create_from_image(img)


func _licht_materiaal(textuur: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.albedo_texture = textuur
	return m


func _multi(mesh: Mesh, aantal: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = aantal
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _paal_model(mat: Material) -> Mesh:
	var st := SurfaceTool.new()
	var paal := BoxMesh.new()
	paal.size = Vector3(0.12, HOOGTE, 0.12)
	st.append_from(paal, 0, Transform3D(Basis(), Vector3(0, HOOGTE * 0.5, 0)))
	var arm := BoxMesh.new()
	arm.size = Vector3(1.6, 0.08, 0.1)
	st.append_from(arm, 0, Transform3D(Basis(), Vector3(0.75, HOOGTE, 0)))
	st.set_material(mat)
	return st.commit()
