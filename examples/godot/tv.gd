extends Node3D
## A plain TV in a dim room, with the look on its screen. On your own model, give the screen's mesh the same material.

func setup(screen: ShaderMaterial, aspect: float) -> void:
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color(.06, .06, .065)
	shell.roughness = .6
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(.3, .19, .11)
	box(Vector3(.5, .42, .38), Vector3(0, .21, -.2), shell)
	box(Vector3(1.6, .04, .8), Vector3(0, -.02, 0), wood)
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(.4, .4 / aspect)
	glass.mesh = quad
	glass.position = Vector3(0, .225, -.008)
	glass.material_override = screen
	add_child(glass)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(.9, .9, .9)
	lamp.light_energy = .5
	lamp.light_color = Color(1, .85, .65)
	add_child(lamp)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, .2, .25)
	glow.light_energy = .15
	glow.light_specular = 0
	glow.light_color = Color(.6, .7, 1)
	add_child(glow)
	var eye := Camera3D.new()
	eye.position = Vector3(.3, .36, .75)
	eye.fov = 45
	add_child(eye)
	eye.look_at_from_position(eye.position, Vector3(0, .2, -.05))
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(.012, .013, .018)
	air.environment.glow_enabled = true
	air.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(air)

func box(size: Vector3, at: Vector3, m: Material) -> void:
	var b := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	b.mesh = mesh
	b.position = at
	b.material_override = m
	add_child(b)
