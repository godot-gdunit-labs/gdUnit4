class_name GdUnitBenchmarkFakeClock
extends GdUnitBenchmarkClock
## A clock that only moves when a benchmark advances it.

static var _time_usec := 0


static func advance(usec: int) -> void:
	_time_usec += usec


func now_usec() -> int:
	return _time_usec
