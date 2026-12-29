class_name Politiebureaus3D
extends Node3D
## De versiering van elk politiebureau: een reuzenpet, een western-gevel, een vuurtoren... Eén mesh per bureau.
## Alles staat in eigen meters vanaf de deur: x = naar buiten, y = omhoog, z = langs de gevel.

const BLAUW := Color(0.12, 0.25, 0.75)
const DONKER := Color(0.08, 0.12, 0.35)
const GOUD := Color(0.98, 0.78, 0.2)
const WIT := Color(0.95, 0.95, 0.93)
const HOUT := Color(0.5, 0.33, 0.19)

var _st: SurfaceTool


func start(spel: Spel) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	for b in spel.bureaus.lijst:
		var g := b.gebouw
		var d := g.deur
		var houder := Node3D.new()
		houder.position = Vector3(d.pos.x, d.hoogte, d.pos.y)
		houder.rotation.y = -d.naar.angle()
		add_child(houder)
		_st = SurfaceTool.new()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var l := g.lagen[0]
		var diep := (g.pos - d.pos).length()                             # van de deur tot het midden
		var half := (l.maat.x if absf(Vector2.from_angle(l.hoek).dot(d.naar)) < 0.5 else l.maat.y) * 0.5
		var top := l.top - d.hoogte
		var bord := 3.5
		for z: float in [-1.0, 1.0]:                                     # de blauwe lampen horen er altijd bij
			_kist(Vector3(0.3, 2.3, z * 2.0), Vector3(0.35, 0.45, 0.35), BLAUW.lightened(0.25))
			_kist(Vector3(0.3, 2.62, z * 2.0), Vector3(0.45, 0.12, 0.45), DONKER)
		match b.stijl:
			Politiebureaus.Stijl.STAD:
				_ster(Vector3(-0.8, top + 2.9, 0.0), 2.2, GOUD)
				_kist(Vector3(-0.8, top + 0.5, 0.0), Vector3(0.25, 1.4, 0.25), DONKER)
				_antenne(Vector3(-diep, top, half - 1.5), 6.0)
				_antenne(Vector3(-diep, top, half - 2.6), 4.5)
				_kist(Vector3(1.2, 3.0, 0.0), Vector3(2.6, 0.22, 5.2), DONKER)            # luifel op pilaren
				for z: float in [-2.4, 2.4]:
					_kist(Vector3(2.2, 1.45, z), Vector3(0.25, 2.9, 0.25), WIT)
			Politiebureaus.Stijl.PET:
				_pet(Vector3(-diep, top - 0.9, 0.0), 3.4)
				for z: float in [-1.0, 1.0]:                                             # bloembakken
					_kist(Vector3(0.25, 0.55, z * (half - 1.3)), Vector3(0.4, 0.3, 1.8), HOUT)
					for i in 5:
						_kist(Vector3(0.25, 0.82, z * (half - 1.3) + (i - 2) * 0.35), Vector3(0.22, 0.25, 0.22), Color.from_hsv(i * 0.21, 0.7, 0.95))
			Politiebureaus.Stijl.VILLA:
				_kist(Vector3(1.4, 3.15, 0.0), Vector3(3.0, 0.4, 7.0), WIT)                 # bordes met zuilen
				for i in 4:
					_ton(Vector3(2.5, 0.0, -2.9 + i * 1.93), 0.26, 0.22, 3.0, WIT)
				_ton(Vector3(-diep, top - 0.8, 0.0), 1.7, 1.7, 1.5, WIT)                    # gouden koepel
				_ton(Vector3(-diep, top + 0.7, 0.0), 1.9, 1.3, 0.8, GOUD)
				_ton(Vector3(-diep, top + 1.5, 0.0), 1.3, 0.15, 0.8, GOUD)
				_kist(Vector3(-diep, top + 2.7, 0.0), Vector3(0.12, 1.0, 0.12), GOUD)
				for z: float in [-1.0, 1.0]:                                             # geknipte struiken
					for i in 3:
						_ton(Vector3(3.4, 0.1 + i * 0.7, z * 4.0), 0.6 - i * 0.14, 0.5 - i * 0.14, 0.62, Color(0.2, 0.5, 0.22))
				bord = 4.0
			Politiebureaus.Stijl.HAVEN:
				for i in 5:                                                              # vuurtoren op het dak
					_ton(Vector3(-diep * 0.7, top + i * 1.7, half * 0.55), 1.9 - i * 0.17, 1.75 - i * 0.17, 1.7, WIT if i % 2 else Color(0.8, 0.15, 0.13))
				_ton(Vector3(-diep * 0.7, top + 8.5, half * 0.55), 0.85, 0.85, 1.2, BLAUW.lightened(0.35))
				_ton(Vector3(-diep * 0.7, top + 9.7, half * 0.55), 1.2, 0.1, 0.9, DONKER)
				_kist(Vector3(-diep * 0.8, top + 1.2, -half * 0.45), Vector3(2.5, 2.4, 6.0), Color(0.85, 0.5, 0.15))
				_kist(Vector3(-diep * 0.8, top + 3.6, -half * 0.45), Vector3(2.5, 2.4, 6.0), BLAUW)
				_kist(Vector3(0.5, 1.4, -4.4), Vector3(0.25, 2.4, 0.25), DONKER)            # een groot anker
				_kist(Vector3(0.5, 2.3, -4.4), Vector3(0.25, 0.22, 1.3), DONKER)
				_kist(Vector3(0.5, 0.3, -4.4), Vector3(0.25, 0.3, 2.0), DONKER)
				for z: float in [-5.4, -3.4]:
					_kist(Vector3(0.5, 0.65, z), Vector3(0.25, 0.7, 0.3), DONKER)
				bord = 5.0
			Politiebureaus.Stijl.WESTERN:
				_kist(Vector3(0.35, top * 0.5 + 1.2, 0.0), Vector3(0.3, top - 3.6, half * 2.0), HOUT)      # hoge voorgevel
				_kist(Vector3(0.35, top + 0.0, 0.0), Vector3(0.3, 1.9, half * 1.1), HOUT.darkened(0.1))
				_ster(Vector3(0.6, top - 0.6, 0.0), 1.3, GOUD)
				_kist(Vector3(1.4, 2.95, 0.0), Vector3(2.4, 0.18, half * 2.0), HOUT.darkened(0.25))        # veranda
				for i in 4:
					_kist(Vector3(2.4, 1.45, lerpf(-half + 0.3, half - 0.3, i / 3.0)), Vector3(0.2, 2.9, 0.2), HOUT.darkened(0.25))
				_ton(Vector3(1.2, -0.8, half - 1.2), 0.5, 0.5, 1.9, HOUT)                      # regenton
				_kist(Vector3(1.3, 0.0, -half + 1.4), Vector3(1.0, 1.8, 1.4), Color(0.9, 0.76, 0.35))      # hooibaal
				bord = 3.9
			Politiebureaus.Stijl.STRAND:
				for i in 4:                                                              # surfplanken tegen de gevel
					var z := (-half + 0.5 + i * 0.6) if i < 2 else (half - 0.5 - (i - 2) * 0.6)
					_kist(Vector3(0.4, 1.3, z), Vector3(0.12, 2.6, 0.5), [Color(0.95, 0.35, 0.3), Color(1.0, 0.85, 0.25), Color(0.3, 0.8, 0.5), Color(0.9, 0.45, 0.8)][i])
				_kist(Vector3(-diep, top + 1.3, 0.0), Vector3(0.14, 2.8, 0.14), WIT)           # reuzenparasol
				for i in 8:
					_partje(Vector3(-diep, top + 2.2, 0.0), 3.2, i, WIT if i % 2 else BLAUW)
				bord = 3.0
			Politiebureaus.Stijl.SNEEUW:
				for i in 3:                                                              # een iglo-gang voor de deur
					_boog(0.1 + i * 0.85, 0.82, 1.75, WIT if i % 2 == 0 else Color(0.75, 0.88, 0.97))
				var y := top - 0.4                                                       # sneeuwpop met pet
				_ton(Vector3(-diep, y, 0.0), 1.0, 1.25, 0.9, WIT)
				_ton(Vector3(-diep, y + 0.9, 0.0), 1.25, 0.8, 0.8, WIT)
				_ton(Vector3(-diep, y + 1.7, 0.0), 0.75, 0.75, 1.1, WIT)
				_kist(Vector3(-diep + 1.0, y + 2.2, 0.0), Vector3(0.8, 0.16, 0.16), Color(0.95, 0.5, 0.1))
				for z: float in [-0.28, 0.28]:
					_kist(Vector3(-diep + 0.72, y + 2.5, z), Vector3(0.1, 0.16, 0.16), Color(0.1, 0.1, 0.1))
				_pet(Vector3(-diep, y + 2.75, 0.0), 1.0)
			Politiebureaus.Stijl.WOESTIJN:
				var rand := roundi(half / 0.7)
				for i in rand:                                                           # kantelen
					_kist(Vector3(-0.3, top + 0.35, lerpf(-half + 0.4, half - 0.4, i / float(rand - 1))), Vector3(0.6, 0.7, 0.75), Color(0.94, 0.78, 0.54))
				for z: float in [-1.0, 1.0]:                                             # torentjes met een ui erop
					var m := Vector3(-0.2, 0.0, z * (half + 0.2))
					_ton(m, 1.0, 0.85, top + 1.6, Color(0.92, 0.75, 0.5))
					_ton(m + Vector3(0, top + 1.6, 0), 0.85, 1.15, 0.6, BLAUW)
					_ton(m + Vector3(0, top + 2.2, 0), 1.15, 0.1, 1.5, BLAUW)
					_kist(m + Vector3(0, top + 4.0, 0), Vector3(0.1, 0.8, 0.1), GOUD)
				_kist(Vector3(1.6, 1.0, half - 1.0), Vector3(0.5, 2.0, 0.5), Color(0.25, 0.55, 0.28))        # cactus met pet
				_kist(Vector3(1.6, 1.1, half - 1.55), Vector3(0.3, 0.3, 0.7), Color(0.25, 0.55, 0.28))
				_kist(Vector3(1.6, 1.5, half - 1.8), Vector3(0.3, 0.8, 0.3), Color(0.25, 0.55, 0.28))
				_pet(Vector3(1.6, 1.98, half - 1.0), 0.4)
		_st.set_material(mat)
		var mi := MeshInstance3D.new()
		mi.mesh = _st.commit()
		mi.visibility_range_end = 230.0
		houder.add_child(mi)
		var naam := Label3D.new()
		naam.text = "POLITIE %s" % b.plaats.to_upper()
		naam.font_size = 80
		naam.outline_size = 22
		naam.pixel_size = 0.0075
		naam.double_sided = false
		naam.outline_modulate = DONKER
		naam.position = Vector3(3.1 if b.stijl in [Politiebureaus.Stijl.VILLA, Politiebureaus.Stijl.WESTERN, Politiebureaus.Stijl.SNEEUW, Politiebureaus.Stijl.STAD] else 0.7, bord, 0.0)
		naam.rotation.y = PI * 0.5
		naam.visibility_range_end = 120.0
		houder.add_child(naam)
	_st = null


