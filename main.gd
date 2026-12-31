extends Node2D
const HOME=Vector2(768,430)
const WORLD=Vector2(1536,864)
var armory=preload("res://scripts/gameplay/armory.gd").new()
var store=preload("res://scripts/ui/store.gd").new(armory)
var particles=preload("res://scripts/effects/effects.gd").new()
var survivor=preload("res://scripts/gameplay/survivor.gd").new()
var sentry_layers
var hound=preload("res://assets/images/hellhound.png")
var gait_mix=0.0
var visual_pos=HOME
var walk_velocity=Vector2.ZERO
var edit_currency="cash"
var amount=""
var replace_id=-1
var blood_on=true
var touch_shot=Vector2.ZERO
var trigger=false
var tail=0
var tail_active=false
const PLAY_VIEW=Rect2(0,69,1280,541)
var shop_message=""
var variant_feedback=""
var trigger_time=0.0
const FIELD=Rect2(43,100,1450,639)
const NAMES=["Barricade","Floodlight","Rifleman","Shotgunner","Sentry","Flame turret","Barrel"]
const DESC=["Blocks a breach","Reveals targets","Long-range fire","Close-range spread","Rapid automatic fire","Ignites groups","Proximity blast • chains nearby barrels"]
const ART=[1,2,9,10,3,4,-1]
const COST=[40,50,400,300,175,200,25]
const HP=[245,90,185,205,150,148,1]
const REACH=[0,180,275,155,223,148,126]
const Arsenal=preload("res://scripts/gameplay/armory.gd")
const GUN=Arsenal.NAMES
const MAG=Arsenal.MAG
var carried=[0]
var preview_time=0.0
const KIND=["Walker","Runner","Brute","Spitter","Cinder","Hound"]
const SAVE="user://watch.cfg"
const TICK=1.0/40.0
var phase="home"
const SPLASH_LENGTH=2.1
var splash_time=0.0
var overlay=""
var night=1
var endless=false
const START_SCRAP=225
var scrap=START_SCRAP
var relay=500
var health=100
var pos=HOME+Vector2(0,83)
var aim=Vector2.RIGHT
var forts=[]
var dead=[]
var fx=[]

var threats=[]
var remaining=0
var delay=0.0
var elapsed=0.0
var clock=0.0
var bank=0.0
var kills=0
var tally=0
var profit=0
var selected=-1
var plan=-1
var vertical=false
var hover=Vector2(-100,-100)
var touch={}
var stick_l=-1
var stick_r=-1
var combo=0
var combo_time=0.0
var combo_bonus=0
var rockets=[]
var camera_bias=Vector2.ZERO
var weapon=0
var ammo=MAG.duplicate()
var fire_cd=0.0
var reload_time=0.0
var dodge=0.0
var dash_dir=Vector2.RIGHT
var hurt=0.0
var moving_now=false
var tip=""
var tip_time=0.0
var intensity=1.0
var best=0
var checkpoint={}
var rng=RandomNumberGenerator.new()
var sound=preload("res://scripts/audio/sound.gd").new()
var hud=preload("res://scripts/ui/hud.gd").new()
var mask=preload("res://scripts/effects/lights.gd").new()
var shade=Sprite2D.new()
var lite=OS.has_feature("mobile") or "--lite" in OS.get_cmdline_user_args()
var viewport=SubViewport.new()
var yard
var cover
var art
var shake=0.0
var blood=preload("res://scripts/effects/blood.gd").new()

var dev=false
var immortal=false
var free=false
var no_reload=false

func matte_icon(tex):
	# Prefilter the detailed inks at icon scale for a smooth painted finish.
	var source=tex.get_image()
	if source.is_compressed():source.decompress()
	source.generate_mipmaps()
	return ImageTexture.create_from_image(source)

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hud.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rng.randomize()
	yard=load("res://assets/images/yard.png")
	cover=load("res://assets/images/cover.png")
	art=load("res://assets/images/kit.png")
	sentry_layers=preload("res://scripts/gameplay/sentry.gd").new(art)
	art=matte_icon(art)
	# Billing stays disconnected in this build.
	for layer in [ground,stains,architecture]:
		layer.show_behind_parent=true
		add_child(layer)
	ground.draw.connect(draw_ground)
	stains.draw.connect(blood.paint_settled.bind(stains))
	architecture.draw.connect(draw_walls)
	blood.cache=stains
	artwork=matte_icon(load("res://assets/images/landmarks.png"))
	survivor.atlas=matte_icon(load("res://assets/images/survivor.png"))
	drum=matte_icon(load("res://assets/images/drum.png"))
	fiend=load("res://assets/images/cinder.png")
	add_child(sound)
	if lite:
		get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		particles.budget=96
	viewport.size=Vector2i(512,288) if lite else Vector2i(768,432)
	viewport.world_2d=World2D.new()
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(viewport)
	mask.game=self
	viewport.add_child(mask)
	shade.texture=viewport.get_texture()
	shade.centered=false
	shade.scale=Vector2.ONE*(3 if lite else 2)
	shade.visible=false
	shade.material=ShaderMaterial.new()
	if lite:
		shade.material.shader=preload("res://shaders/night_mobile.gdshader")
	else:
		shade.material.shader=preload("res://shaders/night.gdshader")
		# Build a yard-space normal map from the existing concrete once on load.
		var surface=yard.get_image().duplicate()
		if surface.is_compressed():surface.decompress()
		surface.resize(1024,576,Image.INTERPOLATE_BILINEAR)
		surface.convert(Image.FORMAT_L8)
		surface.bump_map_to_normal_map(1.7)
		shade.material.set_shader_parameter("yard_normal",ImageTexture.create_from_image(surface))
		shade.material.set_shader_parameter("yard_albedo",yard)
	add_child(shade)
	var ui=CanvasLayer.new()
	add_child(ui)
	hud.g=self
	ui.add_child(hud)
	var cfg=ConfigFile.new()
	if cfg.load(SAVE)==OK:
		best=cfg.get_value("game","best",0)
		checkpoint=cfg.get_value("game","save",{})
		if not checkpoint.is_empty() and not checkpoint.has("ranks") and not FileAccess.file_exists("user://watch-v1-backup.cfg"):
			cfg.save("user://watch-v1-backup.cfg")
		sound.enabled=cfg.get_value("options","audio",true)
		blood_on=cfg.get_value("options","blood",true)
		var old=checkpoint.get("ranks",[])
		if not checkpoint.has("expanded"):
			for i in range(1,5):
				if old.size()>9+i and old[9+i]>0 and not armory.owned[i]:
					armory.owned[i]=true
					armory.save()

func save():
	var cfg=ConfigFile.new()
	cfg.set_value("game","best",best)
	cfg.set_value("game","save",checkpoint)
	cfg.set_value("options","blood",blood_on)
	cfg.set_value("options","audio",sound.enabled)
	cfg.save(SAVE)

func snapshot():
	return {"map":map_index,"limit":night_limit,"expanded":true,"night":night,"endless":endless,"relay_cap":500,"relay":relay,"scrap":scrap,"forts":forts.duplicate(true),"threats":threats.duplicate(),"kills":kills,"ranks":ranks.duplicate(),"choices":choices.duplicate(),"offer":choice_phase,"barrels":true,"streaks":blood.flecks.duplicate(true),"shells":blood.shells.duplicate(true),"pools":blood.pools.duplicate(true),"profit":profit,"tally":tally}

func remember():
	if not dev:
		checkpoint=snapshot()
		save()

var build_scale=1.0
var build_offset=Vector2.ZERO
var fingers={}
var pinched=false

func zoom_build(anchor,factor,shift=Vector2.ZERO):
	var at=to_local(anchor)
	build_scale=clampf(build_scale*factor,1.,2.6)
	var z=build_scale/1.2
	var margin=WORLD*z-Vector2(1280,720)
	build_offset=(anchor+shift-at*z).clamp(-margin,Vector2.ZERO)
	scale=Vector2.ONE*z
	position=build_offset

func reset_controls():
	fingers.clear()
	pinched=false
	touch_shot=Vector2.ZERO
	trigger=false
	trigger_time=0
	stick_l=-1
	stick_r=-1
	touch.clear()
	bank=0
	hud.buttons.clear()

func reset_day(keep_blood=false):
	build_scale=1.
	build_offset=Vector2.ZERO
	if yard_walls.site==1:
		yard_walls.park()
		architecture.queue_redraw()
	rockets.clear()
	combo=0
	combo_time=0
	combo_bonus=0
	camera_bias=Vector2.ZERO
	transform=Transform2D.IDENTITY
	phase="day"
	overlay=""
	reset_controls()
	health=max_hp()
	pos=HOME+Vector2(0,83)
	visual_pos=pos
	walk_velocity=Vector2.ZERO
	gait_mix=0.0
	aim=Vector2.RIGHT
	ammo=MAG.duplicate()
	reload_time=0
	fire_cd=0
	dodge=0
	hurt=0
	shake=0
	elapsed=0
	plan=-1
	selected=-1
	vertical=false
	moving_now=false
	remaining=0
	tail=0
	tail_active=false
	tip_time=0
	dead.clear()
	fx.clear()
	particles.clear()
	darkness=0
	scream=0
	recoil=0
	trails.clear()
	hot_floor=0
	if not keep_blood:blood.clear_blood()
	if not keep_blood:blood.shells.clear()

