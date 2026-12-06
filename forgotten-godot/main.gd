extends Node3D
var intro_time := 0.0
var intro_legs: Array[Node3D] = []
var intro_active := true
var intro_set: Node3D
var intro_bus: Node3D
var intro_girl: Node3D
var intro_toy: Node3D
var intro_children: Node3D
var intro_car: Node3D
var intro_ui: CanvasLayer
var intro_fade: ColorRect
var game_ui: CanvasLayer
var hero: CharacterBody3D
var camera: Camera3D
var legs: Array[Node3D] = []
var phase := 0.0
var crates: Array[RigidBody3D] = []
var gate: StaticBody3D
var hint: Label
var opened := false
var supplies: Dictionary = {}
var collected: Array[String] = []
var repaired := false
var arm: Node3D
var rain: GPUParticles3D
var visual: Node3D
var finished := false
var touch := {"left": false, "right": false, "jump": false, "act": false}
func material(c: Color) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.92
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	return m
func mesh_box(parent: Node3D, p: Vector3, size: Vector3, c: Color):
	var n = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = size
	n.mesh = b
	n.material_override = material(c)
	parent.add_child(n)
	n.position = p
	return n
func solid(p: Vector3, size: Vector3, c: Color, movable := false):
	var n: PhysicsBody3D
	if movable:
		n = RigidBody3D.new()
		n.mass = 2
		crates.append(n as RigidBody3D)
	else:
		n = StaticBody3D.new()
	add_child(n)
	n.position = p
	mesh_box(n, Vector3.ZERO, size, c)
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	n.add_child(col)
	return n
func ball(parent: Node3D, p: Vector3, size: Vector3, c: Color):
	var n = MeshInstance3D.new()
	n.mesh = SphereMesh.new()
	n.material_override = material(c)
	parent.add_child(n)
	n.position = p
	n.scale = size
	return n
func _ready():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#303c50")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#c4cce1")
	env.environment.ambient_light_energy = 0.72
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color("#53647a")
	env.environment.fog_density = 0.028
	add_child(env)
	var sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-48,-35,0)
	sun.light_color = Color("#b9b9aa")
	sun.shadow_enabled = true
	sun.light_energy = 0.85
	solid(Vector3(20,-0.25,0),Vector3(48,0.5,5),Color("#55596a"))
	for i in range(24):
		var x = float(i)*2-3
		solid(Vector3(x,3,-3),Vector3(1.97,6,0.5),Color("#78615c").lightened(float(i%4)*0.035))
		for j in range(8):
			mesh_box(self,Vector3(x,float(j)*0.65+0.3,-2.73),Vector3(1.94,0.025,0.03),Color("#292e36"))
		if i%4==0:
			mesh_box(self,Vector3(x,3,-2.6),Vector3(0.18,6,0.18),Color("#727b80"))
			var lamp = OmniLight3D.new()
			add_child(lamp)
			lamp.position = Vector3(x,3,-1.8)
			lamp.light_color = Color("#e8b477")
			lamp.omni_range = 5
			lamp.light_energy = 0.85
	for x in [5,13,22,30]:
		solid(Vector3(x,0.4,0),Vector3(0.8,0.8,1.0),Color("#74614c"),true)
	gate = solid(Vector3(35,1.5,0),Vector3(0.3,3,5),Color("#494139"))
	hero = CharacterBody3D.new()
	add_child(hero)
	hero.position = Vector3(0,0.6,0)
	var col = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.radius = 0.23
	capsule.height = 1.0
	hero.floor_snap_length = 0.18
	col.shape = capsule
	hero.add_child(col)
	visual = Node3D.new()
	hero.add_child(visual)
	build_cartoon_bear()
	build_details()
	landscape_pass()
	street_pass()
	industrial_pass()
	art_pass()
	cartoon_environment()
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(2,2.4,6)
	camera.look_at(Vector3(2,1,0))
	camera.current = true
	camera.fov = 48.0
	var grade = CanvasLayer.new()
	grade.layer = 0
	add_child(grade)
	var overlay = ColorRect.new()
	grade.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grading = ShaderMaterial.new()
	grading.shader = preload("res://cartoon_grade.gdshader")
	overlay.material = grading
	var ui = CanvasLayer.new()
	game_ui = ui
	ui.layer = 2
	add_child(ui)
	hint = Label.new()
	ui.add_child(hint)
	hint.position = Vector2(20,20)
	hint.text = "Глава 1. Обочина — найди лапу, иглу и нитку"
	for i in range(4):
		var key = ["left","right","act","jump"][i]
		var button = Button.new()
		ui.add_child(button)
		button.text = ["<",">","Действие","Прыжок"][i]
		button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT if i<2 else Control.PRESET_BOTTOM_RIGHT)
		button.offset_left = 18+i*155 if i<2 else -330+(i-2)*155
		button.offset_right = button.offset_left+145
		button.offset_top = -190
		button.offset_bottom = -25
		button.add_theme_font_size_override("font_size", 30 if i>=2 else 48)
		button.focus_mode = Control.FOCUS_NONE
		button.button_down.connect(func(): touch[key]=true)
		button.button_up.connect(func(): touch[key]=false)
	start_intro()
