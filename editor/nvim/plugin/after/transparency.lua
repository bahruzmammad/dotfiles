local function clearHighlightBackground(highlightName)
	local success, highlight = pcall(vim.api.nvim_get_hl, 0, { name = highlightName, link = false })
	if success then
		highlight.bg = nil
		vim.api.nvim_set_hl(0, highlightName, highlight)
	end
end

local transparentGroups = {
	"Normal",
	"NormalFloat",
	"FloatBorder",
	"Pmenu",
	"Terminal",
	"EndOfBuffer",
	"FoldColumn",
	"Folded",
	"SignColumn",
	"LineNr",
	"CursorLineNr",
	"StatusLine",
	"StatusLineNC",
	"NormalNC",
	"WhichKeyFloat",
	"TelescopeBorder",
	"TelescopeNormal",
	"TelescopePromptBorder",
	"TelescopePromptTitle",
	"NeoTreeNormal",
	"NeoTreeNormalNC",
	"NeoTreeVertSplit",
	"NeoTreeWinSeparator",
	"NeoTreeEndOfBuffer",
	"NvimTreeNormal",
	"NvimTreeVertSplit",
	"NvimTreeEndOfBuffer",
	"NotifyINFOBody",
	"NotifyERRORBody",
	"NotifyWARNBody",
	"NotifyTRACEBody",
	"NotifyDEBUGBody",
	"NotifyINFOTitle",
	"NotifyERRORTitle",
	"NotifyWARNTitle",
	"NotifyTRACETitle",
	"NotifyDEBUGTitle",
	"NotifyINFOBorder",
	"NotifyERRORBorder",
	"NotifyWARNBorder",
	"NotifyTRACEBorder",
	"NotifyDEBUGBorder",
}

-- Keep the CursorLine background behind the file tree selection.
local cursorLineHighlight = vim.api.nvim_get_hl(0, { name = "CursorLine", link = false })
if cursorLineHighlight.bg then
	vim.api.nvim_set_hl(0, "NeoTreeCursorLine", { bg = cursorLineHighlight.bg })
end
table.insert(transparentGroups, "CursorLine")

for _, highlightName in ipairs(transparentGroups) do
	clearHighlightBackground(highlightName)
end
