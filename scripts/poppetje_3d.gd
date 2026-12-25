class_name Poppetje3D
extends Node3D
## Een low-poly poppetje van blokken, met zwaaiende armen en benen. Kijkt met de neus naar +x.

const PAS := 2.6              ## hoe snel de benen gaan per gelopen meter

var pop: Poppetje
var op: Node3D                ## de fiets of scooter waar hij op zit (of null)
var op_auto: Auto
const SCHERM := [Color(0.95, 0.3, 0.2), Color(1.0, 0.9, 0.75)]     ## de banen van de parachute
var _scherm: MeshInstance3D
var _wielen: Array[Node3D] = []
var _plat := 0.0              ## 0 = rechtop .. 1 = plat op het water (zwemmen)
var _trap := 0.0              ## stand van de trappers
var _benen: Array[Node3D] = []
var _armen: Array[Node3D] = []


func start(p: Poppetje) -> void:
	pop = p
	scale = p.vorm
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
	_maak_haar(p)
	_maak_extra(p)
	for kant: float in [-1.0, 1.0]:
		_blok(self, Vector3(0.02, 0.05, 0.04), Vector3(0.165, 1.63, kant * 0.07), Color(0.1, 0.1, 0.12) if p.extra != "masker" else Color.WHITE)


func _maak_extra(p: Poppetje) -> void:
	var donker := Color(0.08, 0.08, 0.1)
	match p.extra:
		"baard":
			_blok(self, Vector3(0.12, 0.16, 0.28), Vector3(0.12, 1.5, 0), p.haar)
		"bril":
			for kant: float in [-1.0, 1.0]:
				_blok(self, Vector3(0.02, 0.09, 0.1), Vector3(0.15, 1.63, kant * 0.07), Color(0.75, 0.85, 0.95))
			_blok(self, Vector3(0.16, 0.16, 0.16), Vector3(-0.08, 2.05, 0), p.haar)       # knotje
		"pilotenbril":
			_blok(self, Vector3(0.32, 0.05, 0.31), Vector3(0.0, 1.73, 0), donker)
			for kant: float in [-1.0, 1.0]:
				_blok(self, Vector3(0.04, 0.09, 0.12), Vector3(0.16, 1.74, kant * 0.07), Color(0.45, 0.75, 0.9))
			_blok(self, Vector3(0.3, 0.1, 0.5), Vector3(0.0, 1.42, 0), Color(0.9, 0.3, 0.2))     # sjaal
		"masker":
			_blok(self, Vector3(0.02, 0.1, 0.275), Vector3(0.152, 1.63, 0), donker)


## Kapsels: zie Poppetje.KAPSELS.
func _maak_haar(p: Poppetje) -> void:
	match p.kapsel:
		0, 1:
			_blok(self, Vector3(0.31, 0.1, 0.3), Vector3(-0.01, 1.77, 0), p.haar)
			_blok(self, Vector3(0.08, 0.26, 0.3), Vector3(-0.13, 1.64, 0), p.haar)
			if p.kapsel == 1:
				_blok(self, Vector3(0.09, 0.5, 0.34), Vector3(-0.16, 1.42, 0), p.haar)
				for kant: float in [-1.0, 1.0]:
					_blok(self, Vector3(0.18, 0.4, 0.05), Vector3(-0.05, 1.56, kant * 0.155), p.haar)
		2:
			_blok(self, Vector3(0.3, 0.2, 0.06), Vector3(-0.01, 1.84, 0), p.haar)
			_blok(self, Vector3(0.06, 0.3, 0.06), Vector3(-0.15, 1.7, 0), p.haar)
		3:
			_blok(self, Vector3(0.4, 0.2, 0.42), Vector3(-0.03, 1.83, 0), p.haar)
			_blok(self, Vector3(0.2, 0.32, 0.42), Vector3(-0.13, 1.68, 0), p.haar)
			_blok(self, Vector3(0.28, 0.1, 0.3), Vector3(-0.03, 1.96, 0), p.haar)
		4:
			_blok(self, Vector3(0.32, 0.12, 0.31), Vector3(-0.01, 1.79, 0), p.shirt.darkened(0.2))
			_blok(self, Vector3(0.18, 0.03, 0.27), Vector3(0.22, 1.745, 0), p.shirt.darkened(0.35))
			_blok(self, Vector3(0.06, 0.16, 0.29), Vector3(-0.13, 1.63, 0), p.haar)


