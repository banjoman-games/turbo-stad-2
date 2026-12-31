class_name Bezorg3D
extends Node3D
## De doos in je armen en het meubel dat je bij de voordeur in elkaar zet (Bezorgdienst).

const KARTON := Color(0.72, 0.53, 0.33)

var spel: Spel
var _doos := MeshInstance3D.new()
var _werk := MeshInstance3D.new()
var _stand := ""                     ## welk meubel, en hoeveel blokken er al staan


func start(s: Spel) -> void:
	spel = s
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	for m in [_doos, _werk]:
		m.material_override = mat
		m.visible = false
		add_child(m)
	_doos.mesh = _mesh(doos())


## De blokken van de doos: karton, een streep plakband en het blauw-gele etiket. De voorkant kijkt naar +x.
static func doos() -> Array[Binnen.Ding]:
	var u: Array[Binnen.Ding] = []
	var d := Bezorgdienst.DOOS
	Meubels._deel(u, Vector2.ZERO, Vector2(d.x, d.z), 0.0, d.y, KARTON)
	Meubels._deel(u, Vector2.ZERO, Vector2(d.x + 0.01, 0.08), 0.0, d.y + 0.01, KARTON.lightened(0.35))
	for x: float in [-1.0, 1.0]:                   # aan de voor- en achterkant
		Meubels._deel(u, Vector2(x * d.x * 0.5, d.z * 0.28), Vector2(0.03, 0.24), 0.1, 0.3, Shitea.BLAUW)
		Meubels._deel(u, Vector2(x * d.x * 0.5, d.z * 0.28), Vector2(0.04, 0.16), 0.16, 0.24, Shitea.GEEL)
	return u


static func _mesh(delen: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in delen:
		Binnen3D._ding(st, d)
	return st.commit()


func _process(_dt: float) -> void:
	if spel == null:
		return
	var s := spel.speler
	_doos.visible = spel.bezorgdienst.draagt() > 0 and spel.te_voet
	if _doos.visible:
		var p := s.pos + s.vooruit() * 0.52
		_doos.position = Vector3(p.x, s.hoogte + 0.85 * s.vorm.y + 0.02 * sin(s.stap * 4.0), p.y)
		_doos.rotation.y = -s.hoek
	var w := spel.bezorgdienst.werkstuk
	_werk.visible = not w.is_empty()
	if w.is_empty():
		return
	var delen := Meubels.delen(w[0], Vector2.ZERO, 0.0)
	var n := ceili(delen.size() * float(w[4]))
	var stand := "%s %d" % [w[0], n]
	if stand != _stand:
		_stand = stand
		_werk.mesh = _mesh(delen.slice(0, n) if n > 0 else doos())
	_werk.position = Vector3(w[1].x, w[3] + 0.02, w[1].y)
	_werk.rotation.y = -w[2]
