class_name Poppetje3D
extends Node3D
## Een low-poly poppetje van blokken, met zwaaiende armen en benen. Kijkt met de neus naar +x.

const PAS := 2.6              ## hoe snel de benen gaan per gelopen meter

var pop: Poppetje
var _benen: Array[Node3D] = []
var _armen: Array[Node3D] = []


func start(p: Poppetje) -> void:
	pop = p
	for kant: float in [-1.0, 1.0]:
		var been := _scharnier(Vector3(0, 0.85, kant * 0.12))
		_blok(been, Vector3(0.18, 0.75, 0.18), Vector3(0, -0.4, 0), p.broek)
		_blok(been, Vector3(0.3, 0.1, 0.18), Vector3(0.05, -0.8, 0), Color(0.12, 0.12, 0.14))
		_benen.append(been)
		var arm := _scharnier(Vector3(0, 1.38, kant * 0.31))
		_blok(arm, Vector3(0.14, 0.3, 0.13), Vector3(0, -0.13, 0), p.shirt)
		_blok(arm, Vector3(0.11, 0.32, 0.11), Vector3(0, -0.42, 0), p.huid)
		_armen.append(arm)
	_blok(self, Vector3(0.26, 0.6, 0.48), Vector3(0, 1.13, 0), p.shirt)
	_blok(self, Vector3(0.28, 0.3, 0.27), Vector3(0.01, 1.6, 0), p.huid)
	_blok(self, Vector3(0.31, 0.1, 0.3), Vector3(-0.01, 1.77, 0), p.haar)
	_blok(self, Vector3(0.08, 0.26, 0.3), Vector3(-0.13, 1.64, 0), p.haar)
	for kant: float in [-1.0, 1.0]:
		_blok(self, Vector3(0.02, 0.05, 0.04), Vector3(0.155, 1.63, kant * 0.07), Color(0.1, 0.1, 0.12))


func _process(_dt: float) -> void:
	if pop == null or not visible:
		return
	position = Vector3(pop.pos.x, pop.hoogte, pop.pos.y)
	rotation.y = -pop.hoek
	var v := absf(pop.snelheid)
	var uitslag := clampf(v / pop.ren_snelheid, 0.0, 1.0) * 0.6 + (0.35 if v > 0.3 else 0.0)
	var zwaai := sin(pop.stap * PAS) * uitslag
	if pop.in_lucht:
		zwaai = 0.7
	for i in 2:
		var kant := 1.0 if i == 0 else -1.0
		_benen[i].rotation.z = zwaai * kant
		_armen[i].rotation.z = -zwaai * kant


func _scharnier(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	return n


func _blok(ouder: Node3D, maat: Vector3, pos: Vector3, kleur: Color) -> void:
	var box := BoxMesh.new()
	box.size = maat
	var mat := StandardMaterial3D.new()
	mat.albedo_color = kleur
	mat.roughness = 0.9
	box.material = mat
	var m := MeshInstance3D.new()
	m.mesh = box
	m.position = pos
	ouder.add_child(m)
