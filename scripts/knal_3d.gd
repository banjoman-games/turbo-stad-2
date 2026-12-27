class_name Knal3D
extends Node3D
## Een ontploffing: een vuurbal, rondvliegende brokjes en een dikke rookwolk. Luistert naar Spel.ontploft.

var _vuur: CPUParticles3D
var _brokjes: CPUParticles3D
var _rook: CPUParticles3D


func start(spel: Spel) -> void:
	var kleur := StandardMaterial3D.new()
	kleur.vertex_color_use_as_albedo = true
	kleur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var blok := BoxMesh.new()
	blok.size = Vector3.ONE
	blok.material = kleur
	_vuur = _wolk(blok, 34, 0.7, 180.0, Vector2(3.0, 9.0), Vector2(0.8, 2.2), Hulp3D.vuur_verloop())
	_vuur.gravity = Vector3(0, 3.0, 0)
	var zwart := Gradient.new()
	zwart.set_color(0, Color(1.0, 0.5, 0.1))
	zwart.set_color(1, Color(0.08, 0.08, 0.09))
	_brokjes = _wolk(blok, 22, 1.5, 65.0, Vector2(7.0, 14.0), Vector2(0.12, 0.4), zwart)
	_brokjes.gravity = Vector3(0, -13.0, 0)
	var bron := Rook3D.new()                       # hetzelfde materiaal als de rook uit de motorkap
	bron.start(spel)
	var pluim := bron.mesh.duplicate() as QuadMesh
	pluim.size = Vector2(4.0, 4.0)                 # deze wolkjes draaien naar de camera en luisteren niet naar scale_amount
	_rook = _wolk(pluim, 18, 2.8, 60.0, Vector2(1.5, 4.0), Vector2.ONE, Rook3D.maak_verloop())
	_rook.gravity = Vector3(0, 1.0, 0)
	bron.free()
	spel.ontploft.connect(func(p: Vector2, hoogte: float):
		if not is_visible_in_tree():
			return
		position = Vector3(p.x, hoogte + 0.9, p.y)
		for w: CPUParticles3D in [_vuur, _brokjes, _rook]:
			w.restart()
			w.emitting = true)


func _wolk(m: Mesh, aantal: int, duur: float, spreiding: float, hard: Vector2, groot: Vector2, verloop: Gradient) -> CPUParticles3D:
	var w := CPUParticles3D.new()
	w.mesh = m
	w.amount = aantal
	w.lifetime = duur
	w.one_shot = true
	w.explosiveness = 0.95
	w.local_coords = false
	w.direction = Vector3.UP
	w.spread = spreiding
	w.initial_velocity_min = hard.x
	w.initial_velocity_max = hard.y
	w.scale_amount_min = groot.x
	w.scale_amount_max = groot.y
	w.color_ramp = verloop
	w.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	w.emission_sphere_radius = 0.8
	w.emitting = false
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)
	return w
