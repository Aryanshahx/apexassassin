extends SceneTree

const Choice := preload("res://scripts/game/ten_character_selection.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		if failures < 12: printerr("FAIL: ", message)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var sandbox := OS.get_environment("APEX_REDSCARF_TEST_ROOT").simplify_path()
	if sandbox in ["", "/"] or not OS.get_user_data_dir().simplify_path().begins_with(sandbox + "/"):
		quit(1)
		return
	var gs = root.get_node("GameState")
	var layouts := {}
	var source := hash(gs.level_data(100))
	for number in range(101, 2001):
		var map: Dictionary = gs.level_data(number)
		check(map.id == number and map.reward_cash == gs.completion_cash(number), "identity and reward %d" % number)
		var bounds := Rect2(0, 0, map.width, map.height)
		check(bounds.has_point(Vector2(map.spawn[0], map.spawn[1])), "spawn %d" % number)
		for g in map.guards:
			check(bounds.has_point(Vector2(g.x, g.y)), "guard %d" % number)
		var shape := hash([map.walls, map.crates, map.spawn])
		check(not layouts.has(shape), "repeated layout %d and %d" % [number, layouts.get(shape, 0)])
		layouts[shape] = number
		if number % 100 == 0: check(map == gs.level_data(number), "deterministic retry")
	check(source == hash(gs.level_data(100)), "template unchanged")
	check(not Choice.free_roster and Choice.ACTIVE_STANDARDS.size() == 20 and Choice.gallery_superiors().size() == 22, "full priced roster")
	gs.sound_enabled = false
	gs.haptics_enabled = false
	gs.current_level = 100
	gs.unlocked_level = 100
	check(gs.complete_level(1, false, 1) and gs.unlocked_level == 101, "100 unlocks 101")
	gs.current_level = 100
	gs.unlocked_level = 100
	check(gs.save_game(), "simulate an old completed campaign")
	gs.load_game()
	check(gs.current_level == 101 and gs.unlocked_level == 101, "legacy finish advances without a replay")
	gs.cash = 500000
	gs.gems = 50000
	for number in [101, 501, 1001, 1901, 2000]:
		gs.current_level = number
		gs.unlocked_level = number
		var tier: int = (number - 1) / 100
		check(gs.peak_refill_price("grenade") == 100 + tier * 10, "refill price")
		check(gs.peak_upgrade_price("grenade","capacity") == 1200 + tier * 120, "upgrade price")
		check(gs.streak_milestones()[0].amount == 100 + tier * 20, "streak price")
		check(gs.wheel_prize(0).amount == 50 + tier * 10, "spin reward")
	gs.pending_bonus_level = 0
	var funds: int = gs.cash
	check(gs.buy_peak_skill("grenade") and gs.cash == funds - 290, "final chapter refill")
	check(gs.buy_peak_upgrade("grenade", "capacity") and gs.cash == funds - 3770, "final chapter upgrade")
	var cash: int = gs.cash
	var price: int = gs.character_price("nitro",false)
	check(not gs.buy_standard("nitro",price-1) and gs.buy_standard("nitro",price) and gs.cash == cash-price, "standard price validation")
	check(gs.buy_superior("hex", gs.character_price("hex",true)), "new superior")
	check(gs.buy_weapon("knife","cash",gs.weapon_price("knife").amount), "weapon purchase")
	check(Choice.save_selection("hex","knife"), "equip owned new superior")
	var wheel: Dictionary = gs.claim_wheel(0)
	check(wheel.amount == 240, "final chapter wheel")
	gs.streak_pending.cash = 1
	gs.streak_node_pending["3"] = 1
	check(gs.claim_streak_node(3).amount == 480, "final chapter streak")
	check(gs.complete_level(1,false,1) and gs.unlocked_level == 2000, "campaign cap")
	gs.load_game()
	check(gs.unlocked_level == 2000 and gs.today_wheel_result().amount == 240 and gs.is_standard_unlocked("nitro") and Choice.read_selection().look == "hex", "save and reload")
	print("CAMPAIGN: ", layouts.size(), " extended layouts, ", failures, " failures")
	quit(1 if failures else 0)
