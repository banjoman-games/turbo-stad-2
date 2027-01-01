class_name Lichten2D
extends Node2D
## Het donker en de lampen in 2D. Een CanvasModulate maakt alles donkerder; de lampen worden daar
## optellend overheen getekend (en evenveel feller gemaakt, anders worden ze zelf ook donker).

const PX := Wereld2D.PX
const NACHT_KLEUR := Color(0.27, 0.31, 0.52)
const SCHEMER_KLEUR := Color(1.0, 0.82, 0.68)

var spel: Spel
var _donker := CanvasModulate.new()
var _vlekken: MultiMeshInstance2D
var _bundels: MultiMeshInstance2D


func start(s: Spel) -> void:
	spel = s
	add_child(_donker)
	var optellen := CanvasItemMaterial.new()
	optellen.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var palen := spel.lantaarns.palen
	_vlekken = _multi(Vector2(17, 17), Vector2.ZERO, palen.size(), Lichten3D.vlek_textuur(), optellen)
	for i in palen.size():
		_vlekken.multimesh.set_instance_transform_2d(i, Transform2D(0.0, (palen[i].pos + Vector2.from_angle(palen[i].hoek) * 2.0) * PX))
	_bundels = _multi(Vector2(16, 9), Vector2(8, 0), Lichten3D.MAX_BUNDELS, Lichten3D.bundel_textuur(), optellen)


func _process(_dt: float) -> void:
	if spel == null:
		return
	var n := spel.klimaat.nacht()
	var kleur := donkerte(spel.klimaat)
	_donker.color = kleur
	_vlekken.visible = n > 0.02
	_bundels.visible = n > 0.02
	if n <= 0.02:
		return
	_vlekken.modulate = _feller(Lichten3D.WARM * (0.42 * n), kleur)
	_bundels.modulate = _feller(Color(1.0, 0.95, 0.8) * (0.5 * n), kleur)
	var k := 0
	for a in Lichten3D.rijdende_autos(spel):
		if k < Lichten3D.MAX_BUNDELS:
			_bundels.multimesh.set_instance_transform_2d(k, Transform2D(a.hoek, Vector2(0.7, 0.5) if a.tweewieler else Vector2.ONE, 0.0, (a.pos + a.vooruit() * (a.lengte * 0.5 - 0.3)) * PX))
			k += 1
	_bundels.multimesh.visible_instance_count = k


## Hiermee wordt alles in 2D vermenigvuldigd.
static func donkerte(k: Klimaat) -> Color:
	var n := k.nacht()
	var kleur := Color.WHITE.lerp(SCHEMER_KLEUR, k.schemer() * 0.8).lerp(NACHT_KLEUR, n)
	kleur *= lerpf(1.0, 0.82, k.bewolking * (1.0 - n))
	kleur.a = 1.0
	return kleur


static func _feller(c: Color, donker: Color) -> Color:
	return Color(c.r / donker.r, c.g / donker.g, c.b / donker.b, 1.0)


func _multi(maat: Vector2, midden: Vector2, aantal: int, textuur: Texture2D, mat: Material) -> MultiMeshInstance2D:
	var q := QuadMesh.new()
	q.size = maat * PX
	q.center_offset = Vector3(midden.x, midden.y, 0) * PX
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.mesh = q
	mm.instance_count = aantal
	var mi := MultiMeshInstance2D.new()
	mi.multimesh = mm
	mi.texture = textuur
	mi.material = mat
	add_child(mi)
	return mi
