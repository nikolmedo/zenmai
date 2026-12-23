"""Watches the user's desktop for a few seconds and reports any visible Godot window."""
import ctypes
import time
from ctypes import wintypes

user32 = ctypes.windll.user32
seen = set()


@ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
def visit(handle, _):
    name = ctypes.create_unicode_buffer(200)
    user32.GetClassNameW(handle, name, 200)
    if user32.IsWindowVisible(handle) and "Engine" in name.value:
        title = ctypes.create_unicode_buffer(200)
        user32.GetWindowTextW(handle, title, 200)
        seen.add((name.value, title.value))
    return True


end = time.time() + 12
while time.time() < end:
    user32.EnumWindows(visit, 0)
    time.sleep(0.05)
print("visible Godot windows on user desktop:", seen or "none")
