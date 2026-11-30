extends Node3D

const State = preload("res://scripts/game_state.gd")
const HUD = preload("res://scripts/hud.gd")
const CYAN = Color("49ecff")
const PINK = Color("ff527c")
const GOLD = Color("ffcf75")
var game = State.new()
var camera: Camera3D
var cockpit: Node3D
var hud: Control
var player := Vector3(0, 2.3, 32)
var velocity := Vector3.ZERO
var heading: float = 0.0
var pitch: float = 0.0
var clock: float = 0.0
var fire_timer: float = 0.0
var missile_timer: float = 0.0
var wave_timer: float = 1.0
var banner: String = ""
var banner_time: float = 0.0
var shake: float = 0.0
var heat: float = 0.0
var overheated: bool = false
var paused: bool = false
var auto: bool = false
var muted: bool = false
var enemies: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var sparks: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var mats: Dictionary = {}
var sounds: Dictionary = {}
var shot_path: String = ""
var frame_limit: int = 0
var frames: int = 0
var rng := RandomNumberGenerator.new()
var engine: AudioStreamPlayer
var mouse_mode: bool = true
var finishing: bool = false
var obstacles: Array[Dictionary] = []
var world_env: Environment
var daylight: DirectionalLight3D

func _ready() -> void:
	rng.seed = 14327
	_parse_args()
	_load_best()
	_build_world()
	_build_camera()
	hud = HUD.new()
	hud.host = self
	var layer := CanvasLayer.new()
	layer.add_child(hud)
	add_child(layer)
	_load_audio()
	if auto:
		_start()
	get_tree().root.focus_exited.connect(_focus_lost)

func _parse_args() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		if args[i] == "--auto": auto = true
		if args[i] == "--shot" and i + 1 < args.size(): shot_path = args[i + 1]
		if args[i] == "--frames" and i + 1 < args.size(): frame_limit = int(args[i + 1])

func _material(color: Color, emissive: bool = false) -> StandardMaterial3D:
	var key := str(color) + str(emissive)
	if mats.has(key): return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.65
	if emissive:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.emission = color
	mats[key] = m
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, glow: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = _material(color, glow)
	node.position = pos
	parent.add_child(node)
	return node

func _orb(parent: Node3D, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	mesh.radial_segments = 12
	mesh.rings = 6
	node.mesh = mesh
	node.position = pos
	node.material_override = _material(color, true)
	parent.add_child(node)
	return node

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("090e24")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("769ac1")
	e.ambient_light_energy = 0.65
	e.fog_enabled = true
	e.fog_light_color = Color("121d38")
	e.fog_density = 0.0028
	env.environment = e
	world_env = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -25, 0)
	sun.light_color = Color("9ebaff")
	sun.light_energy = 1.4
	daylight = sun
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1800, 1800)
	ground.mesh = plane
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode unshaded; varying vec3 wp; void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } void fragment(){ vec2 p=wp.xz/8.0; vec2 w=fwidth(p); vec2 g=abs(fract(p-0.5)-0.5)/w; float line=1.0-min(min(g.x,g.y),1.0); float fade=exp(-distance(wp.xz,CAMERA_POSITION_WORLD.xz)*0.009); vec3 col=mix(vec3(0.018,0.029,0.055),vec3(0.06,0.29,0.36),line*fade*0.65); ALBEDO=col; }"
	var grid := ShaderMaterial.new()
	grid.shader = shader
	ground.material_override = grid
	add_child(ground)
	for i in range(56):
		var angle: float = TAU * i / 56.0
		var r: float = rng.randf_range(280, 420)
		var height: float = rng.randf_range(25, 110)
		var mountain := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0
		mesh.bottom_radius = rng.randf_range(24, 70)
		mesh.height = height
		mesh.radial_segments = 5
		mountain.mesh = mesh
		mountain.position = Vector3(sin(angle)*r, height/2-2, cos(angle)*r)
		mountain.material_override = _material(Color("18263f"))
		add_child(mountain)
	for i in range(24):
		var a: float = TAU * i / 24.0
		var p := Vector3(sin(a)*210, 0, cos(a)*210)
		_box(self, p + Vector3(0, 6, 0), Vector3(1.5, 12, 1.5), Color("26384d"))
		_box(self, p + Vector3(0, 12, 0), Vector3(1.6, 0.6, 1.6), CYAN, true)
	for i in range(22):
		var a: float = TAU * i / 22.0 + 0.24
		var p := Vector3(sin(a)*rng.randf_range(65, 175), 0, cos(a)*rng.randf_range(65, 175))
		var h: float = rng.randf_range(3, 15)
		obstacles.append({"pos":p,"radius":3.0,"height":h})
		_box(self, p + Vector3(0, h/2, 0), Vector3(4, h, 4), Color("1b2c42"))
		_box(self, p + Vector3(0, h, 0), Vector3(4.1, 0.14, 4.1), Color("328797"), true)
	# A distant striped planet, entirely original procedural geometry.
	_orb(self, Vector3(-200, 150, -450), 43, Color("37516e"))
	for i in range(100):
		var p := Vector3(rng.randf_range(-600, 600), rng.randf_range(85, 350), rng.randf_range(-700, -300))
		_orb(self, p, rng.randf_range(0.2, 0.65), Color("718eac"))

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 82
	camera.far = 1500
	camera.near = 0.08
	add_child(camera)
	cockpit = Node3D.new()
	camera.add_child(cockpit)
	_box(cockpit, Vector3(0, -0.94, -1.1), Vector3(2.9, 0.32, 1.3), Color("101e30"))
	for side in [-1, 1]:
		var rail := _box(cockpit, Vector3(side*1.1, -0.55, -1.2), Vector3(0.16, 0.18, 1.5), Color("304357"))
		rail.rotation.z = side * -0.2
		_box(cockpit, Vector3(side*1.1, -0.44, -1.3), Vector3(0.045, 0.025, 1.25), CYAN, true)
		_box(cockpit, Vector3(side*0.77, -0.7, -1.8), Vector3(0.24, 0.2, 0.8), Color("3b5065"))
		_box(cockpit, Vector3(side*0.77, -0.67, -2.22), Vector3(0.18, 0.11, 0.12), CYAN, true)
	_box(cockpit, Vector3(0, -0.72, -1.15), Vector3(0.65, 0.07, 0.3), Color("254957"), true)

