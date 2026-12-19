class_name Tavolo3D
extends Node3D
## Il cono del tempo in 3D (grafica Reborn): tessere esagonali scure, flussi temporali come scie luminose
## colorate, nodi temporali in cristallo al centro di ogni esagono, invenzioni originali come sfere dalla
## parte del passato, indicatori di stato come piloni dalla parte del presente, operativi olografici.
## Il passato è lontano dalla camera, il presente è vicino: la piattaforma del presente ospita le basi delle razze.
## Le pedine restano ferme sul tavolo con il loro orientamento (nessun cartello che segue la camera).

const T := preload("res://scripts/dati_tessere.gd")
const D := preload("res://scripts/dati.gd")
const RAGGIO := 0.97
const ALTEZZA := 0.10

var R: Regole
var camera: Camera3D
var bersaglio := Vector3(0, 0, 3.2)
var yaw := 0.0
var pitch := deg_to_rad(56.0)
var dist := 29.0
var tocco := ToccoMappa.new()
var font: Font

var nodi_tess := []          # Node3D per esagono
var stato_disegnato := []    # firma dell'ultimo disegno di ogni tessera
var luci_evid := {}          # nodo -> MeshInstance3D anello di evidenza
var pedine := {}             # id unità -> Node3D
var sfere_inv := []
var piloni := []
var basi := {}               # razza -> Node3D base nel presente
var mat_cache := {}
var shader_flusso: Shader
var scelta_id := -1
var _premuto := Vector2.ZERO
var _trascina := false
var _tasto := -1

signal cliccato(nodo: int, id_unita: int)

# ------------------------------------------------------------------ geometria

static func centro(h: int) -> Vector3:
	var e: Dictionary = T.ESAGONI[h]
	return Vector3(-(float(e["r"]) - 8.0) * 1.5, 0.0, float(e["k"]) * 0.8660254 - 6.06)

## direzione del lato d (0 E verso il presente, poi in senso orario sulla Planning Map) nel mondo
static func dir_lato(d: int) -> Vector3:
	var a := deg_to_rad(d * 60.0)
	return Vector3(-sin(a), 0, cos(a))

## l'invenzione occupa una casella della griglia appena fuori dal cono, attaccata alle tessere:
## la casella confinante con più porte d'ingresso (a pari merito, la più vicina a tutte le porte)
var _pos_inv := {}
func pos_invenzione(t: int) -> Vector3:
	if _pos_inv.has(t):
		return _pos_inv[t]
	var ps: Array = T.PORTE_INVENZIONI[str(t)]
	var conti := {}
	var celle := {}
	for p in ps:
		var c := centro(int(p[0])) + dir_lato(int(p[1])) * 1.7320508
		var k := "%d_%d" % [roundi(c.x * 10), roundi(c.z * 10)]
		conti[k] = int(conti.get(k, 0)) + 1
		celle[k] = c
	var meglio := ""
	var best := -1.0
	for k in conti:
		var dist := 0.0
		for p in ps:
			dist += (celle[k] as Vector3).distance_to(centro(int(p[0])) + dir_lato(int(p[1])) * 0.86)
		var punteggio := float(conti[k]) * 100.0 - dist
		if punteggio > best:
			best = punteggio
			meglio = k
	var v: Vector3 = celle[meglio]
	_pos_inv[t] = Vector3(v.x, 0.35, v.z)
	return _pos_inv[t]

func pos_indicatore(i: int) -> Vector3:
	var ps: Array = T.INDICATORI[i][2]
	var s := Vector3.ZERO
	for p in ps:
		s += centro(int(p[0])) + dir_lato(int(p[1])) * 0.85
	s /= ps.size()
	return s + Vector3(0, 0, 1.25)

func pos_base(r: int) -> Vector3:
	var idx: int = R.S["razze"].find(r)
	var n: int = R.S["razze"].size()
	return Vector3((idx - (n - 1) / 2.0) * 2.9, 0.0, 10.6)

func pos_nodo(n: int) -> Vector3:
	if n >= Regole.INV:
		return pos_invenzione(n - Regole.INV)
	if n >= 0:
		return centro(n)
	return Vector3.ZERO

# ------------------------------------------------------------------ materiali

func mat(col: Color, emissione := 0.0, metallo := 0.2, rugosita := 0.5, alfa := 1.0) -> StandardMaterial3D:
	var k := "%s_%s_%s_%s_%s" % [col.to_html(), emissione, metallo, rugosita, alfa]
	if mat_cache.has(k):
		return mat_cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alfa)
	m.metallic = metallo
	m.roughness = rugosita
	if emissione > 0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emissione
	if alfa < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_cache[k] = m
	return m

var flussi_fermi := false   # pulsante «Flussi fermi»: i flussi collegati restano accesi ma non pulsano
func mat_flusso(col: Color, forza := 1.0, vivo := 1.0, anima := 1.0, verso := 1.0) -> ShaderMaterial:
	if flussi_fermi:
		anima = 0.0
	var k := "fl_%s_%s_%s_%s_%s" % [col.to_html(), forza, vivo, anima, verso]
	if mat_cache.has(k):
		return mat_cache[k]
	var m := ShaderMaterial.new()
	m.shader = shader_flusso
	m.set_shader_parameter("colore", col)
	m.set_shader_parameter("forza", forza)
	m.set_shader_parameter("vivo", vivo)
	m.set_shader_parameter("anima", anima)
	m.set_shader_parameter("verso", verso)
	mat_cache[k] = m
	return m

# ------------------------------------------------------------------ costruzione

func costruisci(regole: Regole, f: Font) -> void:
	R = regole
	font = f
	for c in get_children():
		c.queue_free()
	nodi_tess.clear()
	stato_disegnato.clear()
	pedine.clear()
	sfere_inv.clear()
	piloni.clear()
	basi.clear()
	_tubi.clear()
	luci_evid.clear()
	shader_flusso = Shader.new()
	shader_flusso.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 colore : source_color;