func build_details():
	var rng = RandomNumberGenerator.new()
	rng.seed = 187
	for i in range(48):
		var x = float(i)-3
		mesh_box(self,Vector3(x,0.06,-1.85),Vector3(0.97,0.12,0.32),Color("#777778"))
		for j in range(3):
			var brick = Color("#8d6c60").lightened(rng.randf_range(-0.08,0.08))
			mesh_box(self,Vector3(x+float(j%2)*0.18,0.45+float(j)*0.35,-2.46),Vector3(0.92,0.29,0.12),brick)
		if i%3==0:
			var puddle = mesh_box(self,Vector3(x,0.012,rng.randf_range(-1.3,1.3)),Vector3(rng.randf_range(0.5,1.5),0.015,0.65),Color("#364954"))
			puddle.material_override.roughness = 0.13
	for x in [8,19,29]:
		mesh_box(self,Vector3(x,2.1,-2.42),Vector3(1.6,2.1,0.12),Color("#252c36"))
		for j in range(4):
			mesh_box(self,Vector3(x-0.6+j*0.4,2.1,-2.3),Vector3(0.055,2.1,0.12),Color("#77737a"))
	for crate in crates:
		for side in [-1,1]:
			mesh_box(crate,Vector3(side*0.31,0,0.51),Vector3(0.12,0.8,0.04),Color("#453a32"))
		for j in range(3):
			mesh_box(crate,Vector3(0,-0.25+j*0.25,0.52),Vector3(0.8,0.025,0.04),Color("#44362b"))
	for i in range(3):
		var names = ["Лапа","Игла","Нитка"]
		var item = Node3D.new()
		add_child(item)
		item.position = Vector3([3,16,26][i],0.22,0)
		if i==0:
			ball(item,Vector3.ZERO,Vector3(0.22,0.45,0.24),Color("#778b9c"))
		elif i==1:
			mesh_box(item,Vector3.ZERO,Vector3(0.32,0.025,0.025),Color("#c5d2dc"))
		else:
			ball(item,Vector3.ZERO,Vector3(0.22,0.22,0.22),Color("#b8936b"))
		var tag = Label3D.new()
		item.add_child(tag)
		tag.position.y = 0.5
		tag.text = names[i]
		tag.font_size = 24
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		supplies[names[i]] = item
	solid(Vector3(32,1.6,-0.6),Vector3(2.4,0.16,2.0),Color("#544b42"))
	mesh_box(self,Vector3(31,0.8,-1.4),Vector3(0.14,1.6,0.14),Color("#544b42"))
	mesh_box(self,Vector3(33,0.8,-1.4),Vector3(0.14,1.6,0.14),Color("#544b42"))
	rain = GPUParticles3D.new()
	add_child(rain)
	rain.amount = 420
	rain.lifetime = 1.1
	var pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(7,0.2,3)
	pm.direction = Vector3(-0.15,-1,0)
	pm.spread = 4
	pm.initial_velocity_min = 5
	pm.initial_velocity_max = 7
	pm.gravity = Vector3(0,-3,0)
	rain.process_material = pm
	var drop = BoxMesh.new()
	drop.size = Vector3(0.004,0.16,0.004)
	drop.material = material(Color("#666e69"))
	rain.draw_pass_1 = drop
