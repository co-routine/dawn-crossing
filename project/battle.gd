extends Node2D

# B で戦闘を始める。タイミングと表示コマは同じクリップから求める。
const FIELD := preload("res://surface.png")
const CAST := preload("res://cast.png")
const INK_CAST := preload("res://cast-ink.png")
const FX := preload("res://battle_fx.gd")
const BREATH := preload("res://breath.png")
const INK_BREATH := preload("res://breath-ink.png")
# 素材上の口先の位置。4 コマ目から頭を引き、7〜9 コマ目で前に出す。
const JAW := [
	Vector2(222,176),Vector2(223,171),Vector2(226,163),Vector2(230,153),
	Vector2(234,149),Vector2(235,143),Vector2(233,151),Vector2(226,160),
	Vector2(223,169),Vector2(223,169),Vector2(225,168),Vector2(225,169),
	Vector2(224,171),Vector2(223,174),Vector2(222,176),Vector2(222,176)
]
const EXHALE_TIMES := [0.0,0.23,0.43,0.63,0.78,0.90,1.36,1.43,1.50,1.72,2.05,2.34,2.58,2.80,3.06,3.28]
const DRAGON := Vector2(312, 104)
const LOCK := 0.90
const EXHALE := 1.50
const LAND := 1.65
const CYCLE := 3.60
const RADIUS := 5.8
const HAND := [
	Vector2(21,-24), Vector2(23,-24), Vector2(16,-23), Vector2(10,-22),
	Vector2(34,-39), Vector2(31,-41), Vector2(29,-38), Vector2(19,-29)
]

var floor_material := ShaderMaterial.new()
var dragon_material := ShaderMaterial.new()
var hero_material := ShaderMaterial.new()
var cast := Sprite2D.new()
var effects := FX.new()
var running := false
var elapsed := 0.0
var phase := 0.0
var muzzle: Vector2 = JAW[0]
var hp := 3
var enemy_hp := 5
var lock_point := Vector2.ZERO
var wound := 0.0
var recoil := 0.0
var freeze := 0.0
var scorch := Vector4.ZERO
var elapsed_cast := -1.0
var pose_times: Array[float] = []
var cues := {}
var duration := 0.0
var valid_clip := false
var hit_count := 0
var misses := 0
var control

func setup(scene) -> void:
	control = scene
	floor_material.shader = preload("res://field.gdshader")
	floor_material.set_shader_parameter("surface", FIELD)
	dragon_material.shader = preload("res://actor.gdshader")
	hero_material.shader = dragon_material.shader
	cast.texture = INK_CAST
	cast.hframes = 4
	cast.vframes = 2
	cast.material = hero_material
	add_child(cast)
	add_child(effects)
	effects.field = FIELD.get_image()
	valid_clip = read_timing(load("res://flare.json").data)
	if not valid_clip:
		push_error("燐光には 8 コマと溜め、放出、命中、余韻の順の合図が必要です")
	hide()

func read_timing(timing: Dictionary) -> bool:
	var frames: Array = timing.get("frames", [])
	var fps := float(timing.get("fps", 0))
	if frames.size() != HAND.size() or fps < 1 or fps > 60:
		return false
	var times: Array[float] = []
	var marks := {}
	var length := 0.0
	for item in frames:
		var hold := int(item.get("hold", 0))
		if hold < 1 or hold > 60:
			return false
		if item.get("cue", "") != "":
			marks[item.cue] = length
		times.append(length)
		length += hold / fps
	if not marks.has_all(["anticipation", "release", "impact", "recovery"]):
		return false
	if marks.anticipation >= marks.release or marks.release >= marks.impact or marks.impact >= marks.recovery:
		return false
	cues = marks
	pose_times = times
	duration = length
	return true

