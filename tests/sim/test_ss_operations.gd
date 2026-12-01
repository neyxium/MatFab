extends GutTest

# High-school operations: power, square root, factorial, gcd, lcm, modulo and division with remainder.

const UP := 0
const RIGHT := 1
const DOWN := 2

var sim: Simulation
var operations: Operations


# One miner on (-8, -2) feeds a one-input block above it; a conveyor line runs from the block to the mothership's top edge.
func build_line(block_id: StringName) -> void:
	sim.place(&"miner", Vector2i(-8, -2), UP)
	assert_true(sim.place(block_id, Vector2i(-8, -3), UP))
	build_conveyors_and_run()


# Two miners on (-8, -2) and (-7, -2) feed a two-input block above them; the left miner is the first input.
func build_two_input_line(block_id: StringName) -> void:
	sim.place(&"miner", Vector2i(-8, -2), UP)
	sim.place(&"miner", Vector2i(-7, -2), UP)
	assert_true(sim.place(block_id, Vector2i(-8, -3), UP))
	build_conveyors_and_run()


func build_conveyors_and_run() -> void:
	for x in range(-8, 0):
		sim.place(&"conveyor", Vector2i(x, -4), RIGHT)
	for y in range(-4, 0):
		sim.place(&"conveyor", Vector2i(0, y), DOWN)
	for i in 150:
		sim.step()


# Goals large enough that the tracker never completes and keeps recording everything it receives.
func before_each() -> void:
	sim = Simulation.from_level(Registry.levels[&"r1_01"], Registry.buildings)
	sim.tracker = GoalTracker.new({3: 1000, 4: 1000, 8: 1000} as Dictionary[int, int])
	operations = Operations.new()


func test_upper_bound_is_four_digits() -> void:
	assert_eq(Operations.MAX_VALUE, 9999)


func test_power() -> void:
	assert_eq(operations.power(2, 3), 8)
	assert_eq(operations.power(5, 1), 5)
	assert_eq(operations.power(1, 50), 1)
	assert_eq(operations.power(3, 8), 6561)
	assert_eq(operations.power(9999, 1), 9999)
	assert_null(operations.power(10, 4))
	assert_null(operations.power(10, 5))
	assert_null(operations.power(2, 63))


func test_square_root() -> void:
	assert_eq(operations.square_root(16), 4)
	assert_eq(operations.square_root(1), 1)
	assert_eq(operations.square_root(9801), 99)
	assert_null(operations.square_root(15))
	assert_null(operations.square_root(2))
	assert_null(operations.square_root(9999))


func test_factorial() -> void:
	assert_eq(operations.factorial(5), 120)
	assert_eq(operations.factorial(1), 1)
	assert_eq(operations.factorial(7), 5040)
	assert_null(operations.factorial(8))
	assert_null(operations.factorial(100))


func test_gcd() -> void:
	assert_eq(operations.gcd(12, 18), 6)
	assert_eq(operations.gcd(18, 12), 6)
	assert_eq(operations.gcd(7, 13), 1)
	assert_eq(operations.gcd(9, 9), 9)
	assert_eq(operations.gcd(1, 9999), 1)


func test_lcm() -> void:
	assert_eq(operations.lcm(4, 6), 12)
	assert_eq(operations.lcm(1, 9999), 9999)
	assert_eq(operations.lcm(5, 5), 5)
	assert_eq(operations.lcm(3, 7), 21)
	assert_null(operations.lcm(100, 101))


func test_no_operation_returns_zero_or_negative() -> void:
	for a in range(1, 13):
		for b in range(1, 13):
			for result in [operations.power(a, b), operations.gcd(a, b), operations.lcm(a, b)]:
				assert_true(result == null or (result >= 1 and result <= Operations.MAX_VALUE))
		for result in [operations.square_root(a), operations.factorial(a)]:
			assert_true(result == null or (result >= 1 and result <= Operations.MAX_VALUE))