func _physics_process(dt):
	if intro_active:
		advance_intro(dt)
		return
	var direction: float = float(Input.is_physical_key_pressed(KEY_D) or touch.right)-float(Input.is_physical_key_pressed(KEY_A) or touch.left)
	hero.velocity.x = move_toward(hero.velocity.x,direction*2.8,dt*12)
	hero.velocity.y -= 9.8*dt
	if hero.is_on_floor() and (Input.is_physical_key_pressed(KEY_SPACE) or touch.jump):
		hero.velocity.y = 6.8
	hero.move_and_slide()
	hero.position.z = 0
	if direction != 0:
		visual.rotation.y = lerp_angle(visual.rotation.y,direction*0.85,dt*8)
	rain.position = Vector3(hero.position.x,5,0)
	var act: bool = Input.is_physical_key_pressed(KEY_E) or touch.act
	for key in supplies.keys():
		var item: Node3D = supplies[key]
		if is_instance_valid(item) and act and hero.position.distance_to(item.position)<1.1:
			collected.append(key)
			supplies.erase(key)
			item.queue_free()
			hint.text = "Найдено: "+key+"  |  "+str(collected.size())+"/3"
	if act and hero.position.x>30 and hero.position.x<34 and collected.size()==3 and not repaired:
		repaired = true
		arm.show()
		hint.text = "Лапа пришита. Теперь можно открыть проход."
	if hero.position.x>39 and not finished:
		finished = true
		hint.text = "Глава 1 завершена. Продолжение — ливневая канализация."
	if abs(hero.velocity.x)>0.1 and hero.is_on_floor():
		phase += abs(hero.velocity.x)*dt*6
	for i in range(legs.size()):
		legs[i].rotation.z = lerpf(legs[i].rotation.z,sin(phase+i*PI)*0.55 if abs(direction)>0 and hero.is_on_floor() else 0.0,minf(dt*14,1.0))
	visual.position.y = lerpf(visual.position.y,absf(sin(phase))*0.045 if abs(direction)>0 and hero.is_on_floor() else 0.0,minf(dt*12,1.0))
	for crate in crates:
		if (Input.is_physical_key_pressed(KEY_E) or touch.act) and hero.position.distance_to(crate.position)<1.4:
			crate.apply_central_force(Vector3(direction*18,0,0))
	if hero.position.x>32 and (Input.is_physical_key_pressed(KEY_E) or touch.act) and not opened and repaired:
		opened = true
		gate.queue_free()
		hint.text = "Проход открыт. Продолжай путь."
	camera.position = camera.position.lerp(Vector3(hero.position.x+1.25,2.1,6.4),dt*4)
	camera.look_at(Vector3(camera.position.x,1.55,0))
	if hero.position.y < -5:
		hero.position = Vector3(0,1,0)

func art_pass():
	var shader = preload("res://painted.gdshader")
	var rng = RandomNumberGenerator.new()
	rng.seed = 83
	for x in [1,11,21,31,41]:
		var facade = mesh_box(self,Vector3(x,4.7,-3.15),Vector3(9.8,3.8,0.65),Color("#716579"))
		for j in range(3):
			var wx = x-3+j*3
			mesh_box(self,Vector3(wx,4.7,-2.77),Vector3(1.05,1.65,0.13),Color("#181e29"))
			for k in [-1,1]:
				mesh_box(self,Vector3(wx+k*0.53,4.7,-2.66),Vector3(0.09,1.8,0.12),Color("#65636a"))
			mesh_box(self,Vector3(wx,4.7,-2.65),Vector3(1.12,0.07,0.12),Color("#65636a"))
			if j==1:
				var glow = mesh_box(self,Vector3(wx,4.3,-2.69),Vector3(0.87,0.64,0.04),Color("#a87a4c"))
				glow.material_override.emission_enabled = true
				glow.material_override.emission = Color("#80502c")
		mesh_box(self,Vector3(x,3.1,-2.6),Vector3(9.8,0.15,0.4),Color("#55515a"))
	for i in range(32):
		var x = rng.randf_range(-2,43)
		var z = rng.randf_range(-1.6,-0.9)
		var scrap = mesh_box(self,Vector3(x,0.035,z),Vector3(rng.randf_range(0.08,0.3),0.035,0.12),Color("#77716a"))
		scrap.rotation.y = rng.randf_range(-3,3)
	for x in [7,24,38]:
		var pole = mesh_box(self,Vector3(x,2.1,-1.7),Vector3(0.09,4.2,0.09),Color("#343943"))
		mesh_box(self,Vector3(x,4.15,-1.35),Vector3(0.12,0.12,0.8),Color("#343943"))
		var bulb = mesh_box(self,Vector3(x,4.05,-0.98),Vector3(0.28,0.13,0.36),Color("#ffce88"))
		bulb.material_override.emission_enabled = true
		bulb.material_override.emission = Color("#ffb85c")
		var light = SpotLight3D.new()
		add_child(light)
		light.position = Vector3(x,4,-0.98)
		light.rotation_degrees.x = -90
		light.light_color = Color("#ffcc91")
		light.light_energy = 2.4
		light.spot_range = 7
		light.spot_angle = 48
	for node in find_children("*","MeshInstance3D",true,false):
		var old = node.material_override
		if old is StandardMaterial3D and not old.emission_enabled:
			var mat = ShaderMaterial.new()
			mat.shader = shader
			mat.set_shader_parameter("tint",old.albedo_color)
			mat.set_shader_parameter("wetness",0.85 if old.roughness<0.3 else 0.18)
			node.material_override = mat

