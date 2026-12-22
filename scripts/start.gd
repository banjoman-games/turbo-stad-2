extends Control
## Het eerste scherm: laat "Laden..." zien terwijl de wereld gemaakt wordt, en opent dan het menu.
## Met --meten of --start2d (testen) begint het spel meteen, zonder menu.


func _ready() -> void:
	# Eerst een paar beeldjes, zodat het laadscherm echt te zien is.
	for i in 3:
		await get_tree().process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if not ("--meten" in args or "--start2d" in args):
		main.menu.open_start()
	$Laadscherm.queue_free()
