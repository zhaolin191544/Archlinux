#!/bin/bash
# Toggle the top waybar or the bottom dock.
# Killing the process (instead of SIGUSR1) drops the layer-shell surface,
# so niri-glass has nothing left to draw a liquid-glass rim around.
# setsid detaches the restarted bar from this short-lived shell.
set -u

# The Quickshell desktop hides its own surfaces; waybar is only the fallback.
if systemctl --user -q is-active desktop-shell.service; then
    case "${1:-}" in
        top) call=toggleBar ;;
        dock) call=toggleDock ;;
        *) echo "usage: $0 top|dock" >&2; exit 2 ;;
    esac
    exec qs ipc -p "$HOME/.config/quickshell/desktop/shell" call shell "$call"
fi

top_running() {
    # Exact command line: the dock's argv is longer than "waybar".
    pgrep -x -f waybar >/dev/null
}

dock_pattern='waybar -c @HOME@/.config/waybar/config-dock.jsonc -s @HOME@/.config/waybar/style-dock.css'

dock_running() {
    pgrep -x -f "$dock_pattern" >/dev/null
}

case "${1:-}" in
    top)
        if top_running; then
            pkill -SIGTERM -x -f waybar
        else
            setsid -f waybar >/dev/null 2>&1
        fi
        ;;
    dock)
        if dock_running; then
            pkill -SIGTERM -x -f "$dock_pattern"
        else
            setsid -f waybar \
                -c @HOME@/.config/waybar/config-dock.jsonc \
                -s @HOME@/.config/waybar/style-dock.css \
                >/dev/null 2>&1
        fi
        ;;
    *)
        echo "usage: $0 top|dock" >&2
        exit 2
        ;;
esac
