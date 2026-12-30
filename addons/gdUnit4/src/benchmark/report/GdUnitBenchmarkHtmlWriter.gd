class_name GdUnitBenchmarkHtmlWriter
extends RefCounted
## Writes the report of a benchmark run as a single HTML page.

const PAGE_TEMPLATE := """<!DOCTYPE html>
<html lang="en">
<head>
	<meta charset="UTF-8">
	<meta name="viewport" content="width=device-width, initial-scale=1.0">
	<title>GdUnit4 benchmark report</title>
	<style>
		:root { color-scheme: light dark; }
		body { font-family: sans-serif; margin: 2rem; }
		h2 { font-size: 1.1rem; margin-top: 2rem; }
		table { border-collapse: collapse; }
		th, td { border: 1px solid #8888; padding: 0.3rem 0.7rem; text-align: left; }
		td.value { font-family: monospace; text-align: right; white-space: nowrap; }
		tr.failed td.value { color: #c0392b; }
		tr.skipped td.value { color: gray; }
	</style>
</head>
<body>
%s
</body>
</html>
"""


static func write(file: FileAccess, report: GdUnitBenchmarkTextReport) -> void:
	var sections: Array[String] = ["<h1>Benchmark report</h1>", _text_block(report.header())]
	for table in report.tables:
		sections.append(_heading(table.resource_path))
		sections.append(_table(table))
	if not report.hints().is_empty():
		sections.append(_heading("Hints"))
		sections.append(_text_block(report.hints_text()))
	if not report.tables.is_empty():
		sections.append(_heading("Legend"))
		sections.append(_text_block(report.legend_text()))
	file.store_string(PAGE_TEMPLATE % "\n".join(sections))


static func _table(table: GdUnitBenchmarkTable) -> String:
	var rows := PackedStringArray(["<tr><th>%s</th></tr>" % "</th><th>".join(_encoded(table.columns()))])
	for result in table.results:
		var cells := _encoded(table.row(result))
		for index in cells.size():
			cells[index] = ("<td class=\"value\">%s</td>" if table.is_value_column(index) else "<td>%s</td>") % cells[index]
		@warning_ignore("return_value_discarded")
		rows.append("<tr class=\"%s\">%s</tr>" % [GdUnitBenchmarkResult.STATE_NAMES[result.state], "".join(cells)])
	return "<table>\n%s\n</table>" % "\n".join(rows)


static func _heading(title: String) -> String:
	return "<h2>%s</h2>" % GdUnitHtmlEncoder.encode(title)


static func _text_block(text: String) -> String:
	return "<pre>%s</pre>" % GdUnitHtmlEncoder.encode(text)


static func _encoded(texts: PackedStringArray) -> PackedStringArray:
	return Array(texts).map(GdUnitHtmlEncoder.encode)
