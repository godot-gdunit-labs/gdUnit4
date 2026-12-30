class_name GdUnitBenchmarkJsonWriter
extends RefCounted
## Writes the environment and all results with their samples as JSON.

const SCHEMA_VERSION := 1


static func write(file: FileAccess, report: GdUnitBenchmarkTextReport) -> void:
	var results: Array[Dictionary] = []
	for table in report.tables:
		for result in table.results:
			results.append(result.serialize())
	var content := {
		"schema_version": SCHEMA_VERSION,
		"environment": report.environment.serialize(),
		"results": results,
	}
	file.store_string(JSON.stringify(content, "\t", false, true) + "\n")