func _process(dt: float) -> void:
	if pop == null or not visible:
		return
	_toon_gadgets()
	if op:
		_zit(dt)
		return
	position = Vector3(pop.pos.x, pop.hoogte, pop.pos.y)
	rotation = Vector3(0.0, -pop.hoek, 0.0)
	var v := absf(pop.snelheid)
	var uitslag := clampf(v / pop.ren_snelheid, 0.0, 1.0) * 0.6 + (0.35 if v > 0.3 else 0.0)
	var zwaai := sin(pop.stap * PAS) * uitslag
	_plat = move_toward(_plat, clampf(v / 1.2, 0.15, 1.0) if pop.zwemt else 0.0, dt * 2.5)
	if pop.in_lucht:
		zwaai = 0.7
	for i in 2:
		var kant := 1.0 if i == 0 else -1.0
		_benen[i].rotation.z = zwaai * kant
		_armen[i].rotation.z = 2.7 if pop.parachute or pop.glijdt else -zwaai * kant       # hangen aan de touwen
	if pop.slaapt:
		rotation.z = PI * 0.5
	elif _plat > 0.0:
		_zwem()
	elif pop.klimt:
		_klim()


## Hand over hand het hek op.
func _klim() -> void:
	var t := pop.stap * 4.0
	for i in 2:
		_armen[i].rotation.z = 2.5 + sin(t + i * PI) * 0.45
		_benen[i].rotation.z = 0.5 + sin(t + i * PI) * 0.45


## Borst op het water, benen trappelen en de armen maken om de beurt een grote slag.
func _zwem() -> void:
	rotation.z = -1.42 * _plat
	var voor := pop.vooruit() * -0.95 * _plat
	position += Vector3(voor.x, (Terrein.WATER - 0.22 - pop.hoogte) * _plat, voor.y)
	var t := pop.stap * 1.9 if _plat > 0.4 else Time.get_ticks_msec() * 0.003
	for i in 2:
		_benen[i].rotation.z = sin(t * 3.0 + i * PI) * 0.35
		_armen[i].rotation.z = fposmod(t + i * PI, TAU) if _plat > 0.4 else 1.2 + sin(t + i * PI) * 0.5


## De parachute en de wieltjes worden pas gemaakt als je ze voor het eerst gebruikt.
func _toon_gadgets() -> void:
	if pop.parachute and _scherm == null:
		_scherm = _maak_scherm()
		add_child(_scherm)
	if _scherm:
		_scherm.visible = pop.parachute and op == null
	if pop.schaatsen and _wielen.is_empty():
		for been in _benen:
			var w := Node3D.new()
			been.add_child(w)
			for x: float in [-0.06, 0.05, 0.16]:
				_blok(w, Vector3(0.08, 0.08, 0.06), Vector3(x, -0.86, 0), Color(0.95, 0.3, 0.55))
			_wielen.append(w)
	for w in _wielen:
		w.visible = pop.schaatsen


## Een bol scherm van acht banen, met touwen naar de schouders.
func _maak_scherm() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ringen := [[0.15, 5.3], [1.3, 5.0], [2.2, 4.2], [2.5, 3.4]]          # [straal, hoogte]
	var punt := func(r: int, i: int) -> Vector3:
		var h := (i - 0.5) * TAU / 8.0
		return Vector3(cos(h) * ringen[r][0], ringen[r][1], sin(h) * ringen[r][0])
	for i in 8:
		for r in 3:
			st.set_color(SCHERM[i % 2].darkened(r * 0.07))
			for p: Array in [[r, i], [r + 1, i], [r + 1, i + 1], [r, i], [r + 1, i + 1], [r, i + 1]]:
				st.add_vertex(punt.call(p[0], p[1]))
		var rand: Vector3 = punt.call(3, i)
		var schouder := Vector3(0, 1.5, 0.3 * signf(rand.z))
		var dik := Vector3(0.02, 0, 0.02)
		st.set_color(Color(0.25, 0.25, 0.3))
		for v: Vector3 in [rand - dik, rand + dik, schouder]:
			st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	return mi


## Op de fiets (trappen) of scooter (benen naar voren), handen aan het stuur.
func _zit(dt: float) -> void:
	var fiets := op_auto.soort == Auto.Soort.FIETS
	global_transform = op.global_transform * Transform3D(Basis(Vector3.BACK, -0.2 if fiets else 0.0), Vector3(-0.28, 0.14, 0) if fiets else Vector3(-0.45, -0.18, 0) if op_auto.soort == Auto.Soort.BUGGY else Vector3(-0.42, 0.0, 0)) * Transform3D(Basis.from_scale(pop.vorm), Vector3.ZERO)
	_trap = wrapf(_trap + op_auto.snelheid * dt * 1.3, 0.0, TAU)
	for i in 2:
		var kant := 1.0 if i == 0 else -1.0
		_benen[i].rotation.z = 0.55 + sin(_trap) * 0.4 * kant if fiets else 1.15
		_armen[i].rotation.z = 1.25 if fiets else 1.05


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