func restore(data):
	select_map(data.get("map",0))
	reset_day()
	night=data.night
	# Preserve a seven-night run already past the new extraction point.
	if night>night_limit and data.get("limit",7)>night_limit:
		night_limit=data.get("limit",7)
	endless=data.endless
	relay=clampi(data.relay+500-data.get("relay_cap",300),0,500)
	scrap=data.scrap
	forts=data.forts.duplicate(true)
	threats=data.threats.duplicate()
	kills=data.kills
	ranks=data.get("ranks",[0,0,0,0,0,0,0,0,0,0]).duplicate()
	ranks.resize(PERKS.size())
	ranks[0]=0
	prepare_loadout()
	choices=data.get("choices",[]).duplicate()
	choice_phase=data.get("offer","")
	blood.pools.assign(data.get("pools",[]).duplicate(true))
	blood.flecks=data.get("streaks",[]).duplicate(true)
	blood.shells=data.get("shells",[]).duplicate(true)
	if not data.has("expanded"):
		for b in forts:b.p+=Vector2(128,72)
		for pool in blood.pools:pool.p+=Vector2(128,72)
		for shell in blood.shells:shell.p+=Vector2(128,72)
		for f in blood.flecks:f[0]+=Vector2(128,72)
	if not blood_on:blood.clear_blood()
	if choice_phase!="dawn" or night<2:
		choices=[]
		choice_phase=""
	profit=data.get("profit",0)
	tally=data.get("tally",0)
	health=max_hp()
	for b in forts.duplicate():
		if yard_walls.overlaps(bounds(b)) or (b.k==1 and light_count()>LIGHT_LIMIT) or (b.k==6 and not data.get("barrels",false)):
			scrap+=b.spent
			forts.erase(b)
	if forts.size()<data.forts.size():notice("Blocked structures refunded in full")
	# Older saves can be waiting for a perk after the last Arcade night.
	if not endless and night>night_limit:
		finish_arcade()
		return
	if not choices.is_empty():
		for j in choices.size():
			if choices[j]>0 and choices[j]<PERKS.size():continue
			for i in range(1,PERKS.size()):
				if i not in choices and (CAPS[i]==99 or ranks[i]<CAPS[i]):
					choices[j]=i
					break
		overlay="draft"
	remember()

func forecast():
	threats=[]
	var first=rng.randi_range(0,7)
	threats.append(first)
	threats.append((first+rng.randi_range(3,5))%8)
	while threats.size()<mini(7,2+int(night/3)+int((Site.RANK[map_index]+1)/2)):
		var n=rng.randi_range(0,7)
		if n not in threats:threats.append(n)

func fresh(infinite):
	if not unlocked_map(pending_map):return
	select_map(pending_map)
	if armory.kit.is_empty():armory.kit=[0]
	ranks.fill(0)
	ranks[0]=0
	choices=[]
	choice_phase=""
	profit=0
	tally=0
	reset_day()
	dev=not progress_access(map_index)
	immortal=false
	free=false
	no_reload=false
	night=1
	endless=infinite
	scrap=START_SCRAP
	relay=500
	if not dev:armory.new_run()
	prepare_loadout()
	kills=0
	forts=[]
	notice("Place floodlights along the red arrows.")
	tip_time=5.0
	forecast()
	remember()

func notice(msg):
	tip=msg
	tip_time=2.15

func pay(cost):
	if free:return true
	if scrap<cost:
		sound.play("error")
		notice("Need %d more scrap"%(cost-scrap))
		return false
	scrap-=cost
	return true

func radius(b):
	var bonus=0
	var path=b.get("path",0)
	if b.k==1 and path==1:bonus=55
	if b.k==5 and path==2:bonus=80
	if b.k==6 and path==2:bonus=65
	return (REACH[b.k]+bonus+(b.lv-1)*(30 if b.k==1 else 14))*((1+.2*ranks[8]) if b.k==1 else 1.0)
func halfsize(k,v):
	if k==0:return Vector2(12,45) if v else Vector2(45,12)
	return Vector2(23,23)
func bounds(b):
	var half=halfsize(b.k,b.v)
	return Rect2(b.p-half,2*half)
func legal(p,k,v):
	var h=halfsize(k,v)
	var r=Rect2(p-h,2*h)
	if yard_walls.overlaps(r) or yard_walls.crosses_track(r):return false
	if not FIELD.encloses(r) or r.intersects(Rect2(HOME-Vector2(63,49),Vector2(126,98))):return false
	if r.grow(17).has_point(pos):return false
	for i in forts.size():
		if bounds(forts[i]).grow(4).intersects(r):return false
	return true

func place(p):
	if phase!="day" or plan<0:return
	if plan==1 and light_count()>=LIGHT_LIMIT:
		notice("Four floodlights maximum")
		return
	if not legal(p,plan,vertical):
		notice("Keep the footprint clear")
		return
	if not pay(COST[plan]):
		cancel()
		return
	forts.append({"p":p,"k":plan,"v":vertical,"hp":HP[plan],"maxhp":HP[plan],"lv":1,"cd":0.0,"aim":Vector2.RIGHT,"hit":0.0,"spent":COST[plan],"new":true})
	sound.play("build")
	spark(p,"build",.35,40)
	if plan!=0 or (not free and scrap<COST[plan]):cancel()
	remember()

func get_price(b):
	if b.lv==3 and b.get("path",0)==0:return 0
	return ceili(COST[b.k]*(.55+.22*b.lv))
func repair_price(b):
	return ceili(b.spent*.46*(1.0-float(b.hp)/b.maxhp))
func edit(cmd):
	if phase!="day":return
	if cmd=="base":
		if relay<500 and pay(15):relay=mini(500,relay+60)
	elif selected>=0 and selected<forts.size():
		var b=forts[selected]
		var path=b.get("path",0)
		var branch=cmd in ["path1","path2"] and path==0
		if branch or (b.lv<3 and cmd=="upgrade" and path!=0):
			var price=get_price(b)
			if pay(price):
				if branch:
					b.path=int(cmd.right(1))
					if b.k==0 and b.path==1:b.maxhp+=245
					if b.k==2 and b.path==2:b.maxhp+=180
				b.spent+=price
				if b.lv<3:
					b.lv+=1
					b.maxhp+=int(HP[b.k]*.45)
				b.hp=b.maxhp
				spark(b.p,"build",.45,48)
				sound.play("upgrade")
		elif cmd=="repair" and pay(repair_price(b)):
			b.hp=b.maxhp
			sound.play("repair")
	remember()

# Slot zero stays reserved so earlier saves keep their perk IDs.
const PERKS=["","Vitality","Quick feet","Deadeye","Rupture","Hollow Points","Fast hands","Reinforcement","Long beam","Second wind"]
const SYMBOL=["","HP","RUN","CRIT","HIT","DMG","MAG","FORT","LUX","DASH"]
const CAPS=[1,99,5,9,99,99,6,99,3,5]
const PRIZES=[9,10,19,13,32,12]
const BUILD_ORDER=[1,4,5,3,2,0,6]
const LIGHT_LIMIT=4
const Site=preload("res://scripts/gameplay/perimeter.gd")
var map_index=0
var pending_map=0
var pending_mode="arcade"
var night_limit=5
var yard_walls=Site.new(HOME)
var ground=Node2D.new()
var stains=Node2D.new()
var architecture=Node2D.new()
var artwork
var drum
var save_timer=0.0

var test_maps=[]

func unlocked_map(index):
	return progress_access(index) or (OS.is_debug_build() and index in test_maps)

func progress_access(index):
	if index<0 or index>=Site.ORDER.size():return false
	var rank=Site.RANK[index]
	return rank==0 or Site.IDS[Site.ORDER[rank-1]] in armory.cleared_maps

func select_map(index):
	map_index=clampi(int(index),0,Site.IDS.size()-1)
	pending_map=map_index
	night_limit=Site.LIMITS[map_index]
	yard_walls=Site.new(HOME,map_index)
	ground.queue_redraw()
	architecture.queue_redraw()
	stains.queue_redraw()

func draw_ground():
	ground.draw_texture_rect(yard,Rect2(Vector2.ZERO,WORLD),false)
	yard_walls.ground(ground)

func draw_walls():
	yard_walls.paint(architecture,artwork)


const BRANCHES=[
	[["Steel plating","+245 HP"],["Spikes","Reflect 24 per hit"]],
	[["Wide beam","+55 light radius"],["Strobe","Slow enemies by 25%"]],
	[["Rifle squad","Two firing positions"],["Juggernaut","2x damage, +180 HP"]],
	[["Twin barrels","Fire a second spread"],["Slug rounds","Single 150 damage shot"]],
	[["Laser","Pierce lit enemies"],["Full auto","Double fire rate"]],
	[["Napalm","Burn for 4 seconds"],["Long nozzle","+80 flame reach"]],
	[["High yield","+120 blast damage"],["Blast wave","+65 blast radius"]]
]
const MASTERY=["+110 HP","+30 light radius","+48% base power","+48% base power","+48% base power","+48% base power","+65 blast damage"]

func light_count():
	var count=0
	for b in forts:
		if b.k==1:count+=1
	return count

func base_reward(kind):
	# 30 walkers, 180 scrap before combos.
	if night==1 and kind==0:return 6
	return PRIZES[kind]

var ranks=[0,0,0,0,0,0,0,0,0,0]
var choices=[]
var choice_phase=""
var darkness=0.0
var trails=[]
var fiend
var gait=0.0
var recoil=0.0
var player_heading=1
var scream=0.0
var heartbeat=0.0
var hot_floor=0.0
var foot_time=0.0

func perk_effect(i,n=1):
	return ["","+%d max health"%(15*n),"+%d%% move speed"%(8*n),"+%d%% crit chance"%(8*n),
		"+%d%% crit damage"%(35*n),"+%d%% weapon damage"%(10*n),"%d%% faster reloads"%(12*n),
		"+%d%% defence damage"%(10*n),"+%d%% light radius"%(20*n),"−%.2fs dash cooldown"%(.16*n)][i]

func max_hp():return 100+15*ranks[1]
func reload_length():return armory.reload_seconds(weapon)/(1+.12*ranks[6])
func beam_length():return 282*(1+.2*ranks[8])
func has_lamp():return true

func unlocked(i):
	return i in carried

