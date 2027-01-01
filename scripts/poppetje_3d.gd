class_name Poppetje3D
extends Node3D
## Een low-poly poppetje met schouders, ellebogen, knieën en een nek. Kijkt met de neus naar +x.
## De vorm staat in PopModel. Alles wat samen beweegt is één mesh: romp + hoofd, en per arm en been twee stukken.

const PAS := 2.6              ## hoe snel de benen gaan per gelopen meter

var pop: Poppetje
var op: Node3D                ## de fiets of scooter waar hij op zit (of null)
var op_auto: Auto
const SCHERM := [Color(0.95, 0.3, 0.2), Color(1.0, 0.9, 0.75)]     ## de banen van de parachute
var _scherm: MeshInstance3D
var _wielen: Array[Node3D] = []
var _plat := 0.0              ## 0 = rechtop .. 1 = plat op het water (zwemmen)
var _rol := 0.0               ## 1 = opgerold voor een koprol
var _boei: Node3D             ## de handboeien, pas gemaakt als je ze omkrijgt
var _trap := 0.0              ## stand van de trappers
var _benen: Array[Node3D] = []
var _armen: Array[Node3D] = []
var _knieen: Array[Node3D] = []
var _ellebogen: Array[Node3D] = []
var _bouw := {}                ## Node3D -> SurfaceTool, alleen tijdens het maken
var _skis: Node3D
static var _verf: StandardMaterial3D


func start(p: Poppetje) -> void:
	pop = p
	scale = p.vorm
	if p.badpak:
		_start_badpak(p)
		return
	_bouw_lijf(p, p.shirt, p.broek, p.broek, PopModel.SCHOEN)
	if p.boevenpak:
		for h: float in [0.98, 1.14, 1.3]:
			_blok(self, Vector3(0.3, 0.06, 0.42), Vector3(0.0, h, 0), Color(0.12, 0.12, 0.14))
	_maak_haar(p)
	_af(p)


## Een ouderwets badpak met een streep, blote benen en een badmuts.
func _start_badpak(p: Poppetje) -> void:
	_bouw_lijf(p, p.shirt, p.shirt.darkened(0.25), p.huid, p.huid)
	for h: float in [1.0, 1.2]:
		_blok(self, Vector3(0.3, 0.07, 0.4), Vector3(0.0, h, 0), Color.WHITE)
	_blok(self, Vector3(0.33, 0.12, 0.31), Vector3(-0.01, 1.78, 0), Color(1.0, 0.45, 0.6))
	_blok(self, Vector3(0.08, 0.16, 0.3), Vector3(-0.13, 1.68, 0), Color(1.0, 0.45, 0.6))
	_blok(self, Vector3(0.07, 0.07, 0.07), Vector3(-0.01, 1.87, 0), Color.WHITE)
	_af(p)


func _bouw_lijf(p: Poppetje, shirt: Color, broek: Color, scheen: Color, voet: Color) -> void:
	for kant: float in [-1.0, 1.0]:
		var been := _scharnier(self, Vector3(0, PopModel.HEUP, kant * PopModel.BEEN_Z))
		_stuk(been, PopModel.DIJ, PopModel.HEUP, broek)
		var knie := _scharnier(been, Vector3(0, PopModel.KNIE - PopModel.HEUP, 0))
		_stuk(knie, PopModel.SCHEEN, PopModel.KNIE, scheen)
		_blok(knie, Vector3(0.25, 0.09, 0.12), Vector3(0.045, 0.045 - PopModel.KNIE, 0), voet)
		_benen.append(been)
		_knieen.append(knie)
		var arm := _scharnier(self, Vector3(0, PopModel.SCHOUDER, kant * PopModel.ARM_Z))
		_stuk(arm, PopModel.MOUW, PopModel.SCHOUDER, shirt)
		_stuk(arm, PopModel.BOVENARM, PopModel.SCHOUDER, p.huid)
		var elleboog := _scharnier(arm, Vector3(0, PopModel.ELLEBOOG - PopModel.SCHOUDER, 0))
		_stuk(elleboog, PopModel.ONDERARM, PopModel.ELLEBOOG, p.huid)
		_stuk(elleboog, PopModel.HANDJE, PopModel.ELLEBOOG, p.huid)
		_armen.append(arm)
		_ellebogen.append(elleboog)
	_stuk(self, PopModel.HEUPEN, 0.0, broek, 8, 0.7)
	_stuk(self, PopModel.ROMP, 0.0, shirt, 8, 0.7)
	_stuk(self, PopModel.NEK, 0.0, p.huid)
	_stuk(self, PopModel.HOOFD, 0.0, p.huid, 8, 0.5, true)


