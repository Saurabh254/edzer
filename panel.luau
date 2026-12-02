--!nonstrict
-- Edzer: Lightweight ProseFlow-inspired AI writing assistant panel for Noctalia Shell.

local presets = require("./lib/presets.luau")

local state = {
	sourceText = "",
	inputEpoch = 1,
	customPrompt = "",
	promptEpoch = 1,
	outputText = "",
	statusText = "",
	errorText = "",
	activePresetId = "",
	isStreaming = false,
	streamHandle = nil :: any,
	copied = false,
	isOpen = false,
	autoReplace = false,
	skipNextOnOpenLoad = false,
}

local function render()
	local modelName = noctalia.getConfig("model") or "bonsai"

	local presetButtonsRow1 = {}
	local presetButtonsRow2 = {}
	for i, item in ipairs(presets.ITEMS) do
		local isSelected = (state.activePresetId == item.id)
		local btn = ui.button({
			text = item.label,
			glyph = item.glyph,
			variant = if isSelected then "primary" else "secondary",
			tooltip = item.prompt .. " (" .. item.keyHint .. ")",
			flexGrow = 1,
			onClick = function()
				runPreset(item)
			end,
		})
		if i <= 3 then
			table.insert(presetButtonsRow1, btn)
		else
			table.insert(presetButtonsRow2, btn)
		end
	end

	local children = {
		-- Header
		ui.row({ gap = 8, align = "center" }, {
			ui.glyph({ name = "sparkles", size = 18, color = "primary" }),
			ui.label({ text = "Edzer", fontSize = 15, fontWeight = "bold", color = "on_surface" }),
			ui.column({
				paddingH = 8,
				paddingV = 2,
				radius = 6,
				fill = "surface_container",
			}, {
				ui.label({ text = tostring(modelName), fontSize = 11, color = "on_surface_variant" }),
			}),
			ui.spacer({}),
			ui.button({
				glyph = "settings",
				variant = "ghost",
				tooltip = "Plugin Settings",
				onClick = function()
					noctalia.openSettings()
				end,
			}),
			ui.button({
				glyph = "x",
				variant = "ghost",
				tooltip = "Close (Esc)",
				onClick = function()
					panel.close()
				end,
			}),
		}),

		-- Source text controls
		ui.row({ gap = 8, align = "center" }, {
			ui.label({ text = "Input Text", fontSize = 12, fontWeight = "bold", color = "on_surface" }),
			ui.spacer({}),
			ui.button({
				text = "Selection",
				glyph = "highlight",
				variant = "secondary",
				tooltip = "Load highlighted Wayland primary selection",
				onClick = function()
					loadFromSelection()
				end,
			}),
			ui.button({
				text = "Paste Clipboard",
				glyph = "clipboard",
				variant = "secondary",
				onClick = function()
					loadFromClipboard()
				end,
			}),
			ui.button({
				text = "Clear",
				glyph = "trash",
				variant = "ghost",
				onClick = function()
					stopStream()
					state.sourceText = ""
					state.outputText = ""
					state.errorText = ""
					state.statusText = ""
					state.activePresetId = ""
					state.copied = false
					state.inputEpoch += 1
					render()
				end,
			}),
		}),

		-- Source text input
		ui.input({
			key = "source-input-" .. tostring(state.inputEpoch),
			value = state.sourceText,
			placeholder = "Paste or type text to proofread, rewrite, summarize, or transform...",
			multiline = true,
			minHeight = 96,
			maxHeight = 180,
			onChange = function(text: string)
				state.sourceText = text
			end,
		}),

		-- Quick Presets
		ui.row({ gap = 6 }, presetButtonsRow1),
		ui.row({ gap = 6 }, presetButtonsRow2),

		-- Custom prompt row
		ui.row({ gap = 8, align = "center" }, {
			ui.input({
				key = "custom-prompt-" .. tostring(state.promptEpoch),
				value = state.customPrompt,
				placeholder = "Custom instruction (e.g. Translate to Spanish, Explain code)...",
				submitOnEnter = true,
				flexGrow = 1,
				onChange = function(text: string)
					state.customPrompt = text
				end,
				onSubmit = function(text: string)
					state.customPrompt = text
					runCustomPrompt()
				end,
			}),
			if state.isStreaming
				then ui.button({
					key = "stop-btn",
					text = "Stop",
					glyph = "player-stop",
					variant = "primary",
					onClick = function()
						stopStream()
						state.statusText = "Stopped"
						render()
					end,
				})
				else ui.button({
					key = "run-btn",
					text = "Run",
					glyph = "send",
					variant = "primary",
					tooltip = "Run custom instruction (Ctrl+Return)",
					onClick = function()
						runCustomPrompt()
					end,
				}),
		}),
	}

	-- Status / Error bar
	if state.errorText ~= "" then
		table.insert(
			children,
			ui.column({
				padding = 10,
				radius = 8,
				fill = "surface_container",
			}, {
				ui.label({ text = "Error: " .. state.errorText, fontSize = 12, wrap = true, color = "error" }),
			})
		)
	elseif state.statusText ~= "" then
		table.insert(children, ui.label({ text = state.statusText, fontSize = 11, color = "on_surface_variant" }))
	end

	-- Output area
	if state.outputText ~= "" then
		table.insert(children, ui.separator({}))
		table.insert(
			children,
			ui.row({ gap = 8, align = "center" }, {
				ui.label({ text = "Result", fontSize = 12, fontWeight = "bold", color = "on_surface" }),
				ui.spacer({}),
				ui.button({
					text = "Use as Input",
					glyph = "arrow-up",
					variant = "secondary",
					tooltip = "Replace input text with this result to chain another edit",
					disabled = state.isStreaming,
					onClick = function()
						state.sourceText = state.outputText
						state.inputEpoch += 1
						state.outputText = ""
						state.statusText = "Loaded result into input"
						state.copied = false
						render()
					end,
				}),
				ui.button({
					text = if state.copied then "Copied" else "Copy",
					glyph = if state.copied then "check" else "copy",
					variant = "secondary",
					onClick = function()
						local ok = noctalia.copyToClipboard(state.outputText, "text/plain")
						if ok then
							state.copied = true
							state.statusText = "Copied result to clipboard"
						else
							state.errorText = "Failed to copy to clipboard"
						end
						render()
					end,
				}),
				ui.button({
					text = "Replace",
					glyph = "replace",
					variant = "primary",
					tooltip = "Replace selected text in the previous window (Ctrl+R)",
					disabled = state.isStreaming,
					onClick = function()
						replaceSelection()
					end,
				}),
			})
		)
		table.insert(
			children,
			ui.scroll({ key = "output-scroll", flexGrow = 1 }, {
				ui.column({ padding = 10, radius = 8, fill = "surface_container" }, {
					ui.label({ text = state.outputText, fontSize = 13, wrap = true, color = "on_surface" }),
				}),
			})
		)
	end

	panel.render(ui.column({
		flexGrow = 1,
		gap = 10,
		padding = 14,
	}, children))
