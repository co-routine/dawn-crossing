extends Node2D

const SKYLINE := preload("res://distance.png")
const STAGE := preload("res://terrace.png")
const WALK := preload("res://traveler.png")
const INK_STAGE := preload("res://terrace-ink.png")
const INK_WALK := preload("res://traveler-ink.png")
const DRAGON := preload("res://dragon.png")
const INK_DRAGON := preload("res://dragon-ink.png")
const CLIP_LENGTH := 16
const START := Vector2(150, 206)
const STEP_RATE := 9.0
const DIRECTIONS := 8

@export_range(1, 24) var idle_fps := 7
@export_range(1, 24) var flap_fps := 14
@export_range(0.0, 30.0) var flap_interval := 5.0

var dragon := Sprite2D.new()
var dragon_time := 0.0
var idle_time := 0.0
var flapping := false
var flap_queued := false
var stage := Sprite2D.new()
var feet := START
var direction := 0
var step := 0.0
var traveler := Sprite2D.new()
var shadow := Polygon2D.new()
var atmosphere := ColorRect.new()
var battle := preload("res://battle.gd").new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sky := Gradient.new()
	sky.colors = PackedColorArray([Color("786090"), Color("ffc595")])
	var sunset := GradientTexture2D.new()
	sunset.gradient = sky
	sunset.fill_to = Vector2(0, 0.58)
	var background := TextureRect.new()
	background.texture = sunset
	background.size = Vector2(480, 270)
	add_child(background)
	for i in range(2):
		var castle := Sprite2D.new()
		castle.texture = SKYLINE
		castle.position = Vector2(236 + 46 * i, 91 + 46 * i)
		castle.modulate.a = 0.22 + i * 0.18
		add_child(castle)
	stage.texture = INK_STAGE
	stage.position = Vector2(240, 135)
	add_child(stage)
	var dragon_shadow := Polygon2D.new()
	var oval := PackedVector2Array()
	for i in range(48):
		oval.append((Vector2.from_angle(TAU * i / 48) * Vector2(87, 21)).round())
	dragon_shadow.polygon = oval
	dragon_shadow.position = Vector2(309, 165)
	dragon_shadow.color = Color("19132f6a")
	add_child(dragon_shadow)
	dragon.texture = INK_DRAGON
	dragon.hframes = 4
	dragon.vframes = 8
	dragon.position = Vector2(312, 104)
	add_child(dragon)
	var points := PackedVector2Array()
	for i in range(20):
		points.append((Vector2.from_angle(TAU * i / 20) * Vector2(17, 4)).round())
	shadow.polygon = points
	shadow.color = Color("21143898")
	add_child(shadow)
	traveler.texture = INK_WALK
	traveler.hframes = 4
	traveler.vframes = 10
	add_child(traveler)
	add_child(battle)
	battle.setup(self)
	var effect := ShaderMaterial.new()
	effect.shader = preload("res://dusk.gdshader")
	atmosphere.material = effect
	atmosphere.size = Vector2(480, 270)
	add_child(atmosphere)
	advance(Vector2.ZERO, 0.0)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_B:
			battle.start(not battle.running)
		KEY_J:
			battle.request_cast()
		KEY_R:
			feet = START
			direction = 0
			if battle.running:
				battle.start(true)
		KEY_F:
			atmosphere.visible = not atmosphere.visible
		KEY_SPACE:
			if not flapping and not battle.running:
				flap_queued = true
		KEY_T:
			var use_ink := stage.texture == STAGE
			stage.texture = INK_STAGE if use_ink else STAGE
			traveler.texture = INK_WALK if use_ink else WALK
			if not battle.running:
				dragon.texture = INK_DRAGON if use_ink else DRAGON
				dragon.frame = int(dragon_time) + (CLIP_LENGTH if flapping else 0)


func _process(delta: float) -> void:
	var motion := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	motion.x += int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A))
	motion.y += int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W))
	advance(motion.limit_length(), delta)


func on_floor(p: Vector2) -> bool:
	var floor_uv := (p - Vector2(234, 204)) / Vector2(157, 48)
	var dragon_uv := (p - Vector2(301, 168)) / Vector2(98, 30)
	return floor_uv.length_squared() <= 1 and dragon_uv.length_squared() > 1


# 両クリップの先頭は共通の姿勢。通常は待機ループの終端で切り替える。
func advance_dragon(delta: float) -> void:
	if not flapping:
		idle_time += delta
		if flap_queued:
			dragon_time = 0.0
			flapping = true
			flap_queued = false
	dragon_time += delta * (flap_fps if flapping else idle_fps)
	if dragon_time >= CLIP_LENGTH:
		dragon_time = fmod(dragon_time, CLIP_LENGTH)
		if flapping:
			flapping = false
			idle_time = 0.0
		elif flap_interval > 0 and idle_time >= flap_interval:
			flapping = true
	dragon.frame = int(dragon_time) + (CLIP_LENGTH if flapping else 0)


func advance(motion: Vector2, delta: float) -> void:
	if battle.running:
		if battle.freeze > 0.0:
			battle.advance(delta)
			return
		if not battle.can_move():
			motion = Vector2.ZERO
	if not battle.running:
		advance_dragon(delta)
	var old := feet
	if not motion.is_zero_approx():
		direction = posmod(roundi(motion.angle() * DIRECTIONS / TAU), DIRECTIONS)
		var shift := motion * Vector2(72, 48) * minf(delta, 0.05)
		if on_floor(feet + Vector2(shift.x, 0)):
			feet.x += shift.x
		if on_floor(feet + Vector2(0, shift.y)):
			feet.y += shift.y
	# 先頭の 8 コマは待機。移動中は次の 4 ポーズだけを繰り返す。
	var pose := 0
	if old != feet:
		step = fmod(step + delta * STEP_RATE, 4.0)
		pose = 1 + int(step)
	else:
		step = 0.0
	traveler.frame = pose * DIRECTIONS + direction
	# グリッド中心から足元へのずれをカメラの方位に合わせて補正する。
	var yaw := -2.02 + direction * TAU / DIRECTIONS
	var pivot := Vector2(-6 * sin(yaw), 36 + 2.6 * cos(yaw))
	shadow.position = feet.round()
	traveler.position = (feet - pivot).round()
	battle.advance(delta)
