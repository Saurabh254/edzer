#!/usr/bin/env bash
set -euo pipefail

# Grab selected text from Wayland primary selection; if empty, fall back to copy shortcut.
selection=""
if command -v wl-paste >/dev/null 2>&1; then
  selection="$(wl-paste -p --no-newline 2>/dev/null || true)"
  if [[ -z "$selection" ]] && command -v wtype >/dev/null 2>&1; then
    # Give the user a moment to release Ctrl+Mod+E before synthesizing copy.
    sleep 0.12
    is_terminal=false
    if command -v niri >/dev/null 2>&1; then
      app_id="$(niri msg -j focused-window 2>/dev/null | sed -n 's/.*"app_id":"\([^"]*\)".*/\1/p' | head -n 1 || true)"
      case "${app_id,,}" in
        alacritty|kitty|foot|footclient|*wezterm*|*ghostty*|gnome-terminal*|konsole|xterm|urxvt|st)
          is_terminal=true
          ;;
      esac
    fi
    if [[ "$is_terminal" == "true" ]]; then
      wtype -M ctrl -M shift -k c -m shift -m ctrl 2>/dev/null || true
    else
      wtype -M ctrl -k c -m ctrl 2>/dev/null || true
    fi
    sleep 0.08
    selection="$(wl-paste --no-newline 2>/dev/null || true)"
  fi
fi

if [[ -z "$selection" ]]; then
  notify-send -a "Edzer" "Edzer" "No text selected" 2>/dev/null || true
  exit 0
fi

if command -v wl-copy >/dev/null 2>&1; then
  printf '%s' "$selection" | wl-copy --type text/plain
fi

# If the panel is closed, its Luau runtime isn't active yet; open it first then dispatch IPC.
if ! noctalia msg plugin edzer/edzer:panel all quick-replace >/dev/null 2>&1; then
  noctalia msg panel-toggle edzer/edzer:panel >/dev/null
  for _ in $(seq 1 30); do
    sleep 0.05
    if noctalia msg plugin edzer/edzer:panel all quick-replace >/dev/null 2>&1; then
      exit 0
    fi
  done
  notify-send -a "Edzer" "Edzer" "Edzer panel did not become ready in time" 2>/dev/null || true
  exit 1
fi