end

function stopStream()
	if state.streamHandle ~= nil then
		pcall(function()
			state.streamHandle.stop()
		end)
		state.streamHandle = nil
	end
	state.isStreaming = false
	state.autoReplace = false
end

function loadFromClipboard()
	local clip = noctalia.clipboardText()
	if clip ~= nil and clip ~= "" then
		state.sourceText = clip
		state.inputEpoch += 1
		state.errorText = ""
		state.statusText = "Loaded text from clipboard"
	else
		state.statusText = "Clipboard is empty"
	end
	render()
end

function loadFromSelection()
	if not noctalia.commandExists("wl-paste") then
		state.errorText = "wl-paste is required to read primary selection"
		render()
		return
	end
	noctalia.runAsync({ "wl-paste", "-p", "--no-newline" }, function(res)
		local out = if type(res) == "table" and type(res.stdout) == "string" then res.stdout else ""
		if out ~= "" then
			state.sourceText = out
			state.inputEpoch += 1
			state.errorText = ""
			state.statusText = "Loaded highlighted selection"
		else
			state.statusText = "Primary selection is empty"
		end
		render()
	end)
end

function replaceSelection()
	if state.outputText == "" or state.isStreaming then
		return
	end
	local ok = noctalia.copyToClipboard(state.outputText, "text/plain")
	if not ok then
		state.errorText = "Failed to copy result to clipboard"
		render()
		return
	end
	state.copied = true
	panel.close()
	if noctalia.commandExists("wtype") then
		noctalia.runAsync({ noctalia.pluginDir() .. "/scripts/paste-clipboard.sh" })
	else
		noctalia.notify("Edzer", "Copied to clipboard (install wtype for auto-paste)")
	end
