"""Repeatable ADB install, debug benchmark, capture and memory measurement."""
import argparse
import hashlib
import json
import pathlib
import subprocess
import time

parser = argparse.ArgumentParser()
parser.add_argument("action", choices=["backup", "install", "benchmark", "capture"])
parser.add_argument("--adb", default=str(pathlib.Path.home() / "AppData/Local/Android/Sdk/platform-tools/adb.exe"))
parser.add_argument("--apk")
parser.add_argument("--out", default=".audit/results/phone")
parser.add_argument("--seconds", type=int, default=30)
parser.add_argument("--arena", default="schoolyard")
parser.add_argument("--mode", default="quick")
parser.add_argument("--serial", default="192.168.1.6:43585")
parser.add_argument("--harness", choices=["run", "ablate"], default="run", help="Benchmark harness to drive")
parser.add_argument("--sample", type=float, default=0, help="Per-ablation sample seconds")
parser.add_argument("--settle", type=float, default=0, help="Per-ablation settle seconds")
parser.add_argument("--release-apk", help="Prepare in the debug app, then update to this same-signature release APK")
args = parser.parse_args()
out = pathlib.Path(args.out)
out.mkdir(parents=True, exist_ok=True)
package = "com.lastbell.game"

def adb(*command, data=None, check=True):
    result = None
    for attempt in range(3):
        result = subprocess.run([args.adb, "-s", args.serial, *command], input=data, capture_output=True, timeout=180)
        if result.returncode == 0 or not any(message in result.stderr for message in (b"offline", b"no devices", b"not found")):
            break
        subprocess.run([args.adb, "connect", args.serial], capture_output=True, timeout=20)
        time.sleep(1)
    if check and result.returncode:
        raise RuntimeError(result.stderr.decode(errors="replace") + result.stdout.decode(errors="replace"))
    return result.stdout

if args.action == "backup":
    hashes = {}
    for name in ("profile.json", "settings.cfg"):
        result = adb("exec-out", "run-as", package, "cat", "files/" + name, check=False)
        if result and not result.startswith(b"run-as:") and not result.startswith(b"cat:"):
            (out / name).write_bytes(result)
            hashes[name] = hashlib.sha256(result).hexdigest()
    (out / "save-hashes.json").write_text(json.dumps(hashes, indent=2))
    print(json.dumps({"backed_up": list(hashes)}))
elif args.action == "install":
    if not args.apk:
        parser.error("--apk is required")
    print(adb("install", "-r", args.apk).decode())
    print(adb("shell", "dumpsys", "package", package).decode().split("versionCode=")[1].splitlines()[0])
elif args.action == "capture":
    (out / "screen.png").write_bytes(adb("exec-out", "screencap", "-p"))
else:
    adb("shell", "am", "force-stop", package)
    adb("shell", "run-as", package, "mkdir", "-p", "files")
    adb("shell", "run-as", package, "rm", "-f", "files/benchmark.json")
    report_path = "files/benchmark.json"
    request_data = {"seconds": args.seconds, "arena": args.arena, "mode": args.mode}
    if args.harness:
        request_data["harness"] = args.harness
    if args.sample:
        request_data["sample"] = args.sample
    if args.settle:
        request_data["settle"] = args.settle
    if args.release_apk:
        report_path = "/sdcard/Android/data/" + package + "/files/benchmark.json"
        request_data["report"] = report_path
        adb("shell", "rm", "-f", report_path)
    request = json.dumps(request_data).encode()
    adb("shell", "run-as", package, "sh", "-c", "'cat > files/benchmark-request.json'", data=request)
    if args.release_apk:
        print(adb("install", "-r", args.release_apk).decode())
    activity = adb("shell", "cmd", "package", "resolve-activity", "--brief", package).decode().strip().splitlines()[-1]
    adb("shell", "am", "start", "-n", activity)
    rows = []
    # Includes startup and warmup; stop when the benchmark closes the process.
    for _ in range((args.seconds + 100) // 2):
        text = adb("shell", "dumpsys", "meminfo", package).decode(errors="replace")
        rows.append({"time": time.time(), "meminfo": text})
        (out / "memory.json").write_text(json.dumps(rows, indent=2))
        result = adb("exec-out", "cat", report_path, check=False) if args.release_apk else adb("exec-out", "run-as", package, "cat", report_path, check=False)
        try:
            report = json.loads(result)
        except (ValueError, UnicodeError):
            report = None
        if report:
            (out / "benchmark.json").write_bytes(result)
            print(json.dumps({k: v for k, v in report.items() if k != "native_profile"}, indent=2))
            break
        time.sleep(2)
    else:
        raise RuntimeError("Benchmark did not finish; inspect phone logcat")
    (out / "memory.json").write_text(json.dumps(rows, indent=2))
    (out / "logcat.txt").write_bytes(adb("logcat", "-d", "-s", "godot:V", "Godot:V", "AndroidRuntime:E"))
