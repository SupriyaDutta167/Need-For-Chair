extends Node

## Catalog of race tracks, career championship stages, and AI department rivals.

const TRACK_ORDER := [
	"corporate_office",
	"underground_parking",
	"office_rooftop",
	"corporate_cafeteria",
	"executive_floor",
]

var tracks := {
	"corporate_office": {
		"id": "corporate_office",
		"name": "CORPORATE OFFICE",
		"department": "Operations & Cubicle Grid",
		"stage_index": 0,
		"boss_name": "Derek Vance (Ops Lead)",
		"boss_chair": "developer_chair",
		"laps": 2,
		"milestone_1_laps": 1,
		"reward_first": 900,
		"reward_second": 500,
		"reward_third": 300,
		"scene_path": "res://scenes/environments/CorporateOffice.tscn",
		"description": "High-speed corridors, cubicle chicanes, copy-room jump, and the grand conference hairpin.",
		"accent_color": Color(0.95, 0.58, 0.14),
		"implemented": true,
	},
	"underground_parking": {
		"id": "underground_parking",
		"name": "UNDERGROUND PARKING",
		"department": "Logistics & Fleet B2",
		"stage_index": 1,
		"boss_name": "Elena Sato (Logistics Chief)",
		"boss_chair": "developer_chair",
		"laps": 2,
		"milestone_1_laps": 1,
		"reward_first": 1300,
		"reward_second": 750,
		"reward_third": 450,
		"scene_path": "res://scenes/environments/UndergroundParking.tscn",
		"description": "Concrete pillars, split-level spiral ramps, slick painted lanes, and hairpin turns.",
		"accent_color": Color(0.18, 0.78, 0.96),
		"implemented": true,
	},
	"office_rooftop": {
		"id": "office_rooftop",
		"name": "OFFICE ROOFTOP",
		"department": "Skylight Helipad Deck",
		"stage_index": 2,
		"boss_name": "Marcus Cole (R&D Director)",
		"boss_chair": "manager_chair",
		"laps": 2,
		"milestone_1_laps": 1,
		"reward_first": 1800,
		"reward_second": 1000,
		"reward_third": 600,
		"scene_path": "res://scenes/environments/OfficeRooftop.tscn",
		"description": "High-altitude skybridge jumps, glass pavilions, and city skyline views.",
		"accent_color": Color(0.32, 0.88, 0.54),
		"implemented": true,
	},
	"corporate_cafeteria": {
		"id": "corporate_cafeteria",
		"name": "CORPORATE CAFETERIA",
		"department": "Atrium Bistro & Kitchen",
		"stage_index": 3,
		"boss_name": "Priya Nair (VP People)",
		"boss_chair": "manager_chair",
		"laps": 2,
		"milestone_1_laps": 1,
		"reward_first": 2400,
		"reward_second": 1400,
		"reward_third": 850,
		"scene_path": "res://scenes/environments/CorporateCafeteria.tscn",
		"description": "Tight dining-table slaloms, espresso-bar boost lanes, and kitchen tile drifts.",
		"accent_color": Color(0.92, 0.34, 0.36),
		"implemented": true,
	},
	"executive_floor": {
		"id": "executive_floor",
		"name": "EXECUTIVE FLOOR",
		"department": "42nd Floor — The C-Suite",
		"stage_index": 4,
		"boss_name": "Victor Sterling (CEO)",
		"boss_chair": "ceo_throne",
		"laps": 3,
		"milestone_1_laps": 1,
		"reward_first": 4500,
		"reward_second": 2400,
		"reward_third": 1200,
		"scene_path": "res://scenes/environments/ExecutiveFloor.tscn",
		"description": "Marble halls, boardroom sweepers, and the ultimate championship showdown against the CEO.",
		"accent_color": Color(1.0, 0.80, 0.20),
		"implemented": true,
	},
}


func get_track(track_id: String) -> Dictionary:
	if tracks.has(track_id):
		return tracks[track_id]
	return tracks["corporate_office"]


func get_implemented_tracks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for tid in TRACK_ORDER:
		var t: Dictionary = tracks[tid]
		if bool(t.get("implemented", false)):
			result.append(t)
	return result
