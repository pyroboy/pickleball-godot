extends RefCounted
## In-app purchases: the code is in place but OFF (Stage 5 "Purchase code in place but off";
## docs/NORTH_STAR.md "How it earns"). Nothing in the game calls this file and no screen shows a
## price. A person turns it on: build the StoreKit plugin, sign the Paid Apps agreement, create the
## products in App Store Connect, fill PRODUCT_IDS and set PURCHASES_ON (hand-off in
## docs/swarm/packages/s5-platform.md).
## Static API:
##   is_open() -> bool                  PURCHASES_ON and a backend
##   status() -> String                 "open" | "store_closed" | "no_backend"
##   products() -> Array                [] while closed; else [{id, ...}] for ids in PRODUCT_IDS
##   buy(product_id) -> Dictionary      {"ok": false, "reason": "store_closed"} while closed;
##                                      "unknown_product" for ids not in PRODUCT_IDS
##   restore() -> Dictionary            same refusal while closed
##   owns(id) -> bool                   false (no entitlement is recorded yet)
##   backend() -> object with kind() -> "none" | "ios_plugin"
## Callers: const Store = preload("res://scripts/platform/store.gd")

const PURCHASES_ON := false
const PRODUCT_IDS := []
const PLUGIN_SINGLETONS := ["PixelStore"]

static var _override: RefCounted = null

static func backend() -> RefCounted:
	if _override != null: return _override
	for name: String in PLUGIN_SINGLETONS:
		if Engine.has_singleton(name):
			return PluginBackend.new(Engine.get_singleton(name))
	return NoneBackend.new()

## Tests: a fake plugin object, bound exactly as the iOS singleton would be.
static func use_backend_for_test(singleton: Object) -> void:
	_override = PluginBackend.new(singleton) if singleton != null else NoneBackend.new()

static func clear_test_backend() -> void:
	_override = null

static func is_open() -> bool:
	return status() == "open"

static func status() -> String:
	if not PURCHASES_ON: return "store_closed"
	if not backend().available(): return "no_backend"
	return "open"

static func products() -> Array:
	if not is_open(): return []
	var json := JSON.new()
	if json.parse(str(backend().products())) != OK or not (json.data is Array): return []
	var out: Array = []
	for p: Variant in json.data:
		if p is Dictionary and str(p.get("id", "")) in PRODUCT_IDS: out.append(p)
	return out

static func buy(product_id: String) -> Dictionary:
	var s := status()
	if s != "open": return {"ok": false, "reason": s}
	if product_id not in PRODUCT_IDS: return {"ok": false, "reason": "unknown_product"}
	var ok := bool(backend().buy(product_id))
	return {"ok": ok, "reason": "" if ok else "failed"}

static func restore() -> Dictionary:
	var s := status()
	if s != "open": return {"ok": false, "reason": s}
	var ok := bool(backend().restore())
	return {"ok": ok, "reason": "" if ok else "failed"}

static func owns(_id: String) -> bool:
	return false

class NoneBackend extends RefCounted:
	func kind() -> String: return "none"
	func available() -> bool: return false
	func products() -> String: return "[]"
	func buy(_id: String) -> bool: return false
	func restore() -> bool: return false

## The StoreKit plugin. The singleton is expected to answer products() -> String (a JSON array of
## {"id", "title", "display_price"} for the ids it was given), buy(id: String) -> bool (starts the
## purchase sheet; true = started) and restore() -> bool. A missing method counts as "not there".
class PluginBackend extends RefCounted:
	var plugin: Object
	func _init(singleton: Object) -> void:
		plugin = singleton
	func _has(method: String) -> bool:
		return plugin != null and plugin.has_method(method)
	func kind() -> String: return "ios_plugin"
	func available() -> bool:
		return _has("products") and _has("buy") and _has("restore")
	func products() -> String:
		return str(plugin.call("products")) if _has("products") else "[]"
	func buy(id: String) -> bool:
		return _has("buy") and bool(plugin.call("buy", id))
	func restore() -> bool:
		return _has("restore") and bool(plugin.call("restore"))
