"""Time small Topaz snippets: python micro.py <topaz.exe> [snippet ...]"""
import subprocess, sys, time

DEFAULT = [
    "var i := 0; while i < 1000000 do i += 1;",
    "var i := 0; var s := 0; while i < 1000000 do begin i += 1; s += 1; end;",
    "var i := 0; var s := 0; while i < 1000000 do begin i += 1; s := s + i; end;",
    "var i := 0; var s := 0; while i < 1000000 do begin i += 1; s := i mod 7; end;",
    "function f(); var i := 0; while i < 1000000 do i += 1; end; f();",
    "function f(); var i: Integer := 0; while i < 1000000 do i += 1; end; f();",
    "var i := 0;",
]

exe = sys.argv[1]
for code in sys.argv[2:] or DEFAULT:
    start = time.perf_counter()
    try:
        subprocess.run([exe, "-c", code], capture_output=True, timeout=60)
        took = f"{time.perf_counter() - start:7.3f}s"
    except subprocess.TimeoutExpired:
        took = "TIMEOUT"
    print(took, "::", code[:110])
