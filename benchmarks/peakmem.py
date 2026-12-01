import ctypes, ctypes.wintypes as w, subprocess, sys, time
class PMC(ctypes.Structure):
    _fields_ = [("cb", w.DWORD), ("PageFaultCount", w.DWORD), ("PeakWorkingSetSize", ctypes.c_size_t),
                ("WorkingSetSize", ctypes.c_size_t), ("QuotaPeakPagedPoolUsage", ctypes.c_size_t),
                ("QuotaPagedPoolUsage", ctypes.c_size_t), ("QuotaPeakNonPagedPoolUsage", ctypes.c_size_t),
                ("QuotaNonPagedPoolUsage", ctypes.c_size_t), ("PagefileUsage", ctypes.c_size_t),
                ("PeakPagefileUsage", ctypes.c_size_t)]
k = ctypes.windll.kernel32
k.OpenProcess.restype = w.HANDLE
exe, code = sys.argv[1], sys.argv[2]
p = subprocess.Popen([exe, "-c", code], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
h = k.OpenProcess(0x1000 | 0x0400, False, p.pid)
peak = 0
while p.poll() is None:
    pmc = PMC(); pmc.cb = ctypes.sizeof(pmc)
    if ctypes.windll.psapi.GetProcessMemoryInfo(h, ctypes.byref(pmc), pmc.cb):
        peak = max(peak, pmc.PeakWorkingSetSize)
    time.sleep(0.05)
print(f"{peak/1e6:.0f} MB peak")
