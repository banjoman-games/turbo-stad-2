class_name Spel
extends Node
## De spellogica. Hier gebeurt alles; de weergaven (2D en 3D) lezen alleen uit Spel.
## Draait 60 keer per seconde in _physics_process.

var auto := Auto.new()


func _ready() -> void:
	auto.pos = Testveld.START_POS
	auto.hoek = Testveld.START_HOEK


func _physics_process(dt: float) -> void:
	var gas := Input.get_action_strength("gas")
	var rem := Input.get_action_strength("rem")
	var sturen := Input.get_axis("links", "rechts")
	auto.tik(dt, gas, rem, sturen, Input.is_action_pressed("turbo"))
	_houd_binnen_veld()


## Tegen het hek aan de rand van het veld: terugkaatsen en snelheid kwijt.
func _houd_binnen_veld() -> void:
	var rand := Testveld.VELD.grow(-Auto.LENGTE / 2.0)
	if not rand.has_point(auto.pos):
		auto.pos = auto.pos.clamp(rand.position, rand.end)
		auto.snelheid *= -0.3
		auto.zijslip = 0.0
