extends RefCounted
const MUZZLE=Vector2(852,430)
const SHOT=.18
const PERIOD=3.60
const HITS=[1,4,7,10,13]

func haze(c,tex,p,r,tint):
	c.draw_texture_rect(tex,Rect2(p-r,2*r),false,tint)

func animate(c,t,tex):
	var cycle=fposmod(t,PERIOD)
	var shot=floori(cycle/SHOT)
	var age=cycle-shot*SHOT
	var light=pow(1.0-clampf(age/.086,0.0,1.0),2) if shot<15 else 0.0
	# Place each hit on the same clock as the burst. Far figures draw first.
	for layer in [1,0]:
		for i in HITS.size():
			var since=fposmod(t-HITS[i]*SHOT-.045,2*PERIOD)
			if layer==1:since=fposmod(since+PERIOD,2*PERIOD)
			var life=since if since<.68 else since-2*PERIOD
			if life>0.56 or life< -5.9:continue
			var walk=clampf((life+5.9)/5.9,0,1)
			var z=walk*walk
			var x=430+fposmod(i*41+layer*23,120)
			var target=537+fposmod(i*79+layer*41,167)
			var p=Vector2(lerpf(x,target,z)+5*sin(i+t*2.6),379+z*(87+i%3*7-maxf(0,target-645)*.32))
			var size=.21+z*(.68+.04*(i%3))
			var fade=smoothstep(.03,.31,walk)*(1-smoothstep(.18,.55,life))
			var fall=smoothstep(0,.45,life)
			var gait=t*(6.6+i*.45)+i*5+layer
			var stride=sin(gait)
			var lift=absf(cos(gait))
			p.x-=31*fall
			haze(c,tex,p,Vector2(35,6)*size,Color(.01,.03,.04,.57*fade))
			c.draw_set_transform(p,0,Vector2.ONE*size)
			var ink=Color("061820").lerp(Color("24464a"),1-z)
			ink.a=fade
			var hip=Vector2(0,-29-3*lift+23*fall)
			for side in [-1,1]:
				var foot=Vector2(side*stride*14,-maxf(0,side*cos(gait))*7)
				var knee=hip.lerp(foot,.52)+Vector2(5+side*stride*3,0)
				c.draw_line(hip,knee,ink,9,true)
				c.draw_line(knee,foot,ink,6,true)
				c.draw_line(foot,foot+Vector2(7,0),ink,4,true)
			var lean=.32+.08*stride-1.85*fall
			var shoulder=hip+Vector2(0,-26).rotated(lean)
			var head=shoulder+Vector2(4,-10).rotated(lean)
			c.draw_line(hip,shoulder,ink,17,true)
			c.draw_circle(shoulder,10,ink)
			c.draw_circle(head,7.5,ink)
			c.draw_line(head,head+Vector2(5,6).rotated(lean),ink,8,true)
			var rim=Color(.96,.55,.19,fade*(.12+light*.73)*z)
			c.draw_arc(head,7.4,-1.85+lean,-.1+lean,9,rim,1.4,true)
			for side in [-1,1]:
				var elbow=shoulder+Vector2(9+side*stride*5,7+side*7).rotated(lean-.45)
				var wrist=elbow+Vector2(13,side*stride*7+3).rotated(lean-.4)
				c.draw_line(shoulder,elbow,ink,6,true)
				c.draw_line(elbow,wrist,ink,4,true)
				c.draw_line(wrist,wrist+Vector2(2,5),ink,3,true)
				c.draw_line(shoulder+Vector2(0,-3),elbow+Vector2(0,-3),rim,1,true)
			if life<0:
				c.draw_circle(head+Vector2(5,0),1.2,Color(1,.62,.16,fade*z))
			elif life<.24:
				var impact=1-life/.24
				for j in 7:
					var v=Vector2.LEFT.rotated(sin(j*3.72)*1.2)
					var hit=shoulder+v*(1-impact)*(20+j*4)
					c.draw_line(hit,hit+v*6,Color(.89,.54,.22,impact),1.6,true)
			c.draw_set_transform(Vector2.ZERO)
	if shot>=15:return
	var seed_id=floori(t/PERIOD)*15+shot
	var ray=Vector2.LEFT.rotated(.032*sin(seed_id*72.41))
	if age<.065:
		var tip=MUZZLE+ray*(59+age*4500)
		c.draw_line(tip,tip-ray*53,Color(1,.72,.29,.85*(1-age/.065)),2,true)
	if light<=.002:return
	haze(c,tex,MUZZLE+Vector2(42,0),Vector2(235,170),Color(1,.46,.12,light*.38))
	haze(c,tex,MUZZLE+Vector2(-45,0),Vector2(136,87),Color(1,.47,.04,light*.81))
	haze(c,tex,Vector2(817,523),Vector2(194,74),Color(1,.57,.19,light*.32))
	for ring in 3:
		var pts=PackedVector2Array([MUZZLE])
		var radius=(1-.26*ring)*(.71+.29*light)
		for j in 17:
			var angle=(j-8)*.143
			var length=22+63*pow(1-absf(angle)*.81,2)
			length*=.42 if j%2==1 else .76+.54*absf(sin(seed_id*5.7+j*1.7))
			pts.append(MUZZLE+ray.rotated(angle)*length*radius)
		var color=[Color("ff6b12"),Color("ffc446"),Color("fff9cf")][ring]
		color.a=minf(1,light*1.65)
		c.draw_colored_polygon(pts,color)
	for j in 9:
		var dir=ray.rotated(sin(j*4.3+seed_id)*.83)
		var spark=MUZZLE+dir*(37+fposmod(j*31,76)+age*500)
		c.draw_line(spark,spark+dir*9,Color(1,.78,.35,light),1.6,true)