func prepare_loadout():
	if armory.kit.is_empty():armory.kit=[0]
	ammo=MAG.duplicate()
	carried=armory.kit.duplicate()
	for i in range(1,MAG.size()):ammo[i]=mini(MAG[i],armory.reserve(i))
	choose_available()

func choose_available():
	for i in carried:
		if i!=0 and armory.reserve(i)>0:
			switch(i)
			return
	# If a kit ran dry, substitute the starter only after all reserves are gone.
	if 0 not in carried:carried=[0]
	switch(0)

func semi():
	return weapon in [0,5,9,12,15]

func walker_hp(round_id):
	return 150+100*(round_id-1) if round_id<=9 else roundi(950*pow(1.1,round_id-9))


func combo_crit():
	return .15 if combo>=10 else (.08 if combo>=5 else 0.0)

func offer_dawn():
	if night<2:return
	choice_phase="dawn"
	if choices.is_empty():
		var available=[]
		for i in range(1,PERKS.size()):
			if CAPS[i]==99 or ranks[i]<CAPS[i]:available.append(i)
		while choices.size()<3:
			choices.append(available.pop_at(rng.randi_range(0,available.size()-1)))
	reset_controls()
	overlay="draft"
	remember()

func choose(i):
	if overlay!="draft" or i<0 or i>=choices.size():return
	var perk=choices[i]
	ranks[perk]+=1
	health=max_hp()
	choices=[]
	overlay=""
	sound.play("upgrade")
	choice_phase=""
	notice(PERKS[perk]+"   /   "+perk_effect(perk))
	remember()

func finish_arcade():
	phase="won"
	overlay=""
	choices=[]
	choice_phase=""
	armory.award(kills,true,dev,Site.IDS[map_index])
	sound.play("win")
	if not dev:
		checkpoint={}
		save()

func begin():
	if phase!="day" or overlay!="" or darkness>0:return
	remember()
	reset_controls()
	phase="night"
	build_scale=1.
	build_offset=Vector2.ZERO
	if map_index==1:
		var footprints=[]
		for b in forts:footprints.append(bounds(b))
		yard_walls.prepare_rail(footprints)
	prepare_loadout()
	tail=3 if night==1 else mini(18,4+night)
	tail_active=false
	cancel()
	tip_time=0
	remaining=ceili(1.2*(14+night*5+int(pow(night,1.4))+maxi(0,night-4)*3))
	# Extend the staggered finish while preserving the active cap.
	tail+=roundi((remaining+tail)*.10)
	delay=1.65
	elapsed=0
	tally=0
	profit=0
	heartbeat=0
	sound.play("wave")

func dawn():
	rockets.clear()
	for b in forts:
		b.new=false
		b.cd=0
		b.kick=0.0
		b.track=0.0
		b.hit=0
	if not dev:best=maxi(best,night)
	phase="sunrise"
	reset_controls()
	sound.play("clear")

func morning():
	blood.advance_dawn()
	reset_day(true)
	night+=1
	forecast()
	if not endless and night>night_limit:
		finish_arcade()
	else:
		offer_dawn()

func wound(z,power,player,direction,gun):
	if z.hp<=0:return
	var crit=player and rng.randf()<minf(.9,.05+.08*ranks[3]+combo_crit()+armory.mod(4 if gun==4 else weapon)[3])
	# Legacy weapon and defence damage uses the previous 43 HP scale.
	var damage=power*(1.0 if player and gun==0 else 3.5)*(1+.10*(ranks[5] if player else ranks[7]))
	if crit:
		damage*=1.5+.35*ranks[4]
		spark(z.p,"crit",.35,13)
	if z.hit<=0:sound.play("flesh")
	if crit:sound.play("critical")
	z.hp-=damage
	z.last_dir=direction
	z.heavy=gun in [1,4]
	var force=[86,115,19,43,300][gun]*(1.25 if crit else 1.0)
	var resistance=[1.0,1.0,.35,.87,.24,.7][z.k]
	z.push=(z.get("push",Vector2.ZERO)+direction*force*resistance).limit_length(320*resistance)
	if blood_on and z.hit<=0 and z.hp>0:blood.spray_hit(z.p,direction,mini(z.k,4),crit,gun==1)
	z.hit=.09
	if z.k==4:particles.shower(z.p,-direction,3,2)

func rush(z,dt):
	z.wait-=dt
	if z.wind>0:
		z.wind-=dt
		if z.wind<=0:
			z.charge=.36 if z.k==1 else .53
			z.wait=3.0
			sound.play("launch")
		return true
	if z.charge>0:
		z.charge-=dt
		var destination=z.p+z.dir*dt*(920*pow(maxf(0,z.charge/.36),.55)+80 if z.k==1 else 480)
		if not yard_walls.clear(z.p,destination,9):
			z.charge=0
			return true
		z.p=barricade_slide(z.p,destination,10)
		z.walk+=dt*25
		z.mark-=dt
		if z.mark<=0 and z.k==4:
			trails.append({"p":z.p,"life":1.48})
			z.mark=.039
		if z.p.distance_to(pos)<36:
			if not immortal and dodge<1.63-.16*ranks[9] and hurt<=0:
				health-=13 if z.k==1 else 36
				sound.play("hurt")
				hurt=.42
			z.charge=0
		elif z.p.distance_to(HOME)<62:
			if not immortal:relay-=12 if z.k==1 else 42
			z.charge=0
		else:
			for b in forts:
				if bounds(b).grow(15).has_point(z.p):
					b.hp-=22 if z.k==1 else 45
					b.hit=.2
					z.charge=0
					break
		if not FIELD.has_point(z.p):
			z.p=z.p.clamp(FIELD.position,FIELD.end)
			z.charge=0
		if z.charge<=0:
			if z.k==4:sound.play("slam")
			shake=.24
			spark(z.p,"flash",.21,178)
		return true
	if z.wait<=0 and z.p.distance_to(pos)<(225 if z.k==1 else 370) and FIELD.has_point(z.p) and yard_walls.clear(z.p,pos,9):
		z.dir=z.p.direction_to(pos)
		if z.dir==Vector2.ZERO:z.dir=Vector2.RIGHT
		z.wind=.45 if z.k==1 else .68
		z.mark=0
		if z.k==4:scream=.75
		sound.play("howl" if z.k==4 else "runner_attack")
		return true
	return false

func fire_floor(dt):
	hot_floor-=dt
	for j in range(trails.size()-1,-1,-1):
		var t=trails[j]
		t.life-=dt
		if t.life<=0:
			trails.remove_at(j)
		elif not immortal and hot_floor<=0 and dodge<1.63-.16*ranks[9] and t.p.distance_to(pos)<21:
			health-=4
			sound.play("hurt")
			hot_floor=.32
			hurt=maxf(hurt,.14)

func cinder_due():
	# One introduction, then two separated encounters in the Arcade finale.
	# Longer Endless waves gain one additional slot per 42 enemies.
	if night<6:return false
	if remaining==12:return true
	if night<7:return false
	if remaining==48:return true
	return night>=9 and remaining>=90 and (remaining-90)%42==0

func spawn(forced=-1):
	var edge=threats[rng.randi_range(0,threats.size()-1)]
	if night>=3 and rng.randf()<minf(.31,.09+.025*night):edge=rng.randi_range(0,7)
	var d=Vector2.from_angle(edge*PI/4+rng.randf_range(-.35,.35))
	# Approach from just outside the camera where possible, with the map edge
	# as fallback if a player or a building is already watching that entrance.
	var p=entrance(d)
	var roll=rng.randf()
	var k=0
	if night>=3 and roll<.07+minf(.08,night*.008):k=2
	elif night>=4 and roll<.23:k=3
	elif night>=2 and roll<.44:k=1
	if tail_active:
		k=5 if night>=2 and tail%3==1 else 0
	elif cinder_due():
		k=4
	elif night>=3 and remaining%11==6:k=5
	if forced>=0:k=forced
	if k==4 and night<6:k=2
	var life=roundi(walker_hp(night)*[1.0,.74*.94,4.9*.90,1.25*.93,6.4*.92,.61*.94][k])
	dead.append({"p":p,"k":k,"hp":life,"maxhp":life,"speed":[38,72,26,33,62,118][k]*rng.randf_range(.87,1.12)*(1+minf(.6,.024*night))*(1+.045*Site.RANK[map_index]),"cd":0.0,"burn":0.0,"hit":0.0,"walk":rng.randf()*6,"dir":Vector2.ZERO,"lit":false,"wait":.2,"wind":0.0,"charge":0.0,"mark":0.0,"moving":true})
	if k==4:
		sound.play("howl")
		notice("CINDER")
	if k<4:sound.groan(KIND[k].to_lower())
	if forced>=0:return
	if tail_active:tail-=1
	else:remaining-=1
	var late=remaining<=maxi(4,tail)
	var interval=.16 if late else clampf(.48-.046*(night-1)-.025*Site.RANK[map_index],.18,.48)
	if dead.size()>=16:interval*=.78
	delay=interval*rng.randf_range(.86,1.12)

const PRESSURE=20

func entrance(d):
	var edge=minf(780.0/maxf(.001,absf(d.x)),360.0/maxf(.001,absf(d.y)))
	var view=PLAY_VIEW.grow(24)
	var origin=to_global(HOME)
	var dir=transform.basis_xform(d)
	var distance=edge
	for i in 2:
		if absf(dir[i])>.001:
			distance=minf(distance,((view.end[i] if dir[i]>0 else view.position[i])-origin[i])/dir[i])
	while distance<edge:
		var p=HOME+d*distance
		if p.distance_squared_to(pos)>22500 and yard_walls.clear(p,p,22):
			var open=true
			for b in forts:
				if bounds(b).grow(32).has_point(p):
					open=false
					break
			if open:return p
		distance+=38
	return HOME+d*edge