uniform float forza = 1.0;
uniform float vivo = 1.0;
uniform float anima = 1.0;
uniform float verso = 1.0;
varying float lungo;
void vertex() {
	// posizione lungo l'asse della linea (asse z locale), misurata nel mondo: gli impulsi
	// restano perpendicolari alla linea qualunque sia la sua rotazione
	vec3 asse = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	lungo = dot((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, asse) * verso;
}
void fragment() {
	// verso = +1: l'impulso corre lungo +z locale; sempre dal passato verso il presente
	float p = mix(1.0, 0.5 + 0.5 * sin(lungo * 9.0 - TIME * 3.4), anima);
	vec3 spento = vec3(dot(colore.rgb, vec3(0.3, 0.59, 0.11))) * vec3(0.55, 0.58, 0.75);
	ALBEDO = mix(spento, colore.rgb, vivo) * p * forza * 1.35;
}
"""
	# ambiente: spazio profondo, luce morbida (niente bianchi bruciati)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#04050d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#3a4270")
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.9
	amb.environment = env
	add_child(amb)
	var sole := DirectionalLight3D.new()
	sole.light_color = Color("#c9d4ff")
	sole.light_energy = 0.55
	sole.rotation_degrees = Vector3(-58, 25, 0)
	add_child(sole)
	var riflesso := OmniLight3D.new()
	riflesso.light_color = Color("#6a4cff")
	riflesso.light_energy = 0.8
	riflesso.omni_range = 30
	riflesso.position = Vector3(0, 6, -10)
	add_child(riflesso)
	camera = Camera3D.new()
	camera.fov = 45
	camera.far = 300
	add_child(camera)
	_stelle()
	_piano()
	for h in T.ESAGONI.size():
		var n := Node3D.new()
		n.position = centro(h)
		add_child(n)
		nodi_tess.append(n)
		stato_disegnato.append("")
	for t in 7:
		_invenzione(t)
	for i in T.INDICATORI.size():
		_pilone(i)
	for r in R.S["razze"]:
		_base(r)
	_scritte_tabellone()
	aggiorna_camera()

func _stelle() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sf := SphereMesh.new()
	sf.radius = 0.06
	sf.height = 0.12
	sf.radial_segments = 6
	sf.rings = 3
	mm.mesh = sf
	mm.instance_count = 900
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in mm.instance_count:
		var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1), rng.randf_range(-1, 1)).normalized() * rng.randf_range(70, 120)
		var s := rng.randf_range(0.5, 1.8)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s, s)), v))
		mm.set_instance_color(i, Color(0.7, 0.8, 1.0).lerp(Color(1.0, 0.75, 0.9), rng.randf()) * rng.randf_range(0.6, 1.4))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	add_child(mi)

func _piano() -> void:
	# lastra del cono del tempo, leggermente sotto le tessere, con il bordo luminoso del presente
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(26, 0.2, 24)
	base.mesh = bm
	base.position = Vector3(0, -0.2, 0.8)
	base.material_override = mat(Color("#0b0e22"), 0.0, 0.6, 0.35)
	add_child(base)
	var linea := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(24, 0.04, 0.08)
	linea.mesh = lm
	linea.position = Vector3(0, 0.0, 7.0)
	linea.material_override = mat_flusso(Color("#5ff3ff"), 0.9, 1.0, 0.0)
	add_child(linea)
	# piattaforma del presente
	var pres := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(26, 0.16, 4.6)
	pres.mesh = pm
	pres.position = Vector3(0, -0.15, 10.6)
	pres.material_override = mat(Color("#141a3a"), 0.0, 0.7, 0.3)
	add_child(pres)
	# alloggiamenti vuoti per ogni esagono
	for h in T.ESAGONI.size():
		var s := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = RAGGIO + 0.05
		c.bottom_radius = RAGGIO + 0.05
		c.height = 0.06
		c.radial_segments = 6
		s.mesh = c
		s.position = centro(h) + Vector3(0, -0.04, 0)
		s.rotation.y = deg_to_rad(30)
		s.material_override = mat(Color("#4a5bd0"), 0.7)
		add_child(s)

func _scritta(testo: String, pos: Vector3, dim := 32, col := Color.WHITE, larghezza := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = testo
	l.font = font
	l.font_size = dim
	l.pixel_size = 0.006
	l.modulate = col
	l.outline_size = 6
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation_degrees = Vector3(-90, 0, 0)
	l.position = pos
	l.double_sided = false
	if larghezza > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.width = larghezza
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l

func _scritte_tabellone() -> void:
	var zone_fatte := {}
	for h in T.ESAGONI.size():
		var z: int = T.ESAGONI[h]["z"]
		if zone_fatte.has(z):
			continue
		zone_fatte[z] = true
		var x := -(float(z) * 2.0 - 0.5 - 8.0) * 1.5 + (0.75 if z == 4 else 0.0)
		if z == 4:
			x = 0.0
		if Tema.LUOGHI.is_empty():
			_scritta("ZONA %d" % z, Vector3(x, 0.02, -8.6), 44, Color("#8fa6ff"))
		else:
			# temi: il luogo della zona, con il numero sopra
			_scritta("ZONA %d" % z, Vector3(x, 0.02, -8.75), 26, Color("#8fa6ff"))
			_scritta(str(Tema.LUOGHI[z - 1]), Vector3(x, 0.02, -9.3), 30, Color("#c9d6ff"), 470.0)
	var va := Tema.variante(R.S) if R != null else {}
	_scritta("IL PASSATO", Vector3(0, 0.02, -10.4), 70, Color("#b08cff"))
	_scritta("IL PRESENTE" + (" · %s" % va["presente"] if va.has("presente") else ""), Vector3(0, 0.02, 8.9), 52, Color("#5ff3ff"))
	# costi di viaggio per colonna (e, nei temi, l'anno della fila)
	for k in 15:
		var z := float(k) * 0.8660254 - 6.06
		_scritta(str(D.COSTO_COLONNA[k]), Vector3(-12.2, 0.02, z), 30, Color("#ffd36b"))
		_scritta(str(D.COSTO_COLONNA[k]), Vector3(12.2, 0.02, z), 30, Color("#ffd36b"))
		if va.has("anni"):
			_scritta(str(va["anni"][k]), Vector3(-13.7, 0.02, z), 30, Color("#c9b3ff"))
			_scritta(str(va["anni"][k]), Vector3(13.7, 0.02, z), 30, Color("#c9b3ff"))

func _invenzione(t: int) -> void:
	var n := Node3D.new()
	n.position = pos_invenzione(t)
	add_child(n)
	var sf := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.42
	sm.height = 0.84
	sf.mesh = sm
	sf.visible = false
	n.add_child(sf)
	var mac := _macchina(t, 2.0, RAGGIO)
	mac.position.y = -0.35
	n.add_child(mac)
	var anello := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.5
	tm.outer_radius = 0.58
	anello.mesh = tm
	anello.position.y = -0.2
	anello.scale = Vector3(1.3, 1.3, 1.3)
	anello.material_override = mat(Color("#ff2d2d"), 2.0)
	anello.visible = false
	anello.name = "inversione"
	n.add_child(anello)
	var et := _scritta(D.TEC_BREVE[t] + "\n%d" % D.INV_COSTO[t], n.position + Vector3(0, -0.3, -1.25), 26, D.TEC_COLORE[t].lightened(0.3))
	sfere_inv.append(n)
	for p in T.PORTE_INVENZIONI[str(t)]:
		# percorso come sulla mappa originale: esce perpendicolare da un lato della casella
		# dell'invenzione, corre fuori dalle tessere ed entra perpendicolare nel lato della porta
		var y := ALTEZZA / 2 + 0.17
		var b := centro(int(p[0])) + dir_lato(int(p[1])) * 0.86 + Vector3(0, y, 0)
		var c0 := Vector3(n.position.x, y, n.position.z)
		var punti := []
		var fuori := b + dir_lato(int(p[1])) * 0.32
		if Vector3(fuori.x - c0.x, 0, fuori.z - c0.z).length() < 0.95:
			# porta sul lato in comune con la casella dell'invenzione: un tratto diritto
			punti = [c0 + (b - c0).normalized() * 0.45, b]
		else:
			var ang := atan2(-(fuori.x - c0.x), fuori.z - c0.z)
			var lato := posmod(roundi(rad_to_deg(ang) / 60.0), 6)
			var u := dir_lato(lato)
			var a0 := c0 + u * 0.45
			var a1 := c0 + u * 1.12
			punti = [a0, a1, fuori, b]
		for i in punti.size() - 1:
			_tubi.append([_tubo(punti[i], punti[i + 1], D.TEC_COLORE[t], 0.035), t, int(p[0]), int(p[1]), D.TEC_COLORE[t], -1.0])

func _pilone(i: int) -> void:
	var t: int = T.INDICATORI[i][0]
	var n := Node3D.new()
	n.position = pos_indicatore(i)
	add_child(n)
	n.add_child(_macchina(t, 0.95, 0.62))
	piloni.append(n)
	_scritta(D.TEC_BREVE[t], n.position + Vector3(0, 0.02, 0.55), 22, D.TEC_COLORE[t])
	for p in T.INDICATORI[i][2]:
		var b := centro(int(p[0])) + dir_lato(int(p[1])) * 0.86 + Vector3(0, ALTEZZA / 2 + 0.17, 0)
		_tubi.append([_tubo(n.position + Vector3(0, 0.1, 0), b, D.TEC_COLORE[t], 0.03), t, int(p[0]), int(p[1]), D.TEC_COLORE[t], 1.0])

## modello 3D della tecnologia su una basetta esagonale: grigio se scollegata, a colori se collegata
## (anche solo presunta), con alone e rotazione lenta se collegata davvero al presente
var shader_macchina: Shader
var _modelli := {}
func _macchina(t: int, scala: float, raggio_base := 0.52) -> Node3D:
	if shader_macchina == null:
		shader_macchina = Shader.new()
		shader_macchina.code = """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float grigio = 0.0;
uniform vec4 alone : source_color = vec4(0.0);
uniform float forza_alone = 0.0;
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 g = vec3(l) * vec3(0.5, 0.52, 0.6);
	c = clamp(mix(vec3(l), c, 1.4) * 1.1, 0.0, 1.0);
	ALBEDO = mix(c, g, grigio);
	ROUGHNESS = 0.65;
	METALLIC = 0.25;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	EMISSION = alone.rgb * fr * forza_alone + c * 0.25 * (1.0 - grigio);
}
"""
	var n := Node3D.new()
	n.name = "macchina"
	# basetta esagonale con bordo luminoso del colore della tecnologia
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = raggio_base
	bm.bottom_radius = raggio_base + 0.04
	bm.height = 0.1
	bm.radial_segments = 6
	base.mesh = bm
	base.position.y = 0.05
	base.rotation.y = deg_to_rad(30)
	base.material_override = mat(Color("#1a1f38"), 0.0, 0.6, 0.35)
	n.add_child(base)
	var bordo := MeshInstance3D.new()
	var bb := CylinderMesh.new()
	bb.top_radius = raggio_base + 0.05
	bb.bottom_radius = raggio_base + 0.05
	bb.height = 0.03
	bb.radial_segments = 6
	bordo.mesh = bb
	bordo.position.y = 0.015
	bordo.rotation.y = deg_to_rad(30)
	bordo.name = "bordo"
	n.add_child(bordo)
	var perno := Node3D.new()
	perno.name = "perno"
	perno.position.y = 0.1
	n.add_child(perno)
	if Tema.MEDAGLIONI_TEC:
		_medaglione(t, perno, raggio_base, n)
	else:
		if not _modelli.has(t):
			_modelli[t] = load("res://assets/modelli/tec3d_%d.glb" % t)
		var ps: PackedScene = _modelli[t]
		var mod: Node3D = ps.instantiate()
		mod.scale = Vector3.ONE * scala
		mod.rotation_degrees.y = 90   # il lato «di fronte» dei modelli verso il presente
		perno.add_child(mod)
		var sm := ShaderMaterial.new()
		sm.shader = shader_macchina
		sm.set_shader_parameter("tex", load("res://assets/modelli/tec3d_%d.webp" % t))
		sm.set_shader_parameter("alone", D.TEC_COLORE[t])
		n.set_meta("mat", sm)
		for mi in mod.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = sm
	_solo(perno, false)
	# vista 2D: esagono piatto con l'illustrazione della tecnologia
	var es := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(raggio_base * 2.0, raggio_base * 2.0)
	es.mesh = qm
	es.rotation_degrees.x = -90
	es.position.y = 0.105
	var pm := ShaderMaterial.new()
	pm.shader = _shader_esagono()
	pm.set_shader_parameter("tex", load("res://assets/img/tec3d_vista_%d.webp" % t))
	pm.set_shader_parameter("bordo", D.TEC_COLORE[t])
	es.material_override = pm
	n.set_meta("mat2d", pm)
	n.add_child(es)
	_solo(es, true)
	_stato_macchina(n, t, 0)
	return n

## nodi visibili solo in una delle due viste
func _solo(nodo: Node3D, in_2d: bool) -> void:
	nodo.add_to_group("solo2d" if in_2d else "solo3d")
	nodo.visible = in_2d == modo_2d

func _applica_modo() -> void:
	for nd in get_tree().get_nodes_in_group("solo2d"):
		(nd as Node3D).visible = modo_2d
	for nd in get_tree().get_nodes_in_group("solo3d"):
		(nd as Node3D).visible = not modo_2d

var _sh_vivo: Shader
func _shader_vivo() -> Shader:
	if _sh_vivo == null:
		_sh_vivo = Shader.new()
		_sh_vivo.code = """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float saturazione = 1.45;
