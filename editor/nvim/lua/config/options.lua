if vim.fn.has("linux") == 1 then
  require("config.remoteClipboard").setup()
end

vim.opt.relativenumber = false
vim.g.autoformat = false