func landscape_pass():
	var rng = RandomNumberGenerator.new()
	rng.seed = 932
	for i in range(23):
		var x = float(i)*2-3
		mesh_box(self,Vector3(x,-0.12,2.7),Vector3(1.97,0.22,0.8),Color("#81776a"))
		mesh_box(self,Vector3(x,-0.35,5),Vector3(2,0.3,4),Color("#383632"))
		for j in range(3):
			var stone = ball(self,Vector3(x+rng.randf_range(-0.7,0.7),0.025,rng.randf_range(-1.5,-1.0)),Vector3(0.13,0.07,0.12),Color("#807565"))
			stone.rotation.y = rng.randf()*6
		if i%3==0:
			for j in range(7):
				var blade = mesh_box(self,Vector3(x+j*0.06,0.12,-1.72),Vector3(0.025,rng.randf_range(0.12,0.35),0.025),Color("#383e31"))
				blade.rotation.z = rng.randf_range(-0.4,0.4)
	for i in range(12):
		var h = rng.randf_range(5,12)
		mesh_box(self,Vector3(i*5-8,h/2,-9),Vector3(4.6,h,3),Color("#403b38"))
		for j in range(4):
			mesh_box(self,Vector3(i*5-8,1.5+j*1.1,-7.45),Vector3(0.5,0.65,0.05),Color("#a17b4e"))
	for x in [20]:
		var trunk = mesh_box(self,Vector3(x,1.4,-2.05),Vector3(0.18,2.8,0.18),Color("#514335"))
		for j in range(5):
			ball(self,Vector3(x+rng.randf_range(-0.6,0.6),2.6+rng.randf_range(0,0.6),-2.0),Vector3(0.8,0.65,0.65),Color("#353b30"))
	var patch = ball(visual,Vector3(-0.17,0.49,0.235),Vector3(0.24,0.28,0.09),Color("#434b50"))
	ball(visual,Vector3(-0.14,0.53,0.29),Vector3(0.105,0.11,0.035),Color("#171719"))
	ball(visual,Vector3(0.14,0.53,0.29),Vector3(0.085,0.09,0.055),Color("#211d19"))
	var glint = ball(visual,Vector3(0.155,0.55,0.32),Vector3(0.025,0.025,0.012),Color("#ddd4c2"))
	glint.material_override.emission_enabled = true
	glint.material_override.emission = Color("#a49b88")
	ball(visual,Vector3(0,0.24,0),Vector3(0.52,0.13,0.44),Color("#50463b"))
	ball(visual,Vector3(0.10,-0.07,0.22),Vector3(0.24,0.26,0.055),Color("#46565b"))
	for side in [-1,1]:
		mesh_box(visual,Vector3(side*0.18,0.04,0.23),Vector3(0.055,0.43,0.04),Color("#65503c"))
		ball(visual,Vector3(side*0.25,0.72,0.085),Vector3(0.13,0.14,0.04),Color("#8c8375"))
	for j in range(7):
		var stitch = mesh_box(visual,Vector3(-0.24+j*0.027,0.64-j*0.025,0.245),Vector3(0.045,0.012,0.025),Color("#b7aa91"))
		stitch.rotation.z = 0.6

func cylinder_part(parent: Node3D, p: Vector3, radius: float, h: float, c: Color):
	var n = MeshInstance3D.new()
	var m = CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = h
	m.radial_segments = 20
	n.mesh = m
	n.material_override = material(c)
	parent.add_child(n)
	n.position = p
	return n
func street_pass():
	for x in [4,18,28,40]:
		var bin = solid(Vector3(x,0.48,-1.05),Vector3(0.65,0.96,0.65),Color("#494d39"))
		bin.get_child(0).hide()
		cylinder_part(bin,Vector3.ZERO,0.33,0.96,Color("#4c503d"))
		cylinder_part(bin,Vector3(0,0.49,0),0.38,0.08,Color("#77715e"))
		for j in range(3):
			cylinder_part(bin,Vector3(0,-0.3+j*0.3,0),0.345,0.035,Color("#756452"))
	for x in [12,25,36]:
		cylinder_part(self,Vector3(x,0.018,0.7),0.48,0.025,Color("#514c43"))
		for j in range(7):
			mesh_box(self,Vector3(x-0.3+j*0.1,0.035,0.7),Vector3(0.025,0.018,0.6),Color("#282824"))
	for x in [23]:
		var car = Node3D.new()
		add_child(car)
		car.position = Vector3(x,0,4.7)
		mesh_box(car,Vector3(0,0.65,0),Vector3(3.2,0.65,1.5),Color("#655047"))
		mesh_box(car,Vector3(-0.2,1.15,0),Vector3(1.7,0.45,1.3),Color("#333b3d"))
		for side in [-1,1]:
			for end in [-1,1]:
				var wheel = cylinder_part(car,Vector3(end*1.05,0.36,side*0.73),0.34,0.18,Color("#242322"))
				wheel.rotation_degrees.x = 90
		for side in [-1,1]:
			var lamp = mesh_box(car,Vector3(1.62,0.72,side*0.48),Vector3(0.04,0.2,0.36),Color("#e4c28d"))
			lamp.material_override.emission_enabled = true
			lamp.material_override.emission = Color("#d6aa73")
