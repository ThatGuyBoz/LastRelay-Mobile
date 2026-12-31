extends RefCounted

const FILE="user://armory.cfg"
# Keep v0.04 indices stable. Stats and prices are gameplay values.
const NAMES=["Glock 17","Mossberg 590","M2 Flamethrower","KRISS Vector","M72 LAW","Desert Eagle","HK MP5","AKM","M4A1","Stoeger Coach Gun","FN M249","M134 Minigun","Colt M1911","HK UMP45","FN SCAR-H","Benelli M4","FN MINIMI 7.62"]
const SHORT=["Glock 17","590","M2","Vector","M72 LAW","D. Eagle","MP5","AKM","M4A1","Sawed-off","M249","M134","M1911","UMP45","SCAR-H","Benelli M4","MINIMI"]
const TABS=["PISTOLS","SMGs","RIFLES","SHOTGUNS","MACHINE GUNS","SPECIAL"]
const GROUPS=[[0,12,5],[3,6,13],[7,8,14],[1,9,15],[10,16],[2,4,11]]
const BLOCKS=[1,2,2,1,2,1,1,2,2,1,3,3,1,1,2,2,3]
const PRICE=[0,120,2000,400,5,300,600,800,1000,85,1700,10,175,525,1300,550,1900]
const MAG=[17,6,36,40,1,7,30,30,30,2,100,200,7,25,20,7,100]
const MODE=[0,1,2,3,4,0,3,3,3,1,3,3,0,3,3,1,3]
const POWER=[90,19,11,16,195,165,19,32,26,23,29,21,124,23,46,21,40]
const INTERVAL=[.29,.64,.1,.075,.30,.43,.1,.15,.1,.32,.075,.05,.25,.125,.15,.4,.1]
const RELOAD=[0,1.45,1.75,1.25,1.6,1.3,1.4,1.8,1.6,1.15,3.2,3.8,1.05,1.35,1.95,1.8,3.4]
const RANGE=[412,218,165,340,610,445,365,515,480,105,545,490,395,355,565,230,580]
const PREMIUM=[4,11]
# The starter has its own endless magazine. Other guns share by cartridge.
const TYPE=[0,1,2,3,4,5,0,6,7,1,7,8,3,3,8,1,8]
const CALIBER=["9×19 mm","12 gauge","Flamethrower fuel",".45 ACP","66 mm rocket",".50 AE","7.62×39 mm","5.56×45 mm NATO","7.62×51 mm NATO"]
const PACK=[180,30,180,120,8,42,120,150,150]
const COST=[15,14,18,14,24,10,20,22,26]
var pools=[0,0,0,0,0,0,0,0,0]
var cleared_maps=[]
var receipts=[]
var kit=[0]
var cash=0
var tokens=0
var owned=[true,false,false,false,false]
var selected=0
var category=0
const CLEAR_BONUS=100
var clear_paid=false
var paid_cash=0

var earnings=[0,0]

func _init():
	var cfg=ConfigFile.new()
	if cfg.load(FILE)==OK:
		for key in ["cash","tokens","owned","pools","kit","paid_cash","clear_paid","cleared_maps","receipts","fittings","owned_parts"]:
			set(key,cfg.get_value("profile",key,get(key)))
		if not cfg.has_section_key("profile","pools"):
			var legacy=cfg.get_value("profile","stock",[])
			for i in range(1,mini(legacy.size(),TYPE.size())):pools[TYPE[i]]+=legacy[i]
		if not cfg.has_section_key("profile","kit"):
			var old=cfg.get_value("profile","equipped",0)
			if old>0 and old<owned.size() and owned[old]:
				kit=[old] if BLOCKS[old]==3 else [0,old]

	while owned.size()<NAMES.size():owned.append(false)
	fittings.resize(NAMES.size())
	for i in NAMES.size():
		if typeof(fittings[i])!=TYPE_INT or fittings[i] not in [0,1,2,3] or not owned[i]:fittings[i]=0

	owned_parts.resize(NAMES.size())
	for i in NAMES.size():
		if typeof(owned_parts[i])!=TYPE_INT:owned_parts[i]=1
		owned_parts[i]|=1 | (1<<fittings[i])

func reserve(i):
	return pools[TYPE[i]]

var pending_save=false

func consume(i):
	if i==0 or reserve(i)<=0:return
	pools[TYPE[i]]-=1
	pending_save=true

func save():
	var cfg=ConfigFile.new()
	for key in ["cash","tokens","owned","pools","kit","paid_cash","clear_paid","cleared_maps","receipts","fittings","owned_parts"]:
		cfg.set_value("profile",key,get(key))
	var err=cfg.save(FILE+".tmp")
	if err==OK:err=DirAccess.rename_absolute(FILE+".tmp",FILE)
	if err!=OK:push_error("Could not save armory")
	pending_save=err!=OK
	return err==OK

func used():
	var n=0
	for i in kit:n+=BLOCKS[i]
	return n

func select(i):
	selected=i
	for j in GROUPS.size():
		if i in GROUPS[j]:category=j

func available():
	for i in kit:
		if i==0 or reserve(i)>0:return true
	return false

func new_run():
	clear_paid=false
	paid_cash=0
	earnings=[0,0]
	save()

func award(kills,won,dev,map_id="relay_yard"):
	earnings=[0,0]
	if dev:return
	var total=maxi(0,kills)
	earnings[0]=maxi(0,total-paid_cash)
	paid_cash+=earnings[0]
	# Keep the clear bonus separate from kills carried into Endless.
	if won and not clear_paid:
		earnings[0]+=CLEAR_BONUS
		clear_paid=true
	if won and not cleared_maps.has(map_id):
		cleared_maps.append(map_id)
		earnings[1]=1
	cash+=earnings[0]
	tokens+=earnings[1]
	save()

