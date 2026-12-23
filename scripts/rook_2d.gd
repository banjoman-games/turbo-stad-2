class_name Rook2D
extends CPUParticles2D
## Hetzelfde als Rook3D, van bovenaf.

var spel: Spel


func start(s: Spel) -> void:
	spel = s
	emitting = false
	amount = 12
	lifetime = 1.4
	local_coords = false
	spread = 180.0
	gravity = Vector2(12, -8)
	initial_velocity_min = 4.0
	initial_velocity_max = 12.0
	scale_amount_min = 0.4
	scale_amount_max = 1.0
	color_ramp = Rook3D.maak_verloop()
	texture = Rook3D.maak_wolk()
	z_index = 1


func _process(_dt: float) -> void:
	if spel == null:
		return
	var a := spel.auto
	emitting = a.schade > 65.0
	if emitting:
		position = (a.pos + a.vooruit() * a.lengte * 0.35) * Wereld2D.PX