func cloth_pass():
	var shader = preload("res://cloth.gdshader")
	for n in visual.find_children("*","MeshInstance3D",true,false):
		var old = n.material_override
		if old is ShaderMaterial:
			var c: Color = old.get_shader_parameter("tint")
			if c.get_luminance()>0.12:
				var mat = ShaderMaterial.new()
				mat.shader = shader
				mat.set_shader_parameter("tint",c)
				n.material_override = mat

func industrial_pass():
	# Distinct architectural spaces rather than repeating a single wall.
	for x in [2,3,4,5,6]:
		mesh_box(self,Vector3(x,0.12,-1.35),Vector3(0.94,0.24,0.7),Color("#514f45"))
	for x in [10,11,12,13,14,15]:
		mesh_box(self,Vector3(x,2.7,-2.36),Vector3(0.96,5.4,0.22),Color("#393c38"))
		for j in range(5):
			mesh_box(self,Vector3(x,0.55+j*1.1,-2.22),Vector3(0.96,0.035,0.06),Color("#232623"))
	for x in [10,15]:
		mesh_box(self,Vector3(x,2.8,-2.0),Vector3(0.28,5.6,0.4),Color("#282b29"))
	for x in [17,18,19,20,21]:
		for j in range(5):
			mesh_box(self,Vector3(x-0.4+j*0.2,1.25,-1.9),Vector3(0.035,2.5,0.035),Color("#292d2a"))
		mesh_box(self,Vector3(x,2.48,-1.9),Vector3(1,0.06,0.08),Color("#292d2a"))
	for x in [25,26,27,28,29]:
		mesh_box(self,Vector3(x,3.8,-1.1),Vector3(0.98,0.25,2.6),Color("#2b2e2b"))
	for x in [25,29]:
		mesh_box(self,Vector3(x,1.9,-0.95),Vector3(0.16,3.8,0.16),Color("#343632"))
	for x in [6,16,24,34]:
		var pipe = cylinder_part(self,Vector3(x,2.5,-2.1),0.14,5,Color("#4b4d46"))
		for j in range(3):
			cylinder_part(self,Vector3(x,0.8+j*1.6,-2.1),0.18,0.09,Color("#292c29"))
	for x in [14,27,34]:
		var light = SpotLight3D.new()
		add_child(light)
		light.position = Vector3(x,3.6,-1.4)
		light.rotation_degrees = Vector3(-65,180,0)
		light.light_color = Color("#d5d4bd")
		light.light_energy = 2.8
		light.spot_range = 6
		light.spot_angle = 33
		light.shadow_enabled = true
	# A physical stepped route with a low ramp.
	var ramp = solid(Vector3(11,0.16,0),Vector3(2.2,0.2,1.8),Color("#625e50"))
	ramp.rotation_degrees.z = 8
	solid(Vector3(12.8,0.31,0),Vector3(1.4,0.62,1.8),Color("#57554c"))
	solid(Vector3(14,0.16,0),Vector3(1,0.32,1.8),Color("#57554c"))

