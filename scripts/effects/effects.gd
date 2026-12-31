extends RefCounted

# Fixed particle budget shared by sparks, shrapnel, welding arcs and footfalls.
var budget=208
const TONES=[Color("ffc463"),Color("7de3de"),Color("ff7326"),Color("99eaff"),Color("c5b293")]
var live=[]
var rng=RandomNumberGenerator.new()

func clear():
	live.clear()

func shower(p,d,count,kind):
	for i in mini(count,budget-live.size()):
		var axis=Vector2.from_angle(rng.randf()*TAU) if d.is_zero_approx() else d.rotated(rng.randf_range(-.81,.81))
		var speed=rng.randf_range(.46,1.1)*[156,78,233,137,44][kind]
		var t=rng.randf_range(.55,1.1)*[.23,.41,.56,.22,.33][kind]
		live.append([p,axis*speed,rng.randf_range(3,10),rng.randf_range(18,90),t,t,kind])

func advance(dt):
	var drag=exp(-2.3*dt)
	for i in range(live.size()-1,-1,-1):
		var s=live[i]
		s[4]-=dt
		if s[4]<=0:
			live[i]=live.back()
			live.pop_back()
			continue
		s[0]+=s[1]*dt
		s[1]*=drag
		s[2]+=s[3]*dt
		s[3]-=426*dt
		if s[2]<0:
			s[2]=0.0
			s[3]*=-.36
			s[1]*=.68

func render(c):
	for s in live:
		var fade=s[4]/s[5]
		var p=s[0]-Vector2(0,s[2])
		var col=TONES[s[6]]
		if s[6]==4:
			c.draw_circle(p,1+3*(1-fade),Color(col,.34*fade))
		else:
			var v=(s[1]-Vector2(0,s[3]))*.034
			c.draw_line(p-v,p,Color(col,fade*.79),2.2,true)
			c.draw_line(p-v*.39,p,Color(col.lightened(.67),fade),1.2,true)
