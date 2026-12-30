class_name GdUnitBenchmarkTestHelper
extends RefCounted


static func json_round_trip(serialized: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(serialized, "", false, true))