uniform float luce_propria = 0.38;
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = clamp(mix(vec3(l), c, saturazione) * 1.12, 0.0, 1.0);
	ALBEDO = c;
	ROUGHNESS = 0.7;
	METALLIC = 0.05;
	EMISSION = c * luce_propria;
}
"""
	return _sh_vivo

var _sh_esa: Shader
func _shader_esagono() -> Shader:
	if _sh_esa == null:
		_sh_esa = Shader.new()
		_sh_esa.code = """
shader_type spatial;
render_mode unshaded;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 bordo : source_color;
uniform float grigio = 0.0;
uniform float luce = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// esagono con i vertici a destra e a sinistra, come le tessere
	vec2 q = abs(p);
	float d = max(q.x * 0.866025 + q.y * 0.5, q.y);
	if (d > 0.866) discard;
	// il modello 3D visto di fronte, su fondo scuro del colore della tecnologia
	vec2 uv = vec2(0.5 + p.x * 0.5, 0.5 + p.y * 0.5);
	vec4 m = texture(tex, uv);
	vec3 fondo = mix(vec3(0.05, 0.06, 0.14), bordo.rgb * 0.25, 0.6);
	vec3 c = mix(fondo, m.rgb * 1.15, m.a);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(l) * vec3(0.55, 0.57, 0.65), grigio);
	float b = smoothstep(0.80, 0.83, d);
	ALBEDO = mix(c * (0.55 + 0.45 * luce), bordo.rgb * (0.4 + 0.6 * luce), b);
}
"""
	return _sh_esa

## temi: medaglione esagonale in piedi sulla basetta, con l'illustrazione dell'invenzione sulle due
## facce e uno spessore dorato; grigio se scollegato, acceso e in rotazione se collegato davvero
func _medaglione(t: int, perno: Node3D, raggio_base: float, n: Node3D) -> void:
	var r := raggio_base * 0.92
	var m := Node3D.new()
	m.position.y = r * 0.866 + 0.06
	perno.add_child(m)
	var corpo := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.1
	cm.radial_segments = 6
	corpo.mesh = cm
	# asse verso il presente, e i vertici a destra e a sinistra come la faccia illustrata
	corpo.basis = Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, PI / 6)
	corpo.material_override = mat(Color("#b8913f"), 0.15, 0.85, 0.35)
	m.add_child(corpo)
	var pm := ShaderMaterial.new()
	pm.shader = _shader_esagono()
	pm.set_shader_parameter("tex", load("res://assets/img/tec3d_vista_%d.webp" % t))
	pm.set_shader_parameter("bordo", Color("#d6aa50"))
	for lato in 2:
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(r * 2.0, r * 2.0)
		f.mesh = q
		f.position.z = 0.051 if lato == 0 else -0.051
		f.rotation_degrees.y = 0.0 if lato == 0 else 180.0
		f.material_override = pm
		m.add_child(f)
	n.set_meta("mat", pm)
	n.set_meta("medaglione", true)

## stato: 0 scollegata (grigia), 1 collegata per presunzione (a colori), 2 collegata davvero (alone e rotazione)
func _stato_macchina(n: Node3D, t: int, stato: int) -> void:
	if int(n.get_meta("stato", -1)) == stato:
		return
	n.set_meta("stato", stato)
	var sm: ShaderMaterial = n.get_meta("mat")
	sm.set_shader_parameter("grigio", 1.0 if stato == 0 else 0.0)
	var lum_col: float = D.TEC_COLORE[t].get_luminance()
	if n.has_meta("medaglione"):
		sm.set_shader_parameter("luce", 1.0 if stato == 2 else (0.75 if stato == 1 else 0.35))
	else:
		sm.set_shader_parameter("forza_alone", (0.9 - lum_col * 0.6) if stato == 2 else 0.0)
	var pm: ShaderMaterial = n.get_meta("mat2d")
	pm.set_shader_parameter("grigio", 1.0 if stato == 0 else 0.0)
	pm.set_shader_parameter("luce", 1.0 if stato == 2 else (0.7 if stato == 1 else 0.3))
	pm.set_shader_parameter("bordo", D.TEC_COLORE[t] if stato > 0 else Color("#3a3f5a"))
	var bordo: MeshInstance3D = n.get_node("bordo")
	bordo.material_override = mat(D.TEC_COLORE[t], 1.8, 0.1, 0.3) if stato == 2 else (mat(D.TEC_COLORE[t].darkened(0.3), 0.4, 0.1, 0.4) if stato == 1 else mat(Color("#3a3f5a"), 0.0, 0.3, 0.6))
	n.set_meta("gira", stato == 2)

## gettone di un evento: sagoma illustrata spessa (circa 3-4 mm in scala), che ruota a mezz'aria
## sopra il centro della tessera, appesa a un filo luminoso; il bordo prende il colore di chi la controlla
var _contorni := {}
var shader_gettone: Shader
var gettoni := {}
var gettoni_fermi := false   # pulsante «Eventi fermi»: i gettoni smettono di girare   # esagono -> nodo del gettone
const SPESSORE_GETTONE := 0.07
const QUOTA_GETTONE := 1.75
func _gettone(k: String, h: int) -> Node3D:
	if _contorni.is_empty():
		_contorni = JSON.parse_string(FileAccess.get_file_as_string("res://assets/img/eventi3d/contorni.json"))
	var info: Dictionary = _contorni[k]
	var alt := 0.95
	var larg := alt * float(info["w"]) / float(info["h"])
	var g := Node3D.new()
	g.name = "gettone"
	g.set_meta("fase", float(h) * 0.7)
	# filo dal centro della tessera alla base del gettone
	var filo := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.012
	fm.bottom_radius = 0.012
	fm.height = QUOTA_GETTONE - 0.2 - 0.26
	filo.mesh = fm
	filo.position.y = 0.2 + fm.height / 2
	filo.material_override = mat(Color("#c9b98f"), 0.6, 0.2, 0.4)
	filo.name = "filo"
	g.add_child(filo)
	var perno := Node3D.new()
	perno.name = "perno"
	perno.position.y = QUOTA_GETTONE
	g.add_child(perno)
	var tex := _tex("res://assets/img/eventi3d/%s.webp" % k)
	if shader_gettone == null:
		shader_gettone = Shader.new()
		shader_gettone.code = """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float grigio = 0.0;
