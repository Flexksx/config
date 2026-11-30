vim.g.mapleader = " "

vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_python3_provider = 0

vim.opt.number = true
vim.opt.relativenumber = true

local lazy_path = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazy_path) then
	vim.notify("lazy.nvim is missing. Run chezmoi apply.", vim.log.levels.ERROR)
	return
end
vim.opt.rtp:prepend(lazy_path)

require("lazy").setup({ { import = "plugins" } }, { lockfile = vim.fn.stdpath("data") .. "/lazy-lock.json" })
