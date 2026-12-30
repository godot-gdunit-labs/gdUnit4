class_name GdUnitBenchmarkSignalsTest
extends GdUnitTestSuite


func test_instance_is_shared() -> void:
	assert_object(GdUnitBenchmarkSignals.instance()).is_not_null().is_same(GdUnitBenchmarkSignals.instance())
