import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

root = pathlib.Path(__file__).resolve().parent.parent
repository = root.parent.parent
suffix = ".exe" if os.name == "nt" else ""


def find_code():
    if len(sys.argv) > 1:
        return sys.argv[1]
    local = pathlib.Path(os.environ.get("LOCALAPPDATA", "")) / "Programs" / "Microsoft VS Code" / "Code.exe"
    if local.is_file():
        return str(local)
    return shutil.which("code") or sys.exit("Pass the path to the VS Code executable.")


interpreter = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else repository / "release" / "bin" / f"topaz{suffix}"
server = pathlib.Path(sys.argv[3]) if len(sys.argv) > 3 else repository / "release" / "bin" / f"topaz-lsp{suffix}"

work = pathlib.Path(tempfile.mkdtemp(prefix="topaz-vscode-"))
workspace = work / "workspace"
user = work / "user" / "User"
workspace.mkdir()
user.mkdir(parents=True)

(user / "settings.json").write_text(json.dumps({
    "topaz.interpreterPath": str(interpreter),
    "topaz.serverPath": str(server),
    "topaz.packagesPath": str(repository / "release" / "packages"),
    "security.workspace.trust.enabled": False,
    "update.mode": "none",
    "telemetry.telemetryLevel": "off",
    "extensions.autoCheckUpdates": False,
}), encoding="utf-8")

results = work / "results.txt"
environment = {k: v for k, v in os.environ.items() if k != "ELECTRON_RUN_AS_NODE" and not k.startswith("VSCODE_")}
environment["TOPAZ_TEST_RESULTS"] = str(results)

done = subprocess.run([
    find_code(),
    str(workspace),
    f"--extensionDevelopmentPath={root}",
    f"--extensionTestsPath={root / 'test' / 'index.js'}",
    f"--user-data-dir={work / 'user'}",
    f"--extensions-dir={work / 'extensions'}",
    "--disable-workspace-trust",
    "--skip-welcome",
    "--skip-release-notes",
    "--disable-gpu",
], env=environment, capture_output=True, timeout=300)

if results.is_file():
    print(results.read_text(encoding="utf-8"))
else:
    print(done.stdout.decode("utf-8", "replace")[-3000:], done.stderr.decode("utf-8", "replace")[-3000:])
shutil.rmtree(work, ignore_errors=True)
print("exit", done.returncode)
sys.exit(done.returncode)
