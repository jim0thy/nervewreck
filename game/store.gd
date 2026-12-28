extends Node
## The one-off unlock. On an iPhone it uses Apple's StoreKit through the godot-iap
## add-on; anywhere else it is a pretend shop, so the screen can still be tried.
## Nothing in the game is locked yet: where the trial ends is undecided.

const Types := preload("res://addons/godot-iap/types.gd")
const PurchaseFlow := preload("res://addons/godot-iap/purchase_flow.gd")
## Placeholder. It has to match unlock.storekit, and later App Store Connect.
const PRODUCT := "com.jim0thy.nervewreck.unlock"

## Off while the game is being tested and built: everything is open, the menu has no
## shop, and nothing talks to the App Store. Turn it on to bring the paid unlock back.
const ON := false

signal changed

var unlocked := not ON
var price := ""
var message := ""
var busy := false
var pretend := OS.get_name() != "iOS"
var _flow: PurchaseFlow


func _ready() -> void:
	if not ON:
		return
	if pretend:
		price = "£0.00"
		return
	_flow = GodotIapPlugin.create_purchase_flow({
		"confirm_with_backend": GodotIapPlugin.confirm_on_device_ios(),
		"is_consumable": func(_id: String) -> bool: return false,
	})
	_flow.purchase_processed.connect(_on_processed)
	GodotIapPlugin.purchase_error.connect(func(error: Dictionary) -> void:
		var cancelled: bool = error.get("code", "") == "user-cancelled"
		_finish("Purchase cancelled." if cancelled else "The App Store said: %s" % error.get("message", "unknown error")))
	if not await GodotIapPlugin.init_connection():
		_finish("Can't reach the App Store.")
		return
	await _flow.recover_purchases()
	await _read_owned()
	var request := Types.ProductRequest.new()
	request.skus = [PRODUCT] as Array[String]
	request.type = Types.ProductQueryType.IN_APP
	for product: Variant in await GodotIapPlugin.fetch_products(request):
		price = product.display_price
	_finish("" if price else "The App Store doesn't know this product yet.")


func buy() -> void:
	_start()
	if pretend:
		await get_tree().create_timer(0.6).timeout
		unlocked = true
		_finish("")
		return
	# The answer arrives through the flow or purchase_error, not from this call.
	GodotIapPlugin.request_purchase({"requestPurchase": {"apple": {"sku": PRODUCT}}, "type": "in-app"})


func restore() -> void:
	_start()
	if not pretend:
		var result: Variant = await GodotIapPlugin.restore_purchases()
		if not result.success:
			_finish("Restore failed: %s" % result.error)
			return
		await _read_owned()
	_finish("" if unlocked else "Nothing to restore.")


## Asks StoreKit what this Apple account owns, which also catches refunds.
func _read_owned() -> void:
	var owned: Dictionary = await GodotIapPlugin.get_available_purchases_result()
	if owned.success:
		unlocked = owned.purchases.any(func(p: Variant) -> bool: return p.product_id == PRODUCT)


func _on_processed(purchase: Dictionary, status: PurchaseFlow.Status) -> void:
	if purchase.productId != PRODUCT:
		return
	match status.status:
		"entitled":
			unlocked = true
			_finish("")
		"store_pending":
			_finish("Waiting for approval.")
		"invalid":
			_finish("That purchase was refunded or is no longer valid.")
		_:
			_finish("The purchase could not be confirmed: %s" % status.error)


func _start() -> void:
	busy = true
	message = "Talking to the shop…"
	changed.emit()


func _finish(text: String) -> void:
	busy = false
	message = text
	changed.emit()
