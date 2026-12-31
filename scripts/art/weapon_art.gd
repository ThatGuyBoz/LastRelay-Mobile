extends RefCounted
# Side profiles in local coordinates. The preview and the catalogue share the same drawings.
const DARK=Color("10191e")
# Receiver, furniture and inlay per finish, in Armory weapon order.
const FINISHES=[
	["9aa9b0 574142 f7c178","d34452 591e36 fff0ca","343753 171933 8af8ec"],
	["967045 463a2e d1d69b","cc733c 493127 ffe69c","282839 130f1d ddb779"],
	["777776 492d27 e3a05f","ff9c28 802821 fff084","992d22 2d1b22 ffe381"],
	["697c89 223847 eba765","fa7faa 6b316f 9efbf6","462c7e 171831 ff59bb"],
	["a58a65 49473c ffda92","deb330 383531 fff6aa","9e263f 201726 ff7955"],
	["c39d72 74382c fdeec6","ad283b 302136 ffe78c","e3ae47 17382e 8effbd"],
	["456276 1f303a e1b470","327bde 18345c abefff","293c38 122625 c5ff67"],
	["7b8251 863f28 f1cb8d","eb762b 382724 ffe691","791c2b 251924 ffbc8e"],
	["778658 343d31 f5e6ac","138f9a 15385b 82faee","e1e5dc 283442 ffa054"],
	["9e6849 573124 fad79c","90a53e 253931 f9e88b","423453 191624 e1b6ff"],
	["488369 23372e f7ce77","f1b326 262b32 fff2ab","773c33 272736 ffca7e"],
	["907364 43373a ffad75","419aca 233858 dafbff","383743 231e2a ff582d"],
	["ad8d69 643c30 ffe6ad","ecdfbf 812a28 e54034","30365e 181628 f8d783"],
	["788079 303f41 fca660","badb32 203d39 89fff3","673b84 21172e f785ee"],
	["ac9a72 4d5845 eed5a8","d28948 4a3737 ffda8f","214271 101e35 8ef4ff"],
	["677a54 423c2c dec28d","dc493b 352525 ffee81","287993 152845 b1faff"],
	["ae785a 573b34 fed487","586ec3 28324d ffb543","555164 201b2a ffd263"]
]
var STEEL
var BRIGHT
var GRIP
var SAND
var WALNUT
var OLIVE
var GOLD
var finish=0
var last_skin=-1

func set_finish(id,slot):
	var key=id*4+slot
	if key==last_skin:return
	last_skin=key
	finish=slot
	if slot==0:
		STEEL=Color("566975")
		BRIGHT=Color("b7c9c7")
		GRIP=Color("32454b")
		SAND=Color("c4a478")
		WALNUT=Color("ae6845")
		OLIVE=Color("758067")
		GOLD=Color("efae47")
		return
	var palette=FINISHES[id][slot-1].split(" ")
	STEEL=Color(palette[0])
	GRIP=Color(palette[1])
	GOLD=Color(palette[2])
	BRIGHT=GOLD.lightened(.37)
	SAND=STEEL.lightened(.08)
	WALNUT=GRIP.lerp(STEEL,.28)
	OLIVE=STEEL.darkened(.08)

func inlay(x,y,w,h,col):
	var bottom=y+h
	match finish:
		1:
			# Brushed metal with a maker's band.
			line(x,y+h*.72,x+w,y+h*.72,GOLD,1.5)
			for dx in [5,10]:
				line(x+dx,y,x+dx,y+h-1,GOLD if dx==5 else GRIP,3)
		2:
			# Alternating slashes across the panel.
			var step=w/5.0
			for j in 5:
				var u=x+step*j
				var tip=bottom if j%2==0 else y
				var base=y if j%2==0 else bottom
				c.draw_colored_polygon(PackedVector2Array([Vector2(u,base),Vector2(u+step*.6,base),Vector2(u+step,tip)]),GOLD if j%2==0 else col.darkened(.56))
		3:
			# Double pinstripe with a diamond set into the enamel.
			var u=x+w*.75
			var v=y+h*.5
			var d=minf(7,h*.44)
			for yy in [y+1,bottom-1]:line(x,yy,x+w,yy,GOLD,1.5)
			line(x,v,u,v,GOLD,1)
			c.draw_colored_polygon(PackedVector2Array([Vector2(u-d,v),Vector2(u,y),Vector2(u+d,v),Vector2(u,bottom)]),GOLD)
			c.draw_circle(Vector2(u,v),d*.4,DARK)

