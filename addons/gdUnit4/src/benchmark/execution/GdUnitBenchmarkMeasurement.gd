class_name GdUnitBenchmarkMeasurement
extends RefCounted
## Measures the time per call of a benchmark function, without the overhead of the call.

const ROUND_USEC := 50_000
const OVERHEAD_ROUNDS := 3
const OVERHEAD_FUNCTION := "__overhead"
const OVERHEAD_TEMPLATE := """extends "%s"


@warning_ignore("unused_parameter", "untyped_declaration", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier")
func %s(%s) -> void:
	pass
"""

var _clock: GdUnitBenchmarkClock
var _logger: GdUnitBenchmarkErrorLogger
var _arguments := []
var _input := Callable()


func _init(clock: GdUnitBenchmarkClock, logger: GdUnitBenchmarkErrorLogger) -> void:
	_clock = clock
	_logger = logger


## Calibrates the calls per round and runs the warmup and measured rounds, stops at the first round with an error.
func run(suite: GdUnitBenchmarkSuite, config: GdUnitBenchmarkConfig, parameters: Dictionary, result: GdUnitBenchmarkResult) -> void:
	_arguments = config.call_arguments(suite, parameters)
	_input = Callable(suite, config.input) if config.has_input() else Callable()
	var n := await _calibrate(suite, config.function_name)
	if _logger.has_errors():
		return
	var overhead_ns := await _measure_overhead(suite, config, n)
	var samples := PackedFloat64Array()
	for round_index in config.warmup + config.rounds:
		var round_usec := _run_round(suite, config.function_name, n)
		if _logger.has_errors():
			return
		if round_index >= config.warmup:
			samples.append(maxf(0.0, round_usec * 1000.0 / n - overhead_ns))
		await suite.get_tree().process_frame
	result.n = n
	result.overhead_ns = overhead_ns
	result.set_samples(samples)


## Frees an object that is not reference counted, a node is also removed from its parent.
static func release(value: Variant) -> void:
	if is_instance_valid(value) and not value is RefCounted:
		var object: Object = value
		object.free()


func _calibrate(suite: GdUnitBenchmarkSuite, function_name: String) -> int:
	var n := 1
	var round_usec := _run_round(suite, function_name, n)
	while round_usec < ROUND_USEC and not _logger.has_errors():
		await suite.get_tree().process_frame
		n *= 10
		round_usec = _run_round(suite, function_name, n)
	return ceili(float(n) * ROUND_USEC / maxi(ROUND_USEC, round_usec))


func _measure_overhead(suite: GdUnitBenchmarkSuite, config: GdUnitBenchmarkConfig, n: int) -> float:
	var script := GDScript.new()
	var suite_script: GDScript = suite.get_script()
	script.source_code = OVERHEAD_TEMPLATE % [suite_script.resource_path, OVERHEAD_FUNCTION, ", ".join(config.argument_declarations())]
	@warning_ignore("return_value_discarded")
	script.reload()
	var overhead_suite: GdUnitBenchmarkSuite = script.new()
	var rounds := PackedFloat64Array()
	for i in OVERHEAD_ROUNDS:
		rounds.append(_run_round(overhead_suite, OVERHEAD_FUNCTION, n) * 1000.0 / n)
		await suite.get_tree().process_frame
	overhead_suite.free()
	return GdUnitBenchmarkStatistics.new(rounds).median


func _run_round(suite: GdUnitBenchmarkSuite, function_name: String, n: int) -> int:
	if _input.is_valid():
		return _run_round_with_input(suite, function_name, n)
	var arguments := _arguments
	var start := _clock.now_usec()
	for i in n:
		suite.callv(function_name, arguments)
	return _clock.now_usec() - start


func _run_round_with_input(suite: GdUnitBenchmarkSuite, function_name: String, n: int) -> int:
	var arguments := _arguments
	var round_usec := 0
	for i in n:
		arguments[0] = _input.call()
		var start := _clock.now_usec()
		suite.callv(function_name, arguments)
		round_usec += _clock.now_usec() - start
		release(arguments[0])
		arguments[0] = null
	return round_usec
