extends SceneTree
## Draw a proof sheet with the game's own functions, independently of a playthrough.
var painter := preload("res://stage.gd").new()
var ink := Node2D.new()
var area := SubViewport.new()

func _initialize() -> void:
	call_deferred("draw_sheet")

func artwork() -> void:
	ink.draw_rect(Rect2(0, 0, 480, 270), Color("39577c"))
	painter.c = ink
	# Each posture is 56 by 55. The local origin sits at the keeper's feet.
	for i in 5:
		painter.time = [0.0, 0.0, 0.06, 0.24, 0.24][i]
		painter.keeper(Vector2(28 + i*56, 42), -1 if i==1 else 1, i in [2,3], i==4, 82)
	painter.time = 0.0
	painter.fledgling(42, 88, false)
	painter.box(104, 88)
	painter.brazier(166, 101, false)
	painter.brazier(228, 101, true)
	painter.shore.platform(ink, 18, 148, 102, "pier", 0, 0)
	painter.shore.platform(ink, 147, 148, 102, "rock", 1, 0)
	painter.shore.platform(ink, 18, 227, 102, "lift", 3, 0)
	painter.shore.tower(ink, 322, 171, false, 0)
	painter.shore.tower(ink, 420, 171, true, 0)
	painter.jet(305, 198, -1.0)
	painter.jet(360, 198, 1.0)

func draw_sheet() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ProjectSettings.globalize_path(args[0] if args.size() else "user://captures")
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(1)
		return
	area.size = Vector2i(480, 270)
	area.disable_3d = true
	area.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(area)
	area.add_child(ink)
	ink.draw.connect(artwork)
	ink.queue_redraw()
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	var path := out.path_join("sheet.png")
	var status := area.get_texture().get_image().save_png(path)
	if status == OK: print(path)
	quit(0 if status == OK else 1)