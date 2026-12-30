class_name GdUnitBenchmarkSignals
extends Object
## Signals of a benchmark run, separate from the signals of a test run.

@warning_ignore("unused_signal")
signal benchmark_event(event: GdUnitBenchmarkEvent)


static func instance() -> GdUnitBenchmarkSignals:
	return GdUnitSingleton.instance("GdUnitBenchmarkSignals", func() -> GdUnitBenchmarkSignals: return GdUnitBenchmarkSignals.new())
