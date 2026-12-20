extends SceneTree
## Run from 02_night_lighthouse with Godot --headless --path . --script res://tests/playthrough.gd
## Tests use public controls at the game's 60 Hz, without modifying positions or resources.
const Voyage = preload("res://voyage.gd")
const DT := 1.0 / 60.0
var run := Voyage.new()
var failed := false
var counts := {}

func check(value: bool, label: String) -> bool:
	if not value and not failed:
		printerr("FAIL ", label, " leg=", run.stage + 1, " t=", run.t, " floor=", run.floor_id, " p=", run.p,
			" v=", run.v, " fuel=", run.fuel, " msg=", run.message)
		failed = true
	return value

func tick(axis := 0.0, held := false) -> void:
	run.tick(DT, axis, held)
	for event in run.events:
		counts[event[0]] = counts.get(event[0], 0) + 1
	run.events.clear()

func rest(frames: int) -> void:
	for i in frames:
		tick()

func recover_to(checkpoint: Vector2) -> void:
	var resets := run.resets
	for i in 220:
		tick(1.0)
		if run.recover > 0:
			break
	check(run.resets == resets + 1, "walking without jumping must fail")
	rest(42)
	check(run.p.distance_to(checkpoint) < 0.2 and run.waiting and run.fuel == 100, "respawn")

func actions() -> void:
	run.start()
	var initial := run.p
	rest(240)
	check(run.fuel == 100 and run.elapsed == 0, "waiting")
	recover_to(initial)
	run.match_light()
	check(run.sticks == 1, "do not waste a full match")
	run.jump()
	tick(0.0, true)
	check(run.v.y < 0 and run.fuel > 99 and run.air_jump, "ground jump")
	for i in 21:
		tick(0.0, true)
	# A second press near the crest spends 12, plus one frame of passive drain.
	var fuel := run.fuel
	run.jump()
	tick(0.0, true)
	check(run.v.y < -185 and is_equal_approx(fuel - run.fuel, 12.0 + DT*1.65) and not run.air_jump, "air jump")
	run.jump()
	tick(0.0, true)
	check(run.v.y > -205 and not run.air_jump, "third jump blocked")
	run.match_light()
	check(run.fuel == 100 and run.sticks == 0, "match refill")
	run.pause_toggle()
	var before := run.p
	rest(120)
	check(run.mode == "pause" and run.p == before, "pause")
	run.pause_toggle()
	rest(100)
	check(run.floor_id == 0 and run.air_jump, "land")
	rest(3900)
	check(run.resets == 2 and run.fuel == 100 and run.p == initial, "darkness recovery")
	run.build(2)
	initial = run.p
	# Start at the crest of the first jet in the storm.
	rest(128)
	recover_to(initial)
	check(run.message.contains("물기둥"), "jet recovery")
	print("Checked wait, walking only, fall, jump, double jump, third jump, match, pause, blackout, jet")

func walk_to(x: float) -> void:
	for i in 160:
		if run.p.x >= x - 5:
			break
		tick(1.0)
	rest(10)

# Each crossing is [landing platform, approximate x, use double jump, optional wait frames].
func cross(hop: Array) -> void:
	if failed: return
	if not check(run.floor_id >= 0, "start a crossing on land"): return
	var src: Dictionary = run.blocks[run.floor_id]
	var dst: Dictionary = run.blocks[hop[0]]
	if hop.size() > 3: rest(hop[3])
	if run.fuel < 37 and run.sticks > 0: run.match_light()
	for i in 150:
		if run.p.x >= minf(src.pos.x + src.w - 12.0, hop[1] - 9.0):
			break
		tick(1.0)
	check(run.floor_id >= 0, "takeoff")
	run.jump()
	for k in 120:
		if k == 23 and hop[2]:
			run.jump()
		tick(1.0 if run.p.x < hop[1] - 8.0 else 0.0, true)
		if run.recover > 0 or run.floor_id >= 0:
			break
	check(run.floor_id == hop[0] and run.recover <= 0, "landing %d (%s)" % [hop[0], dst.pos])

func lens(miss: bool) -> void:
	walk_to(run.tower.x)
	run.interact()
	if not check(run.mode == "focus", "approach tower"): return
	if miss:
		rest(16)
		var clock := run.elapsed
		run.interact()
		check(run.locks == 0 and is_equal_approx(run.elapsed, clock + 1.0), "miss")
	for i in 600:
		tick()
		if run.lock_cooldown <= 0 and absf(run.cursor() - run.target()) < 0.03:
			run.interact()
		if run.mode == "clear": break
	tick()
	check(run.mode == "clear" and run.locks == run.stage + 1, "focus completed")
	check(run.rescued_here == 3, "bird rescue")
	print("Cleared ", run.stage + 1, " birds=", run.rescued_here, " locks=", run.locks, " resets=", run.resets)

# Test both a mistake at each checkpoint and a clean run. The arrays describe
# the route before and after each fire. Wait times are part of the input trace.
func voyage(practice: bool) -> void:
	counts.clear()
	run.start()
	var legs := [
		[[[1, 265, 0], [8, 302, 1], [2, 418, 0], [3, 532, 0]],
		 [[9, 706, 1], [4, 760, 0], [5, 860, 0], [10, 935, 1], [6, 1010, 0], [7, 1186, 0]]],
		[[[10, 202, 1], [1, 267, 0], [2, 382, 0], [3, 495, 0], [11, 525, 1, 90], [4, 638, 0]],
		 [[5, 834, 0], [6, 979, 0], [12, 1036, 1], [7, 1139, 0], [8, 1254, 1], [9, 1388, 0]]],
		[[[1, 224, 0], [12, 271, 1], [2, 355, 0], [3, 483, 0], [13, 506, 1], [4, 606, 0, 70], [5, 737, 1]],
		 [[6, 928, 1], [7, 1060, 1], [14, 1141, 1], [8, 1199, 0], [9, 1324, 1, 83], [10, 1434, 1], [11, 1565, 1, 70]]]
	]
	for stage in 3:
		if stage > 0: run.build(stage)
		for hop in legs[stage][0]: cross(hop)
		if failed: break
		walk_to(run.camp.x + 55 if practice else run.camp.x)
		check(not run.camp_on and run.p.x <= run.camp.x + 28, "mandatory camp")
		run.interact()
		check(run.camp_on, "checkpoint activation")
		if practice:
			recover_to(run.camp + Vector2(12, 0))
		for hop in legs[stage][1]: cross(hop)
		if failed: break
		lens(practice)
		if failed: break
	if not failed:
		check(run.rescued == 9 and run.resets == (3 if practice else 0) and counts.get("win") == 1, "three-stage totals")
		check(counts.get("miss", 0) == (3 if practice else 0) and counts.get("gate") == 3 and counts.get("light") == 2, "win events")
		print("Event counts ", counts, " elapsed=", snappedf(run.elapsed, 0.01))

func _initialize() -> void:
	actions()
	if not failed: voyage(true)
	if not failed: voyage(false)
	if not failed: print("PASS: 3 lights, 9 birds, both practice and clean runs")
	quit(1 if failed else 0)
