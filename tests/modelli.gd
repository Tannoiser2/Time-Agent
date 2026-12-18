extends SceneTree
func _init() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var cam := Camera3D.new()
	cam.position = Vector3(3.5, 2.2, 5.5)
	root.add_child(cam)
	cam.look_at(Vector3(3.5, 0.3, 0))
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(l)
	for riga in 2:
		for t in 7:
			var m: Node3D = load("res://assets/modelli/tec3d_%d.glb" % t).instantiate()
			m.position = Vector3(t * 1.15, 0, -riga * 1.6)
			m.rotation_degrees.y = riga * 90
			root.add_child(m)
			for mi in m.find_children("*", "MeshInstance3D", true, false):
				var sm := StandardMaterial3D.new()
				sm.albedo_texture = load("res://assets/modelli/tec3d_%d.webp" % t)
				mi.material_override = sm
	for i in 30:
		await process_frame
	get_root().get_texture().get_image().save_png("/tmp/mod.png")
	quit()
