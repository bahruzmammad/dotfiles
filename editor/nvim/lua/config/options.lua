-- Options are automatically loaded before lazy.nvim startup.
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here.

-- Remote clipboard helper talks to Wayland/tmux/PowerShell; only run it on Linux
-- so macOS just uses the normal pbcopy/pbpaste provider.
if vim.fn.has("linux") == 1 then
  require("config.remote_clipboard").setup()
end

vim.opt.relativenumber = false
vim.g.autoformat = false