func reinforce():
	if delay>0 or remaining+tail<=0:return
	# Count approaching enemies against the budget so they can't pile up
	# off camera and flood the player when the camera pans back.
	if dead.size()>=PRESSURE:return
	tail_active=remaining==0
	spawn()

func spark(p,kind,life,size=0.0,to=Vector2.ZERO):
	if kind=="chip":particles.shower(p,to.normalized(),3,0)
	elif kind=="build":particles.shower(p,Vector2.ZERO,14,1)
	elif kind=="flash" and size>300:particles.shower(p,Vector2.ZERO,32,2)
	elif kind=="laser":particles.shower(to,to.direction_to(p),4,3)
	elif kind=="step":particles.shower(p,to,3,4)
	fx.append({"kind":kind,"p":p,"life":life,"maxlife":life,"size":size,"to":to})

func lit_at(p):
	if darkness<.45:return true
	var v=p-pos
	if p.distance_to(HOME)<105:return true
	if has_lamp() and v.length()<beam_length() and aim.dot(v.normalized())>.956:return true
	for b in forts:
		if b.k==1 and b.hp>0 and p.distance_to(b.p)<radius(b):return true
	return false

func closest(p,reach,need_light):
	var target=null
	var dist=reach
	for z in dead:
		if z.hp<=0:continue
		var d=p.distance_to(z.p)
		if d>=dist:continue
		if need_light and (not lit_at(z.p) or not yard_walls.clear_shot(p,z.p)):continue
		if d<dist:
			target=z
			dist=d
	return target

# Ballistic shots end at the yard boundary. Acquisition and flame range are separate.
func ray_exit(p,d):
	var limit=INF
	if absf(d.x)>.00001:limit=minf(limit,((1536.0 if d.x>0 else 0.0)-p.x)/d.x)
	if absf(d.y)>.00001:limit=minf(limit,((864.0 if d.y>0 else 0.0)-p.y)/d.y)
	return yard_walls.shot_distance(p,d,maxf(0,limit))

func fire(p,d,gun,power,reach,player=false,sentry=false,burn_time=1.6):
	if d.is_zero_approx():d=Vector2.RIGHT
	if player:recoil=.12
	var muzzle=survivor.POSE[weapon][0]-survivor.POSE[weapon][5] if player else 17
	var origin=p+d*minf(muzzle,ray_exit(p,d))
	if gun==4:
		var distance=ray_exit(p,d)
		rockets.append({"p":p,"d":d,"left":distance,"wall":Rect2(1,1,1534,862).has_point(p+d*distance)})
		sound.play("launch")
		spark(origin,"flash",.16,210)
		return
	if gun!=2:blood.eject(p.lerp(origin,.4),d,gun)
	var flame=gun==2
	if player:sound.weapon_shot(weapon,gun)
	else:sound.play("turret" if sentry else ["rifle","pump","burn","smg"][gun])
	if flame:
		for i in 7:
			var t=(i+randf()*.65)/7.
			var spread=d.rotated(randf_range(-.18,.18)*t)
			var length=minf(ray_exit(p,spread),lerpf(muzzle,reach,t))
			var q=p+spread*length
			var drift=minf(32,maxf(0,ray_exit(q,spread)-1))
			spark(q,"fire",.19+.15*t,9+16*t,spread*drift/36.)
		particles.shower(origin,d,4,2)
		for z in dead:
			if p.distance_to(z.p)<reach and (p.direction_to(z.p).dot(d)>.90 or p.distance_to(z.p)<25) and yard_walls.clear_shot(p,z.p):
				wound(z,power,player,d,gun)
				z.hit=.06
				z.burn=maxf(z.burn,burn_time)
		return
	spark(origin,"flash",.105,175 if gun==1 else 112,d)
	if player:
		particles.shower(origin,d,7 if gun==1 else 3,0)
		spark(origin,"smoke",.26,8 if gun!=1 else 13,d)
	for j in (7 if gun==1 else 1):
		var ray=d.rotated((j-3)*.098+randf_range(-.02,.02)) if gun==1 else d
		var wall=ray_exit(p,ray)
		var nearest=wall
		if player and weapon==9:nearest=minf(nearest,reach)
		var target=null
		for z in dead:
			if z.hp<=0:continue
			var diff=z.p-p
			var along=diff.dot(ray)
			if along>=-3 and along<nearest and absf(diff.cross(ray))<(24 if z.k in [2,4] else 16):
				target=z
				nearest=along
		var end=p+ray*nearest
		if target!=null:
			wound(target,power,player,ray,gun)
			target.hit=.09
			spark(end,"impact",.105,5)
		elif nearest==wall and Rect2(1,1,1534,862).has_point(end):
			chip_wall(end,ray)
		if nearest>muzzle:spark(origin,"tracer",.073,1,end)

func chip_wall(p,ray):
	for i in 5:
		spark(p,"chip",randf_range(.2,.41),randf_range(1.4,3.7),-ray.rotated(randf_range(-1.22,1.22))*randf_range(11,46))
	spark(p,"dust",.26,14)

func turret(b,dt):
	b.hit=maxf(0,b.hit-dt)
	if b.k<2 or b.k>5:return
	b.track=maxf(0,b.get("track",0.0)-dt)
	b.kick=maxf(0,b.get("kick",0.0)-dt)
	b.cd-=dt
	if b.cd>0:return
	var z=closest(b.p,radius(b),true)
	if z==null:
		b.cd=.075
		return
	b.track=.55
	b.aim=b.p.direction_to(z.p)
	b.kick=.11
	var path=b.get("path",0)
	var gun=[0,1,0,2][b.k-2]
	var power=[68,22,14,9][b.k-2]*(1+.48*(b.lv-1))
	b.cd=[.58,.87,.205,.15][b.k-2]/(1+.11*(b.lv-1))
	if b.k==4 and path==1:
		var end=b.p+b.aim*minf(radius(b),ray_exit(b.p,b.aim))
		spark(b.p,"laser",.13,3,end)
		sound.play("turret")
		for enemy in dead:
			var v=enemy.p-b.p
			if v.dot(b.aim)>=0 and v.length()<=radius(b) and absf(v.cross(b.aim))<18 and lit_at(enemy.p) and yard_walls.clear_shot(b.p,enemy.p):
				wound(enemy,power,false,b.aim,0)
		return
	if b.k==4 and path==2:b.cd*=.5
	if b.k==2 and path==2:power*=2
	if b.k==3 and path==2:
		gun=0
		power=150*(1+.48*(b.lv-2))
	if path==1 and b.k in [2,3]:
		var offset=b.aim.orthogonal()*12
		for side in [-1,1]:
			var origin=b.p+offset*side
			fire(origin,origin.direction_to(z.p),gun,power,radius(b))
	else:
		fire(b.p,b.aim,gun,power,radius(b),false,b.k==4,4.0 if b.k==5 and path==1 else 1.6)

func explode_barrels():
	var pending=[]
	for b in forts:
		if b.k==6 and (b.hp<=0 or closest(b.p,52,false)!=null):
			pending.append(b)
	while not pending.is_empty():
		var b=pending.pop_back()
		forts.erase(b)
		var reach=radius(b)
		spark(b.p,"flash",.3,420)
		spark(b.p,"impact",.36,reach)
		sound.play("launch")
		shake=.22
		for z in dead:
			var distance=z.p.distance_to(b.p)
			if distance<=reach:
				wound(z,(145+65*(b.lv-1)+(120 if b.get("path",0)==1 else 0))*(1-.5*distance/reach),false,b.p.direction_to(z.p),4)
		for other in forts:
			if other.k==6 and other.p.distance_to(b.p)<=reach and not pending.has(other):
				pending.append(other)

func chase(z,dt):
	if z.has("push"):
		var next=z.p+z.push*dt
		var blocked=false
		for b in forts:
			if bounds(b).has_point(next) and not bounds(b).has_point(z.p):
				blocked=true
				break
		if not blocked:z.p=yard_walls.slide(z.p,next)
		z.push*=exp(-12*dt)
		if blocked or z.push.length_squared()<1:z.erase("push")
	if z.k in [1,4] and rush(z,dt):return
	var goal=HOME
	var victim=null
	var reach=59.0
	var player_dist=z.p.distance_to(pos)
	var dist=z.p.distance_to(HOME)-46
	if player_dist<minf(211,dist+46) and yard_walls.clear(z.p,pos,8):
		goal=pos
		victim="hero"
		dist=player_dist
		reach=30
	for b in forts:
		var diff=z.p-b.p
		var h=halfsize(b.k,b.v)
		var sep=(diff-diff.clamp(-h,h)).length()
		if (sep<=15 or (sep<minf(87,dist) and b.k!=0)) and yard_walls.clear(z.p,b.p,2):
			goal=b.p
			victim=b
			reach=15
			dist=sep
			if sep<=15:break
	if victim==null:
		if elapsed>=z.get("route_at",0.0) or z.p.distance_squared_to(z.waypoint)<36:
			z.waypoint=yard_walls.steer(z.p)
			z.route_at=elapsed+.24
		goal=z.waypoint
	else:z.route_at=0.0
	z.dir=z.p.direction_to(goal)
	z.cd-=dt
	var near=z.p.distance_to(HOME if victim==null else goal)<=reach
	if victim is Dictionary:near=dist<=15
	if victim==null:goal=HOME
	if z.k==3 and z.p.distance_to(goal)<139 and yard_walls.clear(z.p,goal,2):near=true
	z.moving=not near
	if near:
		if z.cd<=0:
			var dmg=[10,7,28,9,34,8][z.k]
			z.cd=[.96,.67,1.4,1.55,.89,.53][z.k]
			if victim is Dictionary:
				victim.hp-=dmg
				if victim.k==0 and victim.get("path",0)==2:wound(z,24,false,-z.dir,0)
				victim.hit=.18
			elif victim=="hero":
				if not immortal and dodge<1.63-.16*ranks[9] and hurt<=0:
					health-=dmg
					sound.play("hurt")
					hurt=.32
			elif not immortal:
				relay-=dmg
				shake=.14
			spark(z.p,"acid" if z.k==3 else "slash",.24,0,goal)
			if typeof(victim)!=TYPE_STRING:sound.play("spit" if z.k==3 else ("runner_attack" if z.k==5 else KIND[z.k].to_lower()+"_attack"))
			if victim is Dictionary:sound.play("wall")
		return
	var push=Vector2.ZERO
	for other in dead:
		if is_same(z,other):continue
		var diff=z.p-other.p
		var length=diff.length_squared()
		if length>0 and length<850:push+=diff.normalized()*(1-sqrt(length)/30)
	var pace=1.0
	for lamp in forts:
		if lamp.k==1 and lamp.get("path",0)==2 and lamp.p.distance_to(z.p)<radius(lamp):
			pace=.75
			break
	if victim==null and not PLAY_VIEW.grow(28).has_point(to_global(z.p)):
		pace*=1.85 if tail_active else 1.55
	z.p=yard_walls.slide(z.p,barricade_slide(z.p,z.p+(z.dir+push.limit_length(.65))*z.speed*dt*pace,10))
	z.walk+=dt*z.speed*.22