func _af(p: Poppetje) -> void:
	_maak_extra(p)
	for kant: float in [-1.0, 1.0]:
		_blok(self, Vector3(0.02, 0.05, 0.04), Vector3(0.146 if p.extra != "masker" else 0.158, 1.63, kant * 0.07), Color(0.1, 0.1, 0.12) if p.extra != "masker" else Color.WHITE)
	_klaar()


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
	_plat = move_toward(_plat, clampf(v / 1.2, 0.15, 1.0) if pop.zwemt else 0.0, dt * 2.5)
	var hangt := pop.parachute or pop.glijdt
	for i in 2:
		var kant := 1.0 if i == 0 else -1.0
		var s := sin(pop.stap * PAS) * uitslag * kant
		var c := cos(pop.stap * PAS) * uitslag * kant
		_benen[i].rotation.z = s
		_knieen[i].rotation.z = -0.04 - maxf(0.0, c) * 1.3           # het been dat naar voren komt, buigt
		_armen[i].rotation.z = -s
		_ellebogen[i].rotation.z = 0.15 + uitslag * 1.1
		if hangt:                                  # hangen aan de touwen of de paal
			_armen[i].rotation.z = 2.6
			_ellebogen[i].rotation.z = 0.35
			_benen[i].rotation.z = 0.25 + 0.15 * kant
			_knieen[i].rotation.z = -0.5
		elif pop.in_lucht:                         # een sprong: ene knie hoog
			_benen[i].rotation.z = 0.95 if i == 0 else -0.35
			_knieen[i].rotation.z = -1.2 if i == 0 else -0.7
			_armen[i].rotation.z = -0.7 if i == 0 else 1.0
			_ellebogen[i].rotation.z = 0.9
	if pop.zit:
		position.y -= 0.36
		for i in 2:
			_benen[i].rotation.z = 1.5
			_knieen[i].rotation.z = -1.5
			_armen[i].rotation.z = 0.75
			_ellebogen[i].rotation.z = 0.5 if pop.stuurt else 1.2 + 0.25 * sin(Time.get_ticks_msec() * 0.008 + i * PI)     # happen
	if pop.ruiter or _benen[0].rotation.x != 0.0:      # wijdbeens tussen de bulten
		for i in 2:
			_benen[i].rotation.x = (0.6 if i == 0 else -0.6) if pop.ruiter else 0.0
			if pop.ruiter:
				_benen[i].rotation.z = 0.35
				_knieen[i].rotation.z = -0.6
				_armen[i].rotation.z = 0.9
				_ellebogen[i].rotation.z = 0.5
	if (pop.draagt > 0 or pop.houdt) and not pop.rolt:            # armen om de doos
		for i in 2:
			_armen[i].rotation.z = 0.75
			_ellebogen[i].rotation.z = 0.85
	if pop.skiet:                                  # door de knieën, stokken naar achteren
		var diep := 1.0 if pop.hurkt else 0.35
		position.y -= 0.22 * diep
		for i in 2:
			_benen[i].rotation.z = 0.95 * diep
			_knieen[i].rotation.z = -1.35 * diep
			_armen[i].rotation.z = 0.5 + 0.3 * diep
			_ellebogen[i].rotation.z = 1.1
	if pop.bukt:                                   # zo klein mogelijk
		position.y -= 0.42
		rotation.z = -0.3
		for i in 2:
			_benen[i].rotation.z = 1.75
			_knieen[i].rotation.z = -2.1
			_armen[i].rotation.z = 2.5
			_ellebogen[i].rotation.z = 1.7
	if pop.gooit > 0.0:
		_armen[1].rotation.z = 0.4 + 2.4 * pop.gooit
		_ellebogen[1].rotation.z = 0.2 + pop.gooit
	_boeien()
	_rol = 1.0 if pop.rolt else move_toward(_rol, 0.0, dt * 4.0)
	if _rol > 0.0:
		_rol_op()
	if pop.in_stoel:
		transform = pop.stoel * Transform3D(Basis.IDENTITY, Vector3(0, -0.81, 0))
		_ellebogen[0].rotation.z = 0.2
		_ellebogen[1].rotation.z = 0.2
		if pop.juicht:                             # handen in de lucht!
			var t := Time.get_ticks_msec() * 0.02
			for i in 2:
				_armen[i].rotation.z = 2.9 + sin(t + i * 2.0) * 0.12
	elif pop.juicht:                               # zwaaien op een wagen van de Optocht
		var t := Time.get_ticks_msec() * 0.008
		for i in 2:
			_armen[i].rotation.z = 2.7 + sin(t + i * 2.0) * 0.35
			_ellebogen[i].rotation.z = 0.2
	if pop.duikt:
		_duik()
	if pop.slaapt:
		rotation.z = PI * 0.5
	elif _plat > 0.0:
		_zwem()
	elif pop.klimt:
		_klim()