func _kist(m: Vector3, maat: Vector3, kleur: Color) -> void:
	var h := maat * 0.5
	Autos3D._kist(_st, m.y - h.y, m.y + h.y, Vector4(m.x - h.x, m.x + h.x, m.x - h.x, m.x + h.x), h.z, h.z, kleur, kleur.lightened(0.1), m.z)


## Een ronde ton die naar boven smaller of breder wordt; m = midden van de onderkant.
func _ton(m: Vector3, onder: float, boven: float, hoog: float, kleur: Color) -> void:
	var binnen := m + Vector3(0, hoog * 0.5, 0)
	var dak: Array[Vector3] = []
	for i in 10:
		var a := Vector3(cos(i * TAU / 10.0), 0.0, sin(i * TAU / 10.0))
		var b := Vector3(cos((i + 1) * TAU / 10.0), 0.0, sin((i + 1) * TAU / 10.0))
		var op := Vector3(0, hoog, 0)
		Autos3D._vlak(_st, [m + a * onder, m + b * onder, m + b * boven + op, m + a * boven + op], binnen, kleur)
		dak.append(m + a * boven + op)
	Autos3D._vlak(_st, dak, binnen, kleur.lightened(0.08))


## Een politiepet; `r` = straal van het hoofd eronder. De klep wijst naar de straat.
func _pet(m: Vector3, r: float) -> void:
	_ton(m, r, r, r * 0.42, DONKER)
	_ton(m + Vector3(0, r * 0.42, 0), r, r * 1.35, r * 0.4, BLAUW)
	_ton(m + Vector3(0, r * 0.82, 0), r * 1.35, r * 1.0, r * 0.18, BLAUW)
	_kist(m + Vector3(r * 1.15, r * 0.1, 0.0), Vector3(r * 0.9, r * 0.1, r * 1.5), Color(0.06, 0.06, 0.08))
	_ster(m + Vector3(r * 1.22, r * 0.55, 0.0), r * 0.32, GOUD)


