extends SceneTree
func _init() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var cam := Camera3D.new()
	cam.position = Vector3(3.2, 1.2, 3.8)
	root.add_child(cam)
	cam.look_at(Vector3(3.2, 0.5, 0))
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, 20, 0)
	root.add_child(l)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.6)
	we.environment = env
	root.add_child(we)
	var rr := ["buralti", "fiolli", "umani", "roo", "veneb", "zytal"]
	for riga in 2:
		for i in 6:
			var m: Node3D = load("res://assets/modelli/pedine/%s_%s.glb" % [rr[i], ["agente", "agente"][riga]]).instantiate()
			m.position = Vector3(i * 1.25 + riga * 0.6, 0, 0)
			m.rotation_degrees.y = -90 if riga == 0 else 90
			m.position.z = 0
			root.add_child(m)
			for mi in m.find_children("*", "MeshInstance3D", true, false):
				var sm := StandardMaterial3D.new()
				sm.albedo_texture = load("res://assets/modelli/pedine/%s.webp" % rr[i])
				mi.material_override = sm
	for i in 30:
		await process_frame
	get_root().get_texture().get_image().save_png("/tmp/ped3d.png")
	quit()
