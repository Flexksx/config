local config = vim.fn.expand("~/.config/nvim")
vim.opt.runtimepath:prepend(config)
dofile(config .. "/init.lua")
