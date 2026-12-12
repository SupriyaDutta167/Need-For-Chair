extends Node

## Modular Race Session boundary separating local offline races from future online multiplayer.
## Phase 1 creates LocalRaceSession participants (1 local player + N AI opponents).
## Phase 2 will plug a NetworkRaceSession (matchmaking, room codes, server-authoritative snapshots)
## into this same participant descriptor contract without modifying ChairController or RaceManager.

enum SessionMode {
	OFFLINE_LOCAL,
	# Future Phase 2:
	# ONLINE_PUBLIC_MATCHMAKING,
	# ONLINE_PRIVATE_ROOM,
}

class ParticipantSpec extends RefCounted:
	var participant_id: String = ""
	var display_name: String = "Racer"
	var is_local_player: bool = false
	var is_ai: bool = true
	var is_remote_network: bool = false
	var chair_id: String = "intern_chair"
	var paint_id: String = "slate"
	var wheel_id: String = "standard_nylon"
	var upgrades: Dictionary = {"engine": 0, "handling": 0, "boost": 0}
	var shirt_color: Color = Color(0.9, 0.9, 0.92)
	var tie_color: Color = Color(0.8, 0.15, 0.15)
	var appearance_id: String = "alex_mercer"
	var ai_style: String = "balanced" # aggressive, smooth, technical
	var grid_slot: int = 0


var active_session_mode: SessionMode = SessionMode.OFFLINE_LOCAL


func build_local_participants(race_mode: String, track_id: String, difficulty: String = "Normal") -> Array[ParticipantSpec]:
	var specs: Array[ParticipantSpec] = []
	var player_chair := ProgressionManager.get_selected_chair()
	var player_cfg := ProgressionManager.get_chair_config(player_chair)
	var player_data := SaveManager.get_data()

	var p := ParticipantSpec.new()
	p.participant_id = "local_player"
	p.display_name = str(player_data.get("player_name", "Alex Mercer"))
	p.is_local_player = true
	p.is_ai = false
	p.chair_id = player_chair
	p.paint_id = str(player_cfg.get("paint", "slate"))
	p.wheel_id = str(player_cfg.get("wheel", "standard_nylon"))
	p.upgrades = player_cfg.get("upgrades", {"engine": 0, "handling": 0, "boost": 0}).duplicate()
	p.shirt_color = Color(0.92, 0.94, 0.97)
	p.tie_color = Color(0.95, 0.45, 0.10)
	p.appearance_id = "alex_mercer"
	p.grid_slot = 3 if (race_mode == "CAREER" or race_mode == "QUICK_RACE") else 0
	specs.append(p)

	if race_mode == "TIME_TRIAL" or race_mode == "PRACTICE":
		return specs

	var track := TrackCatalog.get_track(track_id)
	var boss_chair := str(track.get("boss_chair", "developer_chair"))
	var boss_name := str(track.get("boss_name", "Derek Vance"))

	var ai_roster := [
		{
			"id": "ai_1",
			"name": boss_name,
			"chair": boss_chair,
			"paint": "amber",
			"shirt": Color(0.18, 0.22, 0.30),
			"tie": Color(0.95, 0.55, 0.10),
			"appearance": "ceo_sterling" if track_id == "executive_floor" else "derek_vance",
			"style": "aggressive",
			"slot": 0,
		},
		{
			"id": "ai_2",
			"name": "Maya Chen (QA Lead)",
			"chair": "developer_chair" if track_id != "corporate_office" else "intern_chair",
			"paint": "cobalt",
			"shirt": Color(0.82, 0.88, 0.96),
			"tie": Color(0.12, 0.68, 0.86),
			"appearance": "maya_chen",
			"style": "smooth",
			"slot": 1,
		},
		{
			"id": "ai_3",
			"name": "Liam Brooks (Finance)",
			"chair": "intern_chair",
			"paint": "emerald",
			"shirt": Color(0.88, 0.90, 0.85),
			"tie": Color(0.12, 0.56, 0.32),
			"appearance": "liam_brooks",
			"style": "technical",
			"slot": 2,
		},
	]

	var diff_lvl := 0
	if difficulty == "Hard":
		diff_lvl = 2
	elif difficulty == "Normal":
		diff_lvl = 1

	for entry in ai_roster:
		var ai := ParticipantSpec.new()
		ai.participant_id = str(entry["id"])
		ai.display_name = str(entry["name"])
		ai.is_local_player = false
		ai.is_ai = true
		ai.chair_id = str(entry["chair"])
		ai.paint_id = str(entry["paint"])
		ai.wheel_id = "rollerblade_pu" if diff_lvl >= 1 else "standard_nylon"
		ai.upgrades = {"engine": diff_lvl, "handling": diff_lvl, "boost": diff_lvl}
		ai.shirt_color = entry["shirt"]
		ai.tie_color = entry["tie"]
		ai.appearance_id = str(entry.get("appearance", "alex_mercer"))
		ai.ai_style = str(entry["style"])
		ai.grid_slot = int(entry["slot"])
		specs.append(ai)

	return specs