func _load_best() -> void:
	var config := ConfigFile.new()
	if config.load("user://scores.cfg") == OK:
		game.best = int(config.get_value("scores", "best", 0))

func _save_best() -> void:
	var config := ConfigFile.new()
	config.set_value("scores", "best", game.best)
	config.save("user://scores.cfg")

func _load_audio() -> void:
	for key in ["fire", "explosion", "hit", "wave", "engine"]:
		var path: String = "res://audio/" + key + ".wav"
		if ResourceLoader.exists(path): sounds[key] = load(path)
	engine = AudioStreamPlayer.new()
	engine.volume_db = -25
	add_child(engine)
	if sounds.has("engine"):
		engine.stream = sounds.engine
		engine.finished.connect(func():
			if not muted: engine.play())
		engine.play()

func _sound(key: String, db: float = -12.0) -> void:
	if muted or not sounds.has(key): return
	var a := AudioStreamPlayer.new()
	a.stream = sounds[key]
	a.volume_db = db
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()

func _start() -> void:
	for collection in [enemies, shots, sparks, pickups]:
		for item in collection: item.node.queue_free()
		collection.clear()
	game.start()
	player = Vector3(0, 2.3, 32)
	velocity = Vector3.ZERO
	heading = 0
	pitch = 0
	heat = 0
	overheated = false
	fire_timer = 0
	missile_timer = 0
	shake = 0
	banner = ""
	banner_time = 0
	wave_timer = 0.5
	paused = false
	if not auto and mouse_mode: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _focus_lost() -> void:
	if game.status == "playing" and not auto:
		paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ENTER:
				if game.status != "playing": _start()
			KEY_ESCAPE, KEY_P:
				if game.status == "playing":
					paused = not paused
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not paused and mouse_mode else Input.MOUSE_MODE_VISIBLE
			KEY_R:
				if game.status == "over": _start()
			KEY_M:
				muted = not muted
				if muted: engine.stop()
				elif engine.stream: engine.play()
			KEY_TAB:
				mouse_mode = not mouse_mode
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mouse_mode and game.status == "playing" and not paused else Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and game.status == "title":
		_start()
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not paused:
		heading -= event.relative.x * 0.0025
		pitch = clampf(pitch - event.relative.y * 0.0018, -0.32, 0.38)

