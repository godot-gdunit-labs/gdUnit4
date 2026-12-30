class_name GdUnitBenchmarkHtmlWriterTest
extends GdUnitTestSuite

const Helper := preload("res://addons/gdUnit4/test/benchmark/result/GdUnitBenchmarkTestHelper.gd")


func test_write() -> void:
	var html := _write([[
		Helper.result("bench_find", { "size": 10 }, [118.0, 120.0, 122.0], true),
		Helper.failed("bench_sort", { "size": 10 }, "an error"),
		Helper.skipped("bench_max", { "size": 10 }, "a reason"),
	]])

	assert_str(html).starts_with("<!DOCTYPE html>")
	assert_str(_body(html)).is_equal("\n".join([
		"<h1>Benchmark report</h1>",
		"<pre>GdUnit4 v7.0.0, Windows 11 (10.0.26200)",
		"AMD Ryzen 9 7950X, 32 logical cores",
		"Godot v4.7.2.stable (editor, debug), headless</pre>",
		"<h2>res://test/benchmarks/ArrayBenchmark.gd</h2>",
		"<table>",
		"<tr><th>Benchmark</th><th>size</th><th>Mean</th><th>Error</th><th>StdDev</th><th>Ratio</th><th>RatioSD</th><th>N</th></tr>",
		_row("measured", ["find", "10"], ["0.120 µs", "0.0365 µs", "0.0020 µs", "1.00", "0.00", "1000"]),
		_row("failed", ["sort", "10"], ["NA", "NA", "NA", "NA", "NA", "NA"]),
		_row("skipped", ["max", "10"], ["skipped", "skipped", "skipped", "skipped", "skipped", "skipped"]),
		"</table>",
		"<h2>Hints</h2>",
		"<pre>Skipped",
		"  ArrayBenchmark.max: size=10 -&gt; a reason",
		"Errors",
		"  ArrayBenchmark.sort: size=10 -&gt; an error</pre>",
		"<h2>Legend</h2>",
		"<pre>size    : Value of the &#39;size&#39; parameter",
		"Mean    : Arithmetic mean of all measurements",
		"Error   : Half of 99.9% confidence interval",
		"StdDev  : Standard deviation of all measurements",
		"Ratio   : Mean divided by the baseline mean ([Current]/[Baseline])",
		"RatioSD : Standard deviation of Ratio, propagated from both StdDev values",
		"N       : Calibrated calls per round",
		"1 µs    : 1 Microsecond (0.000001 sec)</pre>",
	]))


func test_write_encodes_values() -> void:
	var html := _write([[Helper.result("bench_find", { "text": "<b> 100% %s" }, [120.0]), Helper.failed("bench_sort", {}, "a < b & c")]])

	assert_str(html).contains("<td>&lt;b&gt; 100% %s</td>").contains("a &lt; b &amp; c</pre>")


func test_write_without_results() -> void:
	assert_str(_body(_write([]))).ends_with("headless</pre>").not_contains("<h2>")


func _row(state: String, cells: Array[String], values: Array[String]) -> String:
	return '<tr class="%s"><td>%s</td><td class="value">%s</td></tr>' % [state, "</td><td>".join(cells), '</td><td class="value">'.join(values)]


func _body(html: String) -> String:
	return html.get_slice("<body>\n", 1).get_slice("\n</body>", 0)


func _write(suites: Array[Array]) -> String:
	return Helper.written(GdUnitBenchmarkHtmlWriter.write, Helper.report(suites))
