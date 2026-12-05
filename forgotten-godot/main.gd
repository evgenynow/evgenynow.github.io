extends Node3D
var hero: CharacterBody3D
var camera: Camera3D
var legs: Array[Node3D] = []
var phase := 0.0
var crates: Array[RigidBody3D] = []
var gate: StaticBody3D
var hint: Label
var opened := false
var touch := {"left": false, "right": false, "jump": false, "act": false}
func material(c: Color) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.92
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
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
		crates.append(n)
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
	env.environment.background_color = Color("#28313e")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#8d9cb2")
	env.environment.ambient_light_energy = 0.65
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color("#526071")
	env.environment.fog_density = 0.035
	add_child(env)
	var sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-48,-35,0)
	sun.light_color = Color("#b5c8e3")
	sun.shadow_enabled = true
	solid(Vector3(20,-0.25,0),Vector3(48,0.5,5),Color("#353e47"))
	for i in range(24):
		var x = float(i)*2-3
		solid(Vector3(x,3,-3),Vector3(1.97,6,0.5),Color("#45454b").lightened(float(i%4)*0.035))
		for j in range(8):
			mesh_box(self,Vector3(x,float(j)*0.65+0.3,-2.73),Vector3(1.94,0.025,0.03),Color("#292e36"))
		if i%4==0:
			mesh_box(self,Vector3(x,3,-2.6),Vector3(0.18,6,0.18),Color("#727b80"))
			var lamp = OmniLight3D.new()
			add_child(lamp)
			lamp.position = Vector3(x,3,-1.8)
			lamp.light_color = Color("#e8b477")
			lamp.omni_range = 5
			lamp.light_energy = 2
	for x in [5,13,22,30]:
		solid(Vector3(x,0.4,0),Vector3(0.8,0.8,1.0),Color("#74614c"),true)
	gate = solid(Vector3(35,1.5,0),Vector3(0.3,3,5),Color("#59616b"))
	hero = CharacterBody3D.new()
	add_child(hero)
	hero.position = Vector3(0,0.6,0)
	var col = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.radius = 0.23
	capsule.height = 1.0
	col.shape = capsule
	hero.add_child(col)
	var fur = Color("#778b9c")
	ball(hero,Vector3(0,0,0),Vector3(0.58,0.68,0.45),fur)
	ball(hero,Vector3(0,0.48,0),Vector3(0.65,0.6,0.55),fur)
	for side in [-1,1]:
		ball(hero,Vector3(side*0.25,0.72,0),Vector3(0.23,0.24,0.19),fur)
		var leg = Node3D.new()
		hero.add_child(leg)
		leg.position = Vector3(side*0.15,-0.23,0)
		ball(leg,Vector3(0,-0.13,0),Vector3(0.24,0.36,0.26),fur)
		legs.append(leg)
	ball(hero,Vector3(0.14,0.53,0.25),Vector3(0.09,0.1,0.06),Color("#17171c"))
	ball(hero,Vector3(0,0.38,0.26),Vector3(0.3,0.2,0.16),Color("#a3a6a1"))
	ball(hero,Vector3(-0.35,0,0),Vector3(0.22,0.48,0.24),fur)
	mesh_box(hero,Vector3(0,0,-0.29),Vector3(0.38,0.42,0.2),Color("#66503c"))
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(2,2.4,6)
	camera.look_at(Vector3(2,1,0))
	camera.current = true
	var ui = CanvasLayer.new()
	add_child(ui)
	hint = Label.new()
	ui.add_child(hint)
	hint.position = Vector2(20,20)
	hint.text = "ЗАБЫТЫЙ | A/D — ходьба, пробел — прыжок, E — действие"
	for i in range(4):
		var key = ["left","right","act","jump"][i]
		var button = Button.new()
		ui.add_child(button)
		button.text = ["◀","▶","Действие","↑"][i]
		button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT if i<2 else Control.PRESET_BOTTOM_RIGHT)
		button.offset_left = 20+i*85 if i<2 else -190+(i-2)*85
		button.offset_right = button.offset_left+78
		button.offset_top = -95
		button.offset_bottom = -20
		button.button_down.connect(func(): touch[key]=true)
		button.button_up.connect(func(): touch[key]=false)
func _physics_process(dt):
	var direction: float = float(Input.is_physical_key_pressed(KEY_D) or touch.right)-float(Input.is_physical_key_pressed(KEY_A) or touch.left)
	hero.velocity.x = move_toward(hero.velocity.x,direction*2.8,dt*12)
	hero.velocity.y -= 9.8*dt
	if hero.is_on_floor() and (Input.is_physical_key_pressed(KEY_SPACE) or touch.jump):
		hero.velocity.y = 5.2
	hero.move_and_slide()
	if abs(hero.velocity.x)>0.1 and hero.is_on_floor():
		phase += abs(hero.velocity.x)*dt*6
	for i in range(legs.size()):
		legs[i].rotation.z = sin(phase+i*PI)*0.5 if abs(direction)>0 else 0.0
	for crate in crates:
		if (Input.is_physical_key_pressed(KEY_E) or touch.act) and hero.position.distance_to(crate.position)<1.4:
			crate.apply_central_force(Vector3(direction*18,0,0))
	if hero.position.x>32 and (Input.is_physical_key_pressed(KEY_E) or touch.act) and not opened:
		opened = true
		gate.queue_free()
		hint.text = "Проход открыт. Продолжай путь."
	camera.position = camera.position.lerp(Vector3(hero.position.x+1.5,2.4,6),dt*4)
	camera.look_at(Vector3(camera.position.x,1,0))
	if hero.position.y < -5:
		hero.position = Vector3(0,1,0)
