extends Node
## The full game, sold in the Play edition (Edition.sells_full_game) as one in-app purchase: a
## non-consumable Google Play product, PRODUCT_ID (autoload "Store"). Owning it opens everything the
## free part locks (Edition.is_limited); UnlockOffer shows what that is and sells it.
##
## Google Play is reached through the GodotGooglePlayBilling plugin (addons/GodotGooglePlayBilling: its
## export plugin adds its Android library to the Gradle build; this talks to its singleton directly). At
## start the purchases are asked for, so a purchase comes back by itself on a new phone or after a
## reinstall; Restore asks again. A purchase is acknowledged as soon as it arrives (Google Play refunds
## one left unacknowledged for three days). Ownership is kept in Edition.CACHE_PATH, so the game stays
## open offline; a refunded purchase locks it again the next time Google Play answers.
##
## Without Google Play (a computer run with "-- --edition=play") buying pretends to succeed, for this
## run only, to try the unlocked game.

## Owning the full game changed (bought, restored, or a refund noticed).
signal owned_changed
## The price is known (Google Play's, in the player's currency).
signal price_known
## A line for the player about the purchase, translated ("" clears it).
signal message(text: String)

const PRODUCT_ID := "full_game"
const PRICE_FALLBACK := "€1.99"  ## shown until Google Play gives the player's own price
const PLUGIN := "GodotGooglePlayBilling"
# The plugin's codes (BillingClient.BillingResponseCode and PurchaseState in its BillingClient.gd).
const RESPONSE_OK := 0
const RESPONSE_CANCELED := 1
const RESPONSE_ALREADY_OWNED := 7
const PURCHASED := 1
const PENDING := 2

var price := ""  ## Google Play's price, once known
var _billing: Object  ## the plugin's singleton (null without Google Play)
var _product_known := false
var _buy_waiting := false  ## a purchase asked for before Google Play was ready
var _restoring := false  ## Restore pressed: say what was found


func _ready() -> void:
	if not Edition.sells_full_game():
		return
	if Engine.has_singleton(PLUGIN):
		_billing = Engine.get_singleton(PLUGIN)
		_billing.initPlugin()
		_billing.connect("connected", _on_connected)
		_billing.connect("connect_error", _on_connect_error)
		_billing.connect("query_product_details_response", _on_product_details)
		_billing.connect("query_purchases_response", _on_purchases)
		_billing.connect("on_purchase_updated", _on_purchase_updated)
		_billing.connect("acknowledge_purchase_response", _on_acknowledged)
		_billing.startConnection()


## The price to show: Google Play's, or PRICE_FALLBACK until it is known.
func price_text() -> String:
	return price if price != "" else PRICE_FALLBACK


## Starts buying the full game (Google Play's own purchase screen opens).
func buy() -> void:
	if Edition.full_game_owned():
		return
	if _billing == null:
		if OS.has_feature("android"):
			message.emit(tr("Google Play is not available on this device."))
		else:  # a computer: pretend, for this run
			_set_owned(true, false)
		return
	if not _billing.isReady() or not _product_known:
		_buy_waiting = true
		message.emit(tr("Connecting to Google Play…"))
		if _billing.isReady():
			_ask_product()
		else:
			_billing.startConnection()
		return
	_buy_waiting = false
	var r: Dictionary = _billing.purchase(PRODUCT_ID, "", "", false)
	if int(r.get("response_code", -1)) != RESPONSE_OK:
		push_warning("Store: purchase not started: %s" % r)
		message.emit(tr("The purchase could not be made. Please try again later."))


## Asks Google Play again for the player's purchases (a purchase made on another device, say).
func restore() -> void:
	_restoring = true
	if _billing == null:
		_restoring = false
		message.emit(tr("Google Play is not available on this device.") if OS.has_feature("android")
			else tr("No purchase of the full game was found."))
		return
	message.emit(tr("Connecting to Google Play…"))
	if _billing.isReady():
		_billing.queryPurchases("inapp", false)
	else:
		_billing.startConnection()


