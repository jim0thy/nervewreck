class_name Shop
## The Trader: what is for sale, what it costs, and paying with nerve when you are short.
## open() stocks the shelves of the run it is given; buy() and reroll() return a new run.


static func open(s: Dictionary) -> void:
	s.shop = {"rolls": 0, "items": _shelf(s) + _counter(s)}


## Cards and a relic. The third card is a weld when you hold the parts for one.
static func _shelf(s: Dictionary) -> Array:
	var cards := Rules.found_cards(s)
	var welds := Rules.welds(s)
	var relics := Rules.new_relics(s)
	var items := cards.slice(0, 2) + (welds.slice(0, 1) if welds else cards.slice(2)) + relics.slice(0, 1)
	return items.map(func(o: Dictionary) -> Dictionary: return o.merged({"sold": false}))


## What stays however often you reroll: an upgrade, bandages, and losing a card.
static func _counter(s: Dictionary) -> Array:
	var left := Rules.shuffle(s, Data.UPGRADES.keys().filter(func(id: String) -> bool: return not id in s.upgrades))
	return left.slice(0, 1).map(func(id: String) -> Dictionary: return {"kind": "upgrade", "id": id, "sold": false}) \
		+ [{"kind": "heal", "id": "", "sold": false}, {"kind": "remove", "id": "", "sold": false}]


static func price(s: Dictionary, item: Dictionary) -> int:
	var kind: String = "rare" if item.kind == "card" and Data.CARDS[item.id].rare else item.kind
	return _asking(s, Data.PRICES[kind])


static func reroll_price(s: Dictionary) -> int:
	return Data.PRICES.reroll + s.shop.rolls


static func _asking(s: Dictionary, n: int) -> int:
	return ceili(n * 0.75) if "deal" in s.upgrades else n


## The panic your next fight would start with if you took this now.
static func next_panic(s: Dictionary, item: Dictionary) -> int:
	return (s.next if s.next >= 0 else s.base) + Data.PRICES.nerve * maxi(0, price(s, item) - s.scrap)


## Why an item can't be bought, or nothing if it can.
static func refusal(s: Dictionary, item: Dictionary) -> String:
	if item.sold:
		return "Sold"
	if item.kind == "heal" and s.health >= s.max:
		return "You are at full health"
	if item.kind == "remove" and s.cards.size() <= Data.RULES.hand:
		return "You need every card you have"
	if item.kind == "weld" and not item in Rules.welds(s).map(func(o: Dictionary) -> Dictionary: return o.merged({"sold": false})):
		return "You no longer have both parts"
	if next_panic(s, item) > 95:
		return "You are too frightened to owe that much"
	return ""


## card is the one to lose, for a removal.
static func buy(prev: Dictionary, i: int, card := "") -> Dictionary:
	var s := Rules.copy(prev)
	var item: Dictionary = s.shop.items[i]
	if refusal(s, item):
		return s
	var cost := price(s, item)
	if cost > s.scrap:
		s.next = next_panic(s, item)
	s.scrap = maxi(0, s.scrap - cost)
	item.sold = true
	match item.kind:
		"card": s.cards.append(item.id)
		"relic": s.relics.append(item.id)
		"weld": Rules.weld(s, item.id)
		"heal": Rules.heal(s, Data.PRICES.bandage)
		"remove": s.cards.erase(card)
		"upgrade":
			s.upgrades.append(item.id)
			if item.id == "vest":
				s.max += 10
				Rules.heal(s, 10)
	return s


static func can_reroll(s: Dictionary) -> bool:
	return s.scrap >= reroll_price(s)


static func reroll(prev: Dictionary) -> Dictionary:
	var s := Rules.copy(prev)
	if can_reroll(s):
		s.scrap -= reroll_price(s)
		s.shop.rolls += 1
		var kept: Array = s.shop.items.filter(func(o: Dictionary) -> bool: return o.kind in ["upgrade", "heal", "remove"])
		s.shop.items = _shelf(s) + kept
	return s