func gun_reload():
	if no_reload or weapon==0:return
	if reload_time<=0 and ammo[weapon]<MAG[weapon]:
		reload_time=reload_length()
		sound.play("reload")

func stick(id):
	if id<0 or not touch.has(id):return Vector2.ZERO
	return ((touch[id].p-touch[id].start)/53).limit_length(1.0)
func movement():
	return stick(stick_l)
func dash():
	if dodge>0:return
	dash_dir=movement().normalized()
	if dash_dir==Vector2.ZERO:dash_dir=aim
	dodge=1.85-.16*ranks[9]
	sound.play("click")

func barricade_slide(p,q,pad):
	for b in forts:
		if b.k!=0 or b.hp<=0:continue
		var rect=bounds(b).grow(pad)
		if rect.has_point(q) and not rect.has_point(p):
			if not rect.has_point(Vector2(q.x,p.y)):q.y=p.y
			elif not rect.has_point(Vector2(p.x,q.y)):q.x=p.x
			else:return p
	return q

func hero(dt):
	hurt=maxf(0,hurt-dt)
	shake=maxf(0,shake-dt)
	dodge=maxf(0,dodge-dt)
	fire_cd=fire_cd-dt if fire_cd>0 else 0.0
	walk_velocity=walk_velocity.lerp(movement(),1-exp(-28*dt))
	var move=walk_velocity
	moving_now=move.length()>.08
	gait_mix=lerpf(gait_mix,move.length(),1-exp(-16*dt))
	recoil=maxf(0,recoil-dt)
	if moving_now:
		gait+=dt*move.length()*12.5
		foot_time-=dt
		if foot_time<=0:
			foot_time=.22
			sound.play("step")
			spark(pos-Vector2(0,-13),"step",.25,8,-move)
		if absf(move.x)>.1:player_heading=sign(move.x)
	var np=pos+(dash_dir*565 if dodge>1.63-.16*ranks[9] else move*219*(1+.08*ranks[2]))*dt
	np=yard_walls.slide(pos,barricade_slide(pos,np,13))
	np=np.clamp(Vector2(39,110),Vector2(1497,710))
	if not Rect2(HOME-Vector2(57,46),Vector2(114,92)).has_point(np):
		pos=np
	else:
		if absf(pos.x-HOME.x)>=57:pos.y=np.y
		else:pos.x=np.x
	if reload_time>0:
		reload_time-=dt
		if reload_time<=0:ammo[weapon]=mini(MAG[weapon],armory.reserve(weapon))
	var right=stick(stick_r)
	var shoot=right.length()>.16
	trigger_time=maxf(0,trigger_time-dt)
	if trigger and touch_shot!=Vector2.ZERO:aim=touch_shot
	elif right.length()>.16:aim=right.normalized()
	elif stick_r>=0:
		var target=closest(pos,Arsenal.RANGE[weapon],true)
		if target!=null:
			aim=pos.direction_to(target.p)
			shoot=true
	if semi():
		shoot=trigger and trigger_time>0
		if trigger_time<=0:trigger=false
	if shoot and ammo[weapon]>0 and fire_cd<=0 and reload_time<=0:
		trigger=false
		fire(pos,aim,Arsenal.MODE[weapon],armory.power(weapon),Arsenal.RANGE[weapon],true)
		fire_cd=armory.interval(weapon)+ (maxf(-dt,fire_cd) if not semi() else 0.0)
		if weapon>0 and not no_reload:
			ammo[weapon]-=1
			if not dev:
				armory.consume(weapon)
				for other in carried:
					if other!=0 and Arsenal.TYPE[other]==Arsenal.TYPE[weapon]:
						ammo[other]=mini(ammo[other],armory.reserve(other))
			if armory.reserve(weapon)<=0 and not dev:
				choose_available()
				notice("Out of ammo   /   "+GUN[weapon])
			elif ammo[weapon]<=0:gun_reload()

func press_trigger():
	if semi():
		trigger=true
		trigger_time=.15
		touch_shot=Vector2.ZERO

func fly_rockets(dt):
	for rocket in rockets.duplicate():
		if map_index==1:
			rocket.left=ray_exit(rocket.p,rocket.d)
			rocket.wall=Rect2(1,1,1534,862).has_point(rocket.p+rocket.d*rocket.left)
		particles.shower(rocket.p,-rocket.d,3,2)
		var travel=minf(rocket.left,dt*860)
		rocket.p+=rocket.d*travel
		rocket.left-=travel
		if closest(rocket.p,24,false)==null and not (rocket.left<=0 and rocket.wall):
			if rocket.left<=0:rockets.erase(rocket)
			continue
		rockets.erase(rocket)
		if rocket.wall and rocket.left<=0:chip_wall(rocket.p,rocket.d)
		var blast=rocket.p-rocket.d*2
		for z in dead:
			if not yard_walls.clear_shot(blast,z.p):continue
			var distance=z.p.distance_to(rocket.p)
			if distance<=126:
				wound(z,armory.power(4)*(1-.67*distance/126),true,rocket.p.direction_to(z.p),4)
		for b in forts:
			if b.k==6 and b.p.distance_to(rocket.p)<=126 and yard_walls.clear_shot(rocket.p,b.p):b.hp=0
		spark(rocket.p,"flash",.32,425)
		spark(rocket.p,"impact",.39,126)
		sound.play("break")
		shake=.24

func tick(dt):
	clock+=dt
	particles.advance(dt)
	tip_time-=dt
	for j in range(fx.size()-1,-1,-1):
		fx[j].life-=dt
		if fx[j].life<=0:fx.remove_at(j)
	if phase=="sunrise":
		darkness=maxf(0,darkness-dt/4.0)
		if darkness<=0:morning()
		return
	if phase!="night":return
	combo_time=maxf(0,combo_time-dt)
	if combo_time<=0:combo=0
	elapsed+=dt
	if map_index==1:
		yard_walls.advance_rail(elapsed)
		architecture.queue_redraw()
		pos=yard_walls.displace(pos,12)
		for car in yard_walls.props:
			if fmod(elapsed,.22)<dt:
				particles.shower(car.get_center()+Vector2(-car.size.x*.4,25),Vector2.LEFT,2,0)
		for enemy in dead:
			var pushed=yard_walls.displace(enemy.p,10)
			if pushed!=enemy.p:
				enemy.p=pushed
				enemy.route_at=0.0
				enemy.charge=0.0
	darkness=clampf((elapsed-3.0)/4.0,0,1)
	scream=maxf(0,scream-dt)
	heartbeat-=dt
	if heartbeat<=0 and (health<max_hp()*.4 or dead.size()>7):
		heartbeat=.67 if health<max_hp()*.4 else 1.14
		sound.play("heart")
	fire_floor(dt)
	delay-=dt
	reinforce()
	hero(dt)
	fly_rockets(dt)
	for z in dead:
		z.hit=maxf(0,z.hit-dt)
		if z.burn>0:
			z.burn-=dt
			z.hp-=dt*45
	for b in forts:turret(b,dt)
	explode_barrels()
	for z in dead.duplicate():
		if z.hp>0:
			chase(z,dt)
			z.lit=lit_at(z.p)
			continue
		dead.erase(z)
		kills+=1
		tally+=1
		combo+=1
		combo_time=2.6
		var bonus=0
		if combo>=10:
			bonus=2 if combo%2==0 else 1
		elif combo>=5 and combo%2==1:
			bonus=1
		combo_bonus+=bonus
		var value=base_reward(z.k)+bonus
		scrap+=value
		profit+=value
		sound.play("splat")
		if z.k<4:sound.play(KIND[z.k].to_lower()+"_death")
		if blood_on:blood.kill_burst(z.p,z.get("last_dir",-z.dir),mini(z.k,4),z.get("heavy",false))
		spark(z.p,"impact",.13,9)
		if z.k==4:
			spark(z.p,"flash",.22,195)
			particles.shower(z.p,Vector2.ZERO,24,2)
	for b in forts.duplicate():
		if b.hp<=0:
			forts.erase(b)
			spark(b.p,"flash",.24,164)
			sound.play("break")
	if relay<=0 or health<=0:
		phase="lost"
		if not dev:
			checkpoint={}
			save()
		armory.award(kills,false,dev,Site.IDS[map_index])
		reset_controls()
		if health<=0:sound.play("death")
		sound.play("loss")
	elif remaining==0 and tail==0 and dead.is_empty():dawn()