var c

func line(x,y,u,v,col,w=1.4):
	c.draw_line(Vector2(x,y),Vector2(u,v),col,w,true)

func shape(points,col):
	var a=PackedVector2Array()
	for j in range(0,points.size(),2):a.append(Vector2(points[j],points[j+1]))
	var top=a[0].y
	var bottom=top
	for v in a:
		top=minf(top,v.y)
		bottom=maxf(bottom,v.y)
	var shades=PackedColorArray()
	for v in a:
		var u=(v.y-top)/maxf(1,bottom-top)
		shades.append(col.lightened(.15).lerp(col.darkened(.24),u))
	c.draw_polygon(a,shades)
	a.append(a[0])
	c.draw_polyline(a,DARK,2,true)

func plate(x,y,w,h,col):
	c.draw_rect(Rect2(x,y,w,h),col)
	if h>8 and w>6:
		c.draw_rect(Rect2(x+1,y+1,w-2,h*.29),col.lightened(.12))
		c.draw_rect(Rect2(x+1,y+h*.72,w-2,h*.26),col.darkened(.15))
	if finish and w>=40 and h>=15:inlay(x+3,y+2,w-6,h-4,col)
	c.draw_rect(Rect2(x,y,w,h),DARK,false,1.6)
	line(x+1,y+1,x+w-1,y+1,col.lightened(.32),1)
	line(x+1,y+h-2,x+w-1,y+h-2,col.darkened(.38),1.4)

func rivet(x,y):
	c.draw_circle(Vector2(x,y),2.5,DARK)
	c.draw_circle(Vector2(x-.4,y-.5),1.35,BRIGHT)

func vents(x,y,n,step,h):
	for i in n:
		line(x+i*step,y,x+i*step-1,y+h,DARK,2)
		line(x+i*step+1.5,y,x+i*step+.5,y+h,Color(1,1,1,.21),.8)

func grip(x,y,col):
	shape([x,y,x+20,y,x+13,y+31,x+15,y+37,x-7,y+37],col)
	for i in 5:line(x+1-i,y+12+i*4,x+12-i,y+12+i*4,DARK,1)
	rivet(x+5,y+6)
	c.draw_arc(Vector2(x+25,y+2),10,-.2,PI,14,DARK,3,true)
	line(x+21,y,x+25,y+7,DARK,2)

func stock(col):
	shape([-165,-16,-86,-16,-73,-9,-81,4,-110,4,-155,24,-165,24],col)
	plate(-169,-18,7,43,GRIP)
	line(-157,-11,-94,-11,col.lightened(.28),2)
	line(-155,14,-116,0,col.darkened(.3),2)
	rivet(-153,-3)

func rail(x,y,w):
	plate(x,y,w,5,STEEL)
	for i in range(0,w,6):line(x+i,y,x+i,y+2,DARK,2)

func bounds_for(id):
	return [Vector2(133,101),Vector2(346,68),Vector2(341,103),Vector2(295,110),Vector2(347,92),Vector2(158,107),Vector2(296,93),Vector2(346,108),Vector2(346,102),Vector2(242,74),Vector2(346,112),Vector2(346,113),Vector2(147,105),Vector2(300,110),Vector2(346,108),Vector2(346,88),Vector2(346,114)][id]

