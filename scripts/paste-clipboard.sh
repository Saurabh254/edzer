#!/usr/bin/env bash
set -euo pipefail

# Wait for the Noctalia overlay panel to close and focus to return to the previous window.
sleep 0.25

is_terminal=false
if command -v niri >/dev/null 2>&1; then
  app_id="$(niri msg -j focused-window 2>/dev/null | sed -n 's/.*"app_id":"\([^"]*\)".*/\1/p' | head -n 1 || true)"
  case "${app_id,,}" in
    alacritty|kitty|foot|footclient|*wezterm*|*ghostty*|gnome-terminal*|konsole|xterm|urxvt|st)
      is_terminal=true
      ;;
  esac
fi

if command -v wtype >/dev/null 2>&1; then
  if [[ "$is_terminal" == "true" ]]; then
    wtype -M ctrl -M shift -k v -m shift -m ctrl
  else
    wtype -M ctrl -k v -m ctrl
  fi
fi
