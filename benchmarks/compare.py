import argparse
import statistics
import subprocess
import sys
import time
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent
TOPAZ_SCRIPT = ROOT / "benchmarks" / "integer-loop.tpz"
PYTHON_SCRIPT = ROOT / "benchmarks" / "integer-loop.py"
INTERPRETER_SOURCE = ROOT / "modules" / "topaz.bytecode.interpreter.pas"


def run(command):
    start = time.perf_counter()
    result = subprocess.run(command, check=True, capture_output=True, text=True)
    elapsed = time.perf_counter() - start
    return result.stdout.strip(), elapsed


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--topaz",
        type=Path,
        default=ROOT / "release" / "bin" / "topaz.exe",
        help="Path to the Topaz executable",
    )
    parser.add_argument("--runs", type=int, default=3)
    args = parser.parse_args()
    if args.runs < 1:
        parser.error("--runs must be at least 1")
    if not args.topaz.is_file():
        parser.error(f"Topaz executable not found: {args.topaz}")

    if INTERPRETER_SOURCE.stat().st_mtime > args.topaz.stat().st_mtime:
        print(
            "Warning: Topaz executable predates the interpreter source; "
            "rebuild it before treating results as current-source timings."
        )

    topaz_code = TOPAZ_SCRIPT.read_text(encoding="utf-8")
    topaz_command = [str(args.topaz.resolve()), "-c", topaz_code]
    python_command = [sys.executable, str(PYTHON_SCRIPT)]

    topaz_output, _ = run(topaz_command)
    python_output, _ = run(python_command)
    if topaz_output != python_output:
        raise SystemExit(
            f"Result mismatch: Topaz={topaz_output!r}, Python={python_output!r}"
        )
    print(f"Verified result: {topaz_output}")

    topaz_times = []
    python_times = []
    for index in range(args.runs):
        commands = (
            ((topaz_command, topaz_times), (python_command, python_times))
            if index % 2 == 0
            else ((python_command, python_times), (topaz_command, topaz_times))
        )
        for command, timings in commands:
            output, elapsed = run(command)
            if output != topaz_output:
                raise SystemExit(f"Unexpected output from {command[0]}: {output!r}")
            timings.append(elapsed)

    topaz_median = statistics.median(topaz_times)
    python_median = statistics.median(python_times)
    ratio = topaz_median / python_median
    print(f"Topaz median (process startup included): {topaz_median:.6f} s")
    print(f"Python median (process startup included): {python_median:.6f} s")
    if ratio >= 1:
        print(f"Python was {ratio:.2f}x as fast in this benchmark.")
    else:
        print(f"Topaz was {1 / ratio:.2f}x as fast in this benchmark.")


if __name__ == "__main__":
    main()
