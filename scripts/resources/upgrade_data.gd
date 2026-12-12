class_name UpgradeData
extends RefCounted
## Static registry describing every level-up draft choice.
## The actual effect is applied by Player.apply_upgrade(id).

var id: String
var title: String
var description: String
var accent: Color


func _init(p_id: String, p_title: String, p_description: String, p_accent: Color) -> void:
	id = p_id
	title = p_title
	description = p_description
	accent = p_accent


## Returns a fresh pool so the modal can shuffle/weight it per level-up.
static func get_pool() -> Array[UpgradeData]:
	var pool: Array[UpgradeData] = []
	pool.append(UpgradeData.new(
		"rapid_fire", "RAPID FIRE", "Attack speed +20%",
		Color("#4fb3ff")
	))
	pool.append(UpgradeData.new(
		"heavy_caliber", "HEAVY CALIBER", "Projectile damage +25%",
		Color("#ff7a59")
	))
	pool.append(UpgradeData.new(
		"multishot", "MULTISHOT", "+1 projectile per burst",
		Color("#ffd166")
	))
	pool.append(UpgradeData.new(
		"piercing_rounds", "PIERCING ROUNDS", "+1 enemy pierced",
		Color("#c792ff")
	))
	pool.append(UpgradeData.new(
		"magnet_field", "MAGNET FIELD", "Pickup radius +40%",
		Color("#4fe3c1")
	))
	pool.append(UpgradeData.new(
		"vitality", "VITALITY", "+25 Max HP and heal 25 HP",
		Color("#ff6b8a")
	))
	pool.append(UpgradeData.new(
		"swiftness", "SWIFTNESS", "Move speed +15%",
		Color("#8ef06b")
	))
	return pool