## Een vijfpuntige ster die naar de straat kijkt (ook van achteren te zien).
func _ster(m: Vector3, r: float, kleur: Color) -> void:
	for zij: float in [-1.0, 1.0]:
		for i in 10:
			var p: Array[Vector3] = [m + Vector3(zij * r * 0.14, 0, 0)]
			for k in 2:
				var h := PI * 0.5 + (i + k) * TAU / 10.0
				var ver := r if (i + k) % 2 == 0 else r * 0.42
				p.append(m + Vector3(0.0, sin(h) * ver, cos(h) * ver))
			Autos3D._vlak(_st, p, m - Vector3(zij, 0, 0), kleur if i % 2 == 0 else kleur.darkened(0.15))


func _antenne(m: Vector3, hoog: float) -> void:
	_kist(m + Vector3(0, hoog * 0.5, 0), Vector3(0.12, hoog, 0.12), Color(0.6, 0.6, 0.63))
	for i in 3:
		_kist(m + Vector3(0, hoog * (0.6 + i * 0.16), 0), Vector3(0.06, 0.06, 1.3 - i * 0.3), Color(0.6, 0.6, 0.63))
	_kist(m + Vector3(0, hoog, 0), Vector3(0.25, 0.25, 0.25), Color(0.95, 0.15, 0.1))