func transact(i,action):
	if i<0 or i>=owned.size():return false
	match action:
		"unlock":
			if owned[i]:return false
			if i in PREMIUM:
				if tokens<PRICE[i]:return false
				tokens-=PRICE[i]
			else:
				if cash<PRICE[i]:return false
				cash-=PRICE[i]
			owned[i]=true
			pools[TYPE[i]]+=MAG[i]
		"pack":
			var t=TYPE[i]
			if i==0 or not owned[i] or cash<COST[t]:return false
			cash-=COST[t]
			pools[t]+=PACK[t]
		"equip":
			if not owned[i] or i in kit or used()+BLOCKS[i]>3:return false
			if i!=0 and reserve(i)<=0:return false
			kit.append(i)
		"remove":
			if i not in kit:return false
			kit.erase(i)
		"replace":
			if not owned[i] or (i!=0 and reserve(i)<=0):return false
			kit=[i]
		_:return false
	save()
	return true

# Profiles are mutually exclusive. Previously fitted variants stay unlocked.
var fittings=[]
var owned_parts=[]
const TITLES=[
	["Nina’s Spare","Cherry Soda","Ghost Note"],
	["Buck’s Orchard","Copperhead","Black Sunday"],
	["Old Smokey","Hot Honey","Hell’s Kitchen"],
	["Switchboard","Bubblegum","After Hours"],
	["Dust Devil","Wasp Nest","Red Eclipse"],
	["Reno’s .50","Royal Flush","Gilded Viper"],
	["Night Porter","Blue Streak","Cat’s Eye"],
	["Ivan’s Orchard","Tiger Lily","Blood Moon"],
	["County Line","Riptide","White Raven"],
	["Ma’s Front Porch","Snakebite","Widow’s Veil"],
	["Gunner’s Luck","Hornet","War Horse"],
	["Big Bertha","Cyclone","Judgement Day"],
	["Doc’s Keepsake","Lucky Strike","Midnight Mass"],
	["Repo Man","Acid Rain","Black Orchid"],
	["Ridge Runner","Sidewinder","Polar Night"],
	["Game Warden","Coral Snake","Saint Elmo’s"],
	["Dusty’s Last Stand","Thunder Road","Iron Crown"]
]
const PARTS=[
	["Match barrel","Light slide","Reflex sight"],
	["Full choke","Short pump","Shell carrier"],
	["Pressure valve","High-flow nozzle","Quick coupling"],
	["Long barrel","Light bolt","Flared magwell"],
	["HE warhead","Loader sling","Rangefinder"],
	["Ported barrel","Race trigger","Speed magwell"],
	["Precision barrel","Light bolt","Dual mag clamp"],
	["Heavy barrel","Light carrier","Jungle clip"],
	["Match barrel","Buffer spring","Flared magwell"],
	["Tight choke","Twin trigger","Auto ejectors"],
	["Heavy barrel","Gas regulator","Quick feed tray"],
	["Heavy barrels","Drive motor","Belt chute"],
	["Match barrel","Skeleton trigger","Red dot"],
	["Long barrel","Light bolt","Mag coupler"],
	["Heavy barrel","Gas regulator","Speed magwell"],
	["Full choke","Light bolt","Speed loader"],
	["Match barrel","Gas regulator","Belt guide"]
]

func stats(i,slot):
	# Damage, cycle time, reload time, additional crit chance.
	if i==4:
		return [[1.,1.,1.,0.],[1.22,1.,1.16,0.],[.88,1.,.78,0.],[1.,1.,.95,.17]][slot]
	if i==0:
		return [[1.,1.,1.,0.],[1.16,1.13,1.,0.],[.9,.84,1.,0.],[1.,1.,1.,.16]][slot]
	var heavy=BLOCKS[i]==3
	return [[1.,1.,1.,0.],[1.2 if heavy else 1.16,1.13,1.,0.],[.90,.84,1.10,0.],[1.,1.,.70 if heavy else .74,.04]][slot]

func mod(i):return stats(i,fittings[i])
func power(i):return POWER[i]*mod(i)[0]
func interval(i):return INTERVAL[i]*mod(i)[1]
func reload_seconds(i):return RELOAD[i]*mod(i)[2]
func part_name(i,slot):return "Standard" if slot==0 else TITLES[i][slot-1]

func has_part(i,j):return (owned_parts[i] & (1<<j))!=0

func token_variant(slot):return slot in [2,3]

func part_price(i,j):
	if j==0:return 0
	if token_variant(j):return j-1+(1 if i in PREMIUM or BLOCKS[i]==3 else 0)
	var value=[80,120,550,220,600,175,250,320,360,100,500,750,130,275,440,390,550][i]
	return value

func fit(i,slot):
	if i<0 or i>=owned.size() or not owned[i] or slot<0 or slot>3:return false
	var old=[cash,tokens,owned_parts[i],fittings[i]]
	if not has_part(i,slot):
		var price=part_price(i,slot)
		if token_variant(slot):
			if tokens<price:return false
			tokens-=price
		else:
			if cash<price:return false
			cash-=price
		owned_parts[i]|=1<<slot
	fittings[i]=slot
	if save():return true
	cash=old[0]
	tokens=old[1]
	owned_parts[i]=old[2]
	fittings[i]=old[3]
	return false
