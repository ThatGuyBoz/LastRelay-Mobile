extends RefCounted

var solids=[]
var windows=[]
var walls=[]
var nodes=[]
var costs=[]
var center:Vector2

# Stable IDs are part of the v0.07 checkpoint and first-clear records.
const ORDER=[0,2,3,4,1]
const RANK=[0,4,1,2,3]
const LIMITS=[5,9,6,7,8]
const IDS=["relay_yard","freight","westbrook","precinct","midway"]
const TITLES=["Ashfield Farm","Ironwood Rail Yard","Westbrook School","Ninth Precinct","Blackout Fair"]
const NOTES=["Four corner walls protect the barnyard. Cover the open gates.",
	"Moving carriages cut across three firing lanes.",
	"Buses screen the courts. Watch both ends of the school corridor.",
	"Parked cruisers block sightlines around the station. Guard the cross streets.",
	"Tents break up the midway. Expect fast attacks from every side."]
const ACCENTS=["e6b15f","dd8162","86cfaa","8fbcdd","ef8976"]
const REGIONS=[Rect2(36,222,555,280),Rect2(646,221,581,263),Rect2(35,783,557,306),Rect2(705,688,467,468)]
var props=[]
var site=0
var concrete_count=0

func block(x,y,w,h,landmark=false):
	var rect=Rect2(center+Vector2(x,y)-Vector2(w,h)*.5,Vector2(w,h))
	if landmark:props.append(rect)
	else:walls.append(rect)

func _init(home,index=0,preview=false):
	center=home
	site=index
	if site==0:
		for sx in [-1,1]:
			for sy in [-1,1]:
				var corner=home+Vector2(263*sx,171*sy)
				walls.append(Rect2(corner-Vector2(88*sx,0)-Vector2(99,11),Vector2(198,22)))
				walls.append(Rect2(corner-Vector2(0,54*sy)-Vector2(11,65),Vector2(22,130)))
	elif site==1:
		for side in [-1,1]:
			block(365*side,0,186,80,true)
			block(-228*side,204*side,194,78,true)
			block(483*side,204*side,182,78,true)
			block(98*side,151*side,172,22)
	elif site==2:
		for side in [-1,1]:
			block(side*418,side*130,82,182,true)
			block(side*515,-side*183,184,80,true)
			block(224*side,58*side,22,246)
			block(120*side,-side*194,230,22)
	elif site==3:
		for side in [-1,1]:
			block(285*side,-182*side,138,70,true)
			block(150*side,142*side,68,132,true)
			block(499*side,52*side,72,141,true)
			block(-51*side,220*side,168,22)
			block(310*side,56*side,22,182)
	elif site==4:
		for side in [-1,1]:
			block(193*side,-49*side,102,102,true)
			block(55*side,193*side,96,96,true)
			block(380*side,132*side,120,120,true)
			block(492*side,-167*side,100,100,true)
			block(261*side,-213*side,136,22)
	for wall in walls:
		var side=0 if wall.size.x>wall.size.y else 1
		var window=wall
		window.size[side]=46
		window.position[side]=wall.get_center()[side]-23
		windows.append(window)
		var slab=wall
		slab.size[side]=(wall.size[side]-46)*.5
		solids.append(slab)
		slab.position[side]=window.end[side]
		solids.append(slab)
	concrete_count=solids.size()
	walls.append_array(props)
	solids.append_array(props)
	if site==1:
		parked=props.duplicate()
		prepare_rail([])
	if preview:return
	rebuild()

func rebuild():
	var home=center
	nodes.clear()
	costs.clear()
	# Precompute shortest distances around the corners to the relay.
	for wall in walls:
		var outer=wall.grow(21)
		for p in [outer.position,outer.end,Vector2(outer.position.x,outer.end.y),Vector2(outer.end.x,outer.position.y)]:
			if p not in nodes and clear(p,p,16):
				nodes.append(p)
				costs.append(p.distance_to(home) if clear(p,home,15) else INF)
	for pass_id in nodes.size():
		var changed=false
		for i in nodes.size():
			for j in nodes.size():
				var cost=costs[j]+nodes[i].distance_to(nodes[j])
				if cost<costs[i] and clear(nodes[i],nodes[j],15):
					costs[i]=cost
					changed=true
		if not changed:break

func overlaps(rect):
	for wall in walls:
		if wall.grow(3).intersects(rect):return true
	return false

func clear(a,b,pad=12.0):
	var d=(b-a)*.5
	var mid=a+d
	for wall in walls:
		var h=wall.size*.5+Vector2.ONE*pad
		var offset=mid-wall.get_center()
		if absf(offset.x)>h.x+absf(d.x) or absf(offset.y)>h.y+absf(d.y):continue
		if absf(offset.cross(d))<=h.x*absf(d.y)+h.y*absf(d.x):return false
	return true

func steer(p):
	if clear(p,center):return center
	var best=INF
	var target=center
	for i in nodes.size():
		var dist=p.distance_to(nodes[i])
		if dist<4 or dist+costs[i]>=best:continue
		if clear(p,nodes[i],10):
			best=dist+costs[i]
			target=nodes[i]
	return target