func _process(delta: float) -> void:
	if finishing: return
	var dt: float = minf(delta, 0.05)
	if not paused: clock += dt
	frames += 1
	var day: float = (sin(clock*0.015)+1)*0.5
	world_env.background_color = Color("090e24").lerp(Color("26334f"),day*0.6)
	daylight.light_energy = 0.7+day*0.8
	if not paused:
		if game.status == "playing":
			_update_player(dt)
			game.tick(dt)
			_update_enemies(dt)
			_update_shots(dt)
			_update_pickups(dt)
			if enemies.is_empty():
				wave_timer -= dt
				if wave_timer <= 0: _next_wave()
		else:
			heading += dt * 0.045
		_update_sparks(dt)
		banner_time = maxf(0, banner_time - dt)
		shake = maxf(0, shake - dt * 2)
	_update_camera(dt)
	hud.queue_redraw()
	if frame_limit > 0 and frames >= frame_limit:
		finishing = true
		_stop_audio()
		await get_tree().create_timer(0.1).timeout
		if not shot_path.is_empty():
			await RenderingServer.frame_post_draw
			var err: int = get_viewport().get_texture().get_image().save_png(shot_path)
			print("SCREENSHOT ", shot_path, " error=", err)
		print("RUN_COMPLETE frames=", frames, " wave=", game.wave, " enemies=", enemies.size(), " score=", game.score)
		get_tree().quit()

func _key(code: int) -> float:
	return 1.0 if Input.is_physical_key_pressed(code) else 0.0

func _update_player(dt: float) -> void:
	fire_timer -= dt
	missile_timer -= dt
	heat = maxf(0, heat - dt * 24)
	if overheated and heat < 30: overheated = false
	var forward := Vector3(-sin(heading), 0, -cos(heading))
	var right := Vector3(cos(heading), 0, -sin(heading))
	var thrust: float = _key(KEY_W) - _key(KEY_S)
	var strafe: float = _key(KEY_D) - _key(KEY_A)
	heading += (_key(KEY_LEFT) - _key(KEY_RIGHT)) * dt * 1.7
	pitch = clampf(pitch + (_key(KEY_UP) - _key(KEY_DOWN))*dt*0.5, -0.32, 0.38)
	var boost: bool = Input.is_physical_key_pressed(KEY_SHIFT)
	if auto:
		thrust = 0.25
		strafe = sin(clock * 0.4)*0.4
		if not enemies.is_empty():
			var nearest: Dictionary = enemies[0]
			for enemy in enemies:
				if player.distance_to(enemy.node.position) < player.distance_to(nearest.node.position): nearest = enemy
			var diff: Vector3 = nearest.node.position - player
			heading = lerp_angle(heading, atan2(-diff.x, -diff.z), dt * 3)
			pitch = lerpf(pitch, atan2(diff.y, Vector2(diff.x,diff.z).length()), dt*3)
	var target: Vector3 = (forward * thrust + right * strafe).limit_length() * (54 if boost else 31)
	velocity = velocity.lerp(target, 1-exp(-dt*3.5))
	player = _resolve_obstacles(player + velocity * dt)
	player.y = 2.3 + sin(clock*2)*0.07
	if Vector2(player.x, player.z).length() > 204:
		var clamped := Vector2(player.x, player.z).normalized()*204
		player.x = clamped.x
		player.z = clamped.y
		velocity *= 0.85
		banner = "PERIMETER LIMIT"
		banner_time = 0.5
	if (auto or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_SPACE)) and fire_timer <= 0 and not overheated:
		var direction := Vector3(-sin(heading)*cos(pitch), sin(pitch), -cos(heading)*cos(pitch))
		for side in [-1,1]: _spawn_shot(player + right*side*0.7 + forward*2, direction*160, false, false)
		fire_timer = 0.14
		heat = minf(100, heat+8)
		if heat >= 100: overheated = true
		_sound("fire", -20)
	if (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_physical_key_pressed(KEY_E)) and missile_timer <= 0 and game.missiles > 0:
		var direction := Vector3(-sin(heading)*cos(pitch), sin(pitch), -cos(heading)*cos(pitch))
		_spawn_shot(player+forward*3, direction*80, false, true)
		game.missiles -= 1
		missile_timer = 0.6
		_sound("fire", -8)