func test_new_blocks_are_registered_as_processors() -> void:
	var inputs := {&"power": 2, &"square_root": 1, &"factorial": 1, &"gcd": 2, &"lcm": 2}
	for id in inputs:
		assert_true(Registry.buildings.has(id), "missing block %s" % id)
		var def: BuildingDef = Registry.buildings[id]
		assert_eq(def.behavior, BuildingDef.Behavior.PROCESSOR)
		assert_eq(def.inputs.size(), inputs[id])
		assert_eq(def.operation, id)
		assert_not_null(def.sprite)


func test_square_root_of_ore_16_feeds_4() -> void:
	sim.ore[Vector2i(-8, -2)] = 16
	build_line(&"square_root")
	assert_gt(sim.tracker.received.get(4, 0), 0)
	assert_eq(sim.tracker.received.keys(), [4])


func test_square_root_of_ore_15_feeds_nothing() -> void:
	sim.ore[Vector2i(-8, -2)] = 15
	build_line(&"square_root")
	assert_eq(sim.tracker.received.size(), 0)


func test_ore_2_to_the_power_of_ore_3_feeds_8() -> void:
	sim.ore[Vector2i(-8, -2)] = 2
	sim.ore[Vector2i(-7, -2)] = 3
	build_two_input_line(&"power")
	assert_gt(sim.tracker.received.get(8, 0), 0)
	assert_eq(sim.tracker.received.keys(), [8])


func test_power_above_the_bound_feeds_nothing() -> void:
	sim.ore[Vector2i(-8, -2)] = 10
	sim.ore[Vector2i(-7, -2)] = 5
	build_two_input_line(&"power")
	assert_eq(sim.tracker.received.size(), 0)


func test_modulo() -> void:
	assert_eq(operations.modulo(17, 5), 2)
	assert_eq(operations.modulo(23, 17), 6)
	assert_eq(operations.modulo(15, 5), 0)
	assert_eq(operations.modulo(3, 5), 3)
	assert_eq(operations.modulo(9999, 1), 0)


func test_modulo_of_negative_a_is_never_negative() -> void:
	assert_eq(operations.modulo(-7, 3), 2)
	assert_eq(operations.modulo(-6, 3), 0)
	assert_eq(operations.modulo(-1, 5), 4)
	assert_eq(operations.modulo(-9999, 10), 1)


func test_modulo_needs_b_at_least_1() -> void:
	assert_null(operations.modulo(17, 0))
	assert_null(operations.modulo(0, 0))
	assert_null(operations.modulo(17, -5))
	assert_null(operations.modulo(-17, -5))


func test_divide_with_remainder() -> void:
	assert_eq(operations.divide_with_remainder(17, 5), [3, 2])
	assert_eq(operations.divide_with_remainder(23, 5), [4, 3])
	assert_eq(operations.divide_with_remainder(23, 17), [1, 6])
	assert_eq(operations.divide_with_remainder(15, 5), [3, 0])
	assert_eq(operations.divide_with_remainder(3, 5), [0, 3])
	assert_eq(operations.divide_with_remainder(0, 5), [0, 0])
	assert_eq(operations.divide_with_remainder(9999, 1), [9999, 0])


func test_divide_with_remainder_of_negative_a_rounds_down() -> void:
	assert_eq(operations.divide_with_remainder(-7, 3), [-3, 2])
	assert_eq(operations.divide_with_remainder(-6, 3), [-2, 0])
	assert_eq(operations.divide_with_remainder(-1, 5), [-1, 4])
	assert_eq(operations.divide_with_remainder(-9999, 10), [-1000, 1])


func test_divide_with_remainder_needs_b_at_least_1() -> void:
	assert_eq(operations.divide_with_remainder(17, 0), [null, null])
	assert_eq(operations.divide_with_remainder(0, 0), [null, null])
	assert_eq(operations.divide_with_remainder(17, -5), [null, null])
	assert_eq(operations.divide_with_remainder(-17, -5), [null, null])


# k · b + r gives back a, and 0 <= r < b, for every a in range and a few b.
func test_divide_with_remainder_matches_the_division_theorem() -> void:
	for a in range(-30, 31):
		for b in range(1, 8):
			var result: Array = operations.divide_with_remainder(a, b)
			assert_eq(result[0] * b + result[1], a, "%d : %d" % [a, b])
			assert_true(result[1] >= 0 and result[1] < b, "%d : %d" % [a, b])
			assert_eq(result[1], operations.modulo(a, b), "%d mod %d" % [a, b])


