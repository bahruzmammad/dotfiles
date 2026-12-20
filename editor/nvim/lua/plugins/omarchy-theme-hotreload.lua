return {
	{
		name = "theme-hotreload",
		dir = vim.fn.stdpath("config"),
		lazy = false,
		priority = 1000,
		config = function()
			local transparencyFilePath = vim.fn.stdpath("config") .. "/plugin/after/transparency.lua"

			vim.api.nvim_create_autocmd("User", {
				pattern = "LazyReload",
				callback = function()
					package.loaded["plugins.theme"] = nil

					vim.schedule(function()
						local themeLoaded, themeSpec = pcall(require, "plugins.theme")
						if not themeLoaded then
							return
						end

						local themePluginName = nil
						for _, pluginSpec in ipairs(themeSpec) do
							if pluginSpec[1] and pluginSpec[1] ~= "LazyVim/LazyVim" then
								themePluginName = pluginSpec.name or pluginSpec[1]
								break
							end
						end

						vim.cmd("highlight clear")
						if vim.fn.exists("syntax_on") then
							vim.cmd("syntax reset")
						end

						vim.o.background = "dark"

						if themePluginName then
							local themePlugin = require("lazy.core.config").plugins[themePluginName]
							if themePlugin then
								local pluginDirectory = themePlugin.dir .. "/lua"
								require("lazy.core.util").walkmods(pluginDirectory, function(moduleName)
									package.loaded[moduleName] = nil
									package.preload[moduleName] = nil
								end)
							end
						end

						for _, pluginSpec in ipairs(themeSpec) do
							if pluginSpec[1] == "LazyVim/LazyVim" and pluginSpec.opts and pluginSpec.opts.colorscheme then
								local colorScheme = pluginSpec.opts.colorscheme
								local themePlugin = themePluginName and require("lazy.core.config").plugins[themePluginName]
								-- Reload a loaded theme plugin so setup() receives the new options.
								if themePlugin and themePlugin._.loaded then
									require("lazy.core.loader").reload(themePlugin)
								else
									require("lazy.core.loader").colorscheme(colorScheme)
								end

								vim.defer_fn(function()
									pcall(vim.cmd.colorscheme, colorScheme)
									vim.cmd("redraw!")

									if vim.fn.filereadable(transparencyFilePath) == 1 then
										vim.defer_fn(function()
											vim.cmd.source(transparencyFilePath)
											vim.api.nvim_exec_autocmds("ColorScheme", { modeline = false })
											vim.api.nvim_exec_autocmds("VimEnter", { modeline = false })
											vim.cmd("redraw!")
										end, 5)
									end
								end, 5)

								break
							end
						end
					end)
				end,
			})
		end,
	},
}
