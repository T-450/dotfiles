#!/usr/bin/env python3
"""notification-control.sh: fuzzel menu for mako notification history and DND actions."""
import json
import os
import subprocess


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
    res = run(["makoctl", "history"])
    try:
        data = json.loads(res.stdout or "{}")
    except json.JSONDecodeError:
        return []
    out = []
    for item in data.get("data", []):
        if isinstance(item, list):
            out.extend(item)
        elif isinstance(item, dict):
            out.append(item)
    return out


def format_entry(n):
    app = n.get("app-name", "Unknown")
    summary = str(n.get("summary", "")).replace("\n", " ")
    body = str(n.get("body", "")).replace("\n", " ")
    line = f"{app}: {summary} - {body}"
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

    if sel == opt_clear:
        run(["makoctl", "dismiss", "-a"])
    elif sel == opt_dismiss:
        run(["makoctl", "dismiss"])
    elif sel == opt_restore:
        run(["makoctl", "restore"])
    elif sel == opt_dnd:
        run(["makoctl", "mode", "-t", "do-not-disturb"])
    else:
        try:
            idx = rendered.index(sel)
        except ValueError:
            return
        n = history[idx]
        text = f"{n.get('summary', '')}\n{n.get('body', '')}".strip()
        run(["wl-copy"], text)
        run(["notify-send", "Copied", "Notification content copied to clipboard."])


if __name__ == "__main__":
    main()
