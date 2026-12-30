---
layout: default
title: Benchmarks
parent: Advanced Testing
nav_order: 15
---

# Benchmarks

A benchmark measures how long a piece of your code takes. GdUnit4 calls the code many times, removes the call overhead and outliers,
and reports the time of a single call. Use it to compare two implementations or to see how your code scales with its input.

A benchmark has no asserts and never fails because it is slow. Use [test cases]({{site.baseurl}}/testing/test-case) to check the behavior of your code.

{% include advice.html
content="Benchmarks are available for GDScript only."
%}

## Write a Benchmark

Create a script that extends `GdUnitBenchmarkSuite` in your test folder and add functions with the prefix `bench_` and the return type `-> void`.

```gd
extends GdUnitBenchmarkSuite

var _text := "Godot,GdUnit4,Benchmark"


func bench_split() -> void:
    _text.split(",")
```

The function body is what is measured. Do not add a loop, GdUnit4 finds out how many calls it needs for a precise result.
All calls run on the same instance of the suite, so changed member variables keep their value for the next call.

A benchmark suite is a `Node` and part of the scene tree while its benchmarks run. Do not override virtual methods of Godot like `_init()`, `_ready()`
or `_process()`, they would run during the measurement and fail all benchmarks of the suite. Use `setup()` instead.

## Prepare and Clean Up

`setup()` runs before and `cleanup()` after every benchmark, both are optional, not measured, and can use `await`.
Every benchmark runs on a new instance of the suite. There is no function that runs once for all benchmarks.

```gd
extends GdUnitBenchmarkSuite

var _parent: Node


func setup() -> void:
    _parent = auto_free(Node.new())
    for index in 100:
        var child := Node.new()
        child.name = "child_%d" % index
        _parent.add_child(child)


func bench_get_node() -> void:
    _parent.get_node("child_99")


func bench_find_child() -> void:
    _parent.find_child("child_99", false, false)
```

`auto_free()` frees the object after `cleanup()`.

## Configure a Benchmark

You configure a benchmark with default arguments of its function.

| Argument      | Default | Description                                                                               |
| ------------- | ------- | ----------------------------------------------------------------------------------------- |
| `rounds`      | `10`    | The number of measured rounds. A round has as many calls as needed to run at least 50 ms. |
| `warmup`      | `3`     | The number of rounds that run before and are not measured.                                |
| `baseline`    | `false` | Compares all other benchmarks of the suite with this one. Only one per suite.             |
| `parameters`  |         | The values of member variables, the benchmark runs once for every combination.            |
| `input`       |         | A function of the suite that creates a new argument for every call.                       |
| `do_skip`     | `false` | Skips the benchmark if the expression is `true`.                                          |
| `skip_reason` |         | The reason shown for a skipped benchmark.                                                 |

💡 To avoid warnings about unused arguments, use the underscore prefix `_`, for example `_rounds`.

### Compare Implementations

This example compares two ways to sort an array, each with 10 and 1000 values:

```gd
extends GdUnitBenchmarkSuite

var size := 10
var _values := []


func setup() -> void:
    _values = range(size)
    _values.shuffle()


func bench_sort(values: Array, _baseline := true, _parameters := { "size": [10, 1000] }, _input := _shuffled) -> void:
    values.sort()


func bench_sort_custom(values: Array, _parameters := { "size": [10, 1000] }, _input := _shuffled) -> void:
    values.sort_custom(func(a: int, b: int) -> bool: return a < b)


func _shuffled() -> Array:
    return _values.duplicate()
```

* `baseline` marks `bench_sort()` as the reference. The report shows for `bench_sort_custom()` how much slower or faster it is with the same parameter values.
* `parameters` sets the member variable `size` before `setup()` runs. The variable needs a type, like `var size := 10` or `var size: int`.
  More than one member variable gives a benchmark for every combination of the values.
* `input` calls `_shuffled()` before every call and passes the result as argument. Without it, only the first call would sort a shuffled array.
  The function that creates the input is not measured.

You can also take the parameter values from a member variable or a function of the suite, for example `_parameters := _sizes` or `_parameters := _sizes()`.

{% include advice.html
content="The value created by <b>input</b> is freed after every call, a node with all its children. Do not use <b>auto_free()</b> for it."
%}

### Measure Awaited Code

A benchmark can use `await`. The awaited time is part of the result, so a benchmark that waits for the next frame measures at least one frame.

