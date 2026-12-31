class_name Binnen3D
extends Node3D
## De kamer van Binnen in 3D: vloer, muren en meubels zijn samen een mesh. De muren hebben alleen een binnenkant,
## dus de camera mag achter een muur staan en kijkt er gewoon doorheen.

const ACHTER := 4.0                 ## camera achter en boven de speler (m)
const BOVEN := 2.7

var spel: Spel
var _camera := Camera3D.new()
var _zon := DirectionalLight3D.new()
var _spullen: Node3D                ## alles van deze kamer; bij een andere kamer gaat het weg
var _rots: MeshInstance3D          ## de rollende rots in de piramide
var _hand: MeshInstance3D          ## het meubel dat je draagt (Meubels)
var _poorten: Array[Node3D] = []
var _muren: Array[Binnen.Ding] = []  ## tussenmuren: daar blijft de camera voor
var _dicht := 1.0                   ## zo ver staat de camera (1 = gewoon, 0 = bij je hoofd)
var _roepen: Array[Label3D] = []
var _dieren: Array = []              ## per dier: [Dier, model, Label3D]
var _materiaal := StandardMaterial3D.new()
var _bouwer := Autos3D.new()        ## maakt de modellen in de showroom
var _cam_hoek := 0.0
var kijken: Kijken
var _gedraaid := 0.0                ## tot hier is kijken.totaal al verwerkt


func start(s: Spel) -> void:
	spel = s
	_bouwer.start(s)
	_materiaal.vertex_color_use_as_albedo = true
	_materiaal.vertex_color_is_srgb = true
	_materiaal.roughness = 0.9
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.97, 0.92)
	env.ambient_light_energy = 0.55
	_camera.environment = env
	_camera.fov = 70.0
	_camera.near = 0.1
	_camera.far = 80.0
	add_child(_camera)
	_zon.rotation_degrees = Vector3(-62, -28, 0)
	_zon.light_energy = 0.55
	add_child(_zon)
	spel.binnen.veranderd.connect(_bouw)
	zet_actief(false)


func _exit_tree() -> void:
	_bouwer.free()


func zet_actief(aan: bool) -> void:
	visible = aan
	process_mode = Node.PROCESS_MODE_INHERIT if aan else Node.PROCESS_MODE_DISABLED
	if aan:
		_bouw()
		_camera.current = true
		_cam_hoek = spel.binnen.loper.hoek + spel.kijk
		_gedraaid = kijken.totaal
		_process(1.0)
	else:
		_camera.current = false
		_ruim_op()


func _ruim_op() -> void:
	if _spullen:
		_spullen.queue_free()
		_spullen = null
	_roepen.clear()
	_dieren.clear()
	_poorten.clear()
	_muren.clear()
	_hand = null
	_rots = null


func _bouw() -> void:
	_ruim_op()
	if not visible or spel.binnen.kamer == null:
		return
	var k := spel.binnen.kamer
	_zon.light_energy = 0.16 if k.donker else 0.55
	_camera.environment.ambient_light_color = Color(0.5, 0.58, 0.9) if k.donker else Color(1.0, 0.97, 0.92)
	_camera.environment.ambient_light_energy = 0.4 if k.donker else 0.55
	if k.fakkels:
		_zon.light_energy = 0.22
		_camera.environment.ambient_light_color = Color(1.0, 0.78, 0.5)
		_camera.environment.ambient_light_energy = 0.5
	_spullen = Node3D.new()
	add_child(_spullen)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_vloer_en_muren(st, k)
	for d in k.dingen:
		_ding(st, d)
		if d.muur:
			_muren.append(d)
	for p in k.punten:
		if p.actie.begins_with("meubel"):
			continue
		_ring(st, p.pos, Color(1.0, 0.82, 0.15) if p.actie in ["winkel", "zuster"] else k.vloer.lerp(Color(1.0, 0.82, 0.15), 0.45))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _materiaal
	_spullen.add_child(mi)
	for p in k.poorten:
		_poort(p)
	if k.bol.z > 0.0:
		_rots = MeshInstance3D.new()
		var bol := SphereMesh.new()
		bol.radius = k.bol.z
		bol.height = k.bol.z * 2.0
		bol.radial_segments = 11
		bol.rings = 7
		_rots.mesh = bol
		var steen := StandardMaterial3D.new()
		steen.albedo_color = Color(0.5, 0.42, 0.32)
		steen.roughness = 1.0
		_rots.material_override = steen
		var vlek := MeshInstance3D.new()            # zo zie je hem rollen
		vlek.mesh = Kermis3D.blokken(range(9).map(func(i): return [Vector3(sin(i * 2.4) * 0.7, cos(i * 2.4), cos(i * 1.3) * 0.7).normalized() * k.bol.z * 0.96, Vector3.ONE * 0.6, Color(0.36, 0.3, 0.23), Vector3(i, i * 2.0, 0)]))
		vlek.material_override = Kermis3D.verf()
		_rots.add_child(vlek)
		_spullen.add_child(_rots)
	for a in k.autos:
		var n := _bouwer._maak(a)
		n.position = Vector3(a.pos.x, a.hoogte, a.pos.y)
		n.rotation.y = -a.hoek
		_spullen.add_child(n)
	for m in k.mensen:
		_mens(m)
	for d in k.dieren:
		var model := Dieren3D.los(d.soort)
		_spullen.add_child(model)
		var roep := _label("", 0.2, Color.WHITE)
		roep.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		roep.no_depth_test = true
		_spullen.add_child(roep)
		_dieren.append([d, model, roep])
	var ik := Poppetje3D.new()
	_spullen.add_child(ik)
	ik.start(spel.binnen.loper)
	for b in k.borden:
		var l := _label(b.tekst, b.groot, b.kleur)
		l.double_sided = false
		var uit := Vector2.from_angle(b.hoek)
		l.position = Vector3(b.pos.x + uit.x * 0.04, b.hoogte, b.pos.y + uit.y * 0.04)
		l.rotation.y = PI * 0.5 - b.hoek
		_spullen.add_child(l)
	for f: Array in k.fotos:
		_foto(f)
	if not k.uitgang:
		return
	var uitgang := _label(k.uit_bord.to_upper(), 0.3, Color(0.4, 1.0, 0.5))
	uitgang.double_sided = false
	uitgang.position = Vector3(0, 2.5, k.maat.y * 0.5 - 0.05)
	uitgang.rotation.y = PI
	_spullen.add_child(uitgang)