func _update_camera(dt: float) -> void:
	camera.position = player + Vector3(rng.randf_range(-shake,shake), rng.randf_range(-shake,shake), 0)*0.2
	camera.rotation = Vector3(pitch, heading, -velocity.dot(Vector3(cos(heading),0,-sin(heading)))*0.0018)
	camera.fov = lerpf(camera.fov, 82+velocity.length()*0.15, minf(1,dt*4))
	cockpit.position.y = sin(clock*7)*velocity.length()*0.0003

func _next_wave() -> void:
	var count: int = game.advance_wave()
	banner = "SECTOR %02d  /  INCOMING" % game.wave
	banner_time = 3
	_sound("wave", -12)
	for i in range(mini(count, 30)):
		var a: float = TAU*i/count + rng.randf_range(-0.2,0.2)
		var radius: float = rng.randf_range(65,145)
		_spawn_enemy(Vector3(sin(a)*radius, 2.5, cos(a)*radius), i % 3)
	wave_timer = 3

func _spawn_enemy(pos: Vector3, kind: int) -> void:
	pos = _resolve_obstacles(pos,4.0)
	var node := Node3D.new()
	add_child(node)
	node.position = pos
	var color: Color = [PINK, GOLD, Color("b194ff")][kind]
	if kind == 1:
		_box(node, Vector3.ZERO, Vector3(3.6,1.4,4.2), Color("533d38"))
		_box(node, Vector3(0,0.9,-0.6), Vector3(2,0.9,2), Color("80604a"))
		_box(node, Vector3(0,0.9,-2), Vector3(0.4,0.4,2.5), color, true)
	else:
		var body := _box(node, Vector3.ZERO, Vector3(2.7,0.65,2.7), Color("3c3055"))
		body.rotation.z = 0.12
		for side in [-1,1]:
			_box(node, Vector3(side*2,0,0.4), Vector3(1.7,0.22,1.5), Color("564567"))
			_orb(node, Vector3(side*2,-0.2,1.1), 0.26, color)
		_orb(node, Vector3(0,0.3,-1.3), 0.45, color)
	_box(node, Vector3(0,0,-1.5), Vector3(2.3,0.18,0.1), color, true)
	enemies.append({"node":node,"kind":kind,"hp":3 if kind == 1 else 2,"cooldown":rng.randf_range(1.5,4),"phase":rng.randf()*TAU})

func _update_enemies(dt: float) -> void:
	for enemy in enemies:
		var node: Node3D = enemy.node
		var diff: Vector3 = player-node.position
		var dist: float = diff.length()
		var speed: float = (8 if enemy.kind == 1 else 13) + minf(game.wave,12)
		var toward: Vector3 = diff.normalized()
		var tangent := Vector3(-toward.z,0,toward.x)
		if dist > 25: node.position += toward*speed*dt
		elif dist < 17: node.position -= toward*speed*dt
		node.position += tangent*sin(clock*0.7+enemy.phase)*speed*0.6*dt
		node.position.y = (4.0 + sin(clock*1.8+enemy.phase)*1.7) if enemy.kind == 2 else 1.8
		node.position = _resolve_obstacles(node.position,3.0)
		if dist > 0.1: node.rotation.y = atan2(-diff.x,-diff.z)
		enemy.cooldown -= dt
		if enemy.cooldown <= 0 and dist < 160:
			var aim: Vector3 = (player + velocity*dist/65.0*0.45-node.position).normalized()
			_spawn_shot(node.position+aim*3, aim*(40+minf(game.wave*2,20)), true, false)
			enemy.cooldown = rng.randf_range(2,4.5) / (1+game.wave*0.04)
		if dist < 4 and game.damage(30):
			shake = 0.8
			_sound("hit")
	_check_over()

func _spawn_shot(pos: Vector3, vel: Vector3, hostile: bool, missile: bool) -> void:
	var node := Node3D.new()
	add_child(node)
	node.position = pos
	var color: Color = PINK if hostile else (GOLD if missile else CYAN)
	_orb(node, Vector3.ZERO, 0.28 if hostile or missile else 0.12, color)
	_box(node, Vector3(0,0,0.7), Vector3(0.12,0.12,1.8), color, true)
	node.look_at(pos+vel, Vector3.UP)
	shots.append({"node":node,"vel":vel,"hostile":hostile,"missile":missile,"ttl":4.0})

