class_name DailyChallenge extends RefCounted

const ID_PREFIX := "daily_"
const ORE_SPOTS: Array[Vector2i] = [
	Vector2i(-9, 6), Vector2i(-1, 9), Vector2i(7, 8), Vector2i(11, 1), Vector2i(-12, 0), Vector2i(4, -10),
]
const OPERATIONS: Array[StringName] = [&"sum", &"subtract", &"multiply", &"square", &"cube"]
const ALWAYS_BUILDABLE: Array[StringName] = [&"conveyor", &"miner", &"splitter", &"merger"]
const GOAL_COUNT := 3
const MAX_GOAL := 999
const FACTORY_COST := 16


static func today() -> LevelDef:
	return for_date(Time.get_date_string_from_system())


static func id_for(date: String) -> StringName:
	return StringName(ID_PREFIX + date)


static func today_id() -> StringName:
	return id_for(Time.get_date_string_from_system())


static func is_daily(level_id: StringName) -> bool:
	return String(level_id).begins_with(ID_PREFIX)


static func for_date(date: String) -> LevelDef:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(date)
	var level := LevelDef.new()
	level.id = id_for(date)
	level.title = "Dnevni izziv %s" % pretty_date(date)
	level.grade = -1

	var values := pick(rng, range(1, 10), 3)
	var spots := pick(rng, ORE_SPOTS, 3)
	for i in values.size():
		var patch := OrePatch.new()
		patch.value = values[i]
		patch.cell = spots[i]
		level.ore_patches.append(patch)

	var ops := pick(rng, OPERATIONS, 2)
	var goals := pick_goals(rng, values, ops)
	var total_count := 0
	for goal in goals:
		var count := rng.randi_range(3, 5)
		level.goals[goal] = count
		total_count += count

	var op_cost := 0
	for id in ALWAYS_BUILDABLE:
		level.buildable.append(Registry.buildings[id])
	for id: StringName in ops:
		level.buildable.append(Registry.buildings[id])
		op_cost = maxi(op_cost, Registry.buildings[id].cost)
	level.par_cost = goals.size() * (FACTORY_COST + op_cost)
	level.budget = level.par_cost + FACTORY_COST
	level.target_time = 60.0 + 20.0 * total_count
	return level


static func pick_goals(rng: RandomNumberGenerator, values: Array, ops: Array) -> Array[int]:
	var by_op: Array = []
	for op in ops:
		by_op.append(results(op, values))
	var goals: Array[int] = []
	for options: Array in by_op:
		var fresh := options.filter(func(n: int) -> bool: return not goals.has(n))
		if not fresh.is_empty():
			goals.append(fresh[rng.randi_range(0, fresh.size() - 1)])
	var rest: Array = []
	for options: Array in by_op:
		for n: int in options:
			if not goals.has(n) and not rest.has(n):
				rest.append(n)
	while goals.size() < GOAL_COUNT and not rest.is_empty():
		goals.append(rest.pop_at(rng.randi_range(0, rest.size() - 1)))
	return goals


static func results(op: StringName, values: Array) -> Array[int]:
	var operations := Operations.new()
	var found: Array[int] = []
	var unary := op == &"square" or op == &"cube"
	for a: int in values:
		for b: int in values:
			if unary and b != a:
				continue
			var result: Variant = operations.call(op, a) if unary else operations.call(op, a, b)
			if result == null or result < 1 or values.has(result) or result > MAX_GOAL or found.has(result):
				continue
			found.append(result)
	found.sort()
	return found


static func pick(rng: RandomNumberGenerator, items: Array, count: int) -> Array:
	var pool := items.duplicate()
	var picked := []
	while picked.size() < count and not pool.is_empty():
		picked.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return picked


static func pretty_date(date: String) -> String:
	var parts := date.split("-")
	if parts.size() != 3:
		return date
	return "%d. %d. %s" % [parts[2].to_int(), parts[1].to_int(), parts[0]]
