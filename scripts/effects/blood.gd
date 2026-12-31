extends RefCounted
# Render on the yard canvas before drawing entities.
# Retain settled draw commands between updates. Moving fragments stay live.
var cache:Node2D
var marks=[]
var dots=MultiMesh.new()
var splashes=MultiMesh.new()
var dot=GradientTexture2D.new()
var next_update=0.0
var baked_at=0.0
var pools: Array[Dictionary] = []
var drops: Array[Dictionary] = []
var gibs: Array[Dictionary] = []
var dirty := false
var shells=[]
var flecks=[]
var streak: ImageTexture
var clock=0.0

# A rounded impact head trailing into a broken, tapered tail.
func build_streak():
	var img=Image.create(96,20,false,Image.FORMAT_RGBA8)
	for x in 96:
		var u=x/95.0
		var w=(.06+.88*pow(u,1.65))*sqrt(maxf(0,1.0-pow(u,16.0)))
		for y in 20:
			var v=absf((y-9.5)/10.0+.035*sin(u*25))
			var a=1-smoothstep(w*.55,w+.08,v)
			img.set_pixel(x,y,Color(.59+.37*u,.63,.69,a))
	streak=ImageTexture.create_from_image(img)

func eject(p,d,gun):
	var side=Vector2(-d.y,d.x).rotated(randf_range(-.86,.86))
	var speed=randf_range(45,144)
	shells.append({"p":p+d*6,"v":side*speed,"z":12.0,"vz":randf_range(58,110),"a":randf()*TAU,"spin":randf_range(-26,26),"b":0,"gun":gun})
	if shells.size()>360:shells.pop_front()

func scatter(p,d,kind,heavy):
	var c=FRESH_MID[kind].lerp(DRY_CORE[kind],.22)
	var multiplier=1.17 if heavy else 1.0
	for i in (26 if heavy else 18):
		var a=d.angle()+randf_range(-.84,.84)
		if i%5==0:a+=randf_range(-PI,PI)
		var length=randf_range(16,74)*multiplier
		var width=randf_range(3,12)
		var offset=randf_range(8,89)*multiplier
		var v=Vector2.from_angle(a)
		c=FRESH_MID[kind].lerp(DRY_CORE[kind],randf_range(.08,.4))
		flecks.append([p+v*offset,a,length,width,c,0.0])
		if i%2==0:flecks.append([p+v*(offset+length+6),a,randf_range(4,19),width*.55,c,0.0])
	while flecks.size()>1080:flecks.pop_front()


const FRESH_MID := [
	Color(0.60, 0.04, 0.09, 0.90), # Walker
	Color(0.68, 0.05, 0.10, 0.90), # Runner
	Color(0.49, 0.03, 0.07, 0.93), # Brute
	Color(0.38, 0.49, 0.07, 0.88), # Spitter acid-gore
	Color(0.48, 0.09, 0.04, 0.92), # Cinder slag-blood
]
const DRY_CORE := [
	Color(0.16, 0.03, 0.04, 0.84),
	Color(0.18, 0.03, 0.04, 0.84),
	Color(0.12, 0.02, 0.03, 0.88),
	Color(0.12, 0.13, 0.04, 0.82),
	Color(0.09, 0.04, 0.04, 0.86),
]

func _init():
	build_streak()
	for batch in [dots,splashes]:
		batch.transform_format=MultiMesh.TRANSFORM_2D
		batch.use_colors=true
		var quad=QuadMesh.new()
		quad.size=Vector2.ONE
		batch.mesh=quad
		batch.instance_count=1400
		batch.visible_instance_count=0
	dot.width=32
	dot.height=32
	dot.fill=GradientTexture2D.FILL_RADIAL
	dot.fill_from=Vector2(.5,.5)
	dot.fill_to=Vector2(1,.5)
	dot.gradient=Gradient.new()
	dot.gradient.offsets=PackedFloat32Array([0,.74,1])
	dot.gradient.colors=PackedColorArray([Color.WHITE,Color.WHITE,Color(1,1,1,0)])

