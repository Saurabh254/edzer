--!nonstrict
-- Built-in writing presets for Edzer.

local M = {}

M.ITEMS = {
	{
		id = "proofread",
		label = "Proofread",
		glyph = "check",
		keyHint = "Ctrl+1",
		prompt = "Fix any spelling, grammar, punctuation, and awkward phrasing errors while preserving the original meaning and tone.",
	},
	{
		id = "rewrite",
		label = "Rewrite",
		glyph = "sparkles",
		keyHint = "Ctrl+2",
		prompt = "Rewrite the text to improve clarity, flow, and readability while keeping the core message intact.",
	},
	{
		id = "concise",
		label = "Concise",
		glyph = "compress",
		keyHint = "Ctrl+3",
		prompt = "Make the text significantly more concise and direct without losing any essential information.",
	},
	{
		id = "expand",
		label = "Expand",
		glyph = "arrows-maximize",
		keyHint = "Ctrl+4",
		prompt = "Expand on the text with clear, helpful detail and well-structured prose.",
	},
	{
		id = "professional",
		label = "Professional",
		glyph = "briefcase",
		keyHint = "Ctrl+5",
		prompt = "Rewrite the text in a polished, clear, and professional tone.",
	},
	{
		id = "summarize",
		label = "Summarize",
		glyph = "list",
		keyHint = "Ctrl+6",
		prompt = "Summarize the text into clear, concise bullet points capturing the key takeaways.",
	},
}

function M.findById(id: string)
	local target = string.lower(id or "")
	for _, item in ipairs(M.ITEMS) do
		if item.id == target then
			return item
		end
	end
	return nil
end

return M