```gd
extends GdUnitBenchmarkSuite


func bench_add_100_labels(container: VBoxContainer, _input := _new_container) -> void:
    for index in 100:
        container.add_child(Label.new())
    await get_tree().process_frame


func _new_container() -> VBoxContainer:
    var container := VBoxContainer.new()
    add_child(container)
    return container
```

### Skip Benchmarks

Use `do_skip` on a benchmark to skip it, or on `setup()` to skip all benchmarks of the suite.

```gd
extends GdUnitBenchmarkSuite


func bench_viewport_image(_do_skip := DisplayServer.get_name() == "headless", _skip_reason := "Needs a display to render") -> void:
    get_viewport().get_texture().get_image()
```

## Run Benchmarks

GdUnit4 finds benchmarks like tests and runs them one after another in their own process, never together with tests.

### In the Editor

Run benchmarks in the same way as tests, with the buttons, context menus and shortcuts of the inspector, the FileSystem dock and the script editor.
If your selection contains both, the tests run first and the benchmarks after them.

The inspector marks benchmarks with an hourglass ⏳ and shows how long they ran in total. Select a benchmark to see its exact timings.
The tab `gdUnitBenchmarks` in the bottom panel shows the report of the whole run.

You can't debug benchmarks and there is no "Run Tests Until Fail" for them.

### On the Command Line

Add `--gdunit-benchmark` to the [command line tool]({{site.baseurl}}/advanced_testing/cmd/#run-benchmarks), it runs the benchmarks instead of the tests:

```bash
./addons/gdUnit4/runtest.sh --gdunit-benchmark -a res://test/benchmarks
```

## Read the Report

This is the report of the example that compares two ways to sort an array, without the legend at its end:

```text
GdUnit4 v7.0.0, Windows 11 (10.0.26200)
AMD Ryzen 9 7950X, 32 logical cores
Godot v4.7.2.stable (editor, debug), headless

res://test/benchmarks/SortBenchmark.gd
| Benchmark   | size | Mean         | Error       | StdDev      | Ratio  | RatioSD | N      |
| ----------- | ---- | -----------: | ----------: | ----------: | -----: | ------: | -----: |
| sort        | 10   |     0.560 µs |   0.1031 µs |   0.0682 µs |   1.00 |    0.00 |  52414 |
| sort_custom | 10   |     3.752 µs |   0.4214 µs |   0.2787 µs |   6.70 |    0.96 |  12320 |
| sort        | 1000 |   113.280 µs |   6.5206 µs |   4.3129 µs |   1.00 |    0.00 |    414 |
| sort_custom | 1000 |  1458.552 µs |  84.8592 µs |  50.5014 µs |  12.88 |    0.66 |     34 |

Hints
  Outliers
    SortBenchmark.sort_custom: size=1000 -> 1 outlier was removed (1611.971 µs)
  Close to the call overhead
    SortBenchmark.sort: size=10 -> mean below 2 × call overhead (0.638 µs)
```

In this run `sort_custom()` took about 13 times as long as `sort()` for 1000 values.
There is one table per suite, all times of a table use the same unit.

| Column    | Description                                                                                               |
| --------- | --------------------------------------------------------------------------------------------------------- |
| `Mean`    | The average time of one call.                                                                             |
| `Error`   | How exact the mean is. The real value is between `Mean - Error` and `Mean + Error` with 99.9% confidence. |
| `StdDev`  | How much the rounds differ from each other.                                                               |
| `Ratio`   | The mean divided by the mean of the baseline, `2.00` takes twice as long.                                 |
| `RatioSD` | How much the ratio varies.                                                                                |
| `N`       | The number of calls per round.                                                                            |

A failed benchmark shows `NA` and its error is part of the hints, the other benchmarks continue. A benchmark fails on a wrong configuration,
a script error or `push_error()`.

Every run writes the report into its own folder `reports/benchmark_<n>/`:

* `report.md` and `report.html` to read or share
* `report.csv` for a spreadsheet, all times in nanoseconds
* `results.json` with every measured round for your own tools

## Get Reliable Results

* Compare only results of the same computer, Godot version and build, the header of the report shows them.
* Close other programs. If `Error` is large compared to `Mean`, run the benchmark again or use more `rounds`.
* The Godot editor binary runs GDScript as debug build. An exported game is faster, so use the results to compare implementations,
  not to predict times in your game.
* Run without a debugger, it makes GDScript about twice as slow. The header of the report shows `debugger` if one is active.
* The hint `Close to the call overhead` marks code that is about as fast as calling a function. The result is not exact and can be `0.000`,
  measure more work per call.
