extends RefCounted

# Paper doll rig in aim space. The same weapon profiles are used in the loadout.
const CUTS=[Rect2(71,60,488,518),Rect2(618,100,584,470),Rect2(203,682,217,500),Rect2(789,745,241,418)]
# Per weapon: visible muzzle, artwork length, bore offset, grip, support hand, kick.
const POSE=[
	[30,21,26,14,18,3.6], [48,54,13,13,30,6.2], [48,57,16,15,31,1.1],
	[37,42,20,13,24,2.1], [44,49,5,15,28,6.0], [35,26,26,15,19,5.6],
	[38,42,20,13,24,2.2], [46,54,12,13,29,3.6], [46,54,12,13,29,2.9],
	[36,36,13,14,25,7.0], [50,60,12,14,31,2.6], [55,64,0,11,27,1.7],
	[31,23,26,14,18,4.1], [38,44,20,13,25,2.6], [48,56,12,14,30,4.3],
	[47,54,13,13,29,5.2], [51,62,12,14,32,3.3]
]
const FRONT=[60,169,166,141,170,74,141,169,169,115,169,166,68,141,169,169,169]
var profiles=preload("res://scripts/art/weapon_art.gd").new()
var atlas

func part(c,index,center,angle,size,color):
	c.draw_set_transform(center,angle)
	c.draw_texture_rect_region(atlas,Rect2(-size*.5,size),CUTS[index],color)
	c.draw_set_transform(Vector2.ZERO)

func arm(c,start,end,tint):
	var axis=end-start
	part(c,2,(start+end)*.5,axis.angle()-PI*.5,Vector2(11.5,axis.length()+7),tint)

func render(c):
	var id=c.weapon
	var pose=POSE[id]
	var d=c.aim
	var side=Vector2(-d.y,d.x)
	var angle=d.angle()-PI*.5
	var stride=sin(c.gait)*c.gait_mix
	var rise=absf(stride)
	var tuck=sin(PI*clampf(c.reload_time/c.reload_length(),0,1)) if c.reload_time>0 else 0.0
	var kick=pose[5]*pow(c.recoil/.12,2)
	var tint=Color(1.7,.58,.42) if c.hurt>0 else Color.WHITE
	var move=c.walk_velocity.normalized() if c.walk_velocity.length_squared()>.01 else d
	var p=c.visual_pos
	c.draw_set_transform(p+Vector2(1,5),0,Vector2(1,.77))
	c.draw_circle(Vector2.ZERO,22,Color("07121669"))
	c.draw_set_transform(Vector2.ZERO)
	c.draw_arc(p,26,0,TAU,44,Color("ffcc65"),1.8,true)
	for s in [-1,1]:
		var foot=p+side*8*s+move*stride*13*s-d*5
		var toe=d.lerp(move,.39*c.gait_mix).angle()-PI*.5
		part(c,3,foot,toe+s*.1,Vector2(11,21-rise*2),tint)
	var breath=.45*sin(c.clock*3.5)
	var body=p-d*(2+kick*.32)+side*stride*1.2
	part(c,1,body,angle+stride*.14,Vector2(43,34+rise+breath),tint)
	# Rigid barrel axis follows the beam. Walking rolls the shoulders around it.
	var muzzle=pose[0]-kick-tuck*6
	var clearance=c.ray_exit(p,d)
	var offset=minf(0,clearance-muzzle)
	muzzle+=offset
	var support=pose[4]-tuck*12
	if id==1:support-=7*sin(PI*clampf(1-c.fire_cd/.64,0,1))
	var right_hand=p+d*maxf(4,pose[3]-kick+offset)+side*4
	var left_hand=p+d*maxf(6,support-kick+offset)+side*(-4-tuck*4)
	arm(c,body+side*16+d*(2+stride*3),right_hand,tint)
	arm(c,body-side*16+d*(2-stride*3),left_hand,tint)
	var flip=1 if d.x>=0 else -1
	var ratio=float(pose[1])/profiles.bounds_for(id).x
	var root=p+d*(muzzle-FRONT[id]*ratio)+side*pose[2]*ratio*flip*1.42
	profiles.draw(c,id,root,pose[1],100,d.angle(),flip*1.42,c.armory.fittings[id])
	if id==11 and c.recoil>0:
		for i in 3:
			var v=side*3.4*sin(c.clock*49+i*TAU/3)
			c.draw_line(p+d*(muzzle-19)+v,p+d*(muzzle-8)+v,Color("bac9caba"),1,true)
	if id==2:
		c.draw_circle(p+d*muzzle,2.2,Color("ffb852"))
		c.draw_circle(p+d*muzzle,1,Color("fff9c4"))
	c.draw_circle(left_hand,3.6,Color("201d1a"))
	c.draw_circle(left_hand-Vector2(.5,.8),2.7,Color("50483c"))
	part(c,0,body-d*(3.5+rise*.7)+side*.45*stride,angle+stride*.045,Vector2(30+breath,32+breath),tint)