func clear_blood():
	marks.clear()
	flecks.clear()
	pools.clear()
	drops.clear()
	gibs.clear()
	if cache:cache.queue_redraw()

func advance_dawn():
	for p in pools:
		p.age = maxf(p.age, p.dry * 0.38)
		p.r = p.target_r
	drops.clear()

func _organic_poly(center: Vector2, r: float, radii: Array, stretch := Vector2.ONE, rot := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := radii.size()
	for i in n:
		var a := TAU * float(i) / float(n)
		var local := Vector2(cos(a) * r * radii[i] * stretch.x, sin(a) * r * radii[i] * stretch.y)
		pts.append(center + local.rotated(rot))
	return pts

func _make_radii(n: int, seed_val: float, irreg := 0.34) -> Array:
	var out := []
	for i in n:
		var a := TAU * float(i) / float(n)
		var w := sin(a*2 + seed_val*1.7)*0.38 + sin(a*3 + seed_val*3.1)*0.29 + sin(a*5 + seed_val*6.4)*0.21 + sin(a*8 + seed_val*11.2)*0.12
		out.append(maxf(0.45, 1.0 + w * irreg))
	return out

func spray_hit(p: Vector2, dir: Vector2, kind := 0, crit := false, shotgun := false):
	var d := dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT.rotated(randf() * TAU)
	var count := int((7.0 + (6.0 if crit else 0.0)) * (1.3 if shotgun else 1.0))
	for i in count:
		var spread := randf_range(-0.45, 0.45) * (1.35 if shotgun else 1.0)
		var v := d.rotated(spread) * randf_range(160.0, 440.0)
		drops.append({"x":p.x,"y":p.y,"z":randf_range(10,24),"vx":v.x,"vy":v.y,"vz":randf_range(15,120),"r":randf_range(1.4,3.8),"k":kind,"gib":false,"b":0,"rot":v.angle()})

func kill_burst(p: Vector2, dir: Vector2, kind := 0, heavy := false):
	var d := dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT.rotated(randf() * TAU)
	scatter(p,d,kind,heavy)
	var mult := 1.6 if kind == 2 else (1.4 if kind == 4 else 1.0)
	var seed_v := randf() * 999.0
	var tr := randf_range(23.0, 32.0) * mult
	pools.append({"p":p + d*randf_range(2,10),"r":tr*0.26,"target_r":tr,"age":0.0,"dry":18.0 if kind==4 else randf_range(42,68),"k":kind,"seed":seed_v,"radii":_make_radii(22,seed_v,.42)})
	var n := int((27 if kind==2 else 18) * (1.17 if heavy else 1.0))
	for i in n:
		var a := d.angle() + (randf_range(-0.75,0.75) if i < n*0.6 else randf_range(-PI,PI))
		var spd := randf_range(110.0, 486.0) * mult
		drops.append({"x":p.x,"y":p.y,"z":randf_range(8,26),"vx":cos(a)*spd,"vy":sin(a)*spd,"vz":randf_range(35,190),"r":randf_range(1.6,4.8),"k":kind,"gib":false,"b":0,"rot":a})
	for j in (6 if kind==2 else 3):
		var a := d.angle() + randf_range(-1.2, 1.2)
		var spd := randf_range(80.0, 260.0)
		drops.append({"x":p.x,"y":p.y,"z":16.0,"vx":cos(a)*spd,"vy":sin(a)*spd,"vz":randf_range(120,240),"r":randf_range(3.5,6.0),"k":kind,"gib":true,"b":0,"rot":randf()*TAU})

func _stamp_dot(cx: int, cy: int, rx: float, ry: float, rot: float, col: Color):
	marks.append([Vector2(cx,cy),Vector2(rx,ry),rot,col])
	dirty=true

func advance(dt: float):
	clock+=dt
	for i in range(flecks.size()-1,-1,-1):
		var f=flecks[i]
		if f[5]>=1.0:break
		f[5]=minf(1.0,f[5]+dt*5.5)
		if f[5]>=1:dirty=true
	for h in shells:
		if h.b>=3:continue
		h.p+=h.v*dt
		h.vz-=570*dt
		h.z+=h.vz*dt
		h.a+=h.spin*dt
		if h.z<=0:
			h.z=0
			h.b+=1
			if h.b>=3:dirty=true
			h.vz=absf(h.vz)*.43
			h.v=h.v.rotated(randf_range(-.5,.5))*.56
			h.spin*=-.54
	for i in range(pools.size() - 1, -1, -1):
		var p := pools[i]
		p.age += dt
		if not p.get("cached",false) and p.age>=1.5:dirty=true
		if p.age<p.dry and clock-baked_at>.9:dirty=true
		if p.r < p.target_r:
			p.r += (p.target_r - p.r) * minf(1.0, dt * 1.45)
	for i in range(drops.size() - 1, -1, -1):
		var d := drops[i]
		d.vx *= pow(0.28, dt); d.vy *= pow(0.28, dt)
		d.vz -= 660.0 * dt
		d.x += d.vx * dt; d.y += d.vy * dt; d.z += d.vz * dt
		if d.z <= 0.0:
			d.z = 0.0
			if d.gib and d.b < 2 and absf(d.vz) > 45.0:
				d.b += 1; d.vz = -d.vz * 0.36; d.vx *= 0.56; d.vy *= 0.56
				_stamp_dot(int(d.x), int(d.y), d.r*1.5, d.r*0.9, d.rot, FRESH_MID[d.k].lerp(DRY_CORE[d.k], 0.35))
				continue
			var spd := Vector2(d.vx, d.vy).length()
			var stretch := clampf(1.0 + spd / maxf(70.0, absf(d.vz) * 0.55), 1.0, 4.6)
			_stamp_dot(int(d.x), int(d.y), d.r * stretch, d.r * 0.85, atan2(d.vy, d.vx), FRESH_MID[d.k])
			if d.gib: gibs.append({"p":Vector2(d.x,d.y),"r":d.r,"k":d.k,"rot":d.rot,"radii":_make_radii(9, randf()*99, 0.42)})
			drops.remove_at(i)
	if dirty and clock>=next_update and cache:
		cache.queue_redraw()
		next_update=clock+.32
		dirty=false
	if marks.size()>1040:marks=marks.slice(-920)
	while pools.size()>90:pools.pop_front()
	while gibs.size()>130:gibs.pop_front()
	while drops.size()>320:drops.pop_front()

func paint_settled(canvas):
	baked_at=clock
	# Batch the hundreds of small decals by texture, retaining their own
	# colour and orientation without individual transform draw commands.
	var count=0
	for m in marks:
		if count>=dots.instance_count:break
		dots.set_instance_transform_2d(count,Transform2D(m[2],2*m[1],0,m[0]))
		dots.set_instance_color(count,m[3])
		count+=1
	dots.visible_instance_count=count
	if count:canvas.draw_multimesh(dots,dot)
	count=0
	for f in flecks:
		if f[5]<1.0:continue
		f[5]=2.0
		var center=f[0]+Vector2.from_angle(f[1])*f[2]*.5
		splashes.set_instance_transform_2d(count,Transform2D(f[1],Vector2(f[2],f[3]),0,center))
		splashes.set_instance_color(count,f[4])
		count+=1
	splashes.visible_instance_count=count
	if count:canvas.draw_multimesh(splashes,streak)
	for h in shells:
		if h.b>=3:h.b=4
	for p in pools:
		if p.age>=1.5:
			p.cached=true
			paint_pool(canvas,p)
	for g in gibs:
		canvas.draw_colored_polygon(_organic_poly(g.p, g.r, g.radii, Vector2(1.25, 0.8), g.rot), DRY_CORE[g.k].lerp(FRESH_MID[g.k], 0.42))
	paint_shells(canvas,true)

func paint_flecks(canvas):
	for j in range(flecks.size()-1,-1,-1):
		var f=flecks[j]
		if f[5]>1.0:break
		if f[5]<=0:continue
		canvas.draw_set_transform(f[0],f[1])
		canvas.draw_texture_rect(streak,Rect2(0,-f[3]*.5,f[2]*minf(f[5],1.0),f[3]),false,f[4])
	canvas.draw_set_transform(Vector2.ZERO)

func paint_pool(canvas,p):
	var dry := clampf(p.age / p.dry, 0.0, 1.0)
	var col: Color = FRESH_MID[p.k].lerp(DRY_CORE[p.k], 0.39+dry*.42)
	var rim: Color = DRY_CORE[p.k].lerp(Color(0.08, 0.01, 0.02, 0.85), dry)
	var poly := _organic_poly(p.p, p.r, p.radii)
	canvas.draw_colored_polygon(poly, col)
	var inset=_organic_poly(p.p+Vector2(1,2),p.r*.77,p.radii,Vector2(1,.94),.4)
	canvas.draw_colored_polygon(inset,Color(DRY_CORE[p.k],.24))
	# Broken meniscus highlights and clotted edges follow the actual contours.
	if dry<.78:
		for j in 3:
			var i=(int(p.seed)+j*7)%poly.size()
			var spot=p.p.lerp(poly[i],.83+.08*sin(p.seed+j))
			var bead=p.r*(.044+.019*sin(p.seed*2+j))
			canvas.draw_circle(spot,bead*1.4,Color(rim,.64))
			canvas.draw_circle(spot-Vector2.ONE*bead*.48,bead*.66,Color(1,.71,.61,.48*(1-dry)))
	var glint=sin(clock*1.4+p.seed)
	canvas.draw_arc(p.p,p.r*.72,3.74+glint*.24,4.13+glint*.24,9,Color(1,.75,.69,.33*(1-dry*.9)),1.2,true)
	canvas.draw_polyline(poly + PackedVector2Array([poly[0]]), rim, lerpf(1.2, 2.4, dry), true)
	if dry < 0.85:
		canvas.draw_arc(p.p - Vector2(p.r*0.12, p.r*0.14), p.r*0.58, PI*1.05, PI*1.62, 12, Color(1, 0.82, 0.78, (1.0 - dry)*0.26), maxf(1.2, p.r*0.08), true)

func render(canvas):
	paint_flecks(canvas)
	for p in pools:
		if not p.get("cached",false):paint_pool(canvas,p)
	for d in drops:
		var s := Vector2(d.x, d.y - d.z * 0.75)
		var tangent=Vector2(d.vx,d.vy)
		var drag=tangent.limit_length(315)*.026
		canvas.draw_line(s-drag,s,FRESH_MID[d.k],d.r*1.35,true)
		if d.r>3.3:
			canvas.draw_circle(s,d.r*.77,DRY_CORE[d.k])
			canvas.draw_circle(s-Vector2.ONE*.88,1.0,Color(1,.72,.6,.64))
	paint_shells(canvas,false)

func paint_shells(canvas,settled):
	for h in shells:
		if (h.b==4)!=settled:continue
		var len_px=9 if h.gun==1 else (5 if h.gun==0 else 7)
		var width=4 if h.gun==1 else 2.8
		var axis=Vector2.from_angle(h.a)*len_px*.5
		var q=h.p+Vector2(0,1)
		canvas.draw_line(q-axis,q+axis,Color("180e0b9a"),width+1,true)
		q=h.p-Vector2(0,h.z)
		canvas.draw_line(q-axis,q+axis,Color("371e10"),width+.8,true)
		canvas.draw_line(q-axis,q+axis,Color("c62917") if h.gun==1 else Color("dfb458"),width,true)
		canvas.draw_line(q-axis,q-axis*.36,Color("ffdf8a"),width,true)
		canvas.draw_line(q-axis*.45-Vector2.DOWN*.6,q+axis*.65-Vector2.DOWN*.6,Color("fff1b0b5"),.8,true)
