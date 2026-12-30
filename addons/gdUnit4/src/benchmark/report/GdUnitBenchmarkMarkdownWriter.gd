class_name GdUnitBenchmarkMarkdownWriter
extends RefCounted
## Writes the report of a benchmark run as Markdown.


static func write(file: FileAccess, report: GdUnitBenchmarkTextReport) -> void:
	var sections: Array[String] = ["# Benchmark report", _code_block(report.header())]
	for table in report.tables:
		sections.append("## %s" % table.resource_path)
		sections.append(table.to_text())
	if not report.hints().is_empty():
		sections.append("## Hints")
		sections.append(_code_block(report.hints_text()))
	if not report.tables.is_empty():
		sections.append("## Legend")
		sections.append(_code_block(report.legend_text()))
	file.store_string("\n\n".join(sections) + "\n")


static func _code_block(text: String) -> String:
	return "```text\n%s\n```" % text