end

local function normalizeApiUrl(rawUrl: string): string
	local url = noctalia.string.trim(rawUrl or "")
	if url == "" then
		return "http://127.0.0.1:18081/v1/chat/completions"
	end
	-- Strip trailing slash
	if string.sub(url, -1) == "/" then
		url = string.sub(url, 1, -2)
	end
	-- Convenience: allow base URLs like http://localhost:11434 or http://localhost:1234/v1
	if string.match(url, "^https?://[^/]+$") then
		return url .. "/v1/chat/completions"
	elseif string.sub(url, -3) == "/v1" then
		return url .. "/chat/completions"
	end
	return url
end

local function buildRequest(instruction: string, inputText: string, stream: boolean)
	local apiUrl = normalizeApiUrl(noctalia.getConfig("api_url") or "")
	local model = noctalia.getConfig("model") or "bonsai"
	local apiKey = noctalia.string.trim(noctalia.getConfig("api_key") or "")
	local systemPrompt = noctalia.getConfig("system_prompt")
		or "You are a concise, accurate writing assistant. Return only the transformed text without extra commentary unless asked."
	local temperature = noctalia.getConfig("temperature")
	if temperature == nil then
		temperature = 0.3
	end

	local headers = {
		"Content-Type: application/json",
	}
	if apiKey ~= "" then
		table.insert(headers, "Authorization: Bearer " .. apiKey)
	end

	local payload = {
		model = model,
		stream = stream,
		temperature = temperature,
		max_tokens = 512,
		messages = {
			{ role = "system", content = systemPrompt },
			{ role = "user", content = instruction .. "\n\n---\n\n" .. inputText },
		},
	}

	return {
		url = apiUrl,
		method = "POST",
		headers = headers,
		body = noctalia.json.encode(payload),
	}
end

local function stripThinkTags(text: string): string
	-- Remove completed <think>...</think> blocks emitted by reasoning models (e.g. Bonsai)
	local cleaned = string.gsub(text, "<think>.-</think>%s*", "")
	-- If a <think> block is still open during streaming, hide its partial contents
	local openIdx = string.find(cleaned, "<think>", 1, true)
	if openIdx ~= nil then
		cleaned = string.sub(cleaned, 1, openIdx - 1)
	end
	return noctalia.string.trim(cleaned)
end

local function extractDeltaText(decoded: any): string?
	if type(decoded) ~= "table" then
		return nil
	end
	if decoded.error ~= nil then
		if type(decoded.error) == "table" and decoded.error.message ~= nil then
			return nil
		end
	end
	local choices = decoded.choices
	if type(choices) == "table" and choices[1] ~= nil then
		local first = choices[1]
		if type(first.delta) == "table" and type(first.delta.content) == "string" then
			return first.delta.content
		end
		if type(first.message) == "table" and type(first.message.content) == "string" then
			return first.message.content
		end
	end
	-- Ollama /api/chat compatibility just in case user points there
	if type(decoded.message) == "table" and type(decoded.message.content) == "string" then
		return decoded.message.content
	end
	return nil
end

