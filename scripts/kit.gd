extends RefCounted
## Shared helpers for generated Godot games: materials, props, lights, camera, HUD and screens.
## Everything is procedural, so a project never needs imported assets.

static func mat(color: Color, emission := Color(0, 0, 0), metal := 0.0, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	if emission != Color(0, 0, 0):
		m.emission_enabled = true
		m.emission = emission
	return m


static func _mesh(mesh: Mesh, color: Color, emission := Color(0, 0, 0), metal := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, emission, metal)
	return mi


static func box(size: Vector3, color: Color, emission := Color(0, 0, 0)) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(b, color, emission)


static func sphere(radius: float, color: Color, emission := Color(0, 0, 0)) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	return _mesh(s, color, emission)


static func cylinder(radius: float, height: float, color: Color, metal := 0.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	return _mesh(c, color, Color(0, 0, 0), metal)


static func cone(radius: float, height: float, color: Color) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = radius
	c.height = height
	return _mesh(c, color)


static func gem(radius: float, color: Color, emission: Color) -> MeshInstance3D:
	var p := PrismMesh.new()
	p.size = Vector3(radius * 2.0, radius * 2.6, radius * 2.0)
	return _mesh(p, color, emission, 0.6)


static func floor(size: float, color: Color) -> MeshInstance3D:
	var m := PlaneMesh.new()
	m.size = Vector2(size, size)
	var mi := _mesh(m, color)
	return mi


static func tank(color: Color) -> Node3D:
	var root := Node3D.new()
	var hull := box(Vector3(2.2, 0.6, 3.0), color)
	hull.position.y = 0.45
	root.add_child(hull)
	var turret := box(Vector3(1.5, 0.6, 1.3), color.darkened(0.15))
	turret.position.y = 1.05
	root.add_child(turret)
	var barrel := cylinder(0.09, 1.8, Color(0.16, 0.18, 0.22), 0.7)
	barrel.rotation.x = PI / 2.0
	barrel.position = Vector3(0, 1.05, 1.3)
	root.add_child(barrel)
	for x in [-0.95, 0.95]:
		for z in [-1.0, 1.0]:
			var wheel := cylinder(0.32, 0.26, Color(0.1, 0.11, 0.13))
			wheel.rotation.z = PI / 2.0
			wheel.position = Vector3(x, 0.33, z)
			root.add_child(wheel)
	return root


static func ship(color: Color) -> Node3D:
	var root := Node3D.new()
	var body := cone(0.42, 2.2, color)
	body.rotation.x = -PI / 2.0
	root.add_child(body)
	var wing := box(Vector3(2.2, 0.08, 0.7), color.darkened(0.35))
	wing.position.z = 0.3
	root.add_child(wing)
	return root


static func tree(scale := 1.0) -> Node3D:
	var root := Node3D.new()
	var trunk := cylinder(0.16 * scale, 1.4 * scale, Color(0.42, 0.29, 0.18))
	trunk.position.y = 0.7 * scale
	root.add_child(trunk)
	var crown := cone(0.95 * scale, 1.9 * scale, Color(0.18, 0.42, 0.23))
	crown.position.y = 2.0 * scale
	root.add_child(crown)
	return root


static func rock(scale := 1.0) -> MeshInstance3D:
	var r := sphere(0.7 * scale, Color(0.35, 0.38, 0.43))
	r.scale = Vector3(1.0, 0.7, 1.0)
	return r


static func building(w: float, h: float, d: float, color: Color) -> Node3D:
	var root := Node3D.new()
	var body := box(Vector3(w, h, d), color)
	body.position.y = h * 0.5
	root.add_child(body)
	var rows := maxi(1, int(h / 2.0))
	for i in rows:
		var win := box(Vector3(w * 0.7, 0.24, 0.06), Color(1.0, 0.82, 0.4), Color(0.33, 0.25, 0.0))
		win.position = Vector3(0, 1.1 + float(i) * 2.0, d * 0.5 + 0.03)
		root.add_child(win)
	return root


static func sun(energy := 1.25) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-58.0, -32.0, 0.0)
	l.light_energy = energy
	return l


static func environment(sky: Color, ambient := Color(0.45, 0.6, 0.85)) -> WorldEnvironment:
	var w := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambient
	e.ambient_light_energy = 0.7
	w.environment = e
	return w


static func camera(position: Vector3, look_at := Vector3.ZERO) -> Camera3D:
	var c := Camera3D.new()
	c.look_at_from_position(position, look_at, Vector3.UP)
	return c


static func hud(root: Node) -> Label:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var label := Label.new()
	label.position = Vector2(26.0, 18.0)
	label.add_theme_font_size_override("font_size", 22)
	layer.add_child(label)
	return label


## A start / win / lose screen. Returns the layer; use show_screen() to fill it.
static func screen(root: Node) -> CanvasLayer:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.08, 0.93)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(580.0, 0.0)
	col.add_theme_constant_override("separation", 16)
	center.add_child(col)
	var title := Label.new()
	title.name = "Title"
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var body := Label.new()
	body.name = "Body"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(body)
	var button := Button.new()
	button.name = "Button"
	button.custom_minimum_size = Vector2(240.0, 56.0)
	col.add_child(button)
	return layer


static func show_screen(layer: CanvasLayer, title: String, body: String, button: String, on_press: Callable) -> void:
	var t := layer.find_child("Title", true, false) as Label
	var b := layer.find_child("Body", true, false) as Label
	var btn := layer.find_child("Button", true, false) as Button
	if t:
		t.text = title
	if b:
		b.text = body
	if btn:
		btn.text = button
		for conn in btn.pressed.get_connections():
			btn.pressed.disconnect(conn["callable"])
		btn.pressed.connect(on_press)
	layer.visible = true


## Loads the bundled Arabic font straight from disk, so no import step is needed.
static func use_arabic_font(root: Node) -> void:
	var path := "res://assets/fonts/NotoSansArabic.ttf"
	if not FileAccess.file_exists(path):
		return
	var font := FontFile.new()
	if font.load_dynamic_font(path) != OK:
		return
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 18
	var win := root.get_window()
	if win:
		win.theme = theme


static func rgb(r: float, g: float, b: float) -> Color:
	return Color(r, g, b)
