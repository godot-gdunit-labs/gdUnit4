class_name GdUnitRichTextMessageWriterTest
extends GdUnitTestSuite


func test_print_stack_trace() -> void:
	var output: RichTextLabel = auto_free(RichTextLabel.new())
	var writer := GdUnitRichTextMessageWriter.new(output)
	var frames: Array[GdUnitStackTraceElement] = [GdUnitStackTraceElement.new("res://foo/FooTest.gd", 42, "test_foo")]

	writer.print_stack_trace(GdUnitStackTrace.of(frames))

	assert_str(output.get_parsed_text()).contains("at test_foo in FooTest.gd : 42")
	assert_array(output.meta_clicked.get_connections()).has_size(1)