func start_intro():
	game_ui.hide()
	intro_set = Node3D.new()
	add_child(intro_set)
	intro_set.position = Vector3(-100,0,0)
	mesh_box(intro_set,Vector3(0,-0.2,0),Vector3(45,0.4,12),Color("#343632"))
	for i in range(12):
		mesh_box(intro_set,Vector3(i*3-18,3,-5),Vector3(2.9,6,2),Color("#454741"))
		mesh_box(intro_set,Vector3(i*3-18,2,-3.95),Vector3(0.7,1.4,0.05),Color("#797361"))
	intro_bus = Node3D.new()
	intro_set.add_child(intro_bus)
	mesh_box(intro_bus,Vector3(0,0.65,0),Vector3(7,0.55,2.4),Color("#b77947"))
	mesh_box(intro_bus,Vector3(0,2.45,0),Vector3(7,0.18,2.4),Color("#e4c69c"))
	mesh_box(intro_bus,Vector3(0,1.5,-1.15),Vector3(7,1.8,0.12),Color("#a3b6b1"))
	for x in [-3.4,-1.7,0,1.7,3.4]:
		mesh_box(intro_bus,Vector3(x,1.65,1.12),Vector3(0.12,1.55,0.12),Color("#74776e"))
	for x in [-2.4,0,2.4]:
		mesh_box(intro_bus,Vector3(x,1.1,-0.4),Vector3(0.8,0.22,0.9),Color("#477c82"))
		mesh_box(intro_bus,Vector3(x-0.35,1.5,-0.4),Vector3(0.16,0.8,0.9),Color("#477c82"))
	for x in [-2.3,2.3]:
		for z in [-1.1,1.1]:
			var wheel = cylinder_part(intro_bus,Vector3(x,0.42,z),0.42,0.24,Color("#242624"))
			wheel.rotation_degrees.x = 90
	for x in [-2.4,0.0,2.4]:
		var cabin = OmniLight3D.new()
		intro_bus.add_child(cabin)
		cabin.position = Vector3(x,2.22,0.55)
		cabin.light_color = Color("#ffe4bb")
		cabin.light_energy = 2.5
		cabin.omni_range = 4.5
		var fixture = mesh_box(intro_bus,Vector3(x,2.33,0.2),Vector3(0.9,0.045,0.25),Color("#fff0d4"))
		fixture.material_override.emission_enabled = true
		fixture.material_override.emission = Color("#ffe4bb")
	for x in [-2.4,0.0,2.4]:
		plush(intro_bus,Vector3(x,1.23,-0.4),Vector3(0.77,0.19,0.87),Color("#639b9e"))
		plush(intro_bus,Vector3(x-0.26,1.56,-0.4),Vector3(0.24,0.74,0.87),Color("#639b9e"))
	for x in [-3.1,-1.5,1.5,3.1]:
		var pole = cylinder_part(intro_bus,Vector3(x,1.63,0.73),0.025,1.45,Color("#d5aa62"))
	intro_girl = intro_person(intro_bus,Color("#d4a044"),true)
	intro_girl.position = Vector3(-0.2,1.15,-0.3)
	intro_children = Node3D.new()
	intro_bus.add_child(intro_children)
	for i in range(2):
		var child = intro_person(intro_children,Color("#424b48"))
		child.position = Vector3(1.7+i*0.8,0.95,-0.3)
	intro_toy = visual.duplicate() as Node3D
	intro_bus.add_child(intro_toy)
	intro_toy.scale = Vector3.ONE*0.35
	intro_toy.position = Vector3(0.0,1.67,0.22)
	intro_car = Node3D.new()
	intro_set.add_child(intro_car)
	mesh_box(intro_car,Vector3(0,0.55,0),Vector3(3.6,0.7,1.6),Color("#444541"))
	mesh_box(intro_car,Vector3(-0.3,1.05,0),Vector3(1.8,0.5,1.45),Color("#282f30"))
	intro_car.hide()
	intro_ui = CanvasLayer.new()
	intro_ui.layer = 3
	add_child(intro_ui)
	intro_fade = ColorRect.new()
	intro_ui.add_child(intro_fade)
	intro_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_fade.color = Color.BLACK
	intro_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skip = Button.new()
	intro_ui.add_child(skip)
	skip.text = "Пропустить"
	skip.position = Vector2(18,18)
	skip.custom_minimum_size = Vector2(130,48)
	skip.pressed.connect(end_intro)