void fragment() {
	vec4 c = texture(tex, UV);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 g = vec3(l) * vec3(0.5, 0.5, 0.55);
	vec3 v = clamp(mix(vec3(l), c.rgb, 1.3) * 1.15, 0.0, 1.0);
	ALBEDO = mix(v, g, grigio);
	EMISSION = mix(v * 0.75, vec3(0.0), grigio);
	ROUGHNESS = 0.6;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
"""
	var mf := ShaderMaterial.new()
	mf.shader = shader_gettone
	mf.set_shader_parameter("tex", tex)
	g.set_meta("mat", mf)
	for lato in [1.0, -1.0]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(larg, alt)
		q.mesh = qm
		q.position = Vector3(0, alt / 2, lato * SPESSORE_GETTONE / 2)
		if lato < 0:
			q.rotation_degrees.y = 180
		q.material_override = mf
		perno.add_child(q)
	# fianco del gettone: il contorno della sagoma estruso
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = info["p"]
	var z := SPESSORE_GETTONE / 2
	for i in pts.size():
		var a: Array = pts[i]
		var b: Array = pts[(i + 1) % pts.size()]
		var pa := Vector3((float(a[0]) - 0.5) * larg, (1.0 - float(a[1])) * alt, 0)
		var pb := Vector3((float(b[0]) - 0.5) * larg, (1.0 - float(b[1])) * alt, 0)
		var nrm := Vector3(pb.y - pa.y, -(pb.x - pa.x), 0).normalized()
		for v in [pa + Vector3(0, 0, z), pb + Vector3(0, 0, z), pb - Vector3(0, 0, z), pa + Vector3(0, 0, z), pb - Vector3(0, 0, z), pa - Vector3(0, 0, z)]:
			st.set_normal(nrm)
			st.add_vertex(v)
	var fianco := MeshInstance3D.new()
	fianco.mesh = st.commit()
	fianco.name = "fianco"
	var fmat := mat(Color("#6b5a3a"), 0.0, 0.5, 0.5).duplicate()
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fianco.material_override = fmat
	perno.add_child(fianco)
	# targhetta con il nome attaccata sotto il gettone: ruota insieme a lui
	var targa := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	var nome_ev: String = D.EVENTI[k]["nome"]
	tbm.size = Vector3(maxf(larg * 0.9, nome_ev.length() * 0.066 + 0.16), 0.2, SPESSORE_GETTONE + 0.02)
	targa.mesh = tbm
	targa.position.y = -0.13
	targa.material_override = mat(Color("#14182e"), 0.0, 0.4, 0.4)
	targa.name = "targa"
	perno.add_child(targa)
	var cornice := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = tbm.size + Vector3(0.03, 0.03, -0.01)
	cornice.mesh = cbm
	cornice.position.y = -0.13
	cornice.name = "cornice"
	cornice.material_override = mat(Color("#d9b45a"), 0.8, 0.4, 0.4)
	perno.add_child(cornice)
	for lato in [1.0, -1.0]:
		var lb := Label3D.new()
		lb.text = D.EVENTI[k]["nome"]
		lb.font = font
		lb.font_size = 26
		lb.pixel_size = 0.0042
		lb.outline_size = 0
		lb.modulate = Color("#ffe9b0")
		lb.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		lb.position = Vector3(0, -0.13, lato * (tbm.size.z / 2 + 0.004))
		if lato < 0:
			lb.rotation_degrees.y = 180
		lb.name = "nome" if lato > 0 else "nome_retro"
		perno.add_child(lb)
	g.set_meta("nome", D.EVENTI[k]["nome"])
	g.set_meta("stato", -1)
	for c in [filo, perno]:
		_solo(c, false)
	# vista 2D: il gettone steso sulla tessera, con il nome sotto
	var piatto := MeshInstance3D.new()
	var pq := QuadMesh.new()
	var a2 := 0.95
	pq.size = Vector2(a2 * larg / alt, a2)
	piatto.mesh = pq
	piatto.rotation_degrees.x = -90
	piatto.position = Vector3(0, 0.42, -0.08)
	piatto.material_override = mf
	g.add_child(piatto)
	_solo(piatto, true)
	var l2 := _scritta_figlia(g, D.EVENTI[k]["nome"], Vector3(0, 0.43, 0.52), 24, Color("#ffe9b0"))
	l2.name = "nome2d"
	_solo(l2, true)
	gettoni[h] = g
	return g

## stato dell'evento: in vigore (come è andata la storia) o invertito (non è mai accaduto).
## In vigore: la tessera è a colori vivi e il gettone gira in un verso; invertito: la tessera è spenta
## e grigia e il gettone gira al contrario.
func _aggiorna_gettoni() -> void:
	for h in gettoni.keys():
		var g = gettoni[h]
		if not is_instance_valid(g) or g.is_queued_for_deletion():
			gettoni.erase(h)
			continue
		var inv := bool(R.S["tess"][int(h)]["inv"])
		if int(g.get_meta("stato")) == int(inv):
			continue
		g.set_meta("stato", int(inv))
		var fmat := mat(Color("#d9b45a"), 0.5, 0.4, 0.4).duplicate()
		fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		g.get_node("perno/fianco").material_override = fmat
		g.get_node("filo").material_override = mat(Color("#8a8f99") if inv else Color("#d9b45a"), 0.2 if inv else 0.6, 0.2, 0.4)
		var col_t := Color("#9a9ca6") if inv else Color("#ffe9b0")
		(g.get_node("perno/nome") as Label3D).modulate = col_t
		(g.get_node("perno/nome_retro") as Label3D).modulate = col_t
		(g.get_node("perno/cornice") as MeshInstance3D).material_override = mat(Color("#55575e") if inv else Color("#d9b45a"), 0.0 if inv else 0.8, 0.4, 0.4)
		var l2: Label3D = g.get_node("nome2d")
		l2.modulate = col_t
		(g.get_meta("mat") as ShaderMaterial).set_shader_parameter("grigio", 0.9 if inv else 0.0)

func _process(delta: float) -> void:
	for h in gettoni:
		var g = gettoni[h]
		if is_instance_valid(g):
			var p: Node3D = g.get_node("perno")
			if gettoni_fermi:
				# fermi e girati verso il presente, così si leggono
				p.rotation.y = lerp_angle(p.rotation.y, 0.0, minf(1.0, delta * 4.0))
				continue
			# un evento invertito gira al contrario
			p.rotation.y += delta * (-0.6 if int(g.get_meta("stato", 0)) == 1 else 0.6)
			p.position.y = QUOTA_GETTONE + sin(Time.get_ticks_msec() / 900.0 + float(g.get_meta("fase"))) * 0.04

	for n in sfere_inv + piloni:
		var m: Node3D = n.get_node_or_null("macchina")
		if m != null and bool(m.get_meta("gira", false)):
			m.get_node("perno").rotation.y += delta * 0.5

func _tubo(a: Vector3, b: Vector3, col: Color, r := 0.03) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := BoxMesh.new()
	var l := a.distance_to(b)
	c.size = Vector3(r * 2, r * 2, l)
	m.mesh = c
	m.material_override = mat_flusso(col, 0.8)
	add_child(m)
	m.position = (a + b) / 2.0
	if l > 0.001:
		m.look_at_from_position((a + b) / 2.0, b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	return m

func _base(r: int) -> void:
	var n := Node3D.new()
	n.position = pos_base(r)
	add_child(n)
	# base rettangolare: le pedine stanno dentro, le macchine del tempo sul bordo davanti
	var p := MeshInstance3D.new()
	var c := BoxMesh.new()
	c.size = Vector3(2.7, 0.1, 2.15)
	p.mesh = c
	p.position.y = 0.05
	p.material_override = mat(D.COLORE[r].darkened(0.6), 0.3, 0.5, 0.4)
	n.add_child(p)
	for lato in [[Vector3(0, 0.12, -1.06), Vector3(2.76, 0.06, 0.06)], [Vector3(0, 0.12, 1.06), Vector3(2.76, 0.06, 0.06)],
			[Vector3(-1.36, 0.12, 0), Vector3(0.06, 0.06, 2.18)], [Vector3(1.36, 0.12, 0), Vector3(0.06, 0.06, 2.18)]]:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = lato[1]
		b.mesh = bm
		b.position = lato[0]
		b.material_override = mat(D.COLORE[r], 1.2, 0.2, 0.3)
		n.add_child(b)
	_scritta(D.NOME_RAZZA[r].to_upper(), n.position + Vector3(0, 0.08, 1.38), 30, D.COLORE[r].lightened(0.25))
	basi[r] = n

# ------------------------------------------------------------------ aggiornamento

## razza_vista: chi guarda (per mostrare le tessere che conosce)
func aggiorna(razza_vista := -1) -> void:
	if R == null:
		return
	# flussi accesi solo dove arrivano da un'invenzione attiva (pieni se la tecnologia è collegata al presente)
	var reti := []
	var coll := []
	_effettivi.clear()
	for t in 7:
		reti.append(R.raggiunti(t, true))
		coll.append(R.collegata(t, true))
		if coll[t]:
			_percorsi(t, reti[t])
	for tb in _tubi:
		var vivo := _effettivi.has("%d_%d_%d" % [tb[1], tb[2], tb[3]])
		tb[0].material_override = mat_flusso(tb[4], 1.15 if vivo else 0.2, 1.0, 1.0 if vivo else 0.0, float(tb[5]))
	for h in T.ESAGONI.size():
		var st: Dictionary = R.S["tess"][h]
		var noto := razza_vista >= 0 and R.conosce(razza_vista, h) and not bool(st["su"])
		var luce := _luce_tessera(h, reti, coll)
		var firma := "%s_%s_%s_%s_%s_%s" % [st["su"], st["rot"], st["inv"], noto, luce, flussi_fermi]
		if firma != stato_disegnato[h]:
			stato_disegnato[h] = firma
			_disegna_tessera(h, noto, luce)
	for t in 7:
		var inv: bool = R.S["inv_orig"][t]
		sfere_inv[t].get_node("inversione").visible = inv
		# la sfera brilla solo se la tecnologia arriva davvero al presente; a mezza luce se solo presunta
		var vera := R.collegata(t, false)
		var pres := R.collegata(t, true)
		_stato_macchina(sfere_inv[t].get_node("macchina"), t, 0 if inv else (2 if vera else (1 if pres else 0)))
	var accesi := R.indicatori_accesi(true)
	for i in piloni.size():
		var t: int = T.INDICATORI[i][0]
		var vero: bool = R.indicatori_accesi(false)[i] if false else _acceso_vero(i)
		_stato_macchina(piloni[i].get_node("macchina"), t, (2 if vero else 1) if accesi[i] else 0)
	_aggiorna_pedine()
	_aggiorna_gettoni()

var _accesi_veri := []
func _acceso_vero(i: int) -> bool:
	if i == 0:
		_accesi_veri = R.indicatori_accesi(false)
	return bool(_accesi_veri[i])

## porte di invenzioni e indicatori: "h_lato" -> tecnologie che vi si collegano
var _porte := {}
func _porta(h: int, d: int, t: int) -> bool:
	if _porte.is_empty():
		_porte["_"] = true
		for tk in T.PORTE_INVENZIONI:
			for p in T.PORTE_INVENZIONI[tk]:
				var k := "%d_%d" % [int(p[0]), int(p[1])]
				_porte[k] = int(_porte.get(k, 0)) | (1 << int(tk))
		for ind in T.INDICATORI:
			for p in ind[2]:
				var k2 := "%d_%d" % [int(p[0]), int(p[1])]
				_porte[k2] = int(_porte.get(k2, 0)) | (1 << int(ind[0]))
	return (int(_porte.get("%d_%d" % [h, d], 0)) & (1 << t)) != 0

## lati che stanno davvero su un percorso da un'invenzione attiva a un indicatore del presente:
## si tolgono i rami morti (tessere con un solo collegamento che non sono un capolinea) e si tiene
## solo la parte unita agli indicatori. Chiavi "t_h_lato".
var _effettivi := {}
var _tubi := []   # collegamenti di invenzioni e indicatori: [mesh, tecnologia, esagono, lato, colore]
func _percorsi(t: int, rete: Dictionary) -> void:
	var adj := {}
	for h in rete:
		adj[h] = {}
	for h in rete:
		for d in 6:
			if not R._lato_ha(h, d, t, true):
				continue
			var n: int = T.VICINI[h][d]
			if n >= 0 and rete.has(n) and R._lato_ha(n, (d + 3) % 6, t, true):
				adj[h][n] = d
	var capolinea := {}
	var indicatori := {}
	var porte := []
	if not bool(R.S["inv_orig"][t]):
		for p in T.PORTE_INVENZIONI[str(t)]:
			var h := int(p[0])
			if rete.has(h) and R._lato_ha(h, int(p[1]), t, true):
				capolinea[h] = true
				porte.append([h, int(p[1])])
	for h in rete:
		if R.scoperta(h) and R.invenzione_di(h) == t and not bool(R.S["tess"][h]["inv"]):
			capolinea[h] = true
	for ind in T.INDICATORI:
		if int(ind[0]) != t:
			continue
		for p in ind[2]:
			var h2 := int(p[0])
			if rete.has(h2) and R._lato_ha(h2, int(p[1]), t, true):
				capolinea[h2] = true
				indicatori[h2] = true
				porte.append([h2, int(p[1])])
	# potatura dei rami morti
	var cambiato := true
	while cambiato:
		cambiato = false
		for h in adj.keys():
			if not capolinea.has(h) and adj[h].size() <= 1:
				for n in adj[h]:
					adj[n].erase(h)
				adj.erase(h)
				cambiato = true
	# parte unita agli indicatori
	var visti := {}
	var coda := []
	for h in indicatori:
		if adj.has(h):
			visti[h] = true
			coda.append(h)
	while not coda.is_empty():
		var h: int = coda.pop_back()
		for n in adj[h]:
			if not visti.has(n):
				visti[n] = true
				coda.append(n)
	# distanza dal presente lungo il percorso (passi fino a un indicatore): ogni linea scorre
	# dalla tessera più lontana a quella più vicina al presente. Il verso di un collegamento si
	# decide una volta sola per la coppia di tessere, così le due metà non vanno mai una contro l'altra.
	var dist := {}
	var fila := []
	for h in indicatori:
		if visti.has(h):
			dist[h] = 0
			fila.append(h)
	var i := 0
	while i < fila.size():
		var h: int = fila[i]
		i += 1
		for n in adj[h]:
			if visti.has(n) and not dist.has(n):
				dist[n] = int(dist[h]) + 1
				fila.append(n)
	for h in visti:
		for n in adj[h]:
			if not visti.has(n) or h > n:
				continue
			# true: il flusso va da h a n
			var dh := int(dist.get(h, 99))
			var dn := int(dist.get(n, 99))
			var verso_hn: bool
			if dh != dn:
				verso_hn = dh > dn
			else:
				var zh := centro(h).z
				var zn := centro(n).z
				verso_hn = zh < zn if absf(zh - zn) > 0.01 else centro(h).x < centro(n).x
			# +1: esce dalla tessera verso il bordo, -1: entra verso il centro
			_effettivi["%d_%d_%d" % [t, h, adj[h][n]]] = 1 if verso_hn else -1
			_effettivi["%d_%d_%d" % [t, n, adj[n][h]]] = -1 if verso_hn else 1
	for p in porte:
		if visti.has(int(p[0])):
			_effettivi["%d_%d_%d" % [t, int(p[0]), int(p[1])]] = 1 if indicatori.has(int(p[0])) and not _ingresso(t, int(p[0]), int(p[1])) else -1

## il lato h,d è una porta da cui entra un'invenzione originale?
func _ingresso(t: int, h: int, d: int) -> bool:
	for p in T.PORTE_INVENZIONI[str(t)]:
		if int(p[0]) == h and int(p[1]) == d:
			return true
	return false

## per ogni lato (della tessera, non del tabellone) e tecnologia: 0 spento, 1 vivo, 2 vivo e collegato al presente.
## Un flusso è vivo se fa parte della rete che parte da un'invenzione attiva e si unisce davvero
## a qualcosa oltre il lato: un flusso uguale nella tessera vicina (o una tessera coperta che lo presume),
## un'invenzione o un indicatore di stato.
func _luce_tessera(h: int, reti: Array, coll: Array) -> Array:
	var out := []
	var st: Dictionary = R.S["tess"][h]
	if not bool(st["su"]):
		return out
	var rot := int(st["rot"])
	for dl in 6:
		var D_ := posmod(dl + rot, 6)
		var riga := []
		for t in 7:
			var v := 0
			if reti[t].has(h) and (R.raggio(h, D_) & (1 << t)) != 0:
				var n: int = T.VICINI[h][D_]
				var unito := _porta(h, D_, t)
				if not unito and n >= 0:
					unito = R._lato_ha(n, (D_ + 3) % 6, t, true)
				if unito:
					var k := "%d_%d_%d" % [t, h, D_]
					v = (2 if int(_effettivi[k]) > 0 else 3) if _effettivi.has(k) else 1
			riga.append(v)
		out.append(riga)
	return out

func _disegna_tessera(h: int, noto: bool, luce: Array = []) -> void:
	var n: Node3D = nodi_tess[h]
	for c in n.get_children():
		c.queue_free()
	var st: Dictionary = R.S["tess"][h]
	var tt: Dictionary = T.TESSERE[int(st["t"])]
	var corpo := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = RAGGIO
	cm.bottom_radius = RAGGIO
	cm.height = ALTEZZA
	cm.radial_segments = 6
	corpo.mesh = cm
	corpo.rotation.y = deg_to_rad(30)
	n.add_child(corpo)
	if not bool(st["su"]):
		corpo.material_override = mat(Color("#3a2f7a"), 0.18, 0.5, 0.35)
		var sub: String = T.ESAGONI[h]["sub"]
		var l := _scritta_figlia(n, sub, Vector3(0, ALTEZZA / 2 + 0.01, 0), 44, Color("#a99cff"))
		if noto:
			var c := R.cosa(h)
			var testo := "senza eventi"
			if c.begins_with("ev:"):
				testo = D.EVENTI[c.substr(3)]["breve"]
			elif c.begins_with("inv:"):
				testo = D.TEC_BREVE[R.invenzione_di(h)] + " II"
			l.position.z = -0.25
			_scritta_figlia(n, testo, Vector3(0, ALTEZZA / 2 + 0.01, 0.28), 30, Color("#ffd36b"))
		return
	corpo.material_override = mat(Color("#121736"), 0.05, 0.65, 0.25)
	# tessera di un evento: colori vivi se l'evento è in vigore, tutta spenta e grigia se è invertito
	var c_ev := R.cosa(h)
	if c_ev.begins_with("ev:"):
		if _contorni.is_empty():
			_contorni = JSON.parse_string(FileAccess.get_file_as_string("res://assets/img/eventi3d/contorni.json"))
		pass   # la tessera resta come le altre: cambia colore solo la gemma al centro
	var g := Node3D.new()
	g.rotation.y = -deg_to_rad(int(st["rot"]) * 60.0)
	n.add_child(g)
	for d in 6:
		var m: int = tt["raggi"][d]
		_raggio(g, d, m, luce[d] if d < luce.size() else [])
	# bordo nero originale come piccolo segno sul lato
	var segno := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.7, 0.03, 0.05)
	segno.mesh = sb
	var dn := dir_lato(int(tt["nero"]))
	segno.position = dn * 0.86 + Vector3(0, ALTEZZA / 2 + 0.01, 0)
	segno.rotation.y = atan2(dn.x, dn.z)
	segno.material_override = mat(Color("#000000"), 0.0, 0.2, 0.8)
	g.add_child(segno)
	# nodo temporale centrale
	var c2 := R.cosa(h)
	var speciale := c2 != ""
	var cr := MeshInstance3D.new()
	var crm := CylinderMesh.new()
	crm.top_radius = 0.30 if speciale else 0.24
	crm.bottom_radius = 0.34 if speciale else 0.26
	crm.height = 0.26 if speciale else 0.08
	crm.radial_segments = 6
	cr.mesh = crm
	cr.position.y = ALTEZZA / 2 + crm.height / 2
	cr.rotation.y = deg_to_rad(30)
	var col_nodo := Color("#9aa7ff")
	var inv_tec := R.invenzione_di(h)
	if inv_tec >= 0:
		col_nodo = D.TEC_COLORE[inv_tec]
	var luce_nodo := 0.35 if speciale else 0.15
	if c2.begins_with("ev:"):
		# il cristallo dell'evento: colori accesi se è in vigore, grigio spento se non è mai accaduto
		if _contorni.is_empty():
			_contorni = JSON.parse_string(FileAccess.get_file_as_string("res://assets/img/eventi3d/contorni.json"))
		if bool(st["inv"]):
			col_nodo = Color("#6a6d75")
			luce_nodo = 0.0
		else:
			col_nodo = Color(str(_contorni[c2.substr(3)]["col"]))
			luce_nodo = 1.4
	cr.material_override = mat(col_nodo, luce_nodo, 0.3, 0.3, 0.9)
	n.add_child(cr)
	if speciale:
		var testo2 := ""
		var costo := R.costo_alterazione(h)
		if c2.begins_with("ev:"):
			# l'evento scoperto diventa un gettone illustrato che fluttua sopra la tessera
			n.add_child(_gettone(c2.substr(3), h))
		else:
			testo2 = D.TEC_BREVE[inv_tec] + " II"
			_scritta_figlia(n, testo2, Vector3(0, 0.42, 0.58), 34, Color.WHITE)
		_scritta_figlia(n, str(costo), Vector3(0, 0.42, -0.52), 34, Color("#ffd36b"))
	if bool(st["inv"]) and not c2.begins_with("ev:"):
		var an := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.36
		tm.outer_radius = 0.46
		an.mesh = tm
		an.position.y = 0.3
		an.material_override = mat(Color("#ff2d2d"), 2.4, 0.1, 0.3)
		n.add_child(an)

func _scritta_figlia(padre: Node3D, testo: String, pos: Vector3, dim: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = testo
	l.font = font
	l.font_size = dim
	l.pixel_size = 0.006
	l.modulate = col
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation_degrees = Vector3(-90, 0, 0)
	l.position = pos
	padre.add_child(l)
	return l

## luce dei flussi: 0 non collegati (bassi, appena colorati), 1 rami morti (sollevati, colore al 30%),
## 2 percorso collegato al presente (sollevato, pieno e pulsante)
const LUCE_FLUSSO := [0.2, 0.35, 1.15]
func _raggio(g: Node3D, d: int, m: int, luce: Array = []) -> void:
	if m == 0:
		return
	var dir := dir_lato(d)
	var lato := Vector3(dir.z, 0, -dir.x)
	var r0 := 0.30
	var r1 := 0.84
	var lung := r1 - r0
	var tec := -1
	for t in 7:
		if t != 3 and (m & (1 << t)) != 0:
			tec = t
	var tt := (m & 8) != 0
	var strisce := []
	if tec >= 0:
		strisce.append([-0.1, D.TEC_COLORE[tec], tec])
		strisce.append([0.1, D.TEC_COLORE[tec], tec])
	if tt:
		strisce.append([0.0, D.TEC_COLORE[3], 3])
	for s in strisce:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.05, 0.05, lung)
		mi.mesh = b
		mi.position = dir * (r0 + lung / 2) + lato * float(s[0]) + Vector3(0, ALTEZZA / 2 + 0.015, 0)
		mi.rotation.y = atan2(dir.x, dir.z)
		var lv := 2 if luce.is_empty() else int(luce[int(s[2])])
		var verso := -1.0 if lv == 3 else 1.0
		lv = mini(lv, 2)
		# sul percorso collegato i flussi si sollevano e pulsano dal passato al presente;
		# uniti a un'invenzione ma senza arrivare al presente restano fermi; gli altri bassi e grigi
		mi.position.y = ALTEZZA / 2 + (0.17 if lv > 0 else 0.05)
		mi.material_override = mat_flusso(s[1], float(LUCE_FLUSSO[lv]), 1.0, 1.0 if lv == 2 else 0.0, verso)
		g.add_child(mi)

# ------------------------------------------------------------------ pedine

## standee della razza: sagoma illustrata in piedi su una basetta del colore della razza,
## ferma sul tavolo (guarda verso il presente, non segue la camera); dietro il retro speculare
var _tex_standee := {}
func _tex(percorso: String) -> Texture2D:
	if not _tex_standee.has(percorso):
		_tex_standee[percorso] = load(percorso)
	return _tex_standee[percorso]

func _mat_standee(percorso: String) -> StandardMaterial3D:
	var k := "st_" + percorso
	if mat_cache.has(k):
		return mat_cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(percorso)
	m.albedo_color = Color(0.93, 0.93, 0.93)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat_cache[k] = m
	return m

var _pedine3d := {}
var _mat_pedine := {}
## pedina 3D della razza (agente: una figura, squadra: la coppia) su una basetta del colore della razza;
## ferma sul tavolo, rivolta verso il presente
func _figura(r: int, squadra: bool) -> Node3D:
	var n := Node3D.new()
	var col: Color = D.COLORE[r]
	var disco := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.3 if squadra else 0.21
	dm.bottom_radius = dm.top_radius + 0.02
	dm.height = 0.04
	dm.radial_segments = 6 if squadra else 24
	disco.mesh = dm
	disco.position.y = 0.02
	disco.material_override = mat(col, 0.8, 0.1, 0.3)
	disco.name = "disco"
	n.add_child(disco)
	var chiave := "%s_%s" % [D.RAZZE[r], "squadra" if squadra else "agente"]
	if Tema.STANDEE:
		_standee(n, chiave, squadra)
	else:
		_modello_pedina(n, r, chiave)
	# vista 2D: la pedina di cartone stesa sulla basetta
	var pz := MeshInstance3D.new()
	var pq := QuadMesh.new()
	# pedine quadrate dei temi (con i valori stampati): un po' più grandi per leggerle
	pq.size = Vector2.ONE * ((0.86 if squadra else 0.8) if Tema.STANDEE else (0.62 if squadra else 0.54))
	pz.mesh = pq
	pz.rotation_degrees.x = -90
	pz.position.y = 0.5
	if not _mat_pedine.has("2d_" + chiave):
		var m2 := StandardMaterial3D.new()
		m2.albedo_texture = load("res://assets/img/pedina/%s.webp" % chiave)
		m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_pedine["2d_" + chiave] = m2
	pz.material_override = _mat_pedine["2d_" + chiave]
	n.add_child(pz)
	_solo(pz, true)
	return n

## standee: la sagoma ritagliata in piedi, ferma e rivolta verso il presente (non segue la camera),
## infilata in una basetta; si vede da entrambi i lati
func _standee(n: Node3D, chiave: String, squadra: bool) -> void:
	var tex: Texture2D = load("res://assets/img/standee/%s.webp" % chiave)
	var asp := float(tex.get_width()) / float(tex.get_height())
	var alt := 1.15
	var larg := alt * asp
	var max_l := 1.35 if squadra else 0.95
	if larg > max_l:
		larg = max_l
		alt = larg / asp
	var root := Node3D.new()
	n.add_child(root)
	if not _mat_pedine.has("st_" + chiave):
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_pedine["st_" + chiave] = m
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(larg, alt)
	q.mesh = qm
	q.position.y = 0.06 + alt / 2
	q.material_override = _mat_pedine["st_" + chiave]
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(q)
	var piede := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(larg * 0.75, 0.05, 0.16)
	piede.mesh = bm
	piede.position.y = 0.065
	piede.material_override = mat(Color(0.08, 0.08, 0.1), 0.3, 0.2, 0.0)
	root.add_child(piede)
	_solo(root, false)

func _modello_pedina(n: Node3D, r: int, chiave: String) -> void:
	if not _pedine3d.has(chiave):
		_pedine3d[chiave] = load("res://assets/modelli/pedine/%s.glb" % chiave)
	if not _mat_pedine.has(r):
		# colori accesi: saturazione rinforzata e un po' di luce propria
		# (la luce principale le illumina da dietro), senza bruciare i chiari
		var m := ShaderMaterial.new()
		m.shader = _shader_vivo()
		m.set_shader_parameter("tex", load("res://assets/modelli/pedine/%s.webp" % D.RAZZE[r]))
		_mat_pedine[r] = m
	var mod: Node3D = (_pedine3d[chiave] as PackedScene).instantiate()
	mod.rotation_degrees.y = -90   # di fronte al presente
	mod.scale = Vector3.ONE * 0.6   # modelli normalizzati: agente e squadra con la stessa altezza
	mod.position.y = 0.04
	n.add_child(mod)
	for mi in mod.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _mat_pedine[r]
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_solo(mod, false)

func posto_unita(u: Dictionary, indice: int, totale: int) -> Vector3:
	var n := int(u["pos"])
	if n == Regole.PRESENTE:
		var b := pos_base(int(u["r"]))
		var col := indice % 4
		var riga := indice / 4
		return b + Vector3((col - 1.5) * 0.62, 0.1, -0.68 + riga * 0.5)
	var c := pos_nodo(n)
	var raggio := 0.6 if n < Regole.INV else 0.75
	var ang := TAU * float(indice) / maxf(1.0, totale) + 0.5
	return c + Vector3(cos(ang) * raggio, 0.09 if n < Regole.INV else -0.2, sin(ang) * raggio)

func _aggiorna_pedine() -> void:
	var presenti := {}
	var per_nodo := {}
	for u in R.S["unita"]:
		var chiave := int(u["pos"]) if int(u["pos"]) != Regole.PRESENTE else -100 - int(u["r"])
		if not per_nodo.has(chiave):
			per_nodo[chiave] = []
		per_nodo[chiave].append(u)
	for k in per_nodo:
		var l: Array = per_nodo[k]
		for i in l.size():
			var u: Dictionary = l[i]
			var id := int(u["id"])
			presenti[id] = true
			if not pedine.has(id):
				var f := _figura(int(u["r"]), int(u["t"]) == 1)
				add_child(f)
				f.position = posto_unita(u, i, l.size())
				pedine[id] = f
			var dest := posto_unita(u, i, l.size())
			var ped: Node3D = pedine[id]
			if ped.has_meta("anim") and bool(ped.get_meta("anim")):
				continue
			ped.position = dest
			ped.scale = Vector3.ONE * (1.0 if l.size() <= 5 else (0.8 if l.size() <= 8 else 0.62))
			var disco: MeshInstance3D = ped.get_node("disco")
			disco.material_override = mat(Color.WHITE if id == scelta_id else D.COLORE[int(u["r"])], 1.6 if id == scelta_id else 0.8, 0.1, 0.3)
	for id in pedine.keys():
		if not presenti.has(id):
			pedine[id].queue_free()
			pedine.erase(id)
	# macchine del tempo nelle basi: anelli accesi (libere) e spenti (usate)
	for r in basi:
		var b: Node3D = basi[r]
		for c in b.get_children():
			if c.has_meta("tm"):
				c.queue_free()
		var tot := int(R.S["tm"][r])
		var usate := int(R.S["tm_usate"][r])
		# le macchine del tempo della razza, in fila sul bordo davanti della base: grigie quelle già usate
		var lung := minf(0.5, 2.5 / maxf(1.0, tot))
		for i in tot:
			var libera := i >= usate
			var px := (i - (tot - 1) / 2.0) * lung
			var nave := _nave(int(r), libera, lung * 0.92)
			nave.set_meta("tm", true)
			nave.position = Vector3(px, 0.11, 0.84)
			b.add_child(nave)

var _navi := {}
func _nave(r: int, libera: bool, lung: float) -> Node3D:
	var n := Node3D.new()
	var nome: String = D.RAZZE[r]
	if not _navi.has(nome):
		_navi[nome] = load("res://assets/modelli/macchine/%s.glb" % nome)
	var k := "nave_%s_%s" % [nome, libera]
	if not mat_cache.has(k):
		var sm := ShaderMaterial.new()
		sm.shader = _shader_vivo_grigio()
		sm.set_shader_parameter("tex", load("res://assets/modelli/macchine/macchine.webp"))
		sm.set_shader_parameter("grigio", 0.0 if libera else 0.9)
		mat_cache[k] = sm
		var m2 := StandardMaterial3D.new()
		m2.albedo_texture = load("res://assets/img/macchina_%s.webp" % nome)
		m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m2.albedo_color = Color.WHITE if libera else Color(0.32, 0.33, 0.38)
		mat_cache[k + "_2d"] = m2
	var mod: Node3D = (_navi[nome] as PackedScene).instantiate()
	mod.scale = Vector3.ONE * lung
	for mi in mod.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat_cache[k]
	n.add_child(mod)
	_solo(mod, false)
	# vista 2D: l'illustrazione della macchina
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(lung * 0.95, lung * 0.95 * 0.45)
	q.mesh = qm
	q.rotation_degrees.x = -90
	q.position.y = 0.02
	q.material_override = mat_cache[k + "_2d"]
	n.add_child(q)
	_solo(q, true)
	return n

var _sh_vg: Shader
func _shader_vivo_grigio() -> Shader:
	if _sh_vg == null:
		_sh_vg = Shader.new()
		_sh_vg.code = """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float grigio = 0.0;
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 v = clamp(mix(vec3(l), c, 1.35) * 1.1, 0.0, 1.0);
	vec3 g = vec3(l) * vec3(0.5, 0.52, 0.6);
	ALBEDO = mix(v, g, grigio);
	ROUGHNESS = 0.6;
	EMISSION = mix(v * 0.3, vec3(0.0), grigio);
}
"""
	return _sh_vg

## animazione di un salto nel tempo o di uno spostamento: la pedina vola lungo il percorso
func anima(id: int, punti: Array, durata := 0.9) -> void:
	if not pedine.has(id) or punti.is_empty():
		return
	var p: Node3D = pedine[id]
	p.set_meta("anim", true)
	var tw := create_tween()
	var passo := durata / punti.size()
	for q in punti:
		var alto: Vector3 = (p.position + q) / 2.0 + Vector3(0, 0.8, 0)
		tw.tween_property(p, "position", alto, passo * 0.45).set_trans(Tween.TRANS_SINE)
		tw.tween_property(p, "position", q, passo * 0.55).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): p.set_meta("anim", false))

func lampo(pos: Vector3, col: Color, dim := 1.0) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.4 * dim
	s.height = 0.8 * dim
	m.mesh = s
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(col.r * 1.4, col.g * 1.4, col.b * 1.4, 0.9)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mt
	m.position = pos + Vector3(0, 0.3, 0)
	add_child(m)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(3, 3, 3), 0.7)
	tw.tween_property(mt, "albedo_color:a", 0.0, 0.7)
	tw.chain().tween_callback(m.queue_free)

# ------------------------------------------------------------------ evidenze

func evidenzia(nodi: Dictionary) -> void:
	for k in luci_evid.keys():
		if not nodi.has(k):
			luci_evid[k].queue_free()
			luci_evid.erase(k)
	for k in nodi:
		var col: Color = nodi[k]
		if luci_evid.has(k):
			luci_evid[k].material_override = mat(col, 2.2)
			continue
		var an := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.84 if k < Regole.INV else 0.5
		tm.outer_radius = 0.93 if k < Regole.INV else 0.6
		tm.rings = 6
		tm.ring_segments = 6
		an.mesh = tm
		an.position = pos_nodo(int(k)) + Vector3(0, 0.08, 0)
		an.rotation.y = deg_to_rad(30)
		an.material_override = mat(col, 2.2)
		add_child(an)
		luci_evid[k] = an

# ------------------------------------------------------------------ camera e tocco

var modo_2d := false
func aggiorna_camera() -> void:
	dist = clampf(dist, 6.0, 48.0)
	if modo_2d:
		# vista 2D: dall'alto, senza prospettiva; il passato in alto, il presente in basso
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = dist * 0.92
		camera.position = bersaglio + Vector3(0, 60, 0)
		camera.look_at(bersaglio, Vector3(-sin(yaw), 0, -cos(yaw)))
		return
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	pitch = clampf(pitch, deg_to_rad(18), deg_to_rad(88))
	var o := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	camera.position = bersaglio + o
	camera.look_at(bersaglio, Vector3.UP)

var stretto := false   # schermo da telefono: inquadratura più vicina
func vista(tipo: String) -> void:
	modo_2d = tipo == "2d"
	_applica_modo()
	for h in gettoni:
		if is_instance_valid(gettoni[h]):
			gettoni[h].set_meta("stato", -1)
	_aggiorna_gettoni()
	match tipo:
		"2d":
			yaw = 0.0
			dist = 33.0 * (0.8 if stretto else 1.0)
			bersaglio = Vector3(0, 0, 2.4)
		"alto":
			yaw = 0.0
			pitch = deg_to_rad(88)
			dist = 30.0
			bersaglio = Vector3(0, 0, 1.5)
		"presente":
			yaw = 0.0
			pitch = deg_to_rad(42)
			dist = 17.0
			bersaglio = Vector3(0, 0, 8.0)
		_:
			yaw = 0.0
			pitch = deg_to_rad(56)
			dist = 29.0 if not stretto else 22.0
			bersaglio = Vector3(0, 0, 3.2)
	aggiorna_camera()

func _sposta_schermo(delta: Vector2) -> void:
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var dx := Vector3(cos(yaw), 0, -sin(yaw))
	var k := dist * 0.0016
	bersaglio -= dx * delta.x * k
	bersaglio += f * delta.y * k
	bersaglio.x = clampf(bersaglio.x, -14, 14)
	bersaglio.z = clampf(bersaglio.z, -12, 14)

## gestisce un evento d'ingresso della vista 3D; ritorna vero se l'ha usato
func ingresso(e: InputEvent) -> bool:
	var g := tocco.evento(e)
	if not g.is_empty():
		if g["dita"] >= 2 or (g["sposta"] as Vector2) != Vector2.ZERO:
			if g["dita"] >= 2:
				dist /= maxf(0.5, g["zoom"])
				if not modo_2d:
					yaw += g["ruota"]
				pitch += g["inclina"] * 0.006
				_sposta_schermo(g["sposta"])
			else:
				_sposta_schermo(g["sposta"])
			aggiorna_camera()
		if g["clic"]:
			_clic(g["centro"])
		return true
	if ToccoMappa.mouse_finto(e):
		return true
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			dist *= 0.9
			aggiorna_camera()
			return true
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			dist *= 1.1
			aggiorna_camera()
			return true
		if e.pressed:
			_premuto = e.position
			_trascina = false
			_tasto = e.button_index
		else:
			if not _trascina and e.button_index == MOUSE_BUTTON_LEFT:
				_clic(e.position)
			_tasto = -1
		return true
	if e is InputEventMouseMotion and _tasto >= 0:
		if e.position.distance_to(_premuto) > 6:
			_trascina = true
		if _trascina:
			if _tasto == MOUSE_BUTTON_LEFT and not e.shift_pressed:
				_sposta_schermo(e.relative)
			else:
				if not modo_2d:
					yaw -= e.relative.x * 0.006
					pitch += e.relative.y * 0.006
			aggiorna_camera()
		return true
	if e is InputEventMagnifyGesture:
		dist /= e.factor
		aggiorna_camera()
		return true
	if e is InputEventPanGesture:
		_sposta_schermo(-e.delta * 8.0)
		aggiorna_camera()
		return true
	return false

func _clic(p: Vector2) -> void:
	if camera == null:
		return
	# prima le pedine (proiezione sullo schermo), poi le tessere
	var migliore := -1
	var md := 26.0 * clampf(25.0 / dist, 0.6, 2.0)
	for id in pedine:
		var ped: Node3D = pedine[id]
		if camera.is_position_behind(ped.global_position):
			continue
		var s := camera.unproject_position(ped.global_position + Vector3(0, 0.2, 0))
		var dd := s.distance_to(p)
		if dd < md:
			md = dd
			migliore = int(id)
	var origine := camera.project_ray_origin(p)
	var dir := camera.project_ray_normal(p)
	var nodo := -999
	if absf(dir.y) > 0.0001:
		var t := -(origine.y - 0.05) / dir.y
		var q := origine + dir * t
		var mig := 999.0
		for h in T.ESAGONI.size():
			var d2 := q.distance_to(centro(h))
			if d2 < mig:
				mig = d2
				nodo = h
		if mig > RAGGIO:
			nodo = -999
		for t2 in 7:
			if q.distance_to(pos_invenzione(t2)) < 0.7:
				nodo = Regole.INV + t2
		for r in basi:
			if q.distance_to(basi[r].position) < 1.3:
				nodo = -1
	cliccato.emit(nodo, migliore)