func start(enabled: bool) -> void:
	running = enabled and valid_clip
	visible = running
	control.stage.material = floor_material if running else null
	control.dragon.material = dragon_material if running else null
	control.traveler.material = hero_material if running else null
	control.traveler.show()
	control.dragon.position = DRAGON
	cast.hide()
	hp = 3
	enemy_hp = 5
	hit_count = 0
	misses = 0
	elapsed = 0.0
	phase = 0.0
	elapsed_cast = -1.0
	wound = 0.0
	recoil = 0.0
	freeze = 0.0
	lock_point = control.feet
	scorch = Vector4.ZERO
	effects.reset()
	control.dragon.frame = 0
	control.dragon.vframes = 4 if running else 8
	if running:
		advance(0.0)
	else:
		control.dragon.texture = control.INK_DRAGON if control.stage.texture == control.INK_STAGE else control.DRAGON
		control.dragon.frame = int(control.dragon_time) + (control.CLIP_LENGTH if control.flapping else 0)

func finished() -> bool:
	return hp == 0 or enemy_hp == 0

func request_cast() -> bool:
	if not running or finished() or elapsed_cast >= 0.0 or wound > 0.15:
		return false
	elapsed_cast = 0.0
	cast.flip_h = control.feet.x > muzzle.x
	return true

func can_move() -> bool:
	return not finished() and wound <= 0.15 and (elapsed_cast < 0.0 or elapsed_cast >= cues.recovery)

func hit_dragon() -> void:
	enemy_hp = maxi(0, enemy_hp - 1)
	recoil = 0.24
	freeze = 0.05
	effects.burst(muzzle, false)

func land_breath() -> void:
	var floor_hit := effects.cell(lock_point)
	var feet_hit := effects.cell(control.feet)
	var distance := Vector2(floor_hit.x-feet_hit.x, floor_hit.y-feet_hit.y).length()
	if distance <= RADIUS:
		hp = maxi(0, hp - 1)
		hit_count += 1
		wound = 0.34
		elapsed_cast = -1.0
		freeze = 0.08
	else:
		misses += 1
	scorch = Vector4(floor_hit.x, floor_hit.y, 0, 1)
	effects.burst(lock_point, true)

# 姿勢と発光の時間軸を共有し、時間が飛んでも合図を取りこぼさない。
func advance(delta: float) -> void:
	if not running:
		return
	if freeze > 0:
		freeze = maxf(0.0, freeze - delta)
		return
	wound = maxf(0.0, wound - delta)
	recoil = maxf(0.0, recoil - delta)
	scorch.w = maxf(0.0, scorch.w - delta * 0.28)
	elapsed += delta
	if not finished():
		if phase < LOCK:
			lock_point = control.feet
		if elapsed_cast >= 0:
			var previous := elapsed_cast
			elapsed_cast += delta
			if previous < cues.impact and elapsed_cast >= cues.impact:
				hit_dragon()
			if elapsed_cast >= duration:
				elapsed_cast = -1.0
		if phase < LAND and phase + delta >= LAND and not finished():
			land_breath()
		phase += delta
		if phase >= CYCLE:
			phase -= CYCLE
	elif elapsed_cast >= 0.0:
		elapsed_cast += delta
		if elapsed_cast >= duration:
			elapsed_cast = -1.0
	update_actors()
	update_lights()
	effects.advance(delta)
	queue_redraw()

func update_actors() -> void:
	control.dragon.texture = INK_BREATH if control.stage.texture == control.INK_STAGE else BREATH
	control.dragon.frame = maxi(0, EXHALE_TIMES.bsearch(phase,false) - 1)
	control.dragon.position = (DRAGON + Vector2(8,-4) * pow(recoil / 0.24, 2.0)).round()
	muzzle = JAW[control.dragon.frame] + control.dragon.position - DRAGON
	control.traveler.position += Vector2(-4,1) * floor(wound * 5.0)
	var casting := elapsed_cast >= 0.0
	control.traveler.visible = not casting
	cast.visible = casting
	if casting:
		cast.texture = INK_CAST if control.stage.texture == control.INK_STAGE else CAST
		cast.frame = maxi(0, pose_times.bsearch(elapsed_cast, false) - 1)
		cast.position = (control.feet - Vector2(6 * (-1 if cast.flip_h else 1), 49)).round()
	dragon_material.set_shader_parameter("flash", 0.26 * pow(recoil / 0.24, 5.0))
	hero_material.set_shader_parameter("flash", 0.54 * pow(wound / 0.34, 5.0))

