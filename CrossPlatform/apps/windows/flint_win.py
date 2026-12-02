#!/usr/bin/env python3
"""
Flint 1.0 for Windows — High-Performance Fullscreen Native Workspace
Uses a local loopback HTTP server (127.0.0.1) so localStorage, WebAudio, and
modern web APIs never fail under file:// restrictions in Edge WebView2, plus
a non-blocking Python bridge for live Windows telemetry, files, and Flint Cloud.
"""

import functools
import http.server
import json
import os
import platform
import socket
import subprocess
import sys
import threading
import urllib.error
import urllib.request
import webbrowser
from pathlib import Path

try:
    import psutil
except ImportError:
    psutil = None

import webview

API_BASE = "https://api.flintos.app"


def resource_path(relative: str) -> Path:
    base = Path(getattr(sys, "_MEIPASS", Path(__file__).resolve().parent))
    return base / relative


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, format, *args):
        pass


def start_local_ui_server(ui_dir: Path) -> tuple[http.server.ThreadingHTTPServer, int]:
    handler = functools.partial(QuietHandler, directory=str(ui_dir))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    port = server.server_address[1]
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    return server, port


class FlintWindowsBridge:
    """Non-blocking Python bridge exposed to the Flint UI via window.pywebview.api"""

    def __init__(self):
        self.window = None
        self._hostname = socket.gethostname() or "Windows PC"
        self._platform = f"Windows {platform.release()}"
        self._home = Path.home()
        if psutil:
            # Prime cpu_percent once so future interval=None calls never block
            try:
                psutil.cpu_percent(interval=None)
            except Exception:
                pass

    def get_system_stats(self) -> dict:
        cpu = 10
        mem = 40
        disk = 50
        batt_pct = 100
        plugged = True
        top_procs = []

        if psutil:
            try:
                cpu = int(round(psutil.cpu_percent(interval=None)))
            except Exception:
                pass
            try:
                mem = int(round(psutil.virtual_memory().percent))
            except Exception:
                pass
            try:
                disk_path = os.environ.get("SystemDrive", "C:") + os.sep if os.name == "nt" else "/"
                disk = int(round(psutil.disk_usage(disk_path).percent))
            except Exception:
                pass
            try:
                if hasattr(psutil, "sensors_battery"):
                    b = psutil.sensors_battery()
                    if b is not None:
                        batt_pct = int(b.percent)
                        plugged = bool(b.power_plugged)
            except Exception:
                pass
            try:
                procs = []
                for p in psutil.process_iter(["name", "memory_percent"]):
                    info = p.info
                    if info.get("name"):
                        procs.append((info.get("memory_percent") or 0.0, info["name"]))
                procs.sort(reverse=True)
                top_procs = [{"name": n, "mem": round(m, 1)} for m, n in procs[:6]]
            except Exception:
                pass

        return {
            "hostname": self._hostname,
            "platform": self._platform,
            "cpu": cpu,
            "memory": mem,
            "disk": disk,
            "battery": batt_pct,
            "plugged": plugged,
            "processes": top_procs,
        }

    def list_files(self, folder: str = "Desktop") -> dict:
        allowed = {
            "Desktop": self._home / "Desktop",
            "Documents": self._home / "Documents",
            "Downloads": self._home / "Downloads",
            "Pictures": self._home / "Pictures",
            "Home": self._home,
        }
        target = allowed.get(folder, self._home / "Desktop")
        if not target.exists():
            target = self._home
        items = []
        try:
            for entry in sorted(target.iterdir(), key=lambda p: (not p.is_dir(), p.name.lower()))[:60]:
                if entry.name.startswith("."):
                    continue
                size = 0
                if entry.is_file():
                    try:
                        size = entry.stat().st_size
                    except Exception:
                        pass
                items.append({
                    "name": entry.name,
                    "path": str(entry),
                    "is_dir": entry.is_dir(),
                    "size": size,
                })
        except Exception as exc:
            return {"folder": str(target), "items": [], "error": str(exc)}
        return {"folder": str(target), "items": items}

    def open_path(self, path_str: str) -> bool:
        try:
            p = Path(path_str)
            if not p.exists():
                return False
            if os.name == "nt":
                os.startfile(str(p))
            elif sys.platform == "darwin":
                subprocess.Popen(["open", str(p)])
            else:
                subprocess.Popen(["xdg-open", str(p)])
            return True
        except Exception:
            return False

    def launch_windows_tool(self, tool: str) -> bool:
        if os.name != "nt":
            return False
        mapping = {
            "explorer": ["explorer.exe"],
            "notepad": ["notepad.exe"],
            "calc": ["calc.exe"],
            "terminal": ["cmd.exe"],
            "settings": ["cmd.exe", "/c", "start", "ms-settings:"],
        }
        cmd = mapping.get(tool)
        if not cmd:
            return False
        try:
            subprocess.Popen(cmd, shell=False)
            return True
        except Exception:
            return False

    def api_request(self, method: str, path: str, body: dict | None = None, token: str = "") -> dict:
        """CORS-free proxy to https://api.flintos.app"""
        url = API_BASE + (path if path.startswith("/") else "/" + path)
        headers = {"Content-Type": "application/json", "User-Agent": "Flint-Windows/1.0"}
        if token:
            headers["Authorization"] = f"Bearer {token}"
        data = json.dumps(body).encode("utf-8") if body is not None else None
        req = urllib.request.Request(url, data=data, headers=headers, method=method.upper())
        try:
            with urllib.request.urlopen(req, timeout=10) as resp:
                raw = resp.read().decode("utf-8", errors="replace")
                return {"ok": True, "status": resp.status, "data": json.loads(raw) if raw else {}}
        except urllib.error.HTTPError as err:
            raw = err.read().decode("utf-8", errors="replace")
            try:
                parsed = json.loads(raw)
            except Exception:
                parsed = {"error": raw or f"HTTP {err.code}"}
            return {"ok": False, "status": err.code, "data": parsed}
        except Exception as exc:
            return {"ok": False, "status": 0, "data": {"error": str(exc)}}

    def get_weather(self) -> dict:
        try:
            req = urllib.request.Request(
                "https://wttr.in/?format=j1",
                headers={"User-Agent": "Flint-Windows/1.0"},
            )
            with urllib.request.urlopen(req, timeout=5) as resp:
                data = json.loads(resp.read().decode("utf-8", errors="replace"))
            cur = data["current_condition"][0]
            area = data.get("nearest_area", [{}])[0]
            city = (area.get("areaName") or [{"value": "Twoja lokalizacja"}])[0]["value"]
            return {
                "ok": True,
                "city": city,
                "temp_c": cur.get("temp_C", "18"),
                "feels_c": cur.get("FeelsLikeC", "17"),
                "humidity": cur.get("humidity", "55"),
                "wind_kmph": cur.get("windspeedKmph", "12"),
                "desc": (cur.get("weatherDesc") or [{"value": "Pogodnie"}])[0]["value"],
            }
        except Exception:
            return {
                "ok": False,
                "city": "Lokalnie",
                "temp_c": "18",
                "feels_c": "17",
                "humidity": "52",
                "wind_kmph": "10",
                "desc": "Pogodnie",
            }

    def toggle_fullscreen(self) -> bool:
        if self.window:
            self.window.toggle_fullscreen()
            return True
        return False

    def quit_app(self) -> bool:
        if self.window:
            self.window.destroy()
            return True
        return False

    def open_external(self, url: str) -> bool:
        if isinstance(url, str) and (url.startswith("https://") or url.startswith("http://")):
            webbrowser.open(url)
            return True
        return False


def main():
    ui_dir = resource_path("ui")
    ui_index = ui_dir / "index.html"
    if not ui_index.exists():
        raise SystemExit(f"Missing UI entrypoint: {ui_index}")

    server, port = start_local_ui_server(ui_dir)
    bridge = FlintWindowsBridge()

    win = webview.create_window(
        title="Flint 1.0",
        url=f"http://127.0.0.1:{port}/index.html",
        js_api=bridge,
        fullscreen=True,
        background_color="#090c14",
    )
    bridge.window = win
    try:
        webview.start(debug=os.environ.get("FLINT_DEBUG") == "1")
    finally:
        server.shutdown()


if __name__ == "__main__":
    main()