## Handen op de rug, met twee ringen en een ketting ertussen.
func _boeien() -> void:
	if pop.geboeid and _boei == null:
		_boei = Node3D.new()
		add_child(_boei)
		for kant: float in [-1.0, 1.0]:
			_blok(_boei, Vector3(0.12, 0.05, 0.11), Vector3(-0.24, 0.93, kant * 0.1), Color(0.75, 0.78, 0.84))
		_blok(_boei, Vector3(0.04, 0.03, 0.14), Vector3(-0.25, 0.93, 0), Color(0.5, 0.52, 0.58))
		_klaar()
	if _boei:
		_boei.visible = pop.geboeid
	for i in 2:
		var kant := -1.0 if i == 0 else 1.0
		_armen[i].rotation.x = kant * 0.3 if pop.geboeid else 0.0
		if pop.geboeid:
			_armen[i].rotation.z = -0.5
			_ellebogen[i].rotation.z = 0.1


## Kin op de borst, knieen opgetrokken, en dan over de kop om het midden van je lijf.
func _rol_op() -> void:
	rotation.z = -pop.rol_hoek
	var midden := 0.95 * scale.y
	var opgerold := Vector3(0, 0.5, 0) - Basis.from_euler(rotation) * Vector3(0, midden, 0)
	position += opgerold * _rol if pop.rolt else Vector3(0, (0.5 - midden) * _rol, 0)
	for i in 2:
		_benen[i].rotation.z = lerpf(_benen[i].rotation.z, 2.0, _rol)
		_knieen[i].rotation.z = lerpf(_knieen[i].rotation.z, -2.2, _rol)
		_armen[i].rotation.z = lerpf(_armen[i].rotation.z, 1.3, _rol)
		_ellebogen[i].rotation.z = lerpf(_ellebogen[i].rotation.z, 1.5, _rol)


## Van de duikplank: draaien om het midden van je lijf, opgerold of zo recht als een plank.
func _duik() -> void:
	var midden := 0.95 * scale.y
	basis = Basis(Vector3.UP, -pop.hoek) * Basis(Vector3.BACK, -pop.salto) * Basis(Vector3.UP, -pop.schroef) * Basis.from_scale(pop.vorm)
	position += Vector3(0, midden, 0) - basis.orthonormalized() * Vector3(0, midden, 0)
	for i in 2:
		_benen[i].rotation.z = 2.1 * pop.opgerold
		_knieen[i].rotation.z = -2.2 * pop.opgerold
		_armen[i].rotation.z = lerpf(3.0, 1.3, pop.opgerold)       # gestrekt: armen langs je oren
		_ellebogen[i].rotation.z = 1.5 * pop.opgerold


## Hand over hand het hek op.
func _klim() -> void:
	var t := pop.stap * 4.0
	for i in 2:
		_armen[i].rotation.z = 2.5 + sin(t + i * PI) * 0.45
		_ellebogen[i].rotation.z = 0.45 - sin(t + i * PI) * 0.4
		_benen[i].rotation.z = 0.85 + sin(t + i * PI) * 0.45
		_knieen[i].rotation.z = -1.0 - sin(t + i * PI) * 0.4


## Borst op het water, benen trappelen en de armen maken om de beurt een grote slag.
func _zwem() -> void:
	rotation.z = -1.42 * _plat
	var voor := pop.vooruit() * -0.95 * _plat
	position += Vector3(voor.x, (pop.peil - 0.22 - pop.hoogte) * _plat, voor.y)
	var t := pop.stap * 1.9 if _plat > 0.4 else Time.get_ticks_msec() * 0.003
	for i in 2:
		_benen[i].rotation.z = sin(t * 3.0 + i * PI) * 0.35
		_knieen[i].rotation.z = -0.25 - 0.25 * sin(t * 3.0 + i * PI + 1.0)
		_ellebogen[i].rotation.z = 0.35
		_armen[i].rotation.z = fposmod(t + i * PI, TAU) if _plat > 0.4 else 1.2 + sin(t + i * PI) * 0.5