## Een taartpunt van een parasol.
func _partje(m: Vector3, r: float, i: int, kleur: Color) -> void:
	var a := Vector3(cos(i * TAU / 8.0), 0.0, sin(i * TAU / 8.0)) * r
	var b := Vector3(cos((i + 1) * TAU / 8.0), 0.0, sin((i + 1) * TAU / 8.0)) * r
	Autos3D._vlak(_st, [m + a, m + b, m + Vector3(0, 0.9, 0)], m - Vector3(0, 1, 0), kleur)
	Autos3D._vlak(_st, [m + a, m + b, m + Vector3(0, 0.9, 0)], m + Vector3(0, 5, 0), kleur.darkened(0.3))


## Een halve ring van sneeuwblokken om de deur heen, vanaf x, zo dik en met deze straal.
func _boog(x: float, dik: float, r: float, kleur: Color) -> void:
	var buiten := r + 0.45
	for i in 8:
		var h := [i * PI / 8.0, (i + 1) * PI / 8.0]
		var p := []
		for ver: float in [r, buiten]:
			for k: float in h:
				p.append(Vector3(0.0, sin(k) * ver * 1.35, cos(k) * ver))
		var kl := kleur if i % 2 == 0 else kleur.darkened(0.06)
		var voor := Vector3(x + dik, 0, 0)
		var achter := Vector3(x, 0, 0)
		var m: Vector3 = (p[0] + p[1] + p[2] + p[3]) * 0.25 + Vector3(x + dik * 0.5, 0, 0)
		Autos3D._vlak(_st, [p[0] + voor, p[1] + voor, p[3] + voor, p[2] + voor], m, kl)
		Autos3D._vlak(_st, [p[2] + voor, p[3] + voor, p[3] + achter, p[2] + achter], m, kl)
		Autos3D._vlak(_st, [p[0] + voor, p[1] + voor, p[1] + achter, p[0] + achter], m, kl.darkened(0.12))