func slide(p,q):
	if clear(p,q,9):return q
	var x=Vector2(q.x,p.y)
	var y=Vector2(p.x,q.y)
	if x!=p and clear(p,x,9):return x
	if clear(p,y,9):return y
	return p

func paint(c,atlas):
	for w in solids:
		c.draw_rect(Rect2(w.position+Vector2(3,7),w.size).grow(3),Color("0911116e"))
	for i in concrete_count:
		var w=solids[i]
		c.draw_rect(w.grow(1),Color("252c2b"))
		c.draw_rect(w,Color("515553"))
		var face=Rect2(w.position,w.size-Vector2(0,5))
		c.draw_rect(face,Color("858780"))
		c.draw_line(w.position,w.position+Vector2(w.size.x,0),Color("c0bdab"),2)
		var axis=Vector2.RIGHT if w.size.x>w.size.y else Vector2.DOWN
		var across=Vector2.DOWN if axis==Vector2.RIGHT else Vector2.RIGHT
		for n in range(22,int(w.size.dot(axis)),37):
			var p=w.position+axis*n
			c.draw_line(p,p+across*face.size.dot(across),Color("4d514d"),2)
			c.draw_circle(p+axis*5+across*5,1.5,Color("42423d"))
		for sign_dir in [-1,1]:
			var p=face.get_center()+axis*sign_dir*(face.size.dot(axis)*.5-11)
			c.draw_rect(Rect2(p-Vector2(8,5),Vector2(16,10)),Color("292e2c"))
			for k in [-5,1]:
				c.draw_line(p+Vector2(k,4),p+Vector2(k+4,-4),Color("edb44e"),3)

	for w in windows:
		var axis=Vector2.RIGHT if w.size.x>w.size.y else Vector2.DOWN
		var n=axis.orthogonal()
		var mid=w.get_center()
		c.draw_line(mid-axis*23,mid+axis*23,Color("142c34"),7,true)
		c.draw_line(mid-axis*23,mid+axis*23,Color("8ddcea"),3,true)
		for j in [-1,1]:
			var p=mid+axis*21*j
			c.draw_line(p-n*9,p+n*9,Color("273338"),5)
			c.draw_line(p-n*8,p+n*8,Color("f4c678"),2)
		for j in [-5,1]:
			var p=mid+j*axis
			c.draw_line(p-axis*2-n*3,p+axis*2+n*3,Color("efffff"),1.8,true)

	for w in props:
		var vertical=w.size.x<w.size.y
		var size=Vector2(w.size.y,w.size.x) if vertical else w.size
		c.draw_set_transform(w.get_center(),PI/2 if vertical else 0.0)
		if site==1:
			c.draw_rect(Rect2(-size.x*.5-5,-size.y*.42,size.x+10,size.y*.84),Color("242928"))
			for sign_dir in [-1,1]:
				for x in [-.36,-.23,.23,.36]:
					c.draw_circle(Vector2(size.x*x,sign_dir*32),8,Color("282d2f"))
		c.draw_texture_rect_region(atlas,Rect2(-size*.5,size),REGIONS[site-1])
		if site==1:
			for side in [-1,1]:
				var lamp=Vector2(side*(size.x*.5+2),0)
				c.draw_rect(Rect2(lamp-Vector2(4,8),Vector2(8,16)),Color("202129"))
				c.draw_circle(lamp,7,Color(1,.32,.07,.27+.19*sin(rail_time*7)))
				c.draw_circle(lamp,3,Color("ffc555"))
	c.draw_set_transform(Vector2.ZERO)