func _process(delta):
	if splash_time<SPLASH_LENGTH:
		splash_time+=minf(delta,.1)
		hud.queue_redraw()
		return
	if armory.pending_save:
		save_timer+=delta
		if save_timer>=.75:
			armory.save()
			save_timer=0.0
	for layer in [ground,stains,architecture]:layer.visible=phase!="home"
	preview_time+=delta
	sound.update_music(phase,delta)
	if overlay=="":
		if phase in ["day","night","sunrise"]:blood.advance(minf(delta,.125))
		bank+=minf(delta,.125)
		while bank>=TICK:
			bank-=TICK
			tick(TICK)
	if phase=="night" and overlay=="":
		visual_pos=visual_pos.lerp(pos,1-exp(-48*delta))
		var focus=(visual_pos-WORLD*.5+aim*38)*.54
		camera_bias=camera_bias.lerp(focus.clamp(Vector2(-240,-133),Vector2(240,133)),1-exp(-5.8*delta))
	elif phase!="night":
		camera_bias=camera_bias.lerp(Vector2.ZERO,1-exp(-6*delta))
	var zoom=lerpf(1.0/1.2,1.15,darkness)
	scale=Vector2.ONE*zoom
	position=Vector2(640,360)-WORLD*.5*zoom-camera_bias*darkness
	if phase=="day":
		scale=Vector2.ONE*build_scale/1.2
		position=build_offset
	if phase=="home":transform=Transform2D.IDENTITY
	if phase=="day" and overlay=="" and PLAY_VIEW.has_point(hover):
		if pos.distance_squared_to(to_local(hover))>25:aim=pos.direction_to(to_local(hover))
	shade.visible=phase!="home"
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if shade.visible else SubViewport.UPDATE_DISABLED
	if shade.visible:
		shade.material.set_shader_parameter("clock_time",clock)
		shade.material.set_shader_parameter("dusk",smoothstep(0,1,darkness))
		shade.material.set_shader_parameter("alarm",maxf(scream,hurt*1.7)*intensity)
		mask.queue_redraw()
	queue_redraw()
	hud.queue_redraw()

func switch(i):
	if weapon==i or not unlocked(i):return
	if i>0 and armory.reserve(i)<=0 and not dev:
		notice("Out of ammo")
		return
	trigger=false
	weapon=i
	reload_time=0
	fire_cd=maxf(fire_cd,.18)
	if ammo[i]==0:gun_reload()

func cancel():
	plan=-1
	selected=-1

func do_action(id):
	if not id.begins_with("shop_pack_"):sound.play("tap")
	if id.begins_with("access_"):
		if not OS.is_debug_build() or phase!="home" or overlay!="devmaps":return
		var action=id.trim_prefix("access_")
		if action=="reset":test_maps.clear()
		elif action=="all":test_maps=Site.ORDER.duplicate()
		elif action.is_valid_int():
			var i=int(action)
			if i not in Site.ORDER or progress_access(i):return
			if i in test_maps:test_maps.erase(i)
			else:test_maps.append(i)
	elif id.begins_with("map_"):
		if overlay=="maps":pending_map=clampi(int(id.trim_prefix("map_")),0,4)
	elif id.begins_with("iap_"):
		if overlay=="store":store.purchase(int(id.split("_")[1]))
	elif id.begins_with("wallet_"):
		if not OS.is_debug_build() or phase!="home":return
		var op=id.trim_prefix("wallet_")
		if op in ["cash","tokens"]:
			edit_currency=op
			amount=""
			overlay="wallet"
		elif overlay=="wallet":
			if op=="back":amount=amount.left(maxi(0,amount.length()-1))
			elif op=="clear":amount=""
			elif op=="apply" and amount!="":
				armory.set(edit_currency,int(amount))
				armory.save()
				amount=""
				overlay="profiledev"
			elif op.is_valid_int() and amount.length()<8:amount+=op
	elif id.begins_with("tab_") or id.begins_with("item_"):
		var i=int(id.split("_")[1])
		armory.select(armory.GROUPS[i][0] if id.begins_with("tab_") else i)
		preview_time=0
		shop_message=""
	elif id=="variants" and overlay=="loadout":
		variant_feedback=""
		overlay="variants"
	elif id.begins_with("fit_") and overlay=="variants":
		var slot=int(id.trim_prefix("fit_"))
		var i=armory.selected
		if slot<0 or slot>3:return
		var shortfall=0 if armory.has_part(i,slot) else armory.part_price(i,slot)-(armory.tokens if armory.token_variant(slot) else armory.cash)
		if armory.fit(i,slot):
			variant_feedback=armory.part_name(i,slot)+" fitted"
			sound.play("upgrade")
		else:
			variant_feedback=("Need %d more "%shortfall+(("token" if shortfall==1 else "tokens") if armory.token_variant(slot) else "cash")) if shortfall>0 else "Could not fit variant"
			sound.play("error")
	elif id.begins_with("shop_"):
		var parts=id.split("_")
		var i=int(parts[2])
		var action=parts[1]
		if action=="replace":
			replace_id=i
			overlay="replacekit"
			return
		if action=="confirm":
			if i!=replace_id or overlay!="replacekit":return
			action="replace"
			overlay="loadout"
		var ok=armory.transact(i,action)
		var messages={"unlock":"Weapon unlocked","pack":"Ammunition added","equip":"Added to loadout","remove":"Removed from loadout","replace":"Loadout replaced"}
		shop_message=messages[action] if ok else ("Not enough blocks" if action=="equip" else "Insufficient funds")
		if action=="pack":
			if ok:sound.play("ammo_latch")
		else:sound.play("upgrade" if ok else "error")
		if ok:preview_time=0
	elif id!="perks" and id.begins_with("perk"):
		choose(int(id.right(1)))
	elif id.begins_with("pick"):
		cancel()
		plan=int(id.right(1))
		if not free and scrap<COST[plan]:
			notice("Need %d more scrap"%(COST[plan]-scrap))
			cancel()
			return
		if plan==1 and light_count()>=LIGHT_LIMIT:
			plan=-1
			notice("Four floodlights maximum")
	elif id.begins_with("gun"):switch(int(id.right(1)))
	else:
		match id:
			"settings":overlay="settings"
			"devmaps":
				if OS.is_debug_build() and phase=="home" and overlay=="profiledev":overlay="devmaps"
			"profiledev":
				if OS.is_debug_build():overlay="profiledev"
			"arcade","endless":
				pending_mode=id
				overlay="maps"
			"deploy":
				if overlay!="maps" or not unlocked_map(pending_map):return
				if progress_access(pending_map) and not checkpoint.is_empty():overlay=pending_mode
				else:fresh(pending_mode=="endless")
			"replace":
				if overlay in ["arcade","endless"] and unlocked_map(pending_map):fresh(pending_mode=="endless")
			"resume_save":
				dev=false
				immortal=false
				free=false
				no_reload=false
				restore(checkpoint)
			"play":begin()
			"pause":
				overlay="pause"
				reset_controls()
			"store","loadout":
				overlay=id
				preview_time=0
				shop_message=""
			"perks":overlay="perks"
			"resume":
				overlay=""
				reset_controls()
			"sound":
				sound.toggle()
				save()
			"blood":
				blood_on=not blood_on
				if not blood_on:blood.clear_blood()
				save()
			"home":
				phase="home"
				overlay=""
				reset_controls()
			"restart":
				pending_map=map_index
				fresh(endless)
			"continue":
				phase="day"
				endless=true
				offer_dawn()
			"dev":
				if OS.is_debug_build():overlay="dev"
			"cash","free","immortal","clear","heal","restore_all","ammo","horde","maxgear","strip","zero","wipe","brute","no_reload":
				if not OS.is_debug_build():return
				dev=true
				if id=="heal":health=max_hp()
				if id=="restore_all":
					relay=500
					for b in forts:b.hp=b.maxhp
				if id=="no_reload":no_reload=not no_reload
				if id=="ammo" or (id=="no_reload" and no_reload):
					ammo=MAG.duplicate()
					reload_time=0
				if id=="zero":scrap=0
				if id=="strip":
					for b in forts:
						if b.lv==1 and b.get("path",0)==0:continue
						b.hp=ceili(float(b.hp)*HP[b.k]/b.maxhp)
						b.maxhp=HP[b.k]
						b.lv=1
						b.path=0
						b.spent=COST[b.k]
						b.cd=0.0
				if id=="maxgear":
					for b in forts:
						if b.get("path",0)==0:b.path=1
						b.lv=3
						b.maxhp=HP[b.k]+2*int(HP[b.k]*.45)
						b.hp=b.maxhp
				if id=="wipe":blood.clear_blood()
				if phase=="night":
					if id=="horde":
						for i in 10:spawn(i%5)
					if id=="brute":spawn(2)
				if id=="cash":scrap+=500
				if id=="free":free=not free
				if id=="immortal":immortal=not immortal
				if id=="clear" and phase=="night":
					dead.clear()
					tail=0
					remaining=0
			"cancel":cancel()
			"rotate":vertical=not vertical
			"dash":dash()
			"reload":gun_reload()
			_:edit(id)

func down(p,id):
	hover=p
	for b in hud.buttons:
		if b[0].has_point(p):
			do_action(b[1])
			hud.buttons.clear()
			return
	if overlay!="":return
	if phase=="day" and p.y>70 and p.y<610:
		p=to_local(p)
		if plan>=0:
			place(p)
			return
		selected=-1
		if p.distance_to(HOME)<55:selected=-2
		for i in forts.size():
			if bounds(forts[i]).grow(7).has_point(p):
				selected=i
				return
	elif phase=="night":
		touch[id]={"p":p,"start":p}
		if p.x<640:stick_l=id
		else:stick_r=id

var presses={}

