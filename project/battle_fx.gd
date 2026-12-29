extends Node2D

const SKY := Color("47eefe")
const FIRE := Color("ff6b1d")
const GOLD := Color("ffd15a")
const WHITE := Color("fffce5")
const YAW := -2.02
const PITCH := 0.444

var field: Image
var clock := 0.0
var sparks: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
var casting := false
var hand: Vector2
var aim: Vector2
var wind: float
var travel: float
var after: float
var mouth: Vector2
var target: Vector2
var heat: float
var release: float
var fade: float
var time: float
var random := RandomNumberGenerator.new()

func _ready() -> void:
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive

func reset() -> void:
	sparks.clear()
	bursts.clear()
	clock = 0
	random.seed = 906

func cell(pixel: Vector2) -> Vector3:
	var c := field.get_pixel(clampi(int(pixel.x),0,479),clampi(int(pixel.y),0,269))
	return Vector3(c.r8 % 128, c.g8 % 128, c.b8 % 128) + Vector3(0.5,0.5,1.0)

# エディタの舞台と同じ平行投影。空中の火の粉を床・柱と同じ奥行きで描く。
func project(p: Vector3) -> Vector2:
	var v := p - Vector3(64,64,40)
	var right := Vector3(-sin(YAW),cos(YAW),0)
	var up := Vector3(-sin(PITCH)*cos(YAW),-sin(PITCH)*sin(YAW),cos(PITCH))
	var scale_factor := 270.0 / (Vector3(128,128,80).length()*1.12*0.36*0.82)
	return Vector2(240,113) + Vector2(v.dot(right),-v.dot(up))*scale_factor

func burst(at: Vector2, flame: bool) -> void:
	bursts.append({"at":at,"flame":flame,"age":0.0})
	var start := cell(at)
	for i in range(36 if flame else 22):
		var angle := random.randf_range(-PI,PI)
		var velocity := Vector3(cos(angle),sin(angle),0)*random.randf_range(6.0,28.0)
		velocity.z = random.randf_range(6.0,33.0)
		sparks.append({"p":start,"v":velocity,"life":random.randf_range(0.28,0.76),"flame":flame})

func advance(delta: float) -> void:
	clock += delta
	for b in bursts:
		b.age += delta
	bursts = bursts.filter(func(b): return b.age < 0.35)
	for s in sparks:
		s.life -= delta
		s.v.z -= 78 * delta
		var p: Vector3 = s.p + s.v * delta
		if p.x >= 0 and p.y >= 0 and p.x < 128 and p.y < 128:
			var z := field.get_pixel(int(p.x),270+int(p.y)).r8
			if p.z < z and s.p.z < z - 0.5:
				p = s.p
				s.v.x *= -0.35
				s.v.y *= -0.35
			elif p.z < z:
				p.z = z
				s.v.z = absf(s.v.z) * 0.39
				s.life *= 0.7
		s.p = p
	sparks = sparks.filter(func(s): return s.life > 0)
	queue_redraw()

func flare(palm: Vector2, to: Vector2, charge: float, flight: float, decay: float) -> void:
	hand = palm
	aim = to
	wind = charge
	travel = flight
	after = decay

func breath(from: Vector2, to: Vector2, t: float, charge: float, flight: float, decay: float) -> void:
	mouth = from
	target = to
	time = t
	heat = charge
	release = flight
	fade = decay

func halo(p: Vector2, radius: float, tone: Color, amount: float) -> void:
	for i in range(7):
		var k := 1.0 - i / 8.0
		draw_circle(p, radius * k, Color(tone,amount*(1.0-k)*0.27))
	draw_circle(p, radius*0.16, Color(WHITE, amount))

func shard(p: Vector2, length: Vector2, width: float, c: Color) -> void:
	if length.length_squared() < 0.36 or c.a < 0.03:
		return
	if width < 0.3:
		draw_line(p,p+length,Color(c,c.a*width),1.0)
		return
	var side := length.normalized().orthogonal() * width
	draw_colored_polygon(PackedVector2Array([p-length*.18,p+side,p+length,p-side]),c)

func gather(p: Vector2, tone: Color, level: float) -> void:
	halo(p, 6 + 14*level, tone, level)
	for i in range(12):
		var t := fposmod(clock*1.9 + i*0.37,1.0)
		var d := Vector2.from_angle(i*2.4+clock+0.9*t)*Vector2(1,0.75)
		shard(p + d*(3 + 22*t),-d*4,0.8,Color(tone,(1.0-t)*level))
	shard(p, Vector2(28,-4)*level, 1, Color(WHITE,level*0.8))
	shard(p, Vector2(-20,3)*level, 1, Color(tone,level))

func beam(a: Vector2, b: Vector2, tone: Color, progress: float, strength: float, width: float) -> void:
	if progress<=0 or strength <= 0:
		return
	var end := a.lerp(b,progress)
	var tail := a
	var side := (b-a).normalized().orthogonal()
	for i in range(4):
		draw_line(tail,end,Color(tone,strength*(0.10+i*0.06)),width*(1.0-i*0.22)*strength)
	draw_line(tail,end,Color(WHITE,strength),maxf(1,width*0.16*strength))
	for i in range(10):
		var t := fposmod(i*0.27+clock*4.0,1.0)
		var p := tail.lerp(end,t)+side*sin(t*6+i)*width*.6
		shard(p,(end-tail)*0.2,0.72,Color(tone,strength*t))
	halo(end,width*1.25,tone,strength)

func _draw() -> void:
	if heat > 0 and release < 1.0:
		gather(mouth,FIRE,heat)
		if time > 0.90:
			var radius := (1.50-time)*42
			if radius > 0:
				for i in range(4):
					var angle := i*PI*.5+clock
					draw_arc(mouth,radius,angle,angle+1.15,8,GOLD,1.2)
	beam(mouth,target,FIRE,release*release,pow(fade,6.0),19.0)
	if casting:
		if travel < 1.0:
			gather(hand,SKY,wind)
		beam(hand,aim,SKY,travel,pow(1.0-after,4.0),11.0)
	for b in bursts:
		var age: float = b.age / .35
		var f := (1.0-age)*(1.0-age)
		var tint := FIRE if b.flame else SKY
		var point: Vector2 = b.at
		halo(point,34.0,tint,0.72*f)
		var last := Vector2.ZERO
		for i in range(37):
			var at := point + Vector2.from_angle(i*TAU/36)*(1.0-f)*Vector2(42,16)
			if i>0:
				draw_line(last,at,Color(tint,0.85*f),1.0+f*3.0)
			last=at
		for i in range(12):
			var d := Vector2.from_angle(i*TAU/12+.8)
			shard(point+d*(3+age*30),d*(20+i%4*7)*f,1.32*f,Color(tint,f))
	for s in sparks:
		var p := project(s.p)
		if p.x<0 or p.x>=480 or p.y<0 or p.y>=270 or s.p.z+1.5<cell(p).z:
			continue
		var trail := project(s.p - s.v * 0.045)
		draw_line(trail,p,Color(FIRE if s.flame else SKY,minf(1.0,s.life*6)),1.5)
		draw_rect(Rect2(p.round(),Vector2(1.3,1.3)),WHITE)
