class_name RPCGdUnitBenchmarkEvent
extends RPC
## Transports a [GdUnitBenchmarkEvent] from the benchmark runner to the editor.


static func of(benchmark_event: GdUnitBenchmarkEvent) -> RPCGdUnitBenchmarkEvent:
	return RPCGdUnitBenchmarkEvent.new(benchmark_event)


func event() -> GdUnitBenchmarkEvent:
	return GdUnitBenchmarkEvent.deserialize(_data)


## Keeps the order of the parameters and the full precision of the measured times.
func serialize() -> String:
	return JSON.stringify(inst_to_dict(self), "", false, true)


func _to_string() -> String:
	return "RPCGdUnitBenchmarkEvent: " + str(_data)
