extends SceneTree

# 実際の入力経路を使う。描画の記録先は -- の後に新しいフォルダ名で指定できる。
var scene
var samples := ""

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	scene._unhandled_key_input(event)

func verify(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func _initialize() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		samples = args[0]
		if not verify(not DirAccess.dir_exists_absolute(samples) and DirAccess.make_dir_recursive_absolute(samples) == OK, "新規の保存先が必要"):
			return
	var fight = scene.battle
	press(KEY_B)
	if not verify(fight.running and fight.valid_clip, "戦闘を開始できない"):
		return
	var point: Vector3 = fight.effects.cell(scene.feet)
	if not verify(point.z >= 15 and fight.effects.project(point).distance_to(scene.feet) < 5, "地形とカメラがずれた"):
		return
	var captured := {}
	for i in range(750):
		var move := Vector2.ZERO
		if i in [3, 126, 377, 577, 652]:
			press(KEY_J)
			if not verify(fight.elapsed_cast == 0 and not fight.request_cast(), "詠唱中の再入力で先頭に戻った"):
				return
		if i >= 62 and i < 98:
			move = Vector2.LEFT
		elif i >= 191 and i < 243:
			move = Vector2(1,0.32).normalized()
		elif i >= 509 and i < 550:
			move = Vector2.LEFT
		scene.advance(move,1.0/60.0)
		if fight.cast.visible:
			captured[fight.cast.frame] = true
		if i == 27 and not verify(fight.enemy_hp == 5, "放出直後にダメージが出た"):
			return
		if i == 34 and not verify(fight.enemy_hp == 4, "命中の合図でダメージが出なかった"):
			return
		if i == 117 and not verify(fight.misses == 1 and fight.hp == 3, "予兆が固定された後の移動で回避できない"):
			return
		if i == 345 and not verify(fight.hit_count == 1 and fight.hp == 2, "静止した旅人への被弾が不正"):
			return
		if not samples.is_empty():
			await RenderingServer.frame_post_draw
			if i % 2 == 0:
				var img := root.get_texture().get_image()
				if not verify(img.save_png(samples.path_join("%04d.png" % (i/2))) == OK, "記録失敗"):
					return
	if not verify(fight.finished() and fight.enemy_hp == 0 and fight.hp == 2 and fight.misses == 2 and captured.size()==8, "勝利時の体力、回避回数、コマ数が不正"):
		return
	press(KEY_R)
	if not verify(fight.hp==3 and fight.enemy_hp==5 and scene.feet==scene.START,"再開に失敗"):
		return
	press(KEY_J)
	press(KEY_T)
	scene.advance(Vector2.RIGHT,0.04)
	if not verify(fight.cast.texture == fight.CAST and scene.feet==scene.START,"詠唱時に移動したかルックを失った"):
		return
	press(KEY_R)
	for i in range(720):
		scene.advance(Vector2.ZERO,1.0/60.0)
	if not verify(fight.hp == 0 and fight.enemy_hp == 5 and not fight.request_cast(), "敗北後に詠唱できるか、体力が不正"):
		return
	press(KEY_B)
	if not verify(not fight.running and scene.traveler.visible and scene.stage.material==null, "戦闘を終了できない"):
		return
	print("燐光 8 姿勢・命中・回避・被弾・勝敗・再開・ルック切替 OK")
	quit(0)
