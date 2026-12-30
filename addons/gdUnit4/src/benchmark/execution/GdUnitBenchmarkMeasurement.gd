class_name GdUnitBenchmarkMeasurement
extends RefCounted
## Measures the calls of a benchmark function on a prepared suite instance.

var _clock: GdUnitBenchmarkClock
var _logger: GdUnitBenchmarkErrorLogger


func _init(clock: GdUnitBenchmarkClock, logger: GdUnitBenchmarkErrorLogger) -> void:
	_clock = clock
	_logger = logger


## Runs the warmup and measured rounds, stops at the first round with an error.
func run(suite: GdUnitBenchmarkSuite, config: GdUnitBenchmarkConfig, parameters: Dictionary, result: GdUnitBenchmarkResult) -> void:
	var arguments := config.call_arguments(suite, parameters)
	var samples := PackedFloat64Array()
	for round_index in config.warmup + config.rounds:
		var start := _clock.now_usec()
		suite.callv(config.function_name, arguments)
		var round_usec := _clock.now_usec() - start
		if _logger.has_errors():
			return
		if round_index >= config.warmup:
			@warning_ignore("return_value_discarded")
			samples.append(round_usec * 1000.0)
		await suite.get_tree().process_frame
	result.n = 1
	result.set_samples(samples)
