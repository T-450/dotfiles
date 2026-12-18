#!/usr/bin/env python3
"""notification-control.sh: fuzzel menu for mako notification history and DND actions."""
import json
import os
import shutil
import subprocess


def field(n, key, default=""):
    val = n.get(key)
    if isinstance(val, dict) and "data" in val:
        val = val["data"]
    if val is None or val == "":
        return default
    return str(val)


def run(args, stdin_text=None):
    return subprocess.run(
        args,
        input=stdin_text,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        check=False,
    )


def get_history():
    if not shutil.which("makoctl"):
        return []
    res = run(["makoctl", "history", "-j"])
    try:
        data = json.loads(res.stdout or "[]")
    except json.JSONDecodeError:
        return []
    if isinstance(data, list):
        return [x for x in data if isinstance(x, dict)]
    out = []
    for item in data.get("data", []):
        if isinstance(item, list):
            out.extend(x for x in item if isinstance(x, dict))
        elif isinstance(item, dict):
            out.append(item)
    return out


def format_entry(n):
    app = field(n, "app-name") or field(n, "app_name", "Unknown")
    summary = field(n, "summary").replace("\n", " ").strip()
    body = field(n, "body").replace("\n", " ").strip()
    detail = f"{summary} — {body}" if summary and body else (summary or body)
    line = f"{app}: {detail}".strip() if detail else app
    return line[:87] + "..." if len(line) > 90 else line


def main():
    history = get_history()
    opt_clear = "  Dismiss All"
    opt_dismiss = "󰂛  Dismiss Last"
    opt_restore = "󰃢  Restore Last"
    opt_dnd = "󰂠  Toggle Do Not Disturb"
    sep = "────────────────────────"

    lines = [opt_clear, opt_dismiss, opt_restore, opt_dnd, sep]
    rendered = [format_entry(n) for n in history]
    lines.extend(rendered if rendered else ["(No recent notifications)"])

    fuzzel = os.path.expanduser("~/.config/waybar/scripts/fuzzel-menu.sh")
    res = run([fuzzel, "-d", "-l", "20", "-w", "50", "-p", "Notifications: "], "\n".join(lines))
    sel = res.stdout.strip()
    if not sel or sel in (sep, "(No recent notifications)"):
        return

    if sel in (opt_clear, opt_dismiss, opt_restore, opt_dnd):
        if not shutil.which("makoctl"):
            return
        if sel == opt_clear:
            run(["makoctl", "dismiss", "-a"])
        elif sel == opt_dismiss:
            run(["makoctl", "dismiss"])
        elif sel == opt_restore:
            run(["makoctl", "restore"])
        else:
            run(["makoctl", "mode", "-t", "do-not-disturb"])
    else:
        try:
            idx = rendered.index(sel)
        except ValueError:
            return
        n = history[idx]
        text = f"{field(n, 'summary')}\n{field(n, 'body')}".strip()
        run(["wl-copy"], text)
        run(["notify-send", "Copied", "Notification content copied to clipboard."])


if __name__ == "__main__":
    main()
