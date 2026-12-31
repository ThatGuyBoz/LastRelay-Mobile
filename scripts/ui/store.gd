extends RefCounted
# Adapter contract: a platform integration supplies localized prices and a
# purchase method. Only confirmed, verified transactions enter fulfill().
const EXCHANGE="exchange.cash.1000"
const OFFERS=[
	[EXCHANGE,"Cash roll",1000,0,[]],
	["relay.cash.2000","Cash case",2000,0,[]],
	["relay.tokens.5","Token stack",0,5,[]],
	["relay.tokens.10","Token vault",0,10,[]],
	["relay.siege","Siege pack",0,0,[11,4]],
	["relay.fireline","Fireline pack",0,0,[10,2]],
	["relay.cash.10000","Cash reserve",10000,0,[]],
	["relay.cash.5000","Cash vault",5000,0,[]],
	["relay.tokens.50","Token crate",0,50,[]],
	["relay.tokens.25","Token reserve",0,25,[]]
]
var provider=null
var pending=""
var message=""
var profile

func _init(wallet):
	profile=wallet

func attach(adapter):
	if adapter==null or not adapter.has_method("price") or not adapter.has_method("purchase"):return
	if not adapter.has_signal("purchase_verified") or not adapter.has_signal("purchase_failed"):return
	provider=adapter
	provider.purchase_verified.connect(fulfill)
	provider.purchase_failed.connect(failed)

func price(sku):
	if sku==EXCHANGE:return "1 TOKEN"
	if provider==null:return ""
	return provider.price(sku)

func purchase(index):
	if index<0 or index>=OFFERS.size() or pending!="":return
	var sku=OFFERS[index][0]
	if sku==EXCHANGE:
		if profile.tokens<1:
			message="You need 1 token"
			return
		profile.tokens-=1
		profile.cash+=OFFERS[index][2]
		if profile.save():
			message="1 token exchanged for 1,000 cash"
		else:
			profile.tokens+=1
			profile.cash-=OFFERS[index][2]
			message="Could not save exchange"
		return
	if price(sku)=="":return
	pending=sku
	message="Waiting for the store…"
	provider.purchase(sku)

func failed(sku):
	if pending==sku:
		pending=""
		message="Purchase incomplete"

func fulfill(sku,transaction_id):
	if sku==EXCHANGE or provider==null or str(transaction_id).is_empty() or transaction_id==null:return
	for item in OFFERS:
		if item[0]!=sku:continue
		if pending==sku:pending=""
		if not str(transaction_id) in profile.receipts:
			var before=[profile.cash,profile.tokens,profile.pools.duplicate(),profile.owned.duplicate()]
			profile.cash+=item[2]
			profile.tokens+=item[3]
			for i in item[4]:
				if not profile.owned[i]:
					profile.owned[i]=true
					profile.pools[profile.TYPE[i]]+=profile.MAG[i]
			profile.receipts.append(str(transaction_id))
			if not profile.save():
				profile.receipts.pop_back()
				profile.cash=before[0]
				profile.tokens=before[1]
				profile.pools=before[2]
				profile.owned=before[3]
				message="Save failed. Purchase pending."
				return
		message="Purchase received"
		if provider.has_method("acknowledge"):provider.acknowledge(transaction_id)
		return
