#!/usr/bin/env python3
"""
Flint 1.0 for Windows — Fullscreen Native Edge WebView2 Workspace
Connects to https://api.flintos.app for Flint ID, Cloud Notes, Password Vault,
Device Sync, and Online License Activation.
"""

import os
import platform
import socket
import sys
import webbrowser
from pathlib import Path

try:
    import psutil
except ImportError:
    psutil = None

import webview


def resource_path(relative: str) -> Path:
    base = Path(getattr(sys, "_MEIPASS", Path(__file__).resolve().parent))
    return base / relative


class FlintWindowsBridge:
    """Exposed to the Flint UI via window.pywebview.api"""

    def __init__(self):
        self.window = None

    def get_system_stats(self) -> dict:
        hostname = socket.gethostname() or "Windows PC"
        cpu = psutil.cpu_percent(interval=0.1) if psutil else 12
        mem = psutil.virtual_memory().percent if psutil else 42
        batt_pct = 100
        plugged = True
        if psutil and hasattr(psutil, "sensors_battery"):
            b = psutil.sensors_battery()
            if b is not None:
                batt_pct = int(b.percent)
                plugged = bool(b.power_plugged)
        return {
            "hostname": hostname,
            "platform": f"Windows {platform.release()}",
            "cpu": int(cpu),
            "memory": int(mem),
            "battery": batt_pct,
            "plugged": plugged,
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
    ui_index = resource_path("ui/index.html")
    if not ui_index.exists():
        raise SystemExit(f"Missing UI entrypoint: {ui_index}")

    bridge = FlintWindowsBridge()
    win = webview.create_window(
        title="Flint 1.0",
        url=ui_index.as_uri(),
        js_api=bridge,
        fullscreen=True,
        background_color="#090c14",
    )
    bridge.window = win
    webview.start(debug=os.environ.get("FLINT_DEBUG") == "1")


if __name__ == "__main__":
    main()
