extends SceneTree


func _initialize() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.flap_interval = 0
	var seen := {}
	for i in range(160):
		scene.advance(Vector2.ZERO, 1.0 / 60)
		seen[scene.dragon.frame] = true
	if seen.size() != scene.CLIP_LENGTH:
		push_error("待機ループのコマ数が不正")
		quit(1)
		return
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	scene._unhandled_key_input(key)
	for i in range(100):
		scene.advance(Vector2.ZERO, 1.0 / 60)
		seen[scene.dragon.frame] = true
		if i == 22:
			var previous: int = scene.dragon.frame
			key.keycode = KEY_T
			scene._unhandled_key_input(key)
			if scene.dragon.texture != scene.DRAGON or scene.dragon.frame != previous:
				push_error("ルック変更で動作がリセットされた")
				quit(1)
				return
	if seen.size() != 2 * scene.CLIP_LENGTH or scene.flapping or scene.feet != scene.START:
		push_error("羽ばたきから待機に戻れないか、旅人が移動した")
		quit(1)
		return
	scene.flap_interval = 1
	for i in range(180):
		scene.advance(Vector2.ZERO, 1.0 / 60)
		if scene.flapping:
			print("待機・羽ばたき・手動/自動切り替え・表示切り替え OK ", seen.size())
			quit(0)
			return
	push_error("自動の羽ばたきが始まらない")
	quit(1)