func draw(canvas,id,center,width,height,rotation=0.0,stretch=1.0,slot=0):
	c=canvas
	set_finish(id,slot)
	var bounds=bounds_for(id)
	var zoom=minf(width/bounds.x,height/bounds.y)
	c.draw_set_transform(center,rotation,Vector2(zoom,zoom*stretch))
	match id:
		0,5,12:
			var silver=id==5
			var front=74 if silver else (68 if id==12 else 60)
			var alloy=STEEL if slot else (Color("b9c7cb") if silver else (Color("63727b") if id==12 else STEEL))
			shape([-52,-19,front,-19,front,-4,8,-4,-4,7,-22,7,-33,46,-61,46,-48,0,-60,-7],GRIP)
			shape([-45,-1,-24,2,-36,41,-56,41],WALNUT if slot else (Color("834938") if silver or id==12 else Color("3d4848")))
			vents(-49,27,5,3,9)
			rivet(-39,9)
			plate(-62,42,32,6,DARK)
			c.draw_arc(Vector2(-10,1),14,-.3,PI,18,STEEL,4,true)
			line(-16,-3,-11,6,BRIGHT,2)
			shape([-59,-32,-53,-39,front-5,-39,front,-33,front,-14,-59,-14],alloy)
			if slot:inlay(-29,-36,front+22,19,alloy)
			plate(-53,-42,9,4,GRIP)
			plate(front-11,-43,6,5,GOLD)
			plate(-6,-38,25,8,GRIP)
			vents(-51,-33,6,4,15)
			line(-23,-26,front-3,-26,alloy.lightened(.37),2)
			line(-21,-18,front-6,-18,alloy.darkened(.4),2)
			plate(-32,-15,15,5,STEEL)
			if id==12:
				plate(-67,-35,9,10,GRIP)
				line(-51,5,-37,19,SAND,2)
			if silver:vents(43,-36,5,5,7)
		1,9,15:
			if id!=9:stock(GRIP if id==15 else WALNUT)
			else:
				shape([-113,20,-68,-16,-30,-14,-38,4,-94,34,-110,33],WALNUT)
				line(-104,25,-62,-5,Color("de9054"),2)
				rivet(-93,22)
			var muzzle=169 if id!=9 else 115
			plate(-8,-19,muzzle+8,11,STEEL)
			plate(-5,-8,muzzle-12 if id!=9 else muzzle+5,9,GRIP)
			plate(muzzle-10,-22,5,3,GOLD)
			c.draw_arc(Vector2(-52,4),11,0,PI,16,DARK,3,true)
			plate(-79 if id!=9 else -54,-21,89 if id!=9 else 64,26,STEEL)
			plate(-27,-17,32,12,GRIP)
			rivet(-36,-7)
			plate(15,-9,76,17,GRIP if id==15 else WALNUT)
			vents(22,-5,12,5,10)
			if id==15:
				grip(-79,3,GRIP)
				rail(-74,-27,85)
				plate(-70,-36,20,9,STEEL)
			if id==1:rail(-61,-26,62)
		3,6,13:
			var tan=id==3
			plate(-136,-29,88,8,STEEL)
			plate(-139,-32,9,52,GRIP)
			line(-130,14,-72,-22,GRIP,8)
			plate(54,-25,86,10,STEEL)
			plate(122,-29,19,18,GRIP)
			grip(-56 if tan else -39,-5,GRIP)
			if tan:
				shape([-68,-21,49,-21,34,29,-8,29,-13,4,-63,0],SAND)
				plate(2,26,18,23,GRIP)
				plate(-12,0,27,22,GRIP)
				vents(-5,4,4,5,12)
				plate(43,-29,51,27,SAND)
				vents(51,-24,7,6,14)
			else:
				if id==13:
					plate(2,-5,19,53,GRIP)
					rail(-56,-38,135)
					plate(31,-3,17,31,STEEL)
				else:shape([1,-10,22,-10,25,22,34,42,16,46,6,27],STEEL)
				shape([20,-26,99,-26,93,1,24,1],GRIP)
				vents(32,-20,10,6,12)
				c.draw_circle(Vector2(98,-33),8,DARK,false,3,true)
			plate(-69,-33,114,25,SAND if tan else STEEL)
			rail(-66,-38,118)
			plate(-33,-26,59,8,GRIP)
			plate(-30,-25,16,6,BRIGHT)
			rivet(-54,-17)
		7,8,10,14,16:
			var wood=id==7
			var belt=id in [10,16]
			var col=SAND if id==14 else (WALNUT if wood else (OLIVE if id==10 else GRIP))
			stock(col)
			plate(-94,-20,130,31,SAND if id==14 else STEEL)
			grip(-57,10,col)
			plate(19,-16,149,9,STEEL)
			plate(151,-19,18,15,GRIP)
			vents(155,-16,3,5,7)
			plate(101,-29,6,21,GRIP)
			line(101,-28,90,-13,DARK,4)
			plate(25,-21,68,23,col)
			vents(34,-16,9,6,12)
			if belt:
				plate(-21,7,64,44,OLIVE if id==10 else GRIP)
				plate(-24,9,70,7,GRIP)
				for i in 7:plate(-23+6*i,-6,5,16,GOLD)
				line(84,-1,119,26,STEEL,4)
				line(84,0,145,14,STEEL,4)
			elif id==14:
				plate(-18,9,26,36,STEEL)
				vents(-12,15,3,6,24)
			else:
				shape([-22,7,6,7,10,26,26,43,4,51,-14,31],GRIP)
				for k in 4:line(-15+k*5,12,3+k*5,41,STEEL,1.6)
			plate(-80,-16,79,10,GRIP)
			plate(-71,-14,25,4,BRIGHT)
			rivet(10,-5)
			if id==16:
				plate(-77,-29,105,10,STEEL)
				plate(4,-48,51,8,GRIP)
				line(9,-41,20,-17,GRIP,6)
				plate(12,-13,17,6,GOLD)
			elif id==14:
				rail(-86,-26,176)
				plate(-6,-42,35,16,GRIP)
			elif not wood:
				rail(-90,-26,113)
				plate(-56,-41,40,15,GRIP)
				plate(-24,-44,10,18,STEEL)
				plate(-13,-41,4,9,Color("63d2c4"))
			else:plate(32,-28,51,8,WALNUT)
		11:
			for i in 5:plate(-44,-24+i*10,210,9,STEEL if i<3 else GRIP)
			for x in [-25,50,127,155]:plate(x,-29,11,57,GRIP)
			plate(-133,-34,94,68,STEEL)
			plate(-166,-27,39,54,GRIP)
			plate(-115,-45,46,12,GRIP)
			plate(-117,-26,59,51,GRIP)
			vents(-108,-20,8,6,38)
			plate(-64,-37,20,74,STEEL)
			for i in 9:plate(-131+i*8,32,7,16,GOLD)
			rivet(-54,18)
			rivet(-54,-18)
		2:
			for x in [-154,-118]:
				plate(x,-39,33,82,OLIVE)
				for y in [-30,22]:plate(x-2,y,37,7,GRIP)
				plate(x+8,-46,16,8,STEEL)
			c.draw_arc(Vector2(-65,8),36,0,PI,26,DARK,7,true)
			plate(-44,-21,207,10,STEEL)
			plate(-42,-25,92,24,GRIP)
			grip(-20,-1,STEEL)
			plate(56,-16,48,18,OLIVE)
			plate(145,-26,21,21,GRIP)
			plate(153,-13,12,4,GOLD)
			vents(62,-12,7,6,9)
		4:
			plate(-158,-19,316,28,OLIVE)
			plate(-154,-15,307,4,BRIGHT if slot else Color("aeb78a"))
			plate(-88,-23,142,35,OLIVE)
			plate(-82,-18,131,6,BRIGHT if slot else Color("929c77"))
			for x in [-169,-94,49,155]:plate(x,-26,14,42,GRIP)
			for x in [-144,128]:plate(x,-20,9,30,GOLD)
			plate(-58,-32,85,9,GRIP)
			plate(-49,-44,9,15,STEEL)
			plate(17,-40,6,12,STEEL)
			plate(-34,-12,47,14,GRIP)
			vents(-29,-10,6,6,8)
			line(-130,12,-68,34,GRIP,5)
			line(-68,34,104,10,GRIP,5)
	if slot>0:attachment(id,slot)
	c.draw_set_transform(Vector2.ZERO)
	c=null