local function startTransform(instruction: string, presetId: string, headlessClipboard: boolean?)
	local inputText = noctalia.string.trim(state.sourceText)
	if headlessClipboard then
		inputText = noctalia.string.trim(noctalia.clipboardText() or "")
	end

	if inputText == "" then
		if headlessClipboard then
			noctalia.notifyError("Edzer", "Clipboard is empty")
		else
			state.errorText = "Please enter or paste some text first."
			render()
		end
		return
	end

	stopStream()
	state.activePresetId = presetId
	state.errorText = ""
	state.copied = false

	if headlessClipboard then
		local req = buildRequest(instruction, inputText, false)
		noctalia.notify("Edzer", "Processing clipboard...")
		noctalia.http(req, function(resp)
			if resp == nil or (resp.status ~= nil and resp.status >= 400) then
				local msg = if resp ~= nil and resp.error ~= nil then tostring(resp.error) else "HTTP request failed"
				noctalia.notifyError("Edzer", msg)
				return
			end
			local ok, decoded = pcall(noctalia.json.decode, resp.body or "")
			if not ok or type(decoded) ~= "table" then
				noctalia.notifyError("Edzer", "Invalid JSON response from LLM")
				return
			end
			local content = stripThinkTags(extractDeltaText(decoded) or "")
			if content == "" then
				noctalia.notifyError("Edzer", "Empty response from LLM")
				return
			end
			noctalia.copyToClipboard(content, "text/plain")
			noctalia.notify("Edzer", "Result copied to clipboard")
		end)
		return
	end

	state.outputText = ""
	state.statusText = "Generating..."
	state.isStreaming = true
	render()

	local req = buildRequest(instruction, inputText, true)
	local rawAccumulated = ""
	local rawFallbackBuffer = ""
	local gotSseDelta = false

	state.streamHandle = noctalia.httpStream(req, function(line: string)
		local trimmed = noctalia.string.trim(line)
		if trimmed == "" then
			return
		end

		if string.sub(trimmed, 1, 5) == "data:" then
			local dataStr = noctalia.string.trim(string.sub(trimmed, 6))
			if dataStr == "[DONE]" then
				return
			end
			local ok, decoded = pcall(noctalia.json.decode, dataStr)
			if ok and type(decoded) == "table" then
				if type(decoded.error) == "table" and decoded.error.message ~= nil then
					state.errorText = tostring(decoded.error.message)
					render()
					return
				end
				local delta = extractDeltaText(decoded)
				if delta ~= nil and delta ~= "" then
					gotSseDelta = true
					rawAccumulated ..= delta
					local visible = stripThinkTags(rawAccumulated)
					if visible == "" and string.find(rawAccumulated, "<think>", 1, true) ~= nil then
						state.statusText = "Thinking..."
					else
						state.statusText = "Generating..."
						state.outputText = visible
					end
					render()
				end
			end
		else
			-- Accumulate non-SSE lines in case the server returned a single JSON error or non-streamed body
			rawFallbackBuffer ..= line
		end
	end, function(res: any)
		state.isStreaming = false
		state.streamHandle = nil

		if type(res) == "table" then
			if res.ok == false then
				local statusStr = if res.status and res.status > 0 then (" (HTTP " .. tostring(res.status) .. ")") else ""
				state.errorText = "Request failed" .. statusStr .. ". Is llama-server running?"
				state.statusText = ""
				render()
				return
			elseif type(res.status) == "number" and res.status >= 400 then
				if rawFallbackBuffer ~= "" then
					local ok, decoded = pcall(noctalia.json.decode, rawFallbackBuffer)
					if ok and type(decoded) == "table" and type(decoded.error) == "table" and decoded.error.message ~= nil then
						state.errorText = tostring(decoded.error.message)
					else
						state.errorText = "HTTP " .. tostring(res.status)
					end
				else
					state.errorText = "HTTP " .. tostring(res.status)
				end
				state.statusText = ""
				render()
				return
			end
		elseif type(res) == "string" and res ~= "" then
			state.errorText = res
			state.statusText = ""
			render()
			return
		end

		if not gotSseDelta and rawFallbackBuffer ~= "" then
			local ok, decoded = pcall(noctalia.json.decode, rawFallbackBuffer)
			if ok and type(decoded) == "table" then
				if type(decoded.error) == "table" and decoded.error.message ~= nil then
					state.errorText = tostring(decoded.error.message)
				else
					local content = extractDeltaText(decoded)
					if content ~= nil then
						state.outputText = stripThinkTags(content)
					end
				end
			else
				state.errorText = rawFallbackBuffer
			end
		end

		if state.errorText == "" and state.outputText ~= "" then
			if state.autoReplace then
				state.autoReplace = false
				replaceSelection()
				return
			elseif noctalia.getConfig("auto_copy_result") == true then
				if noctalia.copyToClipboard(state.outputText, "text/plain") then
					state.copied = true
					state.statusText = "Done (copied to clipboard)"
				else
					state.statusText = "Done"
				end
			else
				state.statusText = "Done"
			end
		elseif state.errorText ~= "" then
			state.autoReplace = false
			state.statusText = ""
		else
			state.autoReplace = false
			state.statusText = "No output returned"
		end
		render()
	end)

	if state.streamHandle == nil then
		state.isStreaming = false
		state.errorText = "Could not start HTTP stream. Check api_url in settings."
		state.statusText = ""
		render()
	end
