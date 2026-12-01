extends GutTest

const UP := 0
const RIGHT := 1
const DOWN := 2
const LEFT := 3

var sim: Simulation


func before_each() -> void:
	sim = Simulation.from_level(Registry.levels[&"r1_01"], Registry.buildings)
	sim.tracker = GoalTracker.new({5: 100} as Dictionary[int, int])


func test_trash_accepts_and_destroys_from_all_four_sides() -> void:
	assert_true(sim.place(&"trash", Vector2i(-5, 0), UP))
	assert_true(sim.offer(Vector2i(-5, -1), DOWN, 1))
	assert_true(sim.offer(Vector2i(-4, 0), LEFT, 2))
	assert_true(sim.offer(Vector2i(-5, 1), UP, 3))
	assert_true(sim.offer(Vector2i(-6, 0), RIGHT, 4))
	assert_eq(sim.tracker.received.size(), 0)


func test_conveyor_keeps_flowing_into_trash_without_blocking() -> void:
	sim.ore[Vector2i(-6, 0)] = 5
	assert_true(sim.place(&"miner", Vector2i(-6, 0), RIGHT))
	assert_true(sim.place(&"conveyor", Vector2i(-5, 0), RIGHT))
	assert_true(sim.place(&"trash", Vector2i(-4, 0), UP))
	for _i in 60:
		sim.step()
	assert_eq(sim.tracker.received.get(5, 0), 0)
	var belt := sim.building_at(Vector2i(-5, 0))
	assert_true(belt.timer < belt.duration_ticks(), "belt is not stalled against trash")
