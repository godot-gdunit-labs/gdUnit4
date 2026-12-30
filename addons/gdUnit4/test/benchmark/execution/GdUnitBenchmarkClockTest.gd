class_name GdUnitBenchmarkClockTest
extends GdUnitTestSuite


func test_now_usec() -> void:
	var clock := GdUnitBenchmarkClock.new()
	var start := clock.now_usec()

	OS.delay_usec(2000)

	assert_int(clock.now_usec() - start).is_greater_equal(2000)