func _ask_product() -> void:
	_billing.queryProductDetails(PackedStringArray([PRODUCT_ID]), "inapp")


func _on_connected() -> void:
	_ask_product()
	_billing.queryPurchases("inapp", false)


func _on_connect_error(code: int, debug_message: String) -> void:
	push_warning("Store: no connection to Google Play (%d): %s" % [code, debug_message])
	if _buy_waiting or _restoring:
		_buy_waiting = false
		_restoring = false
		message.emit(tr("Google Play cannot be reached. Please try again later."))


func _on_product_details(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != RESPONSE_OK:
		push_warning("Store: product details: %s" % r.get("debug_message", ""))
		if _buy_waiting:
			_buy_waiting = false
			message.emit(tr("The purchase could not be made. Please try again later."))
		return
	for d: Dictionary in r.get("product_details", []):
		if d.get("product_id", "") != PRODUCT_ID:
			continue
		_product_known = true
		var offers = d.get("one_time_purchase_offer_details_list", [])
		if offers is Array and not offers.is_empty() and str((offers[0] as Dictionary).get("formatted_price", "")) != "":
			price = offers[0]["formatted_price"]
			price_known.emit()
	if _buy_waiting:
		if _product_known:
			buy()
		else:
			_buy_waiting = false
			message.emit(tr("The purchase could not be made. Please try again later."))


## The player's purchases, at start or on Restore: owning the full game follows them (a refund locks it).
func _on_purchases(r: Dictionary) -> void:
	var restoring := _restoring
	_restoring = false
	if int(r.get("response_code", -1)) != RESPONSE_OK:
		push_warning("Store: purchases: %s" % r.get("debug_message", ""))
		if restoring:
			message.emit(tr("Google Play cannot be reached. Please try again later."))
		return
	var found := false
	for p: Dictionary in r.get("purchases", []):
		found = _take(p) or found
	if not found:
		_set_owned(false)
	if restoring:
		message.emit(tr("The full game is yours. Thank you!") if found else tr("No purchase of the full game was found."))


func _on_purchase_updated(r: Dictionary) -> void:
	match int(r.get("response_code", -1)):
		RESPONSE_OK:
			for p: Dictionary in r.get("purchases", []):
				if _take(p):
					message.emit(tr("The full game is yours. Thank you!"))
		RESPONSE_CANCELED:
			message.emit("")
		RESPONSE_ALREADY_OWNED:
			_billing.queryPurchases("inapp", false)
		_:
			push_warning("Store: purchase failed: %s" % r.get("debug_message", ""))
			message.emit(tr("The purchase could not be made. Please try again later."))


## A purchase from Google Play: the full game is owned once it is paid (acknowledged then, if it is
## not yet). Returns whether it is the full game, paid.
func _take(p: Dictionary) -> bool:
	if not PRODUCT_ID in Array(p.get("product_ids", [])):
		return false
	match int(p.get("purchase_state", 0)):
		PURCHASED:
			if not p.get("is_acknowledged", false):
				_billing.acknowledgePurchase(p.get("purchase_token", ""))
			_set_owned(true)
			return true
		PENDING:
			message.emit(tr("Your payment is pending. The game unlocks once it is complete."))
	return false


func _on_acknowledged(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != RESPONSE_OK:  # (asked again at the next start, with the purchases)
		push_warning("Store: acknowledging failed: %s" % r.get("debug_message", ""))


func _set_owned(on: bool, keep: bool = true) -> void:
	if keep:
		var cfg := ConfigFile.new()
		cfg.set_value("full_game", "owned", on)
		cfg.save(Edition.CACHE_PATH)
	if Edition.full_game_owned() == on:
		return
	Edition.set_full_game_owned(on)
	if not on:  # a refund: the player's pantheon may be one that is locked again
		GameSettings.keep_to_edition()
	owned_changed.emit()