func test_remainder_blocks_are_registered_as_processors() -> void:
	var outputs := {&"modulo": 1, &"divide_with_remainder": 2}
	for id in outputs:
		assert_true(Registry.buildings.has(id), "missing block %s" % id)
		var def: BuildingDef = Registry.buildings[id]
		assert_eq(def.behavior, BuildingDef.Behavior.PROCESSOR)
		assert_eq(def.inputs.size(), 2)
		assert_eq(def.outputs.size(), outputs[id])
		assert_eq(def.operation, id)
		assert_eq(def.size, Vector2i(2, 1))
		assert_not_null(def.sprite)


func test_divide_with_remainder_outputs_sit_on_top_of_both_cells() -> void:
	var def: BuildingDef = Registry.buildings[&"divide_with_remainder"]
	assert_eq(def.outputs[0].cell, Vector2i(0, 0))
	assert_eq(def.outputs[0].side, PortDef.Side.UP)
	assert_eq(def.outputs[1].cell, Vector2i(1, 0))
	assert_eq(def.outputs[1].side, PortDef.Side.UP)


func test_ore_17_mod_ore_5_feeds_2() -> void:
	sim.tracker = GoalTracker.new({2: 1000} as Dictionary[int, int])
	sim.ore[Vector2i(-8, -2)] = 17
	sim.ore[Vector2i(-7, -2)] = 5
	build_two_input_line(&"modulo")
	assert_gt(sim.tracker.received.get(2, 0), 0)
	assert_eq(sim.tracker.received.keys(), [2])


# The first block with two outputs: the quotient leaves the left cell and the remainder the right cell,
# each on its own conveyor line, and both reach the mothership.
func test_ore_17_divided_by_ore_5_feeds_quotient_3_and_remainder_2_on_two_lines() -> void:
	sim.tracker = GoalTracker.new({2: 1000, 3: 1000} as Dictionary[int, int])
	sim.ore[Vector2i(-8, -2)] = 17
	sim.ore[Vector2i(-7, -2)] = 5
	sim.place(&"miner", Vector2i(-8, -2), UP)
	sim.place(&"miner", Vector2i(-7, -2), UP)
	assert_true(sim.place(&"divide_with_remainder", Vector2i(-8, -3), UP))
	# Quotient line: up from the left cell, along y = -6, then down into the mothership's top edge at x = 1.
	assert_true(sim.place(&"conveyor", Vector2i(-8, -4), UP))
	assert_true(sim.place(&"conveyor", Vector2i(-8, -5), UP))
	for x in range(-8, 1):
		assert_true(sim.place(&"conveyor", Vector2i(x, -6), RIGHT))
	for y in range(-6, 0):
		assert_true(sim.place(&"conveyor", Vector2i(1, y), DOWN))
	# Remainder line: along y = -4 from the right cell, then down into the mothership's top edge at x = 0.
	for x in range(-7, 0):
		assert_true(sim.place(&"conveyor", Vector2i(x, -4), RIGHT))
	for y in range(-4, 0):
		assert_true(sim.place(&"conveyor", Vector2i(0, y), DOWN))
	for i in 300:
		sim.step()
	assert_gt(sim.tracker.received.get(3, 0), 0)
	assert_gt(sim.tracker.received.get(2, 0), 0)
	var received := sim.tracker.received.keys()
	received.sort()
	assert_eq(received, [2, 3])


# A miner on a negative ore mines the negative number; the absolute block turns it positive.
func test_ore_minus_9_through_absolute_feeds_9() -> void:
	sim.tracker = GoalTracker.new({9: 1000} as Dictionary[int, int])
	sim.ore[Vector2i(-8, -2)] = -9
	build_line(&"absolute")
	assert_gt(sim.tracker.received.get(9, 0), 0)
	assert_eq(sim.tracker.received.keys(), [9])
