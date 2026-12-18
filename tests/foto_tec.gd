extends SceneTree
## rende un'immagine di ciascun modello 3D delle tecnologie (sfondo trasparente) per la vista 2D
func _init() -> void:
	get_root().transparent_bg = true
	var root := Node3D.new()
	get_root().add_child(root)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.6)
	we.environment = env
	root.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, -25, 0)
	l.light_energy = 1.1
	root.add_child(l)
	var cam := Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	await process_frame
	for t in [0, 0, 1, 2, 3, 4, 5, 6]:
		var m: Node3D = load("res://assets/modelli/tec3d_%d.glb" % t).instantiate()
		m.rotation_degrees.y = 90
		root.add_child(m)
		await process_frame
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = load("res://assets/modelli/tec3d_%d.webp" % t)
		sm.roughness = 0.6
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = sm
		var aabb := AABB()
		var primo := true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = mi.global_transform * mi.get_aabb()
			aabb = bb if primo else aabb.merge(bb)
			primo = false
		var c := aabb.get_center()
		var r := aabb.size.length() * 0.5
		cam.position = c + Vector3(0, r * 0.9, r * 3.4)
		cam.look_at(c)
		for i in 8:
			await process_frame
		var img := get_root().get_texture().get_image()
		img.save_png("/tmp/tecv_%d.png" % t)
		m.queue_free()
		await process_frame
	quit()