end

function runPreset(item: any)
	startTransform(item.prompt, item.id, false)
end

function runCustomPrompt()
	local prompt = noctalia.string.trim(state.customPrompt)
	if prompt == "" then
		state.errorText = "Enter a custom instruction or pick a preset above."
		render()
		return
	end
	startTransform(prompt, "custom", false)
end

function onOpen(_context: string)
	state.isOpen = true
	if state.skipNextOnOpenLoad then
		state.skipNextOnOpenLoad = false
		render()
		return
	end
	if noctalia.getConfig("auto_load_clipboard") ~= false then
		local clip = noctalia.clipboardText()
		if clip ~= nil and clip ~= "" then
			state.sourceText = clip
			state.inputEpoch += 1
		end
	end
	render()
end

function onClose()
	state.isOpen = false
	stopStream()
end

function onKey(spec: string, pressed: boolean)
	if not pressed then
		return
	end
	if spec == "Escape" then
		panel.close()
	elseif spec == "Ctrl+Return" then
		runCustomPrompt()
	elseif spec == "Ctrl+R" then
		replaceSelection()
	elseif spec == "Ctrl+1" and presets.ITEMS[1] then
		runPreset(presets.ITEMS[1])
	elseif spec == "Ctrl+2" and presets.ITEMS[2] then
		runPreset(presets.ITEMS[2])
	elseif spec == "Ctrl+3" and presets.ITEMS[3] then
		runPreset(presets.ITEMS[3])
	elseif spec == "Ctrl+4" and presets.ITEMS[4] then
		runPreset(presets.ITEMS[4])
	elseif spec == "Ctrl+5" and presets.ITEMS[5] then
		runPreset(presets.ITEMS[5])
	elseif spec == "Ctrl+6" and presets.ITEMS[6] then
		runPreset(presets.ITEMS[6])
	end
end

function onIpc(event: string, payload: string)
	if event == "quick-replace" then
		local clip = noctalia.clipboardText()
		if clip == nil or noctalia.string.trim(clip) == "" then
			noctalia.notifyError("Edzer", "No text selected")
			return
		end
		local actionId = if noctalia.string.trim(payload) ~= ""
			then payload
			else (noctalia.getConfig("quick_action") or "proofread")
		local preset = presets.findById(actionId) or presets.ITEMS[1]
		state.sourceText = clip
		state.inputEpoch += 1
		state.outputText = ""
		state.errorText = ""
		state.copied = false
		if not state.isOpen then
			state.skipNextOnOpenLoad = true
			noctalia.togglePanel("edzer/edzer:panel")
		end
		startTransform(preset.prompt, preset.id, false)
		state.autoReplace = true
	elseif event == "run" then
		local preset = presets.findById(payload)
		if preset ~= nil then
			startTransform(preset.prompt, preset.id, true)
		elseif noctalia.string.trim(payload) ~= "" then
			startTransform(payload, "custom", true)
		else
			noctalia.notifyError("Edzer", "Usage: run <proofread|rewrite|concise|expand|professional|summarize|custom prompt>")
		end
	elseif event == "open" then
		noctalia.togglePanel("edzer/edzer:panel")
	end
end

render()