func illuminate(cold: bool, at: Vector2, floor_point: Vector2, height: float, energy: float) -> void:
	var name_key := "cold" if cold else "heat"
	var ground := effects.cell(floor_point)
	floor_material.set_shader_parameter(name_key, Vector4(ground.x, ground.y, ground.z + height, energy))
	var light := Vector3(at.x, at.y, energy)
	hero_material.set_shader_parameter(name_key, light)
	dragon_material.set_shader_parameter(name_key, light)

func update_lights() -> void:
	var time := phase if not finished() else LAND + 1.0
	var release := clampf((time-EXHALE)/(LAND-EXHALE), 0, 1)
	var charge := smoothstep(0, EXHALE, time)
	var decay := clampf(1.0 - (time-LAND)/0.74, 0, 1)
	var fire := muzzle.lerp(lock_point, release * release)
	var energy := charge * (2.0 if time >= EXHALE else 1.0) * decay * decay
	illuminate(false, fire, Vector2(muzzle.x, 182).lerp(lock_point,release*release), 5.5, energy)
	var target := effects.cell(lock_point)
	var danger := smoothstep(0.0,0.36,time) if time < LAND else 0.0
	floor_material.set_shader_parameter("danger", Vector4(target.x,target.y,RADIUS,danger))
	floor_material.set_shader_parameter("scorch", scorch)
	floor_material.set_shader_parameter("time", elapsed)
	effects.breath(muzzle, lock_point, time, charge, release, decay)
	var point: Vector2 = control.feet
	var area := point
	var power := 0.0
	effects.casting = cast.visible
	if cast.visible:
		var palm: Vector2 = point + HAND[cast.frame] * Vector2(-1 if cast.flip_h else 1, 1)
		var wind := smoothstep(0, cues.release, elapsed_cast)
		var travel := smoothstep(cues.release,cues.impact,elapsed_cast)
		var after := smoothstep(cues.impact,duration,elapsed_cast)
		point = palm.lerp(muzzle, travel)
		area = area.lerp(Vector2(muzzle.x,182), travel)
		power = (2.2 if elapsed_cast >= cues.release else 1.2) * wind * (1.0-after)
		effects.flare(palm, muzzle, wind, travel, after)
	illuminate(true, point, area, 6, power)

func health(x: int, color: Color, current: int, maximum: int, title: String) -> void:
	draw_rect(Rect2(x-3, 7, 97, 23), Color("100f1fc9"))
	draw_string(ThemeDB.fallback_font, Vector2(x+2,18), title, HORIZONTAL_ALIGNMENT_LEFT, 85, 10, Color("fff1cf"))
	var size := 90.0 / maximum
	for i in range(maximum):
		draw_rect(Rect2(x+size*i,22,size-2,4),color if i < current else Color("443747"))

func _draw() -> void:
	health(13,Color("71f7ea"),hp,3,"LUMEN")
	health(377,Color("ff7544"),enemy_hp,5,"EMBER")
	if finished():
		draw_rect(Rect2(0,106,480,58),Color("130e1cdb"))
		draw_string(ThemeDB.fallback_font, Vector2(0,133), "VICTORY" if hp else "DEFEAT", HORIZONTAL_ALIGNMENT_CENTER,480,20,Color("ffdda4"))
		draw_string(ThemeDB.fallback_font, Vector2(0,151), "R   RETRY     /     B   EXIT", HORIZONTAL_ALIGNMENT_CENTER,480,10)
	elif elapsed < 3.6:
		draw_rect(Rect2(140, 244, 200, 19),Color("191429c4"))
		draw_string(ThemeDB.fallback_font,Vector2(140,258),"WASD   MOVE      /      J   CAST",HORIZONTAL_ALIGNMENT_CENTER,200,10,Color("fff0d3"))
