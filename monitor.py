from pathlib import Path
import shutil
import subprocess
import time
from flask import Flask, jsonify, send_from_directory
import psutil

BASE_DIR = Path(__file__).resolve().parent
app = Flask(__name__)

prev_disk = psutil.disk_io_counters()
prev_net = psutil.net_io_counters()
prev_time = time.time()


def run_cmd(cmd):
    try:
        return subprocess.check_output(cmd, stderr=subprocess.DEVNULL).decode().strip()
    except Exception:
        return ""


def get_vcgencmd_path():
    for path in ("/usr/bin/vcgencmd", "/opt/vc/bin/vcgencmd"):
        if Path(path).exists():
            return path
    return shutil.which("vcgencmd") or ""


VCGENCMD = get_vcgencmd_path()


def get_system_uptime():
    try:
        with open("/proc/uptime", "r", encoding="utf-8") as f:
            return int(float(f.readline().split()[0]))
    except Exception:
        return 0


def get_ssid():
    out = run_cmd(["iwgetid", "-r"])
    if out:
        return out
    out = run_cmd(["nmcli", "-t", "-f", "active,ssid", "dev", "wifi"])
    for line in out.splitlines():
        if line.startswith("yes:"):
            ssid = line.split(":", 1)[1].strip()
            if ssid:
                return ssid
    return "Unknown"


def get_wifi_quality():
    def label(pct):
        if pct >= 70:
            return "Excellent"
        if pct >= 50:
            return "Good"
        if pct >= 30:
            return "Fair"
        return "Poor"

    out = run_cmd(["iwconfig"])
    for line in out.splitlines():
        if "Link Quality=" in line:
            try:
                part = line.split("Link Quality=")[1].split()[0]
                num, den = part.split("/")
                return label((int(num) / int(den)) * 100)
            except Exception:
                pass

    out = run_cmd(["nmcli", "-t", "-f", "active,signal", "dev", "wifi"])
    for line in out.splitlines():
        if line.startswith("yes:"):
            try:
                return label(int(line.split(":", 1)[1].strip()))
            except Exception:
                pass

    return "Unknown"


def get_cpu_temp():
    temps = psutil.sensors_temperatures()
    if temps:
        for entries in temps.values():
            if entries:
                return entries[0].current
    try:
        raw = Path("/sys/class/thermal/thermal_zone0/temp").read_text(encoding="utf-8").strip()
        return int(raw) / 1000.0
    except Exception:
        return 0.0


def get_cpu_clock():
    freqs = []
    for path in Path("/sys/devices/system/cpu").glob("cpu[0-9]*/cpufreq/scaling_cur_freq"):
        try:
            freqs.append(int(path.read_text(encoding="utf-8").strip()))
        except Exception:
            pass
    if freqs:
        return (sum(freqs) / len(freqs)) / 1_000_000.0

    if VCGENCMD:
        out = run_cmd([VCGENCMD, "measure_clock", "arm"])
        if "=" in out:
            try:
                return int(out.split("=")[1]) / 1_000_000_000
            except Exception:
                pass
    return 0.0


def get_throttle_state():
    if not VCGENCMD:
        return False
    out = run_cmd([VCGENCMD, "get_throttled"])
    if "=" in out:
        try:
            val = int(out.split("=")[1], 16)
            return bool(val & 0x4 or val & 0x2)
        except Exception:
            pass
    return False


@app.route("/stats")
def stats():
    global prev_disk, prev_net, prev_time
    now = time.time()
    dt = max(now - prev_time, 1e-3)
    prev_time = now

    cpu_percent = psutil.cpu_percent(interval=0.2)
    vm = psutil.virtual_memory()
    swap = psutil.swap_memory()
    disk_usage = shutil.disk_usage("/")

    disk_now = psutil.disk_io_counters()
    read_bps = max(0.0, (disk_now.read_bytes - prev_disk.read_bytes) / dt)
    write_bps = max(0.0, (disk_now.write_bytes - prev_disk.write_bytes) / dt)
    prev_disk = disk_now

    net_now = psutil.net_io_counters()
    up_bps = max(0.0, (net_now.bytes_sent - prev_net.bytes_sent) / dt)
    down_bps = max(0.0, (net_now.bytes_recv - prev_net.bytes_recv) / dt)
    prev_net = net_now

    return jsonify({
        "uptime": get_system_uptime(),
        "cpu_percent": cpu_percent,
        "cpu_temp": get_cpu_temp(),
        "cpu_clock_ghz": get_cpu_clock(),
        "throttled": get_throttle_state(),
        "ram_percent": vm.percent,
        "ram_used_mb": vm.used / (1024 * 1024),
        "ram_total_mb": vm.total / (1024 * 1024),
        "cache_mb": vm.cached / (1024 * 1024),
        "swap_mb": swap.used / (1024 * 1024),
        "disk_used_gb": disk_usage.used / (1024**3),
        "disk_free_gb": disk_usage.free / (1024**3),
        "disk_read_bps": read_bps,
        "disk_write_bps": write_bps,
        "net_up_bps": up_bps,
        "net_down_bps": down_bps,
        "ssid": get_ssid(),
        "wifi_quality": get_wifi_quality(),
    })


@app.route("/")
def dashboard():
    return send_from_directory(BASE_DIR, "dashboard.html")


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
