extends Node2D
var game
var radial
var beam

func _ready():
	var add=CanvasItemMaterial.new()
	add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	material=add
	scale=Vector2.ONE/(3.0 if game.lite else 2.0)
	radial=GradientTexture2D.new()
	radial.fill=GradientTexture2D.FILL_RADIAL
	radial.fill_from=Vector2(.5,.5)
	radial.fill_to=Vector2(1,.5)
	radial.width=256
	radial.height=256
	radial.gradient=Gradient.new()
	radial.gradient.offsets=PackedFloat32Array([0,.2,.48,.78,1])
	radial.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.85),Color(1,1,1,.46),Color(1,1,1,.12),Color(1,1,1,0)])
	var img=Image.create(256,192,false,Image.FORMAT_RGBA8)
	for x in 256:
		for y in 192:
			var cone=absf(y-96.0)/(9+x*.35)
			img.set_pixel(x,y,Color(1,1,1,(1-smoothstep(0.32,1,cone))*(1-smoothstep(.19,1,x/255.0))))
	beam=ImageTexture.create_from_image(img)

func pool(p,r,c):
	draw_texture_rect(radial,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,c)

func _draw():
	if not game or game.darkness<=0:return
	var t=game.clock
	# A dim player silhouette stays readable without extending turret detection.
	pool(game.pos,68,Color(.38,.39,.42))
	pool(game.HOME,181,Color(.68,.42,.19,.95+.04*sin(t*9)))
	pool(game.HOME+Vector2(-38,-21),54,Color(.45,.27,.12))
	if game.has_lamp():
		var length=game.beam_length()*1.23
		draw_set_transform(game.pos,game.aim.angle())
		draw_texture_rect(beam,Rect2(0,-length*.375,length,length*.75),false,Color(.83,.92,1))
		draw_set_transform(Vector2.ZERO)
	for scar in game.trails:
		pool(scar.p,57,Color(.69,.15,.016,minf(1,scar.life*2)))
	for b in game.forts:
		if b.k==1:
			# Constant playable radius with a soft twin-lens scan inside it.
			var radius=game.radius(b)
			var pan=t*1.08+b.p.x*.03
			pool(b.p,radius*1.38,Color(.94,.88,.65,.8+.055*sin(pan*2)))
			for facing in [0,PI]:
				draw_set_transform(b.p,pan+facing)
				draw_texture_rect(beam,Rect2(0,-radius*.43,radius*1.14,radius*.86),false,Color(.96,.91,.72,.26))
			draw_set_transform(Vector2.ZERO)
			pool(b.p,47,Color(.35,.33,.29))
			for side in [-1,1]:
				pool(b.p+Vector2(13*side,-14),23,Color(.36,.4,.42))
		else:
			pool(b.p,49,Color(.22,.31,.36))
	if game.map_index==1:
		for car in game.yard_walls.props:
			for side in [-1,1]:
				var lamp=car.get_center()+Vector2(side*(car.size.x*.5+2),0)
				pool(lamp,47,Color(.63,.24,.04,.6+.24*sin(t*7)))
	for z in game.dead:
		if not z.lit:continue
		if z.k==4:
			pool(z.p,100+40*z.wind,Color(1,.26,.046,.86+.14*sin(t*13)))
			if z.wind>0:
				draw_line(z.p,z.p+z.dir*minf(250,game.ray_exit(z.p,z.dir)),Color(.94,.19,.04,.6),6)
		if z.burn>0:pool(z.p,77,Color(1,.33,.06))
	for rocket in game.rockets:pool(rocket.p,114,Color(1,.45,.12))
	for f in game.fx:
		var fade=clampf(f.life/f.maxlife,0,1)
		if f.kind=="fire":
			pool(f.p+f.to*32*(1-fade),103,Color(1,.29,.035,fade*.73))
		elif f.kind=="flash":
			pool(f.p,f.size*(1.25-.25*fade),Color(1,.76,.37,fade*game.intensity))
		elif f.kind=="impact":
			pool(f.p,69,Color(1,.52,.21,fade))
		elif f.kind=="laser":draw_line(f.p,f.to,Color(.1,.7,1,.65*fade),7,true)
		elif f.kind=="tracer":
			draw_line(f.p,f.to,Color(1,.73,.35,fade),4,true)
