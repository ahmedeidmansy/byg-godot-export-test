extends Node3D
## Strategy starter: an economy, fog of war, a small roster and waves of attackers.

const Kit = preload("res://scripts/kit.gd")

const BASE_POS := Vector3(0.0, 0.0, 17.0)
const ORE_PER_SEC := 12.0
const TANK_COST := 60
const SCOUT_COST := 35
const VISION := 18.0
const WAVES := 3

var base: Node3D
var camera: Camera3D
var hud: Label
var screen: CanvasLayer
var allies: Array = []
var enemies: Array = []

var ore := 90.0
var base_hp := 100.0
var wave := 0
var wave_timer := 8.0
var cool := 0.0
var playing := false
var selected = null


func _ready() -> void:
	Kit.use_arabic_font(self)
	add_child(Kit.environment(Color(0.02, 0.04, 0.08)))
	add_child(Kit.sun(1.15))
	add_child(Kit.floor(52.0, Color(0.07, 0.1, 0.15)))
	camera = Kit.camera(Vector3(0.0, 22.0, 34.0), Vector3(0.0, 0.0, 4.0))
	add_child(camera)
	hud = Kit.hud(self)
	screen = Kit.screen(self)

	base = Kit.building(4.0, 2.6, 4.0, Color(0.18, 0.42, 0.23))
	base.position = BASE_POS
	add_child(base)

	_spawn_ally(false)
	_spawn_ally(false)
	_spawn_ally(true)

	Kit.show_screen(screen, "خط الدفاع",
		"اقتصاد + ضباب حرب + موجات.\n1 = دبابة (٦٠ خام)   2 = كشّاف (٣٥ خام)   الماوس = اختيار وتحريك\nصمد ٣ موجات.",
		"ابدأ", _start)


func _spawn_ally(is_tank: bool) -> void:
	var node: Node3D
	if is_tank:
		node = Kit.tank(Color(0.25, 0.42, 0.25))
	else:
		node = Kit.box(Vector3(0.9, 1.4, 0.9), Color(0.3, 0.55, 0.3))
	node.position = BASE_POS + Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-8.0, -2.0))
	add_child(node)
	allies.append({
		"node": node,
		"hp": 140.0 if is_tank else 70.0,
		"dmg": 34.0 if is_tank else 16.0,
		"range": 9.0,
		"target": null
	})


func _spawn_wave() -> void:
	wave += 1
	var count := 2 + wave
	for i in count:
		var node: Node3D = Kit.tank(Color(0.55, 0.23, 0.23))
		node.position = Vector3(randf_range(-14.0, 14.0), 0.0, -18.0 - randf() * 6.0)
		add_child(node)
		enemies.append({"node": node, "hp": 90.0, "dmg": 12.0, "speed": 3.0 + float(wave) * 0.4})


func _start() -> void:
	for u in allies:
		u["node"].queue_free()
	for e in enemies:
		e["node"].queue_free()
	allies.clear()
	enemies.clear()
	ore = 90.0
	base_hp = 100.0
	wave = 0
	wave_timer = 8.0
	selected = null
	_spawn_ally(false)
	_spawn_ally(false)
	_spawn_ally(true)
	screen.visible = false
	playing = true


func _unhandled_input(event: InputEvent) -> void:
	if not playing:
		return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_1 and ore >= TANK_COST:
			ore -= TANK_COST
			_spawn_ally(true)
		elif event.keycode == KEY_2 and ore >= SCOUT_COST:
			ore -= SCOUT_COST
			_spawn_ally(false)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var from := camera.project_ray_origin(event.position)
		var dir := camera.project_ray_normal(event.position)
		if absf(dir.y) < 0.001:
			return
		var hit := from + dir * (-from.y / dir.y)
		var picked = null
		for u in allies:
			if (u["node"] as Node3D).position.distance_to(Vector3(hit.x, 0.0, hit.z)) < 2.2:
				picked = u
				break
		if picked != null:
			selected = picked
		elif selected != null:
			selected["target"] = Vector3(hit.x, 0.0, hit.z)


func _process(delta: float) -> void:
	if not playing:
		return

	ore += ORE_PER_SEC * delta
	cool -= delta
	wave_timer -= delta
	if wave_timer <= 0.0 and wave < WAVES and enemies.is_empty():
		wave_timer = 10.0
		_spawn_wave()

	for u in allies:
		var node: Node3D = u["node"]
		var best = null
		var best_d := 9999.0
		for e in enemies:
			var d: float = node.position.distance_to((e["node"] as Node3D).position)
			if d < best_d:
				best_d = d
				best = e
		if u["target"] != null:
			var target: Vector3 = u["target"]
			if node.position.distance_to(target) > 0.8:
				var dir := (target - node.position).normalized()
				node.position += dir * 5.0 * delta
				node.rotation.y = atan2(dir.x, dir.z)
			else:
				u["target"] = null
		elif best != null and best_d > float(u["range"]) * 0.8:
			var dir2: Vector3 = ((best["node"] as Node3D).position - node.position).normalized()
			node.position += dir2 * 3.0 * delta
			node.rotation.y = atan2(dir2.x, dir2.z)
		if best != null and best_d < float(u["range"]) and cool <= 0.0:
			best["hp"] = float(best["hp"]) - float(u["dmg"])

	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		var node: Node3D = e["node"]
		if float(e["hp"]) <= 0.0:
			node.queue_free()
			enemies.remove_at(i)
			continue
		var to_base := BASE_POS - node.position
		var d_base := to_base.length()
		if d_base > 6.0:
			var dir := to_base.normalized()
			node.position += dir * float(e["speed"]) * delta
			node.rotation.y = atan2(dir.x, dir.z)
		elif cool <= 0.0:
			base_hp -= float(e["dmg"])
		if d_base < 4.0:
			base_hp -= float(e["dmg"]) * delta * 0.6

	if cool <= 0.0:
		cool = 0.5

	_update_fog()

	var visible_enemies := 0
	for e in enemies:
		if (e["node"] as Node3D).visible:
			visible_enemies += 1

	hud.text = "الخام: %d    القاعدة: %d    الموجة: %d / %d    أعداء: %d    وحداتك: %d" % [
		int(ore), int(maxf(base_hp, 0.0)), wave, WAVES, visible_enemies, allies.size()
	]

	if base_hp <= 0.0:
		_finish(false)
	elif wave >= WAVES and enemies.is_empty():
		_finish(true)


## Fog of war: an enemy is only drawn when a friendly unit or the base can see it.
func _update_fog() -> void:
	var eyes: Array = [BASE_POS]
	for u in allies:
		eyes.append((u["node"] as Node3D).position)
	for e in enemies:
		var node: Node3D = e["node"]
		var seen := false
		for p in eyes:
			if node.position.distance_to(p) <= VISION:
				seen = true
				break
		node.visible = seen


func _finish(won: bool) -> void:
	playing = false
	if won:
		Kit.show_screen(screen, "صمدت!", "صدّيت كل الموجات.", "العب تاني", _start)
	else:
		Kit.show_screen(screen, "سقطت القاعدة", "العدو وصل.", "جرّب تاني", _start)