func intro_person(parent: Node3D,c: Color,girl := false):
	var n = Node3D.new()
	parent.add_child(n)
	var skin = Color("#c9a48a")
	plush(n,Vector3(0,0.82,0),Vector3(0.49,0.51,0.43),skin)
	plush(n,Vector3(0,0.94,-0.035),Vector3(0.39,0.25,0.37),Color("#49392e"))
	for side in [-1,1]:
		plush(n,Vector3(side*0.105,0.85,0.202),Vector3(0.112,0.09,0.045),Color("#e2d9c9"))
		plush(n,Vector3(side*0.105,0.85,0.229),Vector3(0.058,0.069,0.024),Color("#37352f"))
		plush(n,Vector3(side*0.18,0.81,0),Vector3(0.065,0.1,0.07),skin)
		if girl:
			plush(n,Vector3(side*0.16,0.68,-0.08),Vector3(0.12,0.4,0.19),Color("#49392e"))
	plush(n,Vector3(0,0.8,0.20),Vector3(0.055,0.075,0.065),skin)
	plush(n,Vector3(0,0.735,0.18),Vector3(0.085,0.023,0.025),Color("#94695e"))
	plush(n,Vector3(0,0.59,0),Vector3(0.15,0.19,0.15),skin)
	plush(n,Vector3(0,0.39,0),Vector3(0.48,0.65,0.35),c)
	for side in [-1,1]:
		var limb = Node3D.new()
		n.add_child(limb)
		limb.position = Vector3(side*0.14,0.16,0)
		plush(limb,Vector3(0,-0.19,0),Vector3(0.18,0.53,0.19),Color("#43546b"))
		plush(limb,Vector3(0,-0.42,0.06),Vector3(0.22,0.14,0.31),Color("#725044"))
		if girl:
			intro_legs.append(limb)
		plush(n,Vector3(side*0.27,0.4,0.08),Vector3(0.15,0.45,0.17),c)
		plush(n,Vector3(side*0.27,0.17,0.12),Vector3(0.12,0.15,0.12),skin)
	for side in [-1,1]:
		plush(n,Vector3(side*0.108,0.87,0.245),Vector3(0.019,0.021,0.009),Color("#fff5e5"))
		var brow = plush(n,Vector3(side*0.105,0.925,0.195),Vector3(0.095,0.025,0.025),Color("#49392e"))
		brow.rotation.z = side*0.12
		plush(n,Vector3(side*0.15,0.785,0.185),Vector3(0.07,0.035,0.025),skin.lerp(Color("#dc8578"),0.45))
	if girl:
		for i in range(7):
			var lock = plush(n,Vector3(-0.19+i*0.055,1.0-i*0.009,0.11),Vector3(0.13,0.22,0.18),Color("#59402f"))
			lock.rotation.z = -0.5
		for i in range(3):
			plush(n,Vector3(0,0.24+i*0.13,0.18),Vector3(0.045,0.045,0.025),Color("#76532e"))
	return n
func advance_intro(dt: float):
	intro_time += dt
	var t = intro_time
	var base = intro_set.position
	var eye = Vector3(0,2.5,8)
	var target = Vector3(0,1.3,0)
	intro_bus.position.x = -6.0+minf(t,10.0)*0.6
	if t>=10 and t<20:
		eye = Vector3(0.45,1.98,2.35)
		target = Vector3(0,1.83,0)
	elif t>=20 and t<30:
		intro_girl.position.x = -0.2-(t-20)*0.45
		intro_girl.rotation.y = -0.8
		for i in range(intro_legs.size()):
			intro_legs[i].rotation.x = sin((t-20)*9+i*PI)*0.55
		intro_girl.position.y = 1.15+absf(sin((t-20)*9))*0.035
		eye = Vector3(-1.5,2.3,5.5)
	elif t>=30 and t<40:
		intro_girl.hide()
		intro_toy.position = Vector3(1.5,1.65,0.15)
		intro_children.position.x = -0.4
		eye = Vector3(2.5,2.0,3.5)
		target = Vector3(1.5,1.65,0)
		if t>37:
			intro_toy.position = Vector3(1.5,1.65-(t-37)*0.5,(t-37)*0.85)
			intro_toy.rotation.z = (t-37)*1.6
	elif t>=40 and t<47:
		intro_bus.hide()
		if intro_toy.get_parent()!=intro_set:
			intro_toy.reparent(intro_set,false)
		intro_toy.position = Vector3(1.5,0.15,2.6)
		intro_car.show()
		intro_car.position = Vector3(-9+(t-40)*3,0,2.6)
		eye = Vector3(3,1.2,6)
		target = Vector3(1.5,0.2,2.6)
	elif t>=47:
		intro_set.hide()
		base = Vector3.ZERO
		visual.rotation.z = lerpf(1.45,0.0,clampf((t-53)/10,0,1))
		eye = Vector3(0.8,0.8,2.8).lerp(Vector3(1.7,2.6,9),clampf((t-57)/8,0,1))
		target = Vector3(0,0.6,0)
	camera.position = base+eye
	camera.look_at(base+target)
	rain.position = base+Vector3(0,5,0)
	intro_fade.color.a = maxf(clampf(1-t/2,0,1),clampf(1-absf(t-46)/1.2,0,1))
	if t>=65:
		end_intro()
func end_intro():
	intro_active = false
	visual.rotation.z = 0
	intro_set.queue_free()
	intro_ui.queue_free()
	game_ui.show()

