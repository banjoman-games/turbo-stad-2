class_name Stoplichten3D
extends Node3D
## Palen, lampen en stopstrepen. Drie MultiMeshes, dus drie tekenopdrachten voor de hele stad.

const HOOGTE := 3.0
const UIT := Color(0.06, 0.06, 0.06)
const AAN: Array[Color] = [Color(1.0, 0.1, 0.05), Color(1.0, 0.6, 0.0), Color(0.1, 1.0, 0.25)]   ## boven naar beneden

var spel: Spel
var _lampen: MultiMesh
var _stand := -1
var _nodes: Array[MultiMeshInstance3D] = []


func start(s: Spel) -> void:
	spel = s
	var n := spel.stoplichten.lichten.size()
	var palen := _multi(_paal_model(), n, false)
	var strepen := _multi(_doos(Vector3(0.35, 0.02, 1.0), Color(0.92, 0.92, 0.88)), n, false)
	var lamp := SphereMesh.new()
	lamp.radius = 0.11
	lamp.height = 0.22
	lamp.radial_segments = 8
	lamp.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	lamp.material = mat
	_lampen = _multi(lamp, n * 3, true)
	for i in n:
		var l := spel.stoplichten.lichten[i]
		var b := Basis(Vector3.UP, -l.hoek)
		var voet := Vector3(l.pos.x, spel.terrein.bereken(l.pos.x, l.pos.y), l.pos.y)
		palen.set_instance_transform(i, Transform3D(b, voet))
		var h := spel.terrein.bereken(l.streep.x, l.streep.y)
		strepen.set_instance_transform(i, Transform3D(b.scaled_local(Vector3(1, 1, l.breedte - 0.6)), Vector3(l.streep.x, h + 0.07, l.streep.y)))
		for k in 3:
			# Aan de kant van het verkeer dat ervoor wacht (die kijkt naar +x).
			_lampen.set_instance_transform(i * 3 + k, Transform3D(b, voet + b * Vector3(-0.15, HOOGTE + 0.65 - k * 0.28, 0)))
	Instellingen.veranderd.connect(_pas_instellingen_toe)
	_pas_instellingen_toe()


func _pas_instellingen_toe() -> void:
	for mi in _nodes:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_dt: float) -> void:
	if spel == null or spel.stoplichten.stand() == _stand:
		return
	_stand = spel.stoplichten.stand()
	for i in spel.stoplichten.lichten.size():
		var l := spel.stoplichten.lichten[i]
		var nr := {Stoplichten.Kleur.ROOD: 0, Stoplichten.Kleur.ORANJE: 1, Stoplichten.Kleur.GROEN: 2}[spel.stoplichten.kleur(l.pad)] as int
		for k in 3:
			_lampen.set_instance_color(i * 3 + k, AAN[k] if k == nr else UIT)


func _multi(mesh: Mesh, aantal: int, kleuren: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = kleuren
	mm.mesh = mesh
	mm.instance_count = aantal
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
	_nodes.append(mi)
	return mm


func _doos(maat: Vector3, kleur: Color) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = maat
	var mat := StandardMaterial3D.new()
	mat.albedo_color = kleur
	box.material = mat
	return box


## Paal en kastje samen in één mesh.
func _paal_model() -> Mesh:
	var st := SurfaceTool.new()
	st.append_from(_doos(Vector3(0.1, HOOGTE, 0.1), Color.BLACK), 0, Transform3D(Basis(), Vector3(0, HOOGTE * 0.5, 0)))
	st.append_from(_doos(Vector3(0.22, 0.95, 0.32), Color.BLACK), 0, Transform3D(Basis(), Vector3(0, HOOGTE + 0.37, 0)))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.13, 0.13, 0.15)
	st.set_material(mat)
	return st.commit()
