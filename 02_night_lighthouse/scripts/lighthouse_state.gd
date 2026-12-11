class_name LighthouseState
extends RefCounted

const MAX_DIST := 100.0
const LIGHTHOUSE_DIST := 92.0
const FUEL_MAX := 100.0
const FUEL_DRAIN_PER_SEC := 4.5
const MATCH_REFILL := 40.0
const MOVE_SPEED := 22.0

var player_dist: float = 8.0
var facing: int = 1
var is_moving: bool = false
var fuel: float = 75.0
var matches: int = 2
var checkpoint_dist: float = 8.0
var beacon_lit: bool = false
var blackout_count: int = 0
var active_message: String = ""

var match_pickups: Array = []
var notes: Array = []

func _init() -> void:
	reset()

func reset() -> void:
	player_dist = 8.0
	facing = 1
	is_moving = false
	fuel = 75.0
	matches = 2
	checkpoint_dist = 8.0
	beacon_lit = false
	blackout_count = 0
	active_message = "Keeper's Note: Climb the cliff and light the beacon before the dark takes you."
	match_pickups = [
		{"dist": 24.0, "taken": false},
		{"dist": 56.0, "taken": false},
		{"dist": 80.0, "taken": false},
	]
	notes = [
		{"dist": 18.0, "read": false, "text": "Note 1: If the lantern fades, press [F] to strike a match."},
		{"dist": 50.0, "read": false, "text": "Note 2: Ships out in the dark sea are waiting for the beacon."},
		{"dist": 76.0, "read": false, "text": "Note 3: The lighthouse door is just ahead. Press [E] to light it."},
	]

func step(move_dir: float, delta: float) -> Dictionary:
	var events := {"picked_match": false, "blackout": false}
	if beacon_lit:
		is_moving = false
		return events

	if absf(move_dir) > 0.01:
		is_moving = true
		facing = 1 if move_dir > 0.0 else -1
		player_dist = clampf(player_dist + move_dir * MOVE_SPEED * delta, 4.0, MAX_DIST)
	else:
		is_moving = false

	var drain := FUEL_DRAIN_PER_SEC * (1.2 if is_moving else 0.6)
	fuel = maxf(0.0, fuel - drain * delta)

	# Auto-collect matches on path
	for m in match_pickups:
		if not m["taken"] and absf(player_dist - m["dist"]) <= 4.5:
			m["taken"] = true
			matches += 1
			checkpoint_dist = maxf(checkpoint_dist, m["dist"])
			active_message = "Picked up a match! (%d left)" % matches
			events["picked_match"] = true

	if fuel <= 0.0:
		blackout_count += 1
		player_dist = checkpoint_dist
		fuel = 60.0
		active_message = "The lantern went out... Returned to the last safe step."
		events["blackout"] = true

	return events

func use_match() -> bool:
	if beacon_lit or matches <= 0:
		return false
	matches -= 1
	fuel = minf(FUEL_MAX, fuel + MATCH_REFILL)
	active_message = "Struck a match! Lantern glow restored."
	return true

func interact() -> String:
	if beacon_lit:
		return "already_lit"

	if player_dist >= LIGHTHOUSE_DIST:
		beacon_lit = true
		fuel = FUEL_MAX
		active_message = "The beacon is lit! The night sea shines again. [R] to replay."
		return "beacon_lit"

	for n in notes:
		if absf(player_dist - n["dist"]) <= 6.5:
			n["read"] = true
			checkpoint_dist = maxf(checkpoint_dist, n["dist"])
			active_message = n["text"]
			return "note"

	return "none"
