class_name Rook3D
extends CPUParticles3D
## Rook uit de motorkap van de auto van de speler, als die flink beschadigd is.

var spel: Spel


func start(s: Spel) -> void:
	spel = s
	emitting = false
	amount = 14
	lifetime = 1.6
	local_coords = false
	direction = Vector3.UP
	spread = 18.0
	gravity = Vector3(0, 1.2, 0)
	initial_velocity_min = 1.0
	initial_velocity_max = 2.0
	scale_amount_min = 0.5
	scale_amount_max = 1.1
	color_ramp = maak_verloop()
	var vlak := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = maak_wolk()
	vlak.material = m
	mesh = vlak


static func maak_verloop() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(0.25, 0.25, 0.27, 0.75))
	g.set_color(1, Color(0.55, 0.55, 0.57, 0.0))
	return g


## Een zacht rond vlekje.
static func maak_wolk() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.gradient = Gradient.new()
	t.gradient.set_color(0, Color.WHITE)
	t.gradient.set_color(1, Color(1, 1, 1, 0))
	return t


func _process(_dt: float) -> void:
	if spel == null:
		return
	var a := spel.auto
	emitting = a.schade > 65.0 and a.pos.distance_to(spel.speler_pos()) < 60.0
	if emitting:
		var p := a.pos + a.vooruit() * a.lengte * 0.35
		position = Vector3(p.x, a.hoogte + 1.0, p.y)
