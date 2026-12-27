"""One JSON line every two seconds: load and connection."""
import json, pathlib, subprocess, time


def run(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=2).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def cpu():
    v = list(map(int, open("/proc/stat").readline().split()[1:9]))
    return sum(v), v[3] + v[4]


def connection():
    for line in run("nmcli", "-t", "-f", "TYPE,NAME", "connection", "show", "--active").splitlines():
        kind, _, name = line.partition(":")
        if kind == "802-3-ethernet":
            return "有线连接"
        if kind == "802-11-wireless":
            return name.replace("\\:", ":")
    return ""


old = cpu()
time.sleep(0.25)
while True:
    new = cpu()
    total = max(1, new[0] - old[0])
    mem = {l.split(":")[0]: int(l.split()[1]) for l in open("/proc/meminfo")}
    battery = pathlib.Path("/sys/class/power_supply/hidpp_battery_0/capacity")
    gpu = run("nvidia-smi", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits")
    print(json.dumps({
        "cpu": round(100 * (total - new[1] + old[1]) / total),
        "memory": round(100 * (1 - mem["MemAvailable"] / mem["MemTotal"])),
        "gpu": int(gpu) if gpu.isdigit() else 0,
        "mouse": battery.read_text().strip() if battery.exists() else "",
        "connection": connection(),
    }, ensure_ascii=False), flush=True)
    old = new
    time.sleep(2)
