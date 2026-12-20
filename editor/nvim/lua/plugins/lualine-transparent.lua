-- Clear the auto theme backgrounds so the terminal background shows through.
return {
	"nvim-lualine/lualine.nvim",
	opts = function(_, opts)
		opts.options = opts.options or {}
		opts.options.theme = function()
			local theme = require("lualine.utils.loader").load_theme("auto")
			for _, modeTheme in pairs(theme) do
				for _, sectionName in ipairs({ "b", "c" }) do
					if modeTheme[sectionName] then
						modeTheme[sectionName].bg = "None"
					end
				end
			end
			return theme
		end
	end,
}
