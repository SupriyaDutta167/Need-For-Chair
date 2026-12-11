extends Node

## Catalog of all chair tiers, performance upgrades, wheel types, and paint finishes.
## Shared across Garage, Progression, Player, and AI racer spawning.

const CHAIR_ORDER := [
	"intern_chair",
	"developer_chair",
	"manager_chair",
	"ceo_throne",
]

var chairs := {
	"intern_chair": {
		"id": "intern_chair",
		"display_name": "INTERN CHAIR",
		"subtitle": "Entry-Level Mesh Task Chair",
		"description": "Squeaky plastic base, worn casters, zero lumbar support. Proves skill beats budget.",
		"tier": 1,
		"cost": 0,
		"unlock_stage": 0,
		"max_speed": 26.5,
		"acceleration": 19.0,
		"handling": 1.0,
		"drift_factor": 0.92,
		"boost_capacity": 85.0,
		"boost_power": 9.5,
		"backrest_height": 0.52,
		"seat_width": 0.48,
		"cushion_thickness": 0.08,
		"armrest_style": "basic",
		"default_color": Color(0.18, 0.22, 0.28),
		"accent_color": Color(0.95, 0.55, 0.12),
	},
	"developer_chair": {
		"id": "developer_chair",
		"display_name": "DEVELOPER CHAIR",
		"subtitle": "Ergonomic Midnight Mesh Pro",
		"description": "High-back racing bolsters, reinforced nylon star base, and tuned dual-bearing casters.",
		"tier": 2,
		"cost": 1200,
		"unlock_stage": 1,
		"max_speed": 30.0,
		"acceleration": 22.5,
		"handling": 1.12,
		"drift_factor": 1.05,
		"boost_capacity": 100.0,
		"boost_power": 11.0,
		"backrest_height": 0.70,
		"seat_width": 0.52,
		"cushion_thickness": 0.10,
		"armrest_style": "sport",
		"default_color": Color(0.08, 0.42, 0.85),
		"accent_color": Color(0.15, 0.92, 0.88),
	},
	"manager_chair": {
		"id": "manager_chair",
		"display_name": "MANAGER CHAIR",
		"subtitle": "Executive Leather Cruiser",
		"description": "Plush stitched leather, brushed aluminum base, and twin compressed-air nitro canisters.",
		"tier": 3,
		"cost": 2800,
		"unlock_stage": 2,
		"max_speed": 33.5,
		"acceleration": 25.5,
		"handling": 1.18,
		"drift_factor": 1.12,
		"boost_capacity": 115.0,
		"boost_power": 12.5,
		"backrest_height": 0.78,
		"seat_width": 0.56,
		"cushion_thickness": 0.12,
		"armrest_style": "padded",
		"default_color": Color(0.55, 0.10, 0.14),
		"accent_color": Color(0.92, 0.78, 0.32),
	},
	"ceo_throne": {
		"id": "ceo_throne",
		"display_name": "CEO THRONE",
		"subtitle": "Apex Boardroom Carbon Edition",
		"description": "Forged carbon shell, gold-anodized titanium base, precision urethane speed wheels.",
		"tier": 4,
		"cost": 5500,
		"unlock_stage": 4,
		"max_speed": 37.0,
		"acceleration": 29.0,
		"handling": 1.28,
		"drift_factor": 1.22,
		"boost_capacity": 135.0,
		"boost_power": 14.5,
		"backrest_height": 0.88,
		"seat_width": 0.60,
		"cushion_thickness": 0.14,
		"armrest_style": "executive",
		"default_color": Color(0.10, 0.10, 0.12),
		"accent_color": Color(1.0, 0.78, 0.18),
	},
}

