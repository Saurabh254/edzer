# Edzer

A lightweight, [ProseFlow](https://github.com/LSXPrime/ProseFlow)-inspired AI writing assistant plugin for **Noctalia Shell**.

## Features

- **Floating AI Panel (`[[panel]]`)**: Proofread, rewrite, condense, expand, make professional, summarize, or run any custom instruction on clipboard/selected text with live streaming output.
- **Select & Replace Shortcut**: Select text in any Wayland app, press your hotkey (e.g. `Ctrl+Mod+E` in Niri), and Edzer automatically edits and pastes the result over your selection.
- **Control Center Shortcut (`[[shortcut]]`) & Bar Widget (`[[widget]]`)**: One-click access to toggle the panel or open settings.
- **Lightweight Configuration**: Uses Noctalia's native `[[setting]]` schema—works out of the box with local `llama.cpp` (`llama-server` / Bonsai GGUF) and supports `api_key` for cloud OpenAI-compatible endpoints (OpenAI, Groq, OpenRouter, etc.).

## Requirements

- [Noctalia Shell](https://noctalia.dev) (`plugin_api >= 43`)
- An OpenAI-compatible `/v1/chat/completions` endpoint (e.g. `llama-server`, Ollama, OpenAI, Groq)
- Optional (for Select & Replace on Wayland): `wl-clipboard` (`wl-paste`, `wl-copy`) and `wtype`

## Installation

Clone into Noctalia's local plugins directory:

```bash
mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/noctalia/plugins"
git clone https://github.com/Saurabh254/edzer.git "${XDG_DATA_HOME:-$HOME/.local/share}/noctalia/plugins/edzer"
```

Enable **Edzer** (`edzer/edzer`) in **Noctalia Settings → Plugins** or via CLI:

```bash
noctalia msg plugins enable edzer/edzer
```

## Configuration

Open **Noctalia Settings → Plugins → Edzer**:

| Setting | Default | Description |
| --- | --- | --- |
| `api_url` | `http://127.0.0.1:18081/v1/chat/completions` | OpenAI-compatible chat completions URL (`llama-server`, OpenAI, Groq, etc.) |
| `model` | `bonsai` | Model name (`bonsai` for local `llama-server`, or e.g. `gpt-4o-mini` for cloud APIs) |
| `api_key` | `""` | Bearer token (leave empty for local models) |
| `system_prompt` | Concise assistant prompt | Base system instruction |
| `temperature` | `0.3` | Sampling temperature (`0.0` – `2.0`) |
| `auto_load_clipboard` | `true` | Auto-load clipboard text when opening the panel |
| `auto_copy_result` | `false` | Auto-copy generated result to clipboard |
| `quick_action` | `proofread` | Preset automatically run by the Select & Replace shortcut |

### Local Bonsai Models with `llama.cpp` (No API Key)

**Prism ML Bonsai** GGUF models run directly via `llama-server` with low memory usage and no `api_key`:

```bash
llama-server -hf prism-ml/Bonsai-8B-gguf --host 127.0.0.1 --port 18081 -c 2048 -ngl 99
```

Reasoning `<think>...</think>` blocks are automatically stripped so only the clean transformed text is shown and copied.

### Cloud Models (With `api_key`)

Set `api_key` in **Noctalia Settings → Plugins → Edzer** to automatically send `Authorization: Bearer <api_key>`:

- **OpenAI**: `api_url = "https://api.openai.com/v1/chat/completions"`, `model = "gpt-4o-mini"`
- **Groq**: `api_url = "https://api.groq.com/openai/v1/chat/completions"`, `model = "llama-3.3-70b-versatile"`

## Shortcuts & IPC

### Select & Replace (`Ctrl+Mod+E` in Niri)

Add to your Niri `binds { ... }` config:

```kdl
Mod+CTRL+E hotkey-overlay-title="Edzer AI: Edit Selection" { spawn "~/.local/share/noctalia/plugins/edzer/scripts/edit-selection.sh"; }
```

1. Select text in any app and press `Ctrl+Mod+E`.
2. Edzer opens, runs `quick_action` (default: `proofread`), and automatically replaces your selection when finished (press `Esc` or **Stop** to cancel).
3. For manual presets or custom prompts, open the panel normally from the Bar, Control Center, or `noctalia msg panel-toggle edzer/edzer:panel`.

### Headless Clipboard Shortcuts

Run a preset directly on your clipboard without opening the panel:

```bash
noctalia msg plugin edzer/edzer:panel all run proofread
noctalia msg plugin edzer/edzer:panel all run rewrite
noctalia msg plugin edzer/edzer:panel all run concise
noctalia msg plugin edzer/edzer:panel all run summarize
```

### In-Panel Hotkeys

- `Esc`: Close panel
- `Ctrl+1` .. `Ctrl+6`: Run presets (`Proofread`, `Rewrite`, `Concise`, `Expand`, `Professional`, `Summarize`)
- `Ctrl+Return` (or `Enter` in the custom instruction field): Run custom instruction
- `Ctrl+R`: Replace selected text in the previous window

## License

MIT