func attachment(id,slot):
	var front=[60,169,166,141,170,74,141,169,169,115,169,166,68,141,169,169,169][id]
	var bore=[-26,-13,-16,-20,-5,-26,-20,-12,-12,-13,-12,0,-26,-20,-12,-13,-12][id]
	var pistol=id in [0,5,12]
	var accent=GOLD
	if slot==1:
		var w=21 if pistol else 33
		var h=48 if id==11 else (23 if pistol or id==4 else 17)
		plate(front-w-3,bore-h*.5,w,h,GRIP)
		for n in 3:line(front-w+2+n*5,bore-h*.35,front-w+2+n*5,bore+h*.35,STEEL,2)
		plate(front-8,bore-h*.5,5,h,accent)
	elif slot==2:
		var x=-46 if pistol else -33
		var y=-30 if pistol or id in [3,6,13] else -12
		plate(x,y,31,11,GRIP)
		for j in 4:line(x+6*j+5,y+8,x+6*j+8,y+3,accent,2.5)
	elif pistol or id==4:
		var x=12 if id==4 else -51
		var y=-40 if id==4 else -39
		plate(x,y-10,24,11,GRIP)
		plate(x+17,y-9,5,8,accent)
	else:
		var x=-29 if id!=11 else -109
		var y=8 if id in [7,8,10,14,16] else -5
		plate(x,y,35,10,GRIP)
		line(x+4,y+4,x+29,y+4,accent,3)
