import argparse
import statistics
import subprocess
import time
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent
BENCHMARK = ROOT / "benchmarks" / "array-sum.tpz"
REPETITIONS = 9
ARRAY_LENGTH = 100_000


def python_array_sum(values):
    result = 0
    for i in range(len(values)):
        result += values[i]
    return result


def time_python(operation, values, expected_result):
    if operation(values) != expected_result:
        raise SystemExit("Python and Topaz array sums differed.")
    elapsed = 0
    for _ in range(REPETITIONS):
        start = time.perf_counter_ns()
        result = operation(values)
        elapsed += time.perf_counter_ns() - start
        if result != expected_result:
            raise SystemExit("Python array-sum result changed during timing.")
    return elapsed


def run_once(topaz):
    result = subprocess.run(
        [str(topaz), "-c", BENCHMARK.read_text(encoding="utf-8")],
        capture_output=True,
        check=True,
        encoding="utf-8",
    )
    lines = result.stdout.splitlines()

    def value_after(marker):
        index = lines.index(marker)
        return int(lines[index + 1])

    listing_start = lines.index("NATIVE_LISTING_BEGIN") + 1
    listing_end = lines.index("NATIVE_LISTING_END")
    native_listing = "\n".join(lines[listing_start:listing_end])
    return {
        "result": value_after("RESULT"),
        "topaz_ns": value_after("TOPAZ_NS"),
        "native_ns": value_after("NATIVE_NS"),
        "kernel_ns": value_after("KERNEL_NS"),
        "builtin_ns": value_after("BUILTIN_NS"),
        "native_compiled": "Topaz native IR:" in native_listing,
    }


def main():
    parser = argparse.ArgumentParser(
        description="Compare Python, Topaz, @Native, and GPU array-sum timings."
    )
    parser.add_argument(
        "--topaz",
        type=Path,
        default=ROOT / "release" / "bin" / "topaz.exe",
        help="Path to the Topaz executable",
    )
    parser.add_argument("--runs", type=int, default=5)
    args = parser.parse_args()
    if args.runs < 1:
        parser.error("--runs must be at least 1")
    if not args.topaz.is_file():
        parser.error(f"Topaz executable not found: {args.topaz}")

    values = [i % 97 for i in range(ARRAY_LENGTH)]
    expected = sum(values)
    samples = []
    python_samples = []
    python_builtin_samples = []
    for _ in range(args.runs):
        sample = run_once(args.topaz.resolve())
        if sample["result"] != expected:
            raise SystemExit("Topaz and Python array sums differed.")
        samples.append(sample)
        python_samples.append(time_python(python_array_sum, values, expected))
        python_builtin_samples.append(time_python(sum, values, expected))
    expected_result = samples[0]["result"]
    if any(sample["result"] != expected_result for sample in samples):
        raise SystemExit("Array-sum results differed between benchmark runs.")

    for mode, key in (
        ("Topaz", "topaz_ns"),
        ("@Native", "native_ns"),
        ("GPU kernel", "kernel_ns"),
        ("Topaz Sum()", "builtin_ns"),
    ):
        median_ns_per_sum = statistics.median(
            sample[key] / REPETITIONS for sample in samples
        )
        print(f"{mode:14} {median_ns_per_sum / 1_000_000:.3f} ms per sum")
    python_median = statistics.median(
        elapsed / REPETITIONS for elapsed in python_samples
    )
    print(f"{'Python loop':14} {python_median / 1_000_000:.3f} ms per sum")
    python_builtin_median = statistics.median(
        elapsed / REPETITIONS for elapsed in python_builtin_samples
    )
    print(f"{'Python sum()':14} {python_builtin_median / 1_000_000:.3f} ms per sum")

    print(f"Verified sum: {expected_result}")
    if all(sample["native_compiled"] for sample in samples):
        print("@Native array sum compiled to native IR.")
    else:
        print(
            "Note: @Native array sum fell back to interpreted bytecode; "
            "it is not a native-JIT timing."
        )
    print(
        f"Each sum covers {ARRAY_LENGTH:,} integers; medians across "
        f"{args.runs} batches of {REPETITIONS} sums, with warm-up, data "
        "creation, and process startup excluded."
    )


if __name__ == "__main__":
    main()