func ground(c):
	if site==0:return
	var paint=Color("f6e5b374")
	c.draw_rect(Rect2(0,0,1536,864),Color(["00000000","40281e34","29483844","14263b56","532e3447"][site]))
	match site:
		1:
			for line in [-204,0,204]:
				var y=center.y+line
				for x in range(44,1497,26):
					c.draw_rect(Rect2(x,y-32,11,64),Color("39272486"))
					c.draw_line(Vector2(x,y-32),Vector2(x,y+32),Color("b19a7488"),2)
				for dy in [-21,21]:
					c.draw_line(Vector2(38,y+dy),Vector2(1498,y+dy),Color("232528ac"),8)
					c.draw_line(Vector2(38,y+dy-2),Vector2(1498,y+dy-2),Color("b7b8aaac"),3)
		2:
			for side in [-1,1]:
				var p=center+Vector2(468*side,0)
				var r=Rect2(p-Vector2(160,247),Vector2(320,494))
				c.draw_rect(r,Color("2f614f59"))
				c.draw_rect(r,paint,false,4)
				c.draw_line(p-Vector2(160,0),p+Vector2(160,0),paint,4)
				c.draw_arc(p,53,0,TAU,48,paint,4,true)
				for end in [-1,1]:
					var q=p+Vector2(0,end*190)
					c.draw_rect(Rect2(q-Vector2(54,55),Vector2(108,110)),Color("c261405a"))
					c.draw_rect(Rect2(q-Vector2(54,55),Vector2(108,110)),paint,false,3)
					c.draw_arc(q-Vector2(0,end*55),54,0,TAU,40,paint,3,true)
		3:
			for sign_dir in [-1,1]:
				var p=center+Vector2(sign_dir*503,0)
				c.draw_rect(Rect2(p-Vector2(184,300),Vector2(368,600)),Color("161f294b"))
				for i in range(-3,4):
					c.draw_line(p+Vector2(170,i*88),p+Vector2(10,i*88),paint,3)
				for i in range(-265,268,54):
					c.draw_line(p+Vector2(-85,i),p+Vector2(-85,i+28),paint,4)
				for i in 9:
					c.draw_rect(Rect2(center+Vector2(-98+i*23,sign_dir*293-26),Vector2(13,52)),paint)
		4:
			for i in 24:
				var a=i*TAU/24
				var b=a+TAU/24
				c.draw_colored_polygon(PackedVector2Array([center,center+Vector2.from_angle(a)*316,center+Vector2.from_angle(b)*316]),Color("a1372c33" if i%2 else "ead19528"))
			for r in [151,305,316]:
				c.draw_arc(center,r,0,TAU,100,paint,4,true)
			for side in [-1,1]:
				for i in range(-5,6):
					var q=center+Vector2(side*615,49*i)
					c.draw_circle(q,16,Color("96382b80"))
					c.draw_circle(q,9,paint)

func shot_distance(origin,d,limit):
	for slab in solids:
		var entry=0.0
		var leave=limit
		for i in 2:
			if absf(d[i])<.000001:
				if origin[i]<slab.position[i] or origin[i]>slab.end[i]:
					leave=-1
					break
			else:
				var a=(slab.position[i]-origin[i])/d[i]
				var b=(slab.end[i]-origin[i])/d[i]
				entry=maxf(entry,minf(a,b))
				leave=minf(leave,maxf(a,b))
		if leave>=entry:limit=entry
	return limit

func clear_shot(a,b):
	return shot_distance(a,a.direction_to(b),a.distance_to(b))>=a.distance_to(b)-.01

# The preview, reserved building space and collision bodies share each stroke.
var parked=[]
var lanes=[]
var strokes=[]
var rail_time=0.0
var route_update=0.0

func prepare_rail(footprints):
	lanes.clear()
	strokes.clear()
	for r in parked:
		var span=132.0 if r.size.x==186 else (104.0 if r.size.x==194 else 108.0)
		# A v0.07 fort may already stand beside a carriage. Shorten the
		# stroke locally, leaving that fort exactly where the player put it.
		for f in footprints:
			if f.end.y<r.position.y-14 or f.position.y>r.end.y+14:continue
			var room=maxf(f.position.x-r.end.x,r.position.x-f.end.x)-17
			span=minf(span,maxf(0,room))
		strokes.append(span)
		lanes.append(r.grow_individual(span,0,span,0))

func crosses_track(r):
	for lane in lanes:
		if lane.grow(15).intersects(r):return true
	return false

func park():
	prepare_rail([])
	route_update=0.0
	advance_rail(0.0)

func advance_rail(t):
	rail_time=t
	for i in parked.size():
		var r=parked[i]
		var row=signf(r.get_center().y-center.y)
		var rate=1.04 if row==0 else (.78 if row>0 else .92)
		var direction=-1.0 if row>0 else 1.0
		r.position.x+=direction*strokes[i]*sin(t*rate)
		props[i]=r
		walls[windows.size()+i]=r
		solids[concrete_count+i]=r
	if t>=route_update:
		rebuild()
		route_update=t+.15

func displace(p,pad):
	# Keep actors just ahead of the advancing side. A crossing against a
	# fixed wall can require leaving the track by its short side instead.
	for r in props:
		var box=r.grow(pad)
		if not box.has_point(p):continue
		var best=INF
		var out=p
		for q in [Vector2(box.position.x-1,p.y),Vector2(box.end.x+1,p.y),Vector2(p.x,box.position.y-1),Vector2(p.x,box.end.y+1)]:
			if not clear(q,q,9):continue
			if q.distance_squared_to(p)<best:
				out=q
				best=q.distance_squared_to(p)
		return out
	return p

func paint_tracks(c):
	for r in lanes:
		c.draw_rect(r,Color("ffc55913"))
		for y in [r.position.y,r.end.y]:
			c.draw_dashed_line(Vector2(r.position.x,y),Vector2(r.end.x,y),Color("ffbf508c"),2,10)
		for side in [-1,1]:
			var p=r.get_center()+Vector2(side*(r.size.x*.5-16),0)
			for x in [0,10]:
				var tip=p-Vector2(side*x,0)
				c.draw_polyline(PackedVector2Array([tip+Vector2(-side*8,-9),tip,tip+Vector2(-side*8,9)]),Color("ffd382"),3,true)