## Een ingelijste foto van de achtbaan.
func _foto(f: Array) -> void:
	var bij := _spullen
	var lijst := MeshInstance3D.new()
	lijst.mesh = Kermis3D.blokken([[Vector3.ZERO, Vector3(0.92, 0.72, 0.05), Achtbaan.GEEL.darkened(0.15)]])
	lijst.material_override = _materiaal
	lijst.position = Vector3(f[1].x, f[2], f[1].y + 0.03)
	bij.add_child(lijst)
	var plaatje := await AchtbaanFoto.maak(self, f[0])
	if plaatje == null or not is_instance_valid(bij) or bij != _spullen:
		return
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.mesh.size = Vector2(0.8, 0.6)
	q.material_override = AchtbaanFoto.materiaal(plaatje)
	q.position = lijst.position + Vector3(0, 0, 0.03)
	bij.add_child(q)


func _label(tekst: String, groot: float, kleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 64
	l.outline_size = 10
	l.pixel_size = groot / 64.0
	l.modulate = kleur
	l.outline_modulate = Color(0.08, 0.08, 0.12)
	return l


func _mens(m: Binnen.Mens) -> void:
	var p := Poppetje3D.new()
	_spullen.add_child(p)
	p.start(m.pop)
	if m.ligt:                                     # op zijn rug: zijn voeten wijzen naar voren
		p.set_process(false)
		var voor := m.pop.vooruit()
		p.position = Vector3(m.pop.pos.x + voor.x * 0.85, m.pop.hoogte, m.pop.pos.y + voor.y * 0.85)
		p.basis = Basis(Vector3.UP, -m.pop.hoek) * Basis(Vector3.BACK, PI * 0.5)
	var l := _label("", 0.17, Color.WHITE)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.width = 900.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector3(m.pop.pos.x, m.pop.hoogte + (0.9 if m.ligt else 2.25), m.pop.pos.y)
	_spullen.add_child(l)
	_roepen.append(l)


## Een rolpoort van gele latten: hij hangt aan de bovenkant, dus platter maken = oprollen.
func _poort(p: Binnen.Poort) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var d := Binnen.Ding.new()
		d.maat = Vector2(0.08, Binnen.POORT_BREED)
		d.top = -i * Binnen.POORT_HOOG / 8.0
		d.bodem = d.top - Binnen.POORT_HOOG / 8.0
		d.kleur = Shitea.GEEL if i % 2 else Shitea.BLAUW
		_ding(st, d)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _materiaal
	mi.position = Vector3(p.pos.x, Binnen.POORT_HOOG, p.pos.y)
	mi.rotation.y = -p.naar.angle()
	_spullen.add_child(mi)
	_poorten.append(mi)


## Hoe ver kan de camera naar achteren zonder door een tussenmuur of poort te gaan? (0..1)
func _vrij(van: Vector2, weg: Vector2) -> float:
	if _muren.is_empty():
		return 1.0
	for i in range(1, 21):
		var q := van + weg * (i / 20.0)
		for d in _muren:
			var r := (q - d.pos).abs() - d.maat * 0.5
			if r.x < 0.2 and r.y < 0.2:
				return maxf(0.0, (i - 1.5) / 20.0)
		for p in spel.binnen.kamer.poorten:
			var r := q - p.pos
			if (van - p.pos).dot(p.naar) < 0.0 and absf(r.dot(p.naar)) < 0.25 and absf(r.dot(p.naar.orthogonal())) < 1.3:
				return maxf(0.0, (i - 1.5) / 20.0)
	return 1.0


## Het meubel in je handen zweeft op de plek waar het komt te staan.
func _toon_hand() -> void:
	var hand := spel.meubels.hand()
	if hand.is_empty():
		return
	if _hand == null:                              # bij elke _bouw() weer weg
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for d in hand[0]:
			_ding(st, d)
		_hand = MeshInstance3D.new()
		_hand.mesh = st.commit()
		_hand.material_override = _materiaal
		_spullen.add_child(_hand)
	var q: Vector3 = hand[1]
	_hand.position = Vector3(q.x, hand[2], q.y)
	_hand.rotation.y = -q.z


func _process(dt: float) -> void:
	if spel == null or spel.binnen.kamer == null:
		return
	var k := spel.binnen.kamer
	for i in _roepen.size():
		if _roepen[i].text != k.mensen[i].roep:
			_roepen[i].text = k.mensen[i].roep
		if k.mensen[i] in [spel.inbraak.bewoner, spel.piramide.mummie]:           # die kan achter je aan lopen
			var m := k.mensen[i]
			_roepen[i].position = Vector3(m.pop.pos.x, m.pop.hoogte + (0.9 if m.ligt else 2.25), m.pop.pos.y)
	for q: Array in _dieren:
		var d: Dieren.Dier = q[0]
		Dieren3D.zet(q[1].multimesh, 0, d)
		q[2].text = d.roep
		q[2].modulate = Color(1.0, 0.35, 0.45) if d.roep == "♥" else Color.WHITE
		q[2].position = Vector3(d.pos.x, d.hoogte + 0.95 * d.maat + 0.15, d.pos.y)
	var s := spel.binnen.loper
	_toon_hand()
	if _rots:
		_rots.position = Vector3(k.bol.x, k.bol.z, k.bol.y)
		_rots.rotation.x = k.bol.y / k.bol.z
	_cam_hoek = lerp_angle(_cam_hoek + kijken.totaal - _gedraaid, s.hoek + spel.kijk, minf(1.0, dt * 4.0))
	_gedraaid = kijken.totaal
	var plek := kijken.plaats(ACHTER, BOVEN - 1.3)
	var weg := Vector2.from_angle(_cam_hoek) * -plek.x
	for i in _poorten.size():
		_poorten[i].scale.y = maxf(0.03, 1.0 - k.poorten[i].open)
	_dicht = minf(_vrij(s.pos, weg), _dicht + dt * 2.0)
	weg *= _dicht
	_camera.position = Vector3(s.pos.x + weg.x, 1.3 + plek.y * lerpf(0.45, 1.0, _dicht), s.pos.y + weg.y)
	_camera.look_at(Vector3(s.pos.x, 1.3 + plek.z, s.pos.y))


# ---------------------------------------------------------------- de mesh

func _vloer_en_muren(st: SurfaceTool, k: Binnen.Kamer) -> void:
	var h := k.maat * 0.5
	var y := 0.0
	for i in ceili(k.maat.x):
		for j in ceili(k.maat.y):
			var a := Vector2(-h.x + i, -h.y + j)
			var b := (a + Vector2.ONE).min(h)
			_vlak(st, Vector3(a.x, y, a.y), Vector3(b.x, y, a.y), Vector3(b.x, y, b.y), Vector3(a.x, y, b.y), Vector3.UP, k.vloer.darkened(0.07 * ((i + j) % 2)))
	if k.plafond:                                                 # alleen van onderen te zien
		for i in ceili(k.maat.x / 2.0):
			for j in ceili(k.maat.y / 2.0):
				var a := Vector2(-h.x + i * 2.0, -h.y + j * 2.0)
				var b := (a + Vector2(2, 2)).min(h)
				var top := Binnen.HOOG
				_vlak(st, Vector3(a.x, top, a.y), Vector3(b.x, top, a.y), Vector3(b.x, top, b.y), Vector3(a.x, top, b.y), Vector3.DOWN, Color(1, 1, 0.97) if i % 3 == 1 and j % 2 else Color(0.8, 0.81, 0.83).darkened(0.05 * ((i + j) % 2)))
	var raam := Color(0.62, 0.82, 0.95).lerp(Color(0.05, 0.08, 0.2), spel.klimaat.nacht())
	for zijde in 4:
		var naar := Vector2.from_angle(zijde * PI * 0.5)          # van binnen naar deze muur
		var diep := h.x if zijde % 2 == 0 else h.y
		var half := h.y if zijde % 2 == 0 else h.x
		_muurvlak(st, naar, diep, -half, half, 0.0, Binnen.HOOG, k.muur)
		_muurvlak(st, naar, diep - 0.02, -half, half, 0.0, 0.16, k.muur.darkened(0.45))
		if zijde == 1 and k.uitgang:                                            # de deur
			_muurvlak(st, naar, diep - 0.03, -Binnen.DEUR * 0.5 - 0.12, Binnen.DEUR * 0.5 + 0.12, 0.0, 2.32, Color(0.92, 0.92, 0.9))
			_muurvlak(st, naar, diep - 0.05, -Binnen.DEUR * 0.5, Binnen.DEUR * 0.5, 0.0, 2.2, Color(0.42, 0.26, 0.16))
		if zijde != 3 and not k.fakkels:                                            # ramen links, rechts en naast de deur
			for kant: float in [-1.0, 1.0]:
				_muurvlak(st, naar, diep - 0.03, kant * half * 0.58 - 0.9, kant * half * 0.58 + 0.9, 0.95, 2.25, Color(0.95, 0.95, 0.93))
				_muurvlak(st, naar, diep - 0.05, kant * half * 0.58 - 0.8, kant * half * 0.58 + 0.8, 1.05, 2.15, raam)
	if k.uitgang:
		_vlak(st, Vector3(-0.8, 0.02, h.y - 1.0), Vector3(0.8, 0.02, h.y - 1.0), Vector3(0.8, 0.02, h.y - 0.1), Vector3(-0.8, 0.02, h.y - 0.1), Vector3.UP, Color(0.5, 0.22, 0.14))


## Een rechthoek op een muur, van a tot b meter langs de muur en van laag tot hoog.
func _muurvlak(st: SurfaceTool, naar: Vector2, diep: float, a: float, b: float, laag: float, hoog: float, kleur: Color) -> void:
	var p := naar * diep
	var l := naar.orthogonal()
	var q := p + l * a
	var r := p + l * b
	_vlak(st, Vector3(q.x, laag, q.y), Vector3(r.x, laag, r.y), Vector3(r.x, hoog, r.y), Vector3(q.x, hoog, q.y), Vector3(-naar.x, 0, -naar.y), kleur)


## Op de vloer: hier kun je iets doen.
func _ring(st: SurfaceTool, m: Vector2, kleur: Color) -> void:
	for i in 20:
		var a := Vector2.from_angle(i * TAU / 20.0)
		var b := Vector2.from_angle((i + 1) * TAU / 20.0)
		var p: Array[Vector3] = []
		for q: Vector2 in [m + a * 0.38, m + a * 0.46, m + b * 0.46, m + b * 0.38]:
			p.append(Vector3(q.x, 0.045, q.y))
		_vlak(st, p[0], p[1], p[2], p[3], Vector3.UP, kleur)


static func _ding(st: SurfaceTool, d: Binnen.Ding) -> void:
	var n := 12 if d.rond else 4
	var rand: Array[Vector2] = []
	for i in n:
		var p: Vector2 = Vector2.from_angle(i * TAU / n) * d.maat.x * 0.5 if d.rond else d.maat * 0.5 * [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][i]
		rand.append(d.pos + p.rotated(d.hoek))
	for i in n:
		var a := rand[i]
		var b := rand[(i + 1) % n]
		var uit := (b - a).orthogonal().normalized()
		if uit.dot((a + b) * 0.5 - d.pos) < 0.0:
			uit = -uit
		_vlak(st, Vector3(a.x, d.bodem, a.y), Vector3(b.x, d.bodem, b.y), Vector3(b.x, d.top, b.y), Vector3(a.x, d.top, a.y), Vector3(uit.x, 0, uit.y), d.kleur)
		if d.rond:
			_drie(st, Vector3(d.pos.x, d.top, d.pos.y), Vector3(a.x, d.top, a.y), Vector3(b.x, d.top, b.y), Vector3.UP, d.kleur)
	if not d.rond:
		_vlak(st, Vector3(rand[0].x, d.top, rand[0].y), Vector3(rand[1].x, d.top, rand[1].y), Vector3(rand[2].x, d.top, rand[2].y), Vector3(rand[3].x, d.top, rand[3].y), Vector3.UP, d.kleur)


static func _vlak(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, kleur: Color) -> void:
	_drie(st, a, b, c, n, kleur)
	_drie(st, a, c, d, n, kleur)


## De voorkant (met de klok mee) komt altijd aan de kant van n.
static func _drie(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, kleur: Color) -> void:
	st.set_color(kleur)
	st.set_normal(n)
	for p: Vector3 in ([a, b, c] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b]):
		st.add_vertex(p)
