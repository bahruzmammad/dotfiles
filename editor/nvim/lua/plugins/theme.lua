local omarchyThemePath = vim.fn.expand("~/.local/state/omarchy/current/theme/neovim.lua")

if vim.fn.filereadable(omarchyThemePath) == 1 then
  local themeLoaded, themeSpec = pcall(dofile, omarchyThemePath)
  if themeLoaded and type(themeSpec) == "table" then
    return themeSpec
  end
end

return {
  { "ellisonleao/gruvbox.nvim" },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "gruvbox",
    },
  },
}