func _input(e):
	if splash_time<SPLASH_LENGTH:
		if e is InputEventScreenTouch and e.pressed:
			splash_time=SPLASH_LENGTH
		return
	if e is InputEventScreenTouch:
		if e.pressed:presses[e.index]=e.position
		else:presses.erase(e.index)
	elif e is InputEventScreenDrag:
		presses[e.index]=e.position
	else:return
	if phase=="day" and overlay=="":
		if e is InputEventScreenTouch:
			if e.pressed:
				fingers[e.index]=e.position
				if fingers.size()>1:pinched=true
			else:
				var tap=fingers.has(e.index) and not pinched and not e.canceled
				fingers.erase(e.index)
				if fingers.is_empty():pinched=false
				if tap:down(e.position,e.index)
			return
		if e is InputEventScreenDrag and fingers.has(e.index):
			var before=fingers.values()
			fingers[e.index]=e.position
			var after=fingers.values()
			if before.size()==2:
				var mid=(before[0]+before[1])*.5
				var ratio=after[0].distance_to(after[1])/maxf(1,before[0].distance_to(before[1]))
				zoom_build(mid,ratio,(after[0]+after[1])*.5-mid)
			elif not pinched:hover=e.position
			return
	if e is InputEventScreenTouch:
		if e.pressed:down(e.position,e.index)
		else:
			if not e.canceled and e.index==stick_r and stick_r>=0 and semi() and phase=="night" and overlay=="":
				var drag=stick(stick_r)
				press_trigger()
				if drag.length()>.16:touch_shot=drag.normalized()
				else:
					var target=closest(pos,420,true)
					touch_shot=pos.direction_to(target.p if target!=null else to_local(e.position))
			touch.erase(e.index)
			if stick_l==e.index:stick_l=-1
			if stick_r==e.index:stick_r=-1
	elif e is InputEventScreenDrag:
		if touch.has(e.index):touch[e.index].p=e.position

func _exit_tree():
	if armory.pending_save:armory.save()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		fingers.clear()
		presses.clear()
		pinched=false
		if armory.pending_save:armory.save()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and phase=="night" and overlay=="":
		overlay="pause"
		reset_controls()

func icon(canvas,id,p,size,flip=false,tint=Color.WHITE,angle=0.0):
	if id==-1:
		canvas.draw_texture_rect(drum,Rect2(p-size*.5,size),false,tint)
		return
	var cell=art.get_size()/4.0
	var src=Rect2(Vector2(id%4,int(id/4))*cell+Vector2(2,2),cell-Vector2(4,4))
	canvas.draw_set_transform(p,angle,Vector2(-1 if flip else 1,1))
	canvas.draw_texture_rect_region(art,Rect2(-size*.5,size),src,tint)
	canvas.draw_set_transform(Vector2.ZERO)

func sprite(id,p,size,flip=false,tint=Color.WHITE,angle=0.0):
	draw_set_transform(p+Vector2(1,size.y*.32),angle,Vector2(1,.38))
	for j in 4:
		draw_circle(Vector2.ZERO,size.x*(.50-.055*j),Color(.018,.035,.045,.13+.055*j))
	draw_set_transform(Vector2.ZERO)
	icon(self,id,p,size,flip,tint,angle)

func bar(p,w,hp,cap,c):
	draw_rect(Rect2(p.x-w/2-1,p.y-1,w+2,6),Color("091519"))
	draw_rect(Rect2(p.x-w/2,p.y,w*clampf(float(hp)/cap,0,1),4),Color(c))

func reach_disk(p,r,c):
	if r<1:return
	draw_circle(p,r,Color(c,.085))
	draw_arc(p,r,0,TAU,72,Color(c,.83),2,true)

func fort_art(k,p,v,aim_dir,lv,flash=false,ghost=false,kick=0.0):
	var size=[Vector2(97,51),Vector2(59,61),Vector2(49,49),Vector2(52,52),Vector2(64,64),Vector2(66,66),Vector2(61,61)][k]
	var rot=PI/2 if k==0 and v else 0.0
	if k in [4,5]:rot=aim_dir.angle()-PI/2
	if k in [2,3]:rot=clampf(aim_dir.y*signf(aim_dir.x),-.26,.26)
	var tint=Color(1.6,.7,.65) if flash else Color.WHITE
	if ghost:tint.a=.62
	if k in [4,5]:sentry_layers.draw(self,p,aim_dir,lv,kick,tint,k==5)
	else:sprite(ART[k],p,size*(1+.06*(lv-1)),k in [2,3] and aim_dir.x<0,tint,rot)
	if k==1:
		for s in [-1,1]:
			var pulse=.5+.5*sin(clock*3.1+p.x*.03)
			var lens=p+Vector2(s*12,-14)
			var glint=Vector2.from_angle(.15*sin(clock*1.4+p.x))*(8+pulse*6)
			draw_line(lens-glint,lens+glint,Color(1,.89,.53,.22+.42*pulse),1.5,true)
			draw_circle(lens,8+4*pulse,Color(1,.83,.35,.12+.16*pulse))
			draw_circle(p+Vector2(s*12,-14),5+pulse,Color("ffefb8"))
			draw_circle(p+Vector2(s*12,-14),3,Color.WHITE)
	if lv>1:
		for j in lv:
			draw_line(p+Vector2(14+j*5,21),p+Vector2(17+j*5,14),Color("ffbf44"),3,true)

func boots(p,d,stride,scale_factor):
	for s in [-1,1]:
		var hip=p+(d.orthogonal()*s*6+Vector2(0,8))*scale_factor
		var foot=hip+(d*stride*s*7+Vector2(0,9-absf(stride)*2))*scale_factor
		draw_line(hip,foot,Color("191e20"),6*scale_factor,true)
		draw_circle(foot,3.5*scale_factor,Color("302923"))

func ember(p,h,a,t):
	var phase=t*12+p.x*.18+p.y*.07
	for j in [-1,1,0]:
		var size=h*(1.12 if j==0 else .72+.14*sin(phase+j))
		var base=p+Vector2(j*h*.21,0)
		var tip=base+Vector2(size*.29*sin(phase+2*j),-size)
		var width=Vector2(size*.32,0)
		var curl=base.lerp(tip,.52)+Vector2(.19*size*cos(phase+j),0)
		var pts=PackedVector2Array([base-width,base.lerp(curl,.66)-width*.79,tip,curl+width*.5,base+width,base+Vector2(0,size*.23)])
		var hot=Color(1,.74,.13,.9*a)
		var red=Color(1,.17,.015,.68*a)
		draw_polygon(pts,PackedColorArray([red,red,Color(1,.27,.04,.05*a),red,red,hot]))
		draw_circle(base,size*.21,hot)
		draw_line(base,base.lerp(tip,.45),Color(1,.96,.62,.83*a),size*.19,true)
	var ash=Vector2(sin(phase*.4)*.45,-1.-fposmod(t*2+p.x,.8))*h
	draw_line(p+ash,p+ash+Vector2(1,3),Color(1,.65,.12,a),1.5,true)

func trail_fire(t):
	var a=clampf(t.life*1.8,0,1)
	draw_circle(t.p,16,Color(.4,.085,.018,a*.64))
	ember(t.p,17+7*sin(clock*13+t.p.x),a,clock)
	ember(t.p+Vector2(6,3),12,a,clock+1)


