extends Control
## The game plays in one SubViewport, goes through the tape in a second, and is shown by the tube's shader.
## Press T to see it on a TV in a 3D room instead of filling the window.
## To use another look, replace the files in res://look with those of the export (the shaders are in its godot folder).

const LOOK := "res://look/"

func _ready() -> void:
	var numbers: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LOOK + "look.json"))
	$Tape.size = Vector2i(768, int(numbers.rows))
	$Fit.ratio = numbers.aspect
	$Tape/Pass.material = pass_of("crt_tape", { game = $Game.get_texture(), noise_tex = picture("noise"), lines_tex = picture("lines") })
	var tube := { tape = $Tape.get_texture(), warp_tex = picture("warp"), tint_tex = picture("tint") }
	$Fit/Tube.material = pass_of("crt_tube", tube)
	$Room.setup(pass_of("crt_screen", tube), numbers.aspect)
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--shot":
		await shot(args[1])

func picture(n: String) -> Texture2D:
	return load(LOOK + n + ".png")

func pass_of(shader: String, values: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(LOOK + shader + ".gdshader")
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	return m

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and (e as InputEventKey).keycode == KEY_T:
		show_room(not $Room.visible)

func show_room(on: bool) -> void:
	$Room.visible = on
	$Fit.visible = not on
	$Back.visible = not on

## For the check in tests/examples.mjs: both views to picture files.
func shot(path: String) -> void:
	for i in 100:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path + "_screen.png")
	show_room(true)
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path + "_room.png")
	get_tree().quit()