func plush(parent: Node3D,p: Vector3,size: Vector3,c: Color,shape: float = 1.0):
	var n = MeshInstance3D.new()
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(24):
		for i in range(40):
			for corner in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
				var u = (float(i)+corner.x)/40.0
				var v = (float(j)+corner.y)/24.0
				var th = u*TAU
				var ph = v*PI
				var fullness = 1.0+shape*0.09*sin(ph)*cos(th*2.0)+0.018*sin(th*7.0+ph*5.0)
				var q = Vector3(sin(ph)*cos(th)*size.x,cos(ph)*size.y,sin(ph)*sin(th)*size.z)*0.5*fullness
				st.set_uv(Vector2(u,v))
				st.add_vertex(q)
	st.generate_normals()
	st.index()
	n.mesh = st.commit()
	n.material_override = material(c)
	parent.add_child(n)
	n.position = p
	return n
func build_cartoon_bear():
	var blue = Color("#718c9c")
	var pale = Color("#a9b5b4")
	var brown = Color("#876348")
	plush(visual,Vector3(0,0.015,0),Vector3(0.65,0.67,0.55),blue)
	plush(visual,Vector3(0,0.47,0),Vector3(0.83,0.73,0.68),blue)
	plush(visual,Vector3(0,0.35,0.30),Vector3(0.40,0.26,0.21),pale)
	plush(visual,Vector3(0,0.40,0.405),Vector3(0.13,0.085,0.075),Color("#302c30"))
	for side in [-1,1]:
		var ear = plush(visual,Vector3(side*0.32,0.74,0),Vector3(0.29,0.32,0.21),blue)
		ear.rotation.z = side*-0.25
		plush(visual,Vector3(side*0.32,0.74,0.092),Vector3(0.17,0.19,0.045),pale)
		var leg = Node3D.new()
		visual.add_child(leg)
		leg.position = Vector3(side*0.16,-0.23,0)
		plush(leg,Vector3(0,-0.10,0),Vector3(0.28,0.35,0.28),blue)
		plush(leg,Vector3(0,-0.21,0.07),Vector3(0.29,0.18,0.37),blue)
		plush(leg,Vector3(0,-0.27,0.07),Vector3(0.21,0.045,0.25),pale)
		legs.append(leg)
	var eye = plush(visual,Vector3(0.17,0.52,0.30),Vector3(0.15,0.17,0.09),Color("#211d20"))
	eye.material_override.roughness = 0.18
	plush(visual,Vector3(0.19,0.55,0.347),Vector3(0.042,0.046,0.016),Color("#fff5db"))
	plush(visual,Vector3(-0.17,0.52,0.30),Vector3(0.16,0.17,0.055),Color("#485866"))
	for i in range(5):
		var stitch = mesh_box(visual,Vector3(-0.23+i*0.028,0.58-i*0.025,0.337),Vector3(0.05,0.013,0.014),pale)
		stitch.rotation.z = 0.6
	var left_arm = plush(visual,Vector3(-0.36,-0.01,0),Vector3(0.24,0.49,0.28),blue)
	left_arm.rotation.z = -0.22
	arm = plush(visual,Vector3(0.36,-0.01,0),Vector3(0.24,0.49,0.28),blue)
	arm.rotation.z = 0.22
	arm.hide()
	plush(visual,Vector3(0,0,-0.30),Vector3(0.48,0.52,0.30),brown)
	plush(visual,Vector3(0,0.13,-0.43),Vector3(0.46,0.22,0.10),Color("#a57d53"))
	for side in [-1,1]:
		plush(visual,Vector3(side*0.21,0.06,0.24),Vector3(0.07,0.46,0.05),brown)
	for i in range(6):
		var seam = mesh_box(visual,Vector3(-0.08+i*0.032,0.05,0.276),Vector3(0.013,0.055,0.012),pale)
		seam.rotation.z = -0.3
func cartoon_environment():
	for x in [3,9,16,24,32,40]:
		var pot = cylinder_part(self,Vector3(x,0.18,-1.7),0.23,0.36,Color("#a66d54"))
		for i in range(5):
			plush(self,Vector3(x+sin(i*2.4)*0.17,0.42+i*0.035,-1.7+cos(i*2.4)*0.12),Vector3(0.24,0.38,0.15),Color("#637b59"))
	for x in [7,19,29,39]:
		var awning = mesh_box(self,Vector3(x,2.9,-2.05),Vector3(2.2,0.12,1.1),Color("#a66c56"))
		awning.rotation_degrees.x = 12
		for i in range(5):
			var stripe = mesh_box(self,Vector3(x-0.88+i*0.44,2.96,-2.05),Vector3(0.22,0.025,1.1),Color("#d0b38c"))
			stripe.rotation_degrees.x = 12