func _draw():
	if phase=="home":
		draw_texture_rect(cover,Rect2(0,0,1280,720),false)
		cover_effects()
		for j in 48:
			var p=Vector2(fposmod(793*j+clock*10+8*sin(clock+j),1280),708-fposmod(j*79+clock*(11+j%7),525))
			draw_circle(p,1+j%2,Color(1,.61,.18,.44+.3*sin(clock*2+j)))
		return
	blood.render(self)
	if phase=="day":
		if map_index==1:yard_walls.paint_tracks(self)
		for edge in threats:
			var d=Vector2.from_angle(edge*PI/4)
			var pt=HOME+d*minf(705/maxf(.01,absf(d.x)),275/maxf(.01,absf(d.y)))
			for n in 3:
				var tip_pos=pt-d*(n*12+4*sin(clock*3))
				for s in [-1,1]:
					var tail=tip_pos+d*8+d.orthogonal()*s*9
					draw_line(tip_pos,tail,Color("391f15"),6,true)
					draw_line(tip_pos,tail,Color("ff794e"),3,true)
		for i in forts.size():
			var b=forts[i]
			if i==selected or b.k==1:
				reach_disk(b.p,radius(b),"ffe39a" if b.k==1 else "c4ffcd")
	draw_circle(HOME,73,Color("11222246"))
	draw_arc(HOME,73,0,TAU,64,Color("fdd8817a"),2,true)
	sprite(0,HOME+Vector2(sin(clock*109)*shake*17,-5),Vector2(138,128))
	bar(HOME+Vector2(0,53),86,relay,500,"ffe48a")
	for i in forts.size():
		var b=forts[i]
		if selected==i:draw_arc(b.p,38,0,TAU,40,Color("fff3c2"),3)
		var facing=b.aim
		if b.k in [2,3,4,5] and b.get("track",0.0)<=0 and overlay!="draft":
			var sweep=sin(clock*2.4+b.p.x*.017+b.p.y*.023)*.54
			var outward=HOME.direction_to(b.p)
			if b.k<4:outward=Vector2.LEFT if outward.x<0 else Vector2.RIGHT
			facing=outward.rotated(sweep)
		if b.k in [4,5]:
			var previous=b.get("angle",facing.angle())
			b.angle=lerp_angle(previous,facing.angle(),1-exp(-18*get_process_delta_time()))
			facing=Vector2.from_angle(b.angle)
		var kick=b.get("kick",0.0)
		fort_art(b.k,b.p if b.k in [4,5] else b.p-b.aim*kick*37,b.v,facing,b.lv,b.hit>0,false,kick)
		if b.k==2 and b.get("path",0)==1:
			sprite(ART[2],b.p+Vector2(21,8),Vector2(41,41),facing.x<0)
		if b.hp<b.maxhp:bar(b.p+Vector2(0,31),42,b.hp,b.maxhp,"f89c57")
	for t in trails:trail_fire(t)
	for z in dead:
		if not z.lit:continue
		if z.k==5:
			draw_hound(z)
			continue
		var w=[41,36,68,43,66][z.k]
		z.blend=lerpf(z.get("blend",0.0),1.0 if z.moving else 0.0,1-exp(-14*get_process_delta_time()))
		var stride=sin(z.walk)*z.blend
		z.visual=z.get("visual",z.p).lerp(z.p,1-exp(-42*get_process_delta_time()))
		var p=z.visual+Vector2(stride*1.3,-stride*stride*3)
		if z.cd>.55:p+=z.dir*sin(z.cd*9)*5
		if z.cd>.5 and not z.moving:
			var swipe=sin(z.cd*8.5)
			for side in [-1,1]:
				var arm=z.dir.rotated(side*(.55+swipe*.27))
				draw_line(p+arm*8,p+arm*w*.67,Color("252d23"),7,true)
				draw_circle(p+arm*w*.67,4.2,Color("aeb06f"))
		boots(z.visual,z.dir,stride,w/44.0)
		var tint=Color(1.85,.75,.58) if z.hit>0 else Color.WHITE
		if z.k==4:
			for j in 6:
				var age=fposmod(clock*1.4+j*.37,1)
				var coal=p+Vector2(28*sin(j*11+age*1.5),7-age*48)
				draw_line(coal,coal-Vector2(2,4),Color(1,.35+.5*age,.12,1-age),2,true)
			if z.wind>0:
				var end=p+z.dir*minf(250,ray_exit(p,z.dir))
				draw_dashed_line(p,end,Color("ff7132db"),3,10,true)
				draw_arc(p,26+z.wind*30,0,TAU,28,Color("ffb438"),3)
				p+=Vector2(sin(clock*78)*3,cos(clock*62)*3)
			if z.charge>0:
				draw_line(p,p-z.dir*47,Color("ee430bbb"),17,true)
			draw_set_transform(p,.09*stride+z.dir.x*.22*float(z.charge>0),Vector2(-1 if z.dir.x<0 else 1,1))
			draw_texture_rect(fiend,Rect2(-41,-45,82,82),false,tint)
			draw_set_transform(Vector2.ZERO)
		else:
			if z.charge>0:
				draw_line(p,p-z.dir*49,Color("cab79a77"),12,true)
				sprite(12+z.k,p,Vector2(w*1.35,w*.72),false,tint,z.dir.angle())
			else:
				if z.wind>0:
					draw_dashed_line(p,p+z.dir*225,Color("ff8e4cb0"),2,7)
					p-=z.dir*(.45-z.wind)*16
				sprite(12+z.k,p,Vector2(w*(1-.038*absf(stride)),w*(1+.06*absf(stride))),z.dir.x<0,tint,.13*stride)
		if z.burn>0:
			for j in 4:draw_circle(p+Vector2(10*sin(j*2),-fposmod(clock*65+j*7,33)),5,Color("ff9019d0"))
		if z.lit and z.hp<z.maxhp:bar(p-Vector2(0,w*.6),32,z.hp,z.maxhp,"ef7057")
	survivor.render(self)
	if phase=="night":
		if reload_time>0:draw_arc(visual_pos,31,-PI/2,TAU*(1-reload_time/reload_length())-PI/2,24,Color.WHITE,3)
		if dodge>1.63-.16*ranks[9]:draw_line(pos,pos-dash_dir*55,Color("eefeff7a"),10)
	for rocket in rockets:
		draw_line(rocket.p,rocket.p-rocket.d*27,Color("ff8326"),7,true)
		draw_line(rocket.p,rocket.p-rocket.d*13,Color(2,1.6,.8),5,true)
	for f in fx:
		var a=clampf(f.life/f.maxlife,0,1)
		match f.kind:
			"chip":
				var chip=f.p+f.to*(1-a)-Vector2(0,15*sin(PI*a))
				var v=Vector2.from_angle(11*a+f.size)*f.size
				draw_line(chip-v,chip+v,Color(.9,.83,.66,a),f.size,true)
			"dust":draw_circle(f.p,3+f.size*(1-a),Color(.86,.8,.65,.43*a))
			"laser":
				draw_line(f.p,f.to,Color(.08,.83,1,.38*a),8,true)
				draw_line(f.p,f.to,Color(.76,1,1,a),2,true)
			"tracer":
				var tip=f.p.lerp(f.to,clampf((1-a)*3+.23,0,1))
				var back=tip+tip.direction_to(f.p)*minf(tip.distance_to(f.p),95*a)
				draw_line(f.p,f.to,Color(1,.75,.36,.35*a),1.2,true)
				draw_line(back,tip,Color(1,.89,.6,a),2.1,true)
			"smoke":
				for j in 3:
					var drift=f.to*(1-a)*(15+j*7)+Vector2(sin(f.p.x+j*3+a*4)*4,-26*(1-a))
					draw_circle(f.p+drift,f.size*(1.18-a),Color(.76,.78,.73,a*.13))
			"flash":
				if f.to!=Vector2.ZERO:
					var size=f.size*.21*a
					for j in [-1,0,1]:
						var axis=f.to.rotated(j*.44)
						var wing=axis.orthogonal()*size*.24
						var tip=f.p+axis*size*(1.36 if j==0 else .78)
						draw_colored_polygon(PackedVector2Array([f.p-wing,tip,f.p+wing]),Color(1,.56,.14,.86*a))
					draw_line(f.p,f.p+f.to*size,Color(1,.96,.64,a),3.4,true)
				elif f.size>300:
					draw_arc(f.p,(1-a)*124,0,TAU,36,Color(1,.59,.25,.62*a),3+a*6,true)
					for j in 7:
						var q=f.p+Vector2.from_angle(j*2.4)*(1-a)*69
						draw_circle(q,20*a+5,Color(1,.22,.04,.57*a))
						ember(q,31,a,clock+j)
				draw_circle(f.p,f.size*.105*a,Color(1,.59,.15,a))
				draw_circle(f.p,f.size*.065*a,Color(1,.99,.76,a))
			"impact","build":
				draw_arc(f.p,(1-a)*f.size,0,TAU,18,Color(1,.75,.33,a),3)
				for i in 6:
					var d=Vector2.from_angle(i*2.4)
					draw_line(f.p+d*8,f.p+d*(7+23*(1-a)),Color(1,.7,.2,a),2)
			"step":
				draw_circle(f.p+f.to*16*(1-a),6*(1.25-a),Color(.86,.76,.61,.24*a))
			"crit":
				var pt=f.p-Vector2(0,26+30*(1-a))
				draw_string(ThemeDB.fallback_font,pt,"CRIT",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color(1,.87,.33,a))
			"fire":
				var pt=f.p+f.to*36*(1-a)-Vector2(0,28*(1-a))
				draw_circle(pt-Vector2(0,12),f.size*(1-a),Color(.24,.21,.19,.30*a))
				ember(pt,f.size*(1.38-.38*a),a,clock)
			"slash":draw_arc(f.p,23,-1+f.p.direction_to(f.to).angle(),1+f.p.direction_to(f.to).angle(),15,Color(1,.35,.22,a),3)
			"acid":draw_circle(f.p.lerp(f.to,1-a),7,Color("b7f93d"))
	particles.render(self)
	var pointer=to_local(hover)
	if phase=="day" and plan>=0 and FIELD.has_point(pointer):
		var valid=legal(pointer,plan,vertical)
		var col=Color("b2f9bc") if valid else Color("ff5142")
		var h=halfsize(plan,vertical)
		reach_disk(pointer,REACH[plan],col)
		fort_art(plan,pointer,vertical,Vector2.RIGHT,1,false,true)
		draw_rect(Rect2(pointer-h,h*2),col,false,3)
		if not valid:
			for s in [-1,1]:draw_line(pointer-Vector2(14,s*14),pointer+Vector2(14,s*14),col,4)

func draw_hound(z):
	var dt=get_process_delta_time()
	z.visual=z.get("visual",z.p).lerp(z.p,1-exp(-45*dt))
	z.blend=lerpf(z.get("blend",0.0),1.0 if z.moving else 0.0,1-exp(-18*dt))
	var stride=sin(z.walk*.68)*z.blend
	var angle=z.dir.angle()-PI/2
	z.face=lerp_angle(z.get("face",angle),angle,1-exp(-24*dt))
	var p=z.visual+z.dir*stride*1.7
	draw_set_transform(p,z.face,Vector2(1,.67))
	draw_circle(Vector2.ZERO,19,Color("0909096e"))
	draw_set_transform(p,z.face+stride*.055,Vector2(1-.04*stride,1+.06*stride))
	draw_texture_rect(hound,Rect2(-32,-35,64,64),false,Color(1.8,.68,.48) if z.hit>0 else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if z.hp<z.maxhp:bar(p-Vector2(0,29),28,z.hp,z.maxhp,"ef7057")

func cover_effects():
	var moon=Vector2(890,57)
	var flicker=.5+.5*sin(clock*1.12)
	for j in 13:
		draw_circle(moon,26+j*6,Color(.7,.94,1,.008+.009*flicker))
	draw_arc(moon,27,PI,TAU,36,Color(.84,1,1,.34*flicker),2,true)
	var lamp=Vector2(1148,58)
	for i in 14:
		var a=2.75+.18*sin(clock*.81)+.02*i
		var d=Vector2.from_angle(a-.14)
		var end=lamp+d*750
		var width=d.orthogonal()*(46+i*4)
		draw_polygon(PackedVector2Array([lamp+Vector2(0,-17),end-width,end+width,lamp+Vector2(0,17)]),PackedColorArray([Color(1,.78,.38,.026),Color(1,.77,.45,0),Color(1,.77,.45,0),Color(1,.82,.54,.028)]))
	title_scene.animate(self,clock,mask.radial)

var title_scene=preload("res://scripts/ui/title_scene.gd").new()