var wheel_types := {
	"standard_nylon": {
		"id": "standard_nylon",
		"name": "Standard Nylon Casters",
		"cost": 0,
		"grip_bonus": 0.0,
		"speed_bonus": 0.0,
		"drift_bonus": 0.0,
		"color": Color(0.14, 0.14, 0.16),
		"rim_color": Color(0.45, 0.48, 0.52),
	},
	"rollerblade_pu": {
		"id": "rollerblade_pu",
		"name": "Silent Urethane Blades",
		"cost": 600,
		"grip_bonus": 0.10,
		"speed_bonus": 1.2,
		"drift_bonus": 0.04,
		"color": Color(0.12, 0.75, 0.92),
		"rim_color": Color(0.85, 0.88, 0.92),
	},
	"drift_compound": {
		"id": "drift_compound",
		"name": "Hard-Compound Drift Casters",
		"cost": 1100,
		"grip_bonus": 0.04,
		"speed_bonus": 1.6,
		"drift_bonus": 0.18,
		"color": Color(0.95, 0.38, 0.10),
		"rim_color": Color(0.20, 0.22, 0.25),
	},
	"titanium_slicks": {
		"id": "titanium_slicks",
		"name": "Titanium Ceramic Bearings",
		"cost": 2000,
		"grip_bonus": 0.18,
		"speed_bonus": 2.6,
		"drift_bonus": 0.12,
		"color": Color(0.95, 0.78, 0.22),
		"rim_color": Color(0.92, 0.94, 0.98),
	},
}

var paint_palette := [
	{"id": "slate", "name": "Corporate Slate", "color": Color(0.18, 0.22, 0.28)},
	{"id": "cobalt", "name": "Dev Cobalt", "color": Color(0.08, 0.42, 0.85)},
	{"id": "crimson", "name": "Deadline Crimson", "color": Color(0.75, 0.12, 0.16)},
	{"id": "amber", "name": "Most Wanted Amber", "color": Color(0.92, 0.52, 0.08)},
	{"id": "emerald", "name": "Bonus Emerald", "color": Color(0.10, 0.56, 0.34)},
	{"id": "obsidian", "name": "Executive Obsidian", "color": Color(0.09, 0.09, 0.11)},
	{"id": "ivory", "name": "Boardroom Ivory", "color": Color(0.84, 0.82, 0.76)},
	{"id": "violet", "name": "Overtime Violet", "color": Color(0.46, 0.18, 0.72)},
]


func get_chair(chair_id: String) -> Dictionary:
	if chairs.has(chair_id):
		return chairs[chair_id]
	return chairs["intern_chair"]


func get_wheel(wheel_id: String) -> Dictionary:
	if wheel_types.has(wheel_id):
		return wheel_types[wheel_id]
	return wheel_types["standard_nylon"]


func get_paint_color(paint_id: String) -> Color:
	for entry in paint_palette:
		if entry["id"] == paint_id:
			return entry["color"]
	return Color(0.18, 0.22, 0.28)


func compute_effective_stats(chair_id: String, upgrades: Dictionary, wheel_id: String) -> Dictionary:
	var base: Dictionary = get_chair(chair_id)
	var wheel: Dictionary = get_wheel(wheel_id)

	var eng_lvl: int = clampi(int(upgrades.get("engine", 0)), 0, 5)
	var hand_lvl: int = clampi(int(upgrades.get("handling", 0)), 0, 5)
	var boost_lvl: int = clampi(int(upgrades.get("boost", 0)), 0, 5)

	return {
		"max_speed": float(base["max_speed"]) + eng_lvl * 1.35 + float(wheel["speed_bonus"]),
		"acceleration": float(base["acceleration"]) + eng_lvl * 1.15,
		"handling": float(base["handling"]) + hand_lvl * 0.06 + float(wheel["grip_bonus"]),
		"drift_factor": float(base["drift_factor"]) + hand_lvl * 0.04 + float(wheel["drift_bonus"]),
		"boost_capacity": float(base["boost_capacity"]) + boost_lvl * 12.0,
		"boost_power": float(base["boost_power"]) + boost_lvl * 0.85,
	}
