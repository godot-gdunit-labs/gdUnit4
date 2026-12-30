class_name GdUnitBenchmarkFakeClock
extends GdUnitBenchmarkClock
## A clock that only moves when a benchmark advances it. Every reading takes [member reading_usec].

static var _time_usec := 0

var reading_usec := 0


func _init(p_reading_usec := 0) -> void:
	reading_usec = p_reading_usec


static func advance(usec: int) -> void:
	_time_usec += usec


func now_usec() -> int:
	_time_usec += reading_usec
	return _time_usec
