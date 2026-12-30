class_name GdUnitBenchmarkClock
extends RefCounted
## The time source of a measurement.


func now_usec() -> int:
	return Time.get_ticks_usec()
