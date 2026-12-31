extends Node2D
var g
var buttons=[]
var font=preload("res://assets/fonts/BarlowCondensed_700Bold.ttf")
const INK="0a171b"
const PANEL="14292c"
const BONE="f5f0db"
const AMBER="ffb349"
const SOFT="acc8bc"
const RED="ff7c62"
const BORDER="405854"

func txt(t,x,y,size=22,col=BONE,align=.5):
	var w=font.get_string_size(str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	draw_string(font,Vector2(round(x-align*w),y),str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(col))

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),Color(c))

func rim(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),Color(c),false,1.5)
func stripe(x,y,c):
	for j in 3:
		draw_line(Vector2(x+j*9,y),Vector2(x+7+j*9,y-15),Color(c),5,true)

func fit_size(label,width,preferred):
	var size=preferred
	while size>13 and font.get_string_size(str(label),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size-=1
	return size

func pressed_in(rect):
	for point in g.presses.values():
		if rect.has_point(point):return true
	return false

func btn(x,y,w,h,label,id,hot=false,sub=""):
	var r=Rect2(x,y,w,h)
	buttons.append([r,id])
	var over=pressed_in(r)
	box(x,y,w,h,("ffcb78" if over else AMBER) if hot else ("294447" if over else PANEL))
	rim(x,y,w,h,AMBER if over or hot else BORDER)
	txt(label,x+w/2,y+h/2+(8 if sub=="" else -1),fit_size(label,w-18,24 if w>=125 else 21),INK if hot else BONE)
	if sub!="":txt(sub,x+w/2,y+h/2+21,fit_size(sub,w-16,17),INK if hot else SOFT)

func home():
	for i in 40:
		draw_rect(Rect2(i*17,0,17,720),Color(.012,.055,.07,.87*(1-pow(i/40.0,1.55))))
	balances(1222,45,true)
	txt("LAST",62,204,125,BONE,0)
	txt("RELAY",62,312,125,AMBER,0)
	txt("Build by day. Fight through the night.",70,360,27,BONE,0)
	var y=373
	if not g.checkpoint.is_empty():
		btn(70,y,376,56,"CONTINUE    /    DAY %02d"%g.checkpoint.night,"resume_save",true)
		y+=68
	btn(70,y,376,56,"ARCADE MODE","arcade",g.checkpoint.is_empty())
	btn(70,y+68,376,56,"ENDLESS MODE","endless",false,"Best   /   %02d nights"%g.best)
	btn(70,y+136,182,56,"LOADOUT","loadout")
	btn(264,y+136,182,56,"STORE","store")
	btn(70,y+204,376,56,"SETTINGS","settings")
	txt("CLOSED BETA",1152,681,19,AMBER,1)
	txt("v0.14",1220,681,19,SOFT,1)

func top():
	var day=g.phase=="day"
	box(0,0,1280,69,"09171bf9")
	box(0,68,1280,2,"455652")
	txt(("DAY" if day else "NIGHT")+"  %02d"%g.night,22,43,fit_size("NIGHT  %02d"%g.night,108,29),AMBER if day else RED,0)
	txt(("ENDLESS" if g.endless else "OF  %02d"%g.night_limit)+("   DEV" if g.dev else ""),137,42,17,SOFT,0)
	for i in 2:
		var x=285+i*216
		var hp=g.relay if i==0 else g.health
		var cap=500 if i==0 else g.max_hp()
		txt("BASE" if i==0 else "HEALTH",x,30,19,SOFT,0)
		txt("%d / %d"%[maxi(hp,0),cap],x+173,30,19,BONE,1)
		box(x,41,173,8,"3e5350")
		box(x,41,173*clampf(float(hp)/cap,0,1),8,RED if hp<cap*.35 else ("e8b962" if i==0 else "3dec79"))
	txt("SCRAP",736,41,21,SOFT,0)
	txt(g.scrap,910,45,fit_size(g.scrap,108,33),AMBER,1)
	if day:
		btn(1003,10,124,49,"PERKS","perks")
	else:
		txt("INFECTED",1017,26,16,RED)
		txt(g.dead.size()+g.remaining+g.tail,1017,52,26)
	btn(1138,10,124,49,"MENU","pause")

func build_bar():
	box(0,610,1280,110,INK)
	var b=null
	if g.selected>=g.forts.size():g.selected=-1
	if g.selected>=0:b=g.forts[g.selected]
	if g.plan>=0 or g.selected!=-1:
		# Fixed columns inside a centered safe area. A full-health structure
		# keeps the repair column so the upgrade targets never shift.
		btn(140,624,100,80,"BACK","cancel")
		if g.plan>=0:
			var k=g.plan
			txt(g.NAMES[k].to_upper(),262,655,26,AMBER,0)
			txt(g.DESC[k],262,684,19,SOFT,0)
			if k==0:btn(490,624,150,80,"ROTATE","rotate")
			txt("Tap to place permanently",965,671,22,BONE)
		elif b!=null:
			var path=b.get("path",0)
			var title=g.NAMES[b.k].to_upper()+"  L"+str(b.lv)
			txt(title,260,647,fit_size(title,170,21),AMBER,0)
			txt("%d / %d HP"%[b.hp,b.maxhp],260,672,18,BONE,0)
			if path>0:txt(g.BRANCHES[b.k][path-1][0],260,695,17,SOFT,0)
			if b.hp<b.maxhp:
				btn(440,624,144,80,"REPAIR","repair",false,"%d scrap"%g.repair_price(b))
			else:txt("FULL HP",512,671,19,SOFT)
			if path==0:
				for i in 2:
					var r=Rect2(596+i*278,624,266,80)
					var option=g.BRANCHES[b.k][i]
					var hovered=pressed_in(r)
					buttons.append([r,"path"+str(i+1)])
					draw_rect(r,Color("294447" if hovered else PANEL))
					draw_rect(r,Color(AMBER if hovered else BORDER),false,1.5)
					var x=r.get_center().x
					txt(option[0].to_upper(),x,647,21,AMBER)
					txt(option[1],x,670,18,BONE)
					txt("%d SCRAP"%g.get_price(b),x,693,18,SOFT if g.free or g.scrap>=g.get_price(b) else RED)
			elif b.lv<3:
				btn(596,624,544,80,"UPGRADE   /   %d SCRAP"%g.get_price(b),"upgrade",false,g.MASTERY[b.k])
			else:txt("MAX LEVEL",868,671,21,SOFT)
		else:
			txt("BASE",260,657,24,AMBER,0)
			txt("%d / 500 HP"%g.relay,260,684,18,BONE,0)
			if g.relay<500:btn(440,624,286,80,"REPAIR  +60 HP","base",false,"15 scrap")
			else:txt("FULL INTEGRITY",583,671,22,SOFT)
	else:
		for slot in g.BUILD_ORDER.size():
			var i=g.BUILD_ORDER[slot]
			var x=10+slot*148
			var rect=Rect2(x,619,141,92)
			if (i==1 and g.light_count()>=g.LIGHT_LIMIT) or (not g.free and g.scrap<g.COST[i]):
				box(x,619,141,92,"242a2b")
				g.icon(self,g.ART[i],Vector2(x+40,649),Vector2(56,54),false,Color(.48,.48,.48,.65))
				txt(g.COST[i],x+104,658,26,"747d7d")
				txt(g.NAMES[i],x+70,700,20,"747d7d")
				continue
			buttons.append([rect,"pick"+str(i)])
			var over=pressed_in(rect)
			box(x,619,141,92,"213b3d" if over else PANEL)
			rim(x,619,141,92,AMBER if over else BORDER)
			box(x+1,620,139,2,"527070" if over else "31494a")
			box(x+1,706,139,4,"0d2022")
			draw_circle(Vector2(x+40,650),29,Color("0c1d20"))
			draw_arc(Vector2(x+40,650),29,.23,2.87,24,Color("46605e"),2,true)
			g.icon(self,g.ART[i],Vector2(x+40,649),Vector2(56,54),false,Color(1.07,1.07,1.06))
			txt(g.COST[i],x+104,658,26,AMBER if g.free or g.scrap>=g.COST[i] else RED)
			txt(g.NAMES[i],x+70,700,20)
		btn(1047,620,222,91,"START NIGHT","play",true,"Defend the base")

func controls():
	box(0,610,1280,110,"09171bf5")
	var slot=0
	for i in g.carried:
		var x=10+202*slot
		var rounds="UNLIMITED" if i==0 else "%d   /   %d reserve"%[g.ammo[i],maxi(0,g.armory.reserve(i)-g.ammo[i])]
		btn(x,624,195,78,g.armory.SHORT[i],"gun"+str(i),i==g.weapon,rounds)
		slot+=1
	if g.no_reload:txt("INFINITE",747,670,21,AMBER)
	elif g.weapon!=0:btn(688,624,119,78,"RELOAD","reload",false,"" if g.reload_time<=0 else "%.1fs"%g.reload_time)
	btn(814,624,111,78,"DASH","dash",false,"" if g.dodge<=0 else "%.1fs"%g.dodge)
	txt("%d KILLS    +%d SCRAP"%[g.tally,g.profit],1100,650,21,AMBER)
	txt("x%d   +%d BONUS   +%d%% CRIT"%[g.combo,g.combo_bonus,roundi(g.combo_crit()*100)],1100,680,19,BONE)
	box(960,691,280,5,BORDER)
	box(960,691,280*g.combo_time/2.6,5,AMBER)
	for i in 2:
		var id=g.stick_l if i==0 else g.stick_r
		var center=Vector2(135 if i==0 else 1145,498) if id<0 else g.touch[id].start
		draw_circle(center,55,Color("0c151a77"))
		draw_arc(center,55,0,TAU,40,Color("fff6e1aa"),2)
		draw_circle(center+g.stick(id)*46,22,Color("ffe1a596"))
		if id<0:txt("MOVE" if i==0 else "FIRE",center.x,center.y+7,18)

func draft():
	buttons.clear()
	box(0,0,1280,720,"041118db")
	var tone= "8ce0c6"
	stripe(602,110,tone)
	txt("DAWN",662,110,23,tone)
	txt("CHOOSE ONE PERK",640,175,54)
	txt("NIGHT %02d HELD    /    %d KILLS    /    +%d SCRAP"%[g.night-1,g.tally,g.profit],640,215,23,SOFT)
	for i in 3:
		var k=g.choices[i]
		var x=117+i*355
		var rect=Rect2(x,249,335,315)
		var over=pressed_in(rect)
		buttons.append([rect,"perk"+str(i)])
		box(x,249,335,315,"234441" if over else "10262bf7")
		rim(x,249,335,315,tone if over else BORDER)
		box(x,249,335,4,tone)
		txt("0"+str(i+1),x+23,287,20,SOFT,0)
		var cx=x+167
		var center=Vector2(cx,334)
		draw_circle(center,48,Color("07191f"))
		draw_arc(center,48,0,TAU,44,Color(tone),2,true)
		txt(g.SYMBOL[k],cx,343,27,tone)
		txt(g.PERKS[k].to_upper(),cx,425,34)
		var gain=g.perk_effect(k)
		txt(gain,cx,460,fit_size(gain,298,23),SOFT)
		box(x+22,490,291,51,tone if over else "294449")
		txt("EQUIP" if k==0 or k>=10 else "TAKE   /   RANK %d"%(g.ranks[k]+1),cx,523,21,INK if over else BONE)
	txt("Tap a card to take that perk",640,623,22,SOFT)

func modal():
	buttons.clear()
	box(0,0,1280,720,"030b10c7")
	box(260,84,760,552,INK)
	rim(260,84,760,552,BORDER)
	box(260,84,760,4,AMBER)
	var m=g.overlay
	if m=="maps":maps_panel()
	elif m=="variants":variant_panel()
	elif m=="loadout":armory_panel()
	elif m=="store":store_panel()
	elif m=="replacekit":
		txt("REPLACE LOADOUT?",640,205,42,AMBER)
		txt(g.armory.NAMES[g.replace_id]+" needs %d blocks."%g.armory.BLOCKS[g.replace_id],640,268,27)
		txt("Equipping it will put your current weapons back in storage.",640,321,22,SOFT)
		btn(315,405,310,78,"CANCEL","loadout")
		btn(650,405,315,78,"EQUIP","shop_confirm_"+str(g.replace_id),true)
	elif m=="profiledev":
		txt("DEV TOOLS",640,160,40,AMBER)
		btn(316,384,648,73,"MAP ACCESS","devmaps")
		btn(316,210,648,73,"SET CASH","wallet_cash",false,str(g.armory.cash))
		btn(316,297,648,73,"SET TOKENS","wallet_tokens",false,str(g.armory.tokens))
		btn(316,482,648,74,"BACK","settings",true)
	elif m=="devmaps":
		txt("MAP ACCESS",640,146,35,AMBER)
		txt("Test unlocks last this session. Test runs do not save or earn rewards.",640,182,20,SOFT)
		for row in g.Site.ORDER.size():
			var i=g.Site.ORDER[row]
			var y=202+row*60
			txt(g.Site.TITLES[i],319,y+35,24,BONE,0)
			if g.progress_access(i):txt("UNLOCKED",848,y+34,20,MINT)
			else:btn(734,y,228,50,"RELOCK" if g.unlocked_map(i) else "UNLOCK","access_"+str(i),not g.unlocked_map(i))
		btn(316,520,208,65,"BACK","profiledev")
		btn(536,520,208,65,"RESET","access_reset")
		btn(756,520,208,65,"UNLOCK ALL","access_all",true)
	elif m=="wallet":
		txt("SET "+g.edit_currency.to_upper(),640,142,36,AMBER)
		box(345,165,590,66,PANEL)
		txt(g.amount if g.amount!="" else "Enter amount",640,210,31,BONE if g.amount!="" else SOFT)
		for n in 12:
			var key=["1","2","3","4","5","6","7","8","9","clear","0","back"][n]
			btn(345+n%3*200,247+int(n/3)*65,190,56,"DELETE" if key=="back" else key.to_upper(),"wallet_"+key)
		btn(345,525,285,66,"CANCEL","profiledev")
		btn(650,525,285,66,"SAVE","wallet_apply",true)
	elif m=="settings":
		txt("SETTINGS",640,181,48,AMBER)
		btn(316,238,648,79,"SOUND   "+("ON" if g.sound.enabled else "OFF"),"sound")
		btn(316,336,648,79,"BLOOD   "+("ON" if g.blood_on else "OFF"),"blood")
		if OS.is_debug_build():btn(316,432,648,67,"DEV TOOLS","profiledev")
		btn(316,518,648,70,"BACK","resume",true)
	elif m=="pause":
		txt("PAUSED",640,168,48)
		btn(315,211,310,73,"SOUND   "+("ON" if g.sound.enabled else "OFF"),"sound")
		btn(650,211,315,73,"BLOOD   "+("ON" if g.blood_on else "OFF"),"blood")
		if OS.is_debug_build():btn(315,303,650,73,"DEV TOOLS","dev")
		btn(315,395,650,74,"TITLE SCREEN","home",false,"Saves daytime planning only")
		btn(315,492,650,80,"RESUME","resume",true)
	elif m=="perks":
		txt("YOUR PERKS",640,155,42,AMBER)
		var slot=0
		for i in range(1,g.PERKS.size()):
			if g.ranks[i]<=0:continue
			var x=307+(slot%2)*349
			var y=185+int(slot/2)*49
			slot+=1
			txt(g.PERKS[i].to_upper()+"  ×"+str(g.ranks[i]),x,y,22,AMBER if g.ranks[i]>0 else SOFT,0)
			txt(g.perk_effect(i,g.ranks[i]),x,y+25,19,BONE,0)
		if slot==0:txt("Survive the night to earn your first perk.",640,345,26,SOFT)
		btn(317,535,646,62,"CLOSE","resume",true)
	elif m=="dev":
		txt("DEV TOOLS",640,161,43,AMBER)
		txt("Using a tool disables saves and records for this run.",640,202,22)
		var tools=[["cash","+500 SCRAP"],["zero","ZERO SCRAP"],["free","FREE BUILD "+("ON" if g.free else "OFF")],
			["heal","HEAL PLAYER"],["restore_all","REPAIR ALL"],["immortal","INVINCIBLE "+("ON" if g.immortal else "OFF")],
			["ammo","REFILL AMMO"],["maxgear","MAX GEAR"],["strip","RESET UPGRADES"],["wipe","CLEAR BLOOD"],["no_reload","NO RELOAD "+("ON" if g.no_reload else "OFF")]]
		if g.phase=="night":tools.append_array([["brute","+1 BRUTE"],["horde","+10 MIXED"],["clear","CLEAR NIGHT"]])
		for i in tools.size():
			btn(280+244*(i%3),215+63*int(i/3),232,55,tools[i][1],tools[i][0])
		btn(315,535,650,72,"RESUME","resume",true)
	elif m in ["arcade","endless"]:
		txt("START A NEW RUN?",640,230,46)
		txt(g.Site.TITLES[g.pending_map]+" will replace your saved day.",640,295,26,SOFT)
		btn(315,375,310,78,"CANCEL","resume")
		btn(650,375,315,78,"REPLACE SAVE","replace",true)
	else:
		var won=g.phase=="won"
		txt("EXTRACTION READY" if won else ("BASE LOST" if g.relay<=0 else "YOU FELL"),640,207,56,AMBER if won else RED)
		txt("%d nights held   /   %d infected down"%[g.night-1,g.kills],640,275,28)
		txt("DEV RUN" if g.dev else ("+%d CASH"%g.armory.earnings[0]+("  (INCLUDES %d CLEAR BONUS)"%g.armory.CLEAR_BONUS if won else "")+("     /     FIRST CLEAR   +1 TOKEN" if g.armory.earnings[1]>0 else "")),640,320,23,AMBER)
		btn(315,350,650,86,"KEEP GOING   /   ENDLESS" if won else "RESTART   /   NIGHT 1","continue" if won else "restart",true)
		btn(315,461,650,78,"TITLE SCREEN","home")

const STUDIO_LOGO=preload("res://assets/images/mirenzo.webp")

func studio_splash():
	var t=g.splash_time
	var fade=smoothstep(0.0,.36,t)*(1.0-smoothstep(1.68,g.SPLASH_LENGTH,t))
	# Use the untouched central artwork and extend its green margins.
	draw_texture_rect_region(STUDIO_LOGO,Rect2(0,0,118,720),Rect2(0,154,108,720))
	draw_texture_rect_region(STUDIO_LOGO,Rect2(118,0,1024,720),Rect2(0,154,1024,720))
	draw_texture_rect_region(STUDIO_LOGO,Rect2(1142,0,138,720),Rect2(932,154,92,720))
	draw_rect(Rect2(0,0,1280,720),Color(0,0,0,1-fade))

func _draw():
	buttons.clear()
	if g.splash_time<g.SPLASH_LENGTH:
		studio_splash()
		return
	if g.phase=="night":
		for z in g.dead:
			if z.lit or z.hp<=0:continue
			var p=g.to_global(z.p+Vector2(0,-5+sin(z.walk)))
			var hot=z.wind>0 or z.charge>0
			for side in [-1,1]:
				var eye=p+Vector2(side*4,0)
				var pulse=.5+.5*sin(g.clock*(8 if hot else 3.5)+z.walk*.3)
				draw_circle(eye,(7 if hot else 5)+pulse*2,Color(1,.06,.01,.1+.2*pulse))
				draw_circle(eye,(2.6 if hot else 1.6)+pulse*.6,Color("fff28d") if hot else Color("ff5936"))
	if g.phase=="home":home()
	else:
		top()
		if g.phase=="sunrise":
			txt("DAWN",640,205,48,AMBER)
		if g.phase=="day":build_bar()
		elif g.phase=="night":
			controls()
			
			if g.scream>0:
				txt("CINDER   /   DODGE",640,125,27,RED)
		if g.tip_time>0:
			box(390,87,500,44,"081519eb")
			txt(g.tip,640,117,22,AMBER)
		if g.phase=="night" and g.elapsed<2:
			txt("NIGHT   %02d"%g.night,640,218,46,AMBER)
		if g.phase=="night" and g.hurt>0:
			draw_rect(Rect2(5,5,1270,710),Color(.98,.18,.05,g.hurt*1.8),false,12)
	if g.overlay=="draft":draft()
	elif g.overlay!="" or g.phase in ["won","lost"]:modal()

var artbook=preload("res://scripts/art/weapon_art.gd").new()
const MINT="7ee3bd"

func blocks(x,y,n):
	for j in 3:
		box(x+23*j,y,18,12,AMBER if j<n else "36484b")

func gauge(x,y,label,amount,value,progress):
	txt(label,x,y+15,17,SOFT,0)
	for j in 10:
		var lit=j<roundi(amount*progress*10)
		box(x+108+j*16,y+3,13,11,(AMBER if j>=7 else MINT) if lit else "283d41")
	txt(value,x+337,y+15,18,BONE,1)

func armory_panel():
	var a=g.armory
	var i=a.selected
	var t=a.TYPE[i]
	var age=g.preview_time
	var anim=1-pow(1-clampf(age*3,0,1),3)
	var clock=Time.get_ticks_msec()*.001
	var coin=" TOKENS" if i in a.PREMIUM else " CASH"
	box(0,0,1280,720,"071316")
	txt("LOADOUT",42,60,38,BONE,0)
	balances(1070,42)
	btn(1101,17,141,51,"BACK","resume")
	for tab in a.TABS.size():
		var x=40+tab*201
		var rect=Rect2(x,87,195,52)
		var active=tab==a.category
		buttons.append([rect,"tab_"+str(tab)])
		box(x,87,195,52,AMBER if active else ("294749" if pressed_in(rect) else PANEL))
		txt(a.TABS[tab],x+97,121,22,INK if active else BONE)
	box(40,151,766,286,"10252a")
	for j in 24:
		box(41+j*32,152,1,284,"1b3034")
	for j in 9:box(41,152+j*32,764,1,"1b3034")
	for j in 14:
		draw_circle(Vector2(422,305),52+j*13,Color(.16,.68,.59,.018+.007*sin(clock*2)))
	for side in [-1,1]:
		for v in [-1,1]:
			var corner=Vector2(423+side*379,294+v*139)
			draw_line(corner,corner-Vector2(side*21,0),Color(AMBER),2)
			draw_line(corner,corner-Vector2(0,v*16),Color(AMBER),2)
	var title=a.NAMES[i] if a.fittings[i]==0 else a.part_name(i,a.fittings[i])+"  "+a.NAMES[i]
	txt(title.to_upper(),65,197,fit_size(title.to_upper(),528,34),BONE,0)
	txt("OWNED" if a.owned[i] else str(a.PRICE[i])+coin,780,194,25,MINT if a.owned[i] else AMBER,1)
	if g.shop_message=="Weapon unlocked" and age<1.1:
		var burst=age/1.1
		for j in 42:
			var direction=Vector2.from_angle(j*2.4)
			var start=Vector2(422,303)+direction*Vector2(296,86)*(1-pow(1-burst,4))
			draw_line(start,start+direction*Vector2(27,14)*(1-burst),Color(1,.71,.21,1-burst),2,true)
		draw_arc(Vector2(423,300),88*anim,0,TAU,80,Color(.45,1,.81,1-burst),2,true)
	artbook.draw(self,i,Vector2(423-38*(1-anim),299+2*sin(clock*2)),626,166,0,1,a.fittings[i])
	txt("AMMO",65,415,18,SOFT,0)
	txt(a.CALIBER[t],123,415,22,MINT,0)
	blocks(711,400,a.BLOCKS[i])
	btn(340,385,343,45,"VARIANTS","variants")
	var scan=fposmod(age*.86,1.0)
	if age<1.16:
		box(49+scan*740,209,2,173,"81ffe47e")
		box(36+scan*740,209,13,173,"81ffe413")
	box(40,449,766,169,"0e2024")
	txt("PERFORMANCE",61,480,20,AMBER,0)
	var damage=roundi(a.power(i)*(1 if a.MODE[i]==0 else 3.5))
	var pellet=a.MODE[i]==1
	gauge(62,496,"DAMAGE",minf(1.,damage*(3 if pellet else 1)/200.),str(damage)+(" ×7" if pellet else ""),anim)
	gauge(62,527,"FIRE RATE",minf(1.,.055/a.interval(i)),"%.1f/s"%(1./a.interval(i)),anim)
	gauge(62,558,"RELOAD",1.-a.reload_seconds(i)/4.3,"—" if i==0 else "%.2fs"%a.reload_seconds(i),anim)
	gauge(62,589,"MAGAZINE",minf(1.,sqrt(float(a.MAG[i])/100.)),"∞" if i==0 else str(a.MAG[i]),anim)
	box(421,465,1,139,BORDER)
	txt("SUPPLY    /    "+("UNLIMITED" if i==0 else "%d  %s"%[a.reserve(i),"UNITS" if t==2 else "ROUNDS"]),446,480,19,SOFT,0)
	if not a.owned[i]:
		btn(445,494,338,72,"UNLOCK   /   "+str(a.PRICE[i])+coin,"shop_unlock_"+str(i),true,"Includes one magazine")
		txt("Refill   /   %d for %d cash"%[a.PACK[t],a.COST[t]],614,598,18,SOFT)
	else:
		var fitted=i in a.kit
		var full=a.used()+a.BLOCKS[i]>3
		if fitted:btn(445,494,338,54,"UNEQUIP","shop_remove_"+str(i))
		elif i!=0 and a.reserve(i)==0:
			box(445,494,338,54,PANEL)
			txt("OUT OF AMMO",614,529,21,RED)
		else:
			btn(445,494,338,54,"EQUIP",("shop_replace_" if full else "shop_equip_")+str(i),true,"Replaces current loadout" if full else "")
		if i>0:
			btn(445,555,338,53,"BUY AMMO   /   %d CASH"%a.COST[t],"shop_pack_"+str(i),a.reserve(i)==0,"+%d  %s"%[a.PACK[t],a.CALIBER[t]])
		else:txt("Unlimited starter ammunition",614,586,19,SOFT)
	var entries=a.GROUPS[a.category]
	var step=146 if entries.size()==2 else 98
	for row in entries.size():
		var idx=entries[row]
		var y=151+row*step
		var sel=i==idx
		var rect=Rect2(820,y,420,step-8)
		buttons.append([rect,"item_"+str(idx)])
		box(820,y,420,step-8,"263939" if sel else ("1d383b" if pressed_in(rect) else PANEL))
		rim(820,y,420,step-8,AMBER if sel else BORDER)
		if sel:box(820,y,5,step-8,AMBER)
		txt(a.NAMES[idx].to_upper(),840,y+27,21,BONE,0)
		blocks(1153,y+13,a.BLOCKS[idx])
		artbook.draw(self,idx,Vector2(951,y+step*.5+11),209,step-50,0,1,a.fittings[idx])
		var state="EQUIPPED" if idx in a.kit else ("OWNED" if a.owned[idx] else str(a.PRICE[idx])+(" TOKENS" if idx in a.PREMIUM else " CASH"))
		txt(state,1220,y+step*.5+18,21,MINT if a.owned[idx] else AMBER,1)
	box(820,449,420,169,PANEL)
	txt("LOADOUT",838,481,20,AMBER,0)
	txt("%d / 3 BLOCKS"%a.used(),1221,481,19,SOFT,1)
	for j in 3:
		box(837+j*130,499,125,99,INK)
		txt("+",899+j*130,558,30,BORDER)
	var next=0
	for idx in a.kit:
		var x=837+next*130
		var width=a.BLOCKS[idx]*130-5
		box(x,499,width,99,INK)
		for j in a.BLOCKS[idx]:box(x+j*130,499,125,4,MINT)
		artbook.draw(self,idx,Vector2(x+width*.5,537),width-14,48,0,1,a.fittings[idx])
		txt(a.SHORT[idx],x+width*.5,585,18,BONE)
		buttons.append([Rect2(x,499,width,99),"item_"+str(idx)])
		next+=a.BLOCKS[idx]
	var msg=g.shop_message
	if msg=="":msg= ("Empty kit defaults to Glock 17" if a.kit.is_empty() else "Select a carried weapon to remove it")
	txt(msg,44,673,22,RED if msg=="Insufficient funds" else (MINT if g.shop_message!="" else SOFT),0)
	btn(820,635,420,59,"OPEN STORE","store",true)

func currency(p,token,size=1.0):
	draw_set_transform(p,0,Vector2.ONE*size)
	if token:
		for ring in [[16,2,"071719"],[15,1,"246151"],[15,-1,"94e3bb"],[12,-1,"419886"],[10,-1,"226858"]]:
			var hex=PackedVector2Array()
			for j in 6:hex.append(Vector2(0,ring[1])+Vector2.from_angle(PI/6+j*PI/3)*ring[0])
			draw_colored_polygon(hex,Color(ring[2]))
		for j in [-3,2]:
			draw_line(Vector2(j-2,4),Vector2(j+2,-6),Color("b6f3c6"),3.0,true)
		draw_line(Vector2(-12,-9),Vector2(0,-16),Color("ddffda"),1.6,true)
	else:
		for j in [4,1,-2]:
			draw_rect(Rect2(-16,j-10,32,20),Color("151e1b"))
			draw_rect(Rect2(-15,j-9,30,18),Color("a46232"))
			draw_rect(Rect2(-15,j-9,30,16),Color("e6a456"))
			draw_rect(Rect2(-12,j-7,24,12),Color("91512c"))
		draw_rect(Rect2(-14,-11,28,1.8),Color("ffe3a3"))
		draw_circle(Vector2(0,-3),5.5,Color("ffcd7c"))
		draw_circle(Vector2(0,-3),3.4,Color("d08a40"))
		for side in [-1,1]:draw_circle(Vector2(9*side,-3),1.4,Color("ffe0a1"))
	draw_set_transform(Vector2.ZERO)

func balances(right,y,back=false):
	var cash=str(g.armory.cash)
	var tokens=str(g.armory.tokens)
	var w1=font.get_string_size(cash,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
	var w2=font.get_string_size(tokens,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
	var left=right-w1-w2-105
	if back:box(left-16,y-23,right-left+34,46,"071316e6")
	currency(Vector2(left+16,y),false)
	txt(cash,left+42,y+8,24,AMBER,0)
	currency(Vector2(right-w2-28,y),true)
	txt(tokens,right,y+8,24,MINT,1)

func store_panel():
	var shop=g.store
	box(0,0,1280,720,"071316")
	txt("STORE",42,60,38,BONE,0)
	balances(1070,42)
	btn(1101,17,141,51,"BACK","resume")
	for row in 2:
		var accent=AMBER if row==0 else MINT
		var y=102+row*165
		for j in 4:
			var index=[[0,1,7,6],[2,3,9,8]][row][j]
			var item=shop.OFFERS[index]
			var x=40+304*j
			box(x,y,288,149,"112629")
			rim(x,y,288,149,BORDER)
			box(x,y,288,3,accent)
			for k in range(j,-1,-1):
				currency(Vector2(x+52+cos(k*2.5)*k*5,y+55-k*4),row==1,1.56)
			txt(item[1].to_upper(),x+102,y+39,18,SOFT,0)
			var amount=("%d,%03d CASH"%[int(item[2]/1000),item[2]%1000]) if row==0 else ("%d TOKEN"%item[3]+("S" if item[3]>1 else ""))
			txt(amount,x+102,y+76,30,accent,0)
			store_button(index,x+12,y+95,264,false)
	for j in 2:
		var x=40+j*608
		var y=432
		var item=shop.OFFERS[4+j]
		var accent=["f7976d","8cbddf"][j]
		box(x,y,592,173,"112629")
		rim(x,y,592,173,BORDER)
		box(x,y,592,3,accent)
		txt(item[1].to_upper(),x+20,y+41,26,accent,0)
		var got=true
		for slot in 2:
			var id=item[4][slot]
			got=got and g.armory.owned[id]
			artbook.draw(self,id,Vector2(x+149+slot*294,y+96),238,76)
			txt(g.armory.NAMES[id],x+149+slot*294,y+156,19,BONE)
		store_button(4+j,x+373,y+12,206,got)
	var info=shop.message
	if info=="":info="Real-money purchases unavailable in this build" if shop.provider==null else "Purchases use your platform account"
	txt(info,42,672,21,SOFT,0)
	btn(850,633,390,61,"OPEN LOADOUT","loadout",true)

func store_button(index,x,y,w,owned):
	var price=g.store.price(g.store.OFFERS[index][0])
	if owned or price=="" or g.store.pending!="":
		box(x,y,w,41,"203538")
		txt("OWNED" if owned else ("UNAVAILABLE" if price=="" else "PENDING"),x+w*.5,y+27,18,SOFT)
	else:btn(x,y,w,41,price,"iap_"+str(index),true)

var previews=[]
func maps_panel():
	if previews.is_empty():
		for i in g.Site.IDS.size():previews.append(g.Site.new(g.HOME,i,true))
	box(0,0,1280,720,"081619")
	var idx=g.pending_map
	var accent=g.Site.ACCENTS[idx]
	txt("CHOOSE A MAP",43,66,42,BONE,0)
	txt("ENDLESS MODE" if g.pending_mode=="endless" else "ARCADE MODE    /    %d NIGHTS"%g.Site.LIMITS[idx],330,64,24,AMBER,0)
	btn(1099,23,139,54,"BACK","resume")
	for row in previews.size():
		var i=g.Site.ORDER[row]
		var y=111+row*101
		var picked=i==idx
		var rect=Rect2(42,y,393,89)
		var tone=g.Site.ACCENTS[i]
		buttons.append([rect,"map_"+str(i)])
		box(42,y,393,89,"233e40" if picked or pressed_in(rect) else PANEL)
		rim(42,y,393,89,tone if picked else BORDER)
		box(42,y,5,89,tone if picked else BORDER)
		txt("%02d"%(row+1),79,y+53,24,tone)
		txt(g.Site.TITLES[i].to_upper(),112,y+38,27,BONE,0)
		for j in 5:box(113+22*j,y+55,18,7,tone if j<=row else "425254")
		txt(["EASY","NORMAL","HARD","SEVERE","EXTREME"][row],231,y+65,16,SOFT,0)
		if not g.unlocked_map(i):txt("LOCKED",418,y+64,16,RED,1)
		elif not g.progress_access(i):txt("TEST",418,y+64,16,AMBER,1)
		elif g.Site.IDS[i] in g.armory.cleared_maps:txt("CLEARED",418,y+64,16,MINT,1)
	var site=previews[idx]
	var anchor=Vector2(469,111)
	var ratio=.5
	var size=g.WORLD*ratio
	draw_texture_rect(g.yard,Rect2(anchor,size),false)
	draw_set_transform(anchor,0,Vector2.ONE*ratio)
	site.ground(self)
	draw_set_transform(Vector2.ZERO)
	for w in site.solids:
		var rect=Rect2(anchor+w.position*ratio,w.size*ratio)
		if w in site.props:
			var vertical=w.size.x<w.size.y
			var extent=Vector2(rect.size.y,rect.size.x) if vertical else rect.size
			draw_set_transform(rect.get_center(),PI/2 if vertical else 0.0)
			draw_texture_rect_region(g.artwork,Rect2(-extent*.5,extent),g.Site.REGIONS[idx-1])
			draw_set_transform(Vector2.ZERO)
		else:
			draw_rect(rect.grow(1.3),Color(INK))
			draw_rect(rect,Color("b8b4a1"))
	for w in site.windows:
		var axis=Vector2.RIGHT if w.size.x>w.size.y else Vector2.DOWN
		var p=anchor+w.get_center()*ratio
		draw_line(p-axis*12,p+axis*12,Color("81e2ef"),3)
	var home=anchor+g.HOME*ratio
	draw_circle(home,43,Color("07151899"))
	draw_arc(home,43,0,TAU,64,Color(AMBER),2,true)
	g.icon(self,0,home,Vector2(75,69))
	rim(469,111,768,432,accent)
	txt(g.Site.NOTES[idx],469,582,22,BONE,0)
	if g.pending_mode=="arcade":
		txt("+%d CASH FOR CLEARING"%g.armory.CLEAR_BONUS,469,644,22,AMBER,0)
		if not g.Site.IDS[idx] in g.armory.cleared_maps:
			txt("+1 TOKEN ON FIRST CLEAR",469,672,20,MINT,0)
	if g.unlocked_map(idx):
		btn(872,614,365,71,"DEPLOY" if g.progress_access(idx) else "TEST RUN","deploy",true,g.Site.TITLES[idx])
	else:
		box(872,614,365,71,PANEL)
		txt("LOCKED",1054,644,23,RED)
		txt("Clear "+g.Site.TITLES[g.Site.ORDER[g.Site.RANK[idx]-1]]+" in Arcade",1054,669,18,SOFT)

func variant_panel():
	var a=g.armory
	var i=a.selected
	box(0,0,1280,720,"071316")
	txt("VARIANTS",44,63,38,BONE,0)
	balances(1070,42)
	txt(a.NAMES[i].to_upper(),232,62,27,AMBER,0)
	btn(1101,17,141,51,"BACK","loadout")
	box(42,101,1196,168,"10252a")
	for j in 37:box(49+j*32,102,1,166,"1b3034")
	artbook.draw(self,i,Vector2(640,185),658,145,0,1,a.fittings[i])
	for j in 4:
		var x=42+j*302
		var active=j==a.fittings[i]
		var r=Rect2(x,285,290,375)
		var over=pressed_in(r)
		box(x,285,290,375,"203f40" if active or over else PANEL)
		rim(x,285,290,375,AMBER if active else BORDER)
		box(x,285,290,4,AMBER if active else BORDER)
		var title=a.part_name(i,j).to_upper()
		txt(title,x+145,318,fit_size(title,266,24),AMBER if active else BONE)
		artbook.draw(self,i,Vector2(x+145,359),240,63,0,1,j)
		txt("Standard issue" if j==0 else a.PARTS[i][j-1],x+145,411,17,SOFT)
		var s=a.stats(i,j)
		var values=[str(roundi(a.POWER[i]*s[0]*(1 if a.MODE[i]==0 else 3.5)))+(" ×7" if a.MODE[i]==1 else ""),"%.1f/s"%(1./(a.INTERVAL[i]*s[1])),"—" if i==0 else "%.2fs"%(a.RELOAD[i]*s[2]),"%d%%"%roundi(5+100*s[3])]
		for k in 4:
			var y=442+k*38
			var change=s[k]-[1.,1.,1.,0.][k]
			if k in [1,2]:change=-change
			txt(["DAMAGE","FIRE RATE","RELOAD","BASE CRIT"][k],x+21,y,19,SOFT,0)
			txt(values[k],x+269,y,23,BONE if change==0 else (MINT if change>0 else RED),1)
		if not a.owned[i]:
			txt("WEAPON LOCKED",x+145,626,19,SOFT)
		elif active:txt("FITTED",x+145,626,21,MINT)
		else:
			var cost=a.part_price(i,j)
			var label="FIT" if a.has_part(i,j) else ("BUY  /  "+str(cost)+((" TOKEN" if cost==1 else " TOKENS") if a.token_variant(j) else " CASH"))
			btn(x+15,593,260,51,label,"fit_"+str(j),a.token_variant(j) and not a.has_part(i,j))
	if g.variant_feedback!="":txt(g.variant_feedback,640,696,20,BONE)