func _update_shots(dt: float) -> void:
	for i in range(shots.size()-1,-1,-1):
		var shot: Dictionary = shots[i]
		var node: Node3D = shot.node
		var old: Vector3 = node.position
		if shot.missile and not enemies.is_empty():
			var target: Node3D = enemies[0].node
			for e in enemies:
				if node.position.distance_to(e.node.position) < node.position.distance_to(target.position): target = e.node
			shot.vel = (shot.vel as Vector3).lerp((target.position-node.position).normalized()*100, minf(1,dt*3))
		node.position += shot.vel*dt
		shot.ttl -= dt
		var dead: bool = shot.ttl <= 0 or node.position.y < 0
		for obstacle in obstacles:
			if old.y < obstacle.height and State.segment_hit(Vector3(old.x,0,old.z),Vector3(node.position.x,0,node.position.z),obstacle.pos,obstacle.radius):
				dead = true
				break
		if dead:
			node.queue_free()
			shots.remove_at(i)
			continue
		if shot.hostile:
			if State.segment_hit(old,node.position,player,1.6):
				dead = true
				if game.damage(22):
					shake = 1
					_sound("hit")
		else:
			for j in range(enemies.size()-1,-1,-1):
				var enemy: Dictionary = enemies[j]
				if State.segment_hit(old,node.position,enemy.node.position,2.7):
					dead = true
					enemy.hp -= 5 if shot.missile else 1
					_burst(node.position,CYAN,4)
					if enemy.hp <= 0:
						_destroy_enemy(j)
					break
		if dead:
			node.queue_free()
			shots.remove_at(i)
	_check_over()

func _destroy_enemy(index: int) -> void:
	var e: Dictionary = enemies[index]
	var pos: Vector3 = e.node.position
	_burst(pos,GOLD,22)
	game.award(250 if e.kind == 1 else 150)
	_sound("explosion", -12)
	if rng.randf() < 0.24:
		var node := Node3D.new()
		add_child(node)
		node.position = pos
		var box := _box(node,Vector3.ZERO,Vector3(1,1,1),Color("6dffb5"),true)
		box.rotation.z = PI/4
		pickups.append({"node":node,"ttl":22.0})
	e.node.queue_free()
	enemies.remove_at(index)

func _update_pickups(dt: float) -> void:
	for i in range(pickups.size()-1,-1,-1):
		var p: Dictionary = pickups[i]
		p.ttl -= dt
		p.node.rotation.y += dt*2
		p.node.position.y = 2.3+sin(clock*3)*0.5
		var dist: float = p.node.position.distance_to(player)
		if dist < 14: p.node.position = p.node.position.move_toward(player,dt*15)
		if dist < 3:
			game.shield = minf(100,game.shield+30)
			game.missiles = mini(6,game.missiles+1)
			banner = "SHIELD +30  /  MISSILE +1"
			banner_time = 1.8
		if dist < 3 or p.ttl <= 0:
			p.node.queue_free()
			pickups.remove_at(i)

func _burst(pos: Vector3, color: Color, count: int) -> void:
	for i in range(count):
		var node := _box(self,pos,Vector3.ONE*rng.randf_range(0.08,0.32),color,true)
		var vel := Vector3(rng.randf_range(-10,10),rng.randf_range(0,12),rng.randf_range(-10,10))
		sparks.append({"node":node,"vel":vel,"ttl":rng.randf_range(0.3,0.9)})

func _update_sparks(dt: float) -> void:
	for i in range(sparks.size()-1,-1,-1):
		var s: Dictionary = sparks[i]
		s.ttl -= dt
		s.vel.y -= dt*15
		s.node.position += s.vel*dt
		s.node.scale *= exp(-dt*2)
		if s.ttl <= 0:
			s.node.queue_free()
			sparks.remove_at(i)

func _resolve_obstacles(pos: Vector3, radius: float = 1.5) -> Vector3:
	for obstacle in obstacles:
		if pos.y > obstacle.height + 1: continue
		var offset := Vector2(pos.x-obstacle.pos.x,pos.z-obstacle.pos.z)
		var minimum: float = radius+obstacle.radius
		if offset.length() < minimum:
			if offset.length_squared() < 0.001: offset = Vector2.RIGHT
			offset = offset.normalized()*minimum
			pos.x = obstacle.pos.x+offset.x
			pos.z = obstacle.pos.z+offset.y
	return pos

func _stop_audio() -> void:
	for node in get_children():
		if node is AudioStreamPlayer:
			node.stop()
			node.stream = null

func _exit_tree() -> void:
	_stop_audio()
	sounds.clear()

func _check_over() -> void:
	if game.status == "over":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_save_best()
