class_name GdUnitBenchmarkExecutor
extends RefCounted
## Runs the benchmark cases of a suite one after another, each on a new suite instance.

const SETUP := "setup"

var _clock: GdUnitBenchmarkClock
var _suite_errors := PackedStringArray()
var _configs: Dictionary[String, GdUnitBenchmarkConfig] = {}
var _parameters: Dictionary[String, GdUnitBenchmarkParameters] = {}


func _init(clock := GdUnitBenchmarkClock.new()) -> void:
	_clock = clock


func execute(suite_path: String, benchmark_cases: Array[GdUnitTestCase]) -> Array[GdUnitBenchmarkResult]:
	var signals := GdUnitBenchmarkSignals.instance()
	var results: Array[GdUnitBenchmarkResult] = []
	signals.benchmark_event.emit(GdUnitBenchmarkEvent.suite_before(suite_path))
	var script: GDScript = GdUnitTestSuiteScanner.load_with_disabled_warnings(suite_path)
	var is_loaded := script != null and script.can_instantiate()
	if is_loaded:
		_read_suite(script)
	for benchmark_case in benchmark_cases:
		var start := _clock.now_usec()
		signals.benchmark_event.emit(GdUnitBenchmarkEvent.benchmark_before(suite_path, benchmark_case.guid))
		var result := _new_result(benchmark_case)
		if is_loaded:
			result = await _execute_case(script, benchmark_case, result)
		else:
			result = _failed(result, ["The suite '%s' can't be loaded, it is missing or has script errors." % suite_path])
		results.append(result)
		signals.benchmark_event.emit(GdUnitBenchmarkEvent.benchmark_after(suite_path, benchmark_case.guid, result, roundi((_clock.now_usec() - start) / 1000.0)))
		await _scene_tree().process_frame
	_configs.clear()
	_parameters.clear()
	signals.benchmark_event.emit(GdUnitBenchmarkEvent.suite_after(suite_path))
	return results


func _read_suite(script: GDScript) -> void:
	var benchmarks: Array[GdUnitBenchmarkConfig] = []
	var function_names := GdUnitBenchmarkScanner.benchmark_functions(script) + PackedStringArray([SETUP])
	for descriptor in GdScriptParser.new().get_function_descriptors(script, function_names):
		var config := GdUnitBenchmarkConfig.of(script, descriptor)
		_configs[config.function_name] = config
		if config.function_name != SETUP:
			benchmarks.append(config)
			_parameters[config.function_name] = GdUnitBenchmarkParameters.of(script, config)
	GdUnitBenchmarkConfig.check_baselines(benchmarks)
	_suite_errors = GdUnitBenchmarkConfig.suite_errors(script) + _configs[SETUP].errors


func _execute_case(script: GDScript, benchmark_case: GdUnitTestCase, result: GdUnitBenchmarkResult) -> GdUnitBenchmarkResult:
	if not _parameters.has(benchmark_case.test_name):
		return _failed(result, ["Benchmark '%s()' not found, it changed since the discovery." % benchmark_case.test_name])

	var config := _configs[benchmark_case.test_name]
	var parameters := _parameters[benchmark_case.test_name]
	var index := parameters.index_of(benchmark_case)
	result.baseline = config.baseline
	result.is_async = config.is_async
	result.rounds = config.rounds
	result.warmup = config.warmup
	if index != -1:
		result.parameters = parameters.combination(index)

	var errors := _suite_errors + config.errors + parameters.errors
	if not errors.is_empty():
		return _failed(result, errors)
	if index == -1:
		return _failed(result, ["Benchmark '%s' not found, its parameter values changed since the discovery." % benchmark_case.display_name])
	for skip_config: GdUnitBenchmarkConfig in [_configs[SETUP], config]:
		if skip_config.do_skip:
			return _skipped(result, skip_config.skip_reason)
	return await _run(script, config, parameters, index, result)


func _run(
	script: GDScript,
	config: GdUnitBenchmarkConfig,
	parameters: GdUnitBenchmarkParameters,
	index: int,
	result: GdUnitBenchmarkResult) -> GdUnitBenchmarkResult:

	var logger := GdUnitBenchmarkErrorLogger.new()
	OS.add_logger(logger)
	var suite: GdUnitBenchmarkSuite = script.new()
	parameters.apply_to(suite, index)
	_scene_tree().root.add_child(suite)
	if not logger.has_errors():
		await suite.callv(SETUP, _configs[SETUP].call_arguments(suite))
	if not logger.has_errors():
		await GdUnitBenchmarkMeasurement.new(_clock, logger).run(suite, config, parameters.values, result)
	@warning_ignore("redundant_await")
	await suite.cleanup()
	OS.remove_logger(logger)
	for object: Variant in suite.__auto_free:
		GdUnitBenchmarkMeasurement.release(object)
	suite.free()
	return _failed(result, logger.errors()) if logger.has_errors() else result


static func _new_result(benchmark_case: GdUnitTestCase) -> GdUnitBenchmarkResult:
	var result := GdUnitBenchmarkResult.new()
	result.resource_path = benchmark_case.suite_resource_path
	result.benchmark = benchmark_case.test_name
	result.display_name = benchmark_case.display_name
	return result


static func _failed(result: GdUnitBenchmarkResult, errors: PackedStringArray) -> GdUnitBenchmarkResult:
	result.state = GdUnitBenchmarkResult.State.FAILED
	result.error = "\n".join(errors)
	result.n = 0
	result.set_samples([])
	return result


static func _skipped(result: GdUnitBenchmarkResult, reason: String) -> GdUnitBenchmarkResult:
	result.state = GdUnitBenchmarkResult.State.SKIPPED
	if not reason.is_empty():
		result.hints = [reason]
	return result


static func _scene_tree() -> SceneTree:
	return Engine.get_main_loop()
