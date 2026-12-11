extends Node

## Handles credits, unlocks, chair customization, upgrades, career progression, and best lap/race times.

signal profile_updated

const MAX_UPGRADE_LEVEL := 5


func get_credits() -> int:
	return int(SaveManager.get_data().get("credits", 0))


func add_credits(amount: int) -> void:
	var data := SaveManager.get_data()
	data["credits"] = maxi(0, int(data.get("credits", 0)) + amount)
	SaveManager.save_data()
	profile_updated.emit()


func spend_credits(amount: int) -> bool:
	var current := get_credits()
	if current < amount:
		return false
	var data := SaveManager.get_data()
	data["credits"] = current - amount
	SaveManager.save_data()
	profile_updated.emit()
	return true


func get_selected_chair() -> String:
	return str(SaveManager.get_data().get("selected_chair", "intern_chair"))


func select_chair(chair_id: String) -> bool:
	if not is_chair_unlocked(chair_id):
		return false
	SaveManager.get_data()["selected_chair"] = chair_id
	SaveManager.save_data()
	profile_updated.emit()
	return true


func is_chair_unlocked(chair_id: String) -> bool:
	var unlocked: Array = SaveManager.get_data().get("unlocked_chairs", ["intern_chair"])
	return unlocked.has(chair_id)


func unlock_chair(chair_id: String) -> bool:
	if is_chair_unlocked(chair_id):
		return true
	var info := ChairCatalog.get_chair(chair_id)
	var cost := int(info.get("cost", 0))
	if not spend_credits(cost):
		return false
	var unlocked: Array = SaveManager.get_data().get("unlocked_chairs", ["intern_chair"])
	unlocked.append(chair_id)
	SaveManager.get_data()["selected_chair"] = chair_id
	SaveManager.save_data()
	profile_updated.emit()
	return true


func get_chair_config(chair_id: String) -> Dictionary:
	var configs: Dictionary = SaveManager.get_data().get("chair_configs", {})
	if not configs.has(chair_id):
		configs[chair_id] = {
			"paint": "slate",
			"wheel": "standard_nylon",
			"upgrades": {"engine": 0, "handling": 0, "boost": 0},
		}
	return configs[chair_id]


func get_active_chair_stats() -> Dictionary:
	var cid := get_selected_chair()
	var cfg := get_chair_config(cid)
	return ChairCatalog.compute_effective_stats(
		cid,
		cfg.get("upgrades", {}),
		str(cfg.get("wheel", "standard_nylon"))
	)


func get_upgrade_cost(current_level: int) -> int:
	return 250 + current_level * 225


func upgrade_chair_stat(chair_id: String, stat_key: String) -> bool:
	if not is_chair_unlocked(chair_id):
		return false
	var cfg := get_chair_config(chair_id)
	var upgrades: Dictionary = cfg.get("upgrades", {"engine": 0, "handling": 0, "boost": 0})
	var cur := int(upgrades.get(stat_key, 0))
	if cur >= MAX_UPGRADE_LEVEL:
		return false
	var cost := get_upgrade_cost(cur)
	if not spend_credits(cost):
		return false
	upgrades[stat_key] = cur + 1
	cfg["upgrades"] = upgrades
	SaveManager.save_data()
	profile_updated.emit()
	return true


func set_chair_paint(chair_id: String, paint_id: String) -> void:
	var cfg := get_chair_config(chair_id)
	cfg["paint"] = paint_id
	SaveManager.save_data()
	profile_updated.emit()


func is_wheel_unlocked(wheel_id: String) -> bool:
	var unlocked: Array = SaveManager.get_data().get("unlocked_wheels", ["standard_nylon"])
	return unlocked.has(wheel_id)


func purchase_or_equip_wheel(chair_id: String, wheel_id: String) -> bool:
	if not is_wheel_unlocked(wheel_id):
		var w := ChairCatalog.get_wheel(wheel_id)
		var cost := int(w.get("cost", 0))
		if not spend_credits(cost):
			return false
		var unlocked: Array = SaveManager.get_data().get("unlocked_wheels", ["standard_nylon"])
		unlocked.append(wheel_id)
	var cfg := get_chair_config(chair_id)
	cfg["wheel"] = wheel_id
	SaveManager.save_data()
	profile_updated.emit()
	return true


func get_career_stage() -> int:
	return int(SaveManager.get_data().get("career_stage", 0))


func record_race_result(track_id: String, position: int, race_time: float, best_lap: float, is_career: bool) -> int:
	var track := TrackCatalog.get_track(track_id)
	var reward := 120
	if position == 1:
		reward = int(track.get("reward_first", 900))
	elif position == 2:
		reward = int(track.get("reward_second", 500))
	elif position == 3:
		reward = int(track.get("reward_third", 300))

	if not is_career:
		reward = int(round(reward * 0.7))

	var data := SaveManager.get_data()
	data["credits"] = int(data.get("credits", 0)) + reward

	var best_times: Dictionary = data.get("best_times", {})
	var prev_best := float(best_times.get(track_id, -1.0))
	if race_time > 0.0 and (prev_best < 0.0 or race_time < prev_best):
		best_times[track_id] = race_time
		data["best_times"] = best_times

	if best_lap > 0.0:
		var lap_key := track_id + "_lap"
		var prev_lap := float(best_times.get(lap_key, -1.0))
		if prev_lap < 0.0 or best_lap < prev_lap:
			best_times[lap_key] = best_lap
			data["best_times"] = best_times

	if is_career and position == 1:
		var stage := int(track.get("stage_index", 0))
		if int(data.get("career_stage", 0)) <= stage:
			data["career_stage"] = mini(stage + 1, TrackCatalog.TRACK_ORDER.size())
		if stage >= TrackCatalog.TRACK_ORDER.size() - 1:
			data["career_completed"] = true

	SaveManager.save_data()
	profile_updated.emit()
	return reward


func get_best_time(track_id: String) -> float:
	var best_times: Dictionary = SaveManager.get_data().get("best_times", {})
	return float(best_times.get(track_id, -1.0))