## De parachute en de wieltjes worden pas gemaakt als je ze voor het eerst gebruikt.
func _toon_gadgets() -> void:
	if pop.parachute and _scherm == null:
		_scherm = _maak_scherm()
		add_child(_scherm)
	if _scherm:
		_scherm.visible = pop.parachute and op == null
	if pop.schaatsen and _wielen.is_empty():
		for been in _knieen:
			var w := Node3D.new()
			been.add_child(w)
			for x: float in [-0.06, 0.05, 0.16]:
				_blok(w, Vector3(0.08, 0.08, 0.06), Vector3(x, -0.01 - PopModel.KNIE, 0), Color(0.95, 0.3, 0.55))
			_wielen.append(w)
		_klaar()
	for w in _wielen:
		w.visible = pop.schaatsen
	if pop.skiet and _skis == null:
		_skis = Node3D.new()
		add_child(_skis)
		for z: float in [-0.13, 0.13]:
			_blok(_skis, Vector3(1.75, 0.04, 0.11), Vector3(0.1, 0.02, z), Color(0.88, 0.2, 0.18))
			_blok(_skis, Vector3(0.22, 0.04, 0.11), Vector3(1.04, 0.07, z), Color(0.95, 0.85, 0.2))
			_blok(_skis, Vector3(1.15, 0.03, 0.03), Vector3(-0.3, 0.75, z * 2.6), Color(0.25, 0.27, 0.32))
		_klaar()
	if _skis:
		_skis.visible = pop.skiet
		_skis.position.y = 0.22 * (1.0 if pop.hurkt else 0.35) if pop.skiet else 0.0      # die zakken niet mee door de knieën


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


## Op de fiets (trappen), scooter of buggy: voeten op de trappers of de vloer, handen aan het stuur.
func _zit(dt: float) -> void:
	var fiets := op_auto.soort == Auto.Soort.FIETS
	var plek := Transform3D(Basis.IDENTITY, Vector3(-0.24, 0.0, 0))
	var voet := Vector2(0.39, -0.51)               # vanaf de heup
	var hand := Vector2(0.5, -0.3)                # vanaf de schouder
	if fiets:
		plek = Transform3D(Basis(Vector3.BACK, -0.2), Vector3(-0.28, 0.14, 0))
		voet = Vector2(0.19, -0.65)
		hand = Vector2(0.39, -0.32)
	elif op_auto.soort == Auto.Soort.BUGGY:
		plek.origin = Vector3(-0.34, -0.18, 0)
		voet = Vector2(0.7, -0.05)
		hand = Vector2(0.6, -0.18)
	global_transform = op.global_transform * plek * Transform3D(Basis.from_scale(pop.vorm), Vector3.ZERO)
	_trap = wrapf(_trap + op_auto.snelheid * dt * 1.3, 0.0, TAU)
	for i in 2:
		var rond := Vector2.from_angle(-_trap + i * PI) * 0.11 if fiets else Vector2.ZERO
		_buig(_benen[i], _knieen[i], PopModel.HEUP - PopModel.KNIE, PopModel.KNIE, voet + rond, 1.0)
		_buig(_armen[i], _ellebogen[i], PopModel.SCHOUDER - PopModel.ELLEBOOG, PopModel.ELLEBOOG - PopModel.HAND, hand, -1.0)


## Zet een arm of been zo dat het uiteinde bij `doel` komt (vanaf het bovenste gewricht). kant: 1 = knie, -1 = elleboog.
static func _buig(boven: Node3D, onder: Node3D, l1: float, l2: float, doel: Vector2, kant: float) -> void:
	var d := clampf(doel.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.001)
	var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var b := acos(clampf((l2 * l2 + d * d - l1 * l1) / (2.0 * l2 * d), -1.0, 1.0))
	boven.rotation.z = atan2(doel.x, -doel.y) + a * kant
	onder.rotation.z = -(a + b) * kant


func _scharnier(ouder: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	ouder.add_child(n)
	return n


func _verfpot(ouder: Node3D, kleur: Color) -> SurfaceTool:
	if not _bouw.has(ouder):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_bouw[ouder] = st
	_bouw[ouder].set_color(kleur)
	return _bouw[ouder]


func _blok(ouder: Node3D, maat: Vector3, pos: Vector3, kleur: Color) -> void:
	PopModel.blok(_verfpot(ouder, kleur), maat, pos)


## Een lichaamsdeel uit PopModel; `gewricht` = hoogte van het scharnier waar het aan hangt.
func _stuk(ouder: Node3D, ringen: Array, gewricht: float, kleur: Color, n := 8, hoekig := 1.0, dicht := false) -> void:
	PopModel.stuk(_verfpot(ouder, kleur), ringen, Vector3(0, -gewricht, 0), n, hoekig, dicht)


## Alles wat net gemaakt is: per bewegend deel één mesh.
func _klaar() -> void:
	if _verf == null:
		_verf = StandardMaterial3D.new()
		_verf.vertex_color_use_as_albedo = true
		_verf.vertex_color_is_srgb = true
		_verf.roughness = 0.9
	for ouder: Node3D in _bouw:
		var m := MeshInstance3D.new()
		m.mesh = _bouw[ouder].commit()
		m.material_override = _verf
		ouder.add_child(m)
	_bouw.clear()
