return {
	"nvim-treesitter/nvim-treesitter",
	lazy = false,
	build = ":TSUpdate",
	config = function()
		require("nvim-treesitter").setup()
		local installing = false
		local function install_parsers()
			if not installing and vim.fn.executable("tree-sitter") == 1 then
				installing = true
				require("nvim-treesitter")
					.install({ "python", "markdown", "markdown_inline" })
					:await(function(err, success)
						installing = false
						if err then
							vim.notify("Parser installation failed: " .. tostring(err), vim.log.levels.ERROR)
						end
						if success then
							for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
								if vim.api.nvim_buf_is_loaded(buffer) and vim.bo[buffer].filetype == "python" then
									vim.treesitter.start(buffer, "python")
								end
							end
						end
					end)
			end
		end
		vim.api.nvim_create_autocmd("User", { pattern = "MasonToolsUpdateCompleted", callback = install_parsers })
		install_parsers()
	end,
}
