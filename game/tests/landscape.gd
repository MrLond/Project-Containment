extends SceneTree
func _initialize():
	var geology=preload("res://tests/paint/terrain.gd").new()
	geology.street()
	geology.rock()
	print("PASS landscape")
	quit()
