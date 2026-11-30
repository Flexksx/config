return {
	"neovim/nvim-lspconfig",
	lazy = false,
	config = function()
		vim.lsp.enable({ "nixd", "lua_ls", "ruff", "ty", "tsc" })

		vim.api.nvim_create_autocmd("LspAttach", {
			callback = function(event)
				local client = vim.lsp.get_client_by_id(event.data.client_id)
				if client and client.name == "ty" then
					vim.lsp.completion.enable(true, client.id, event.buf, { autotrigger = true })
				end
			end,
		})

		vim.api.nvim_create_autocmd("FileType", {
			pattern = "python",
			callback = function(event)
				if pcall(vim.treesitter.language.add, "python") then
					vim.treesitter.start(event.buf, "python")
				end
				vim.keymap.set("n", "<leader>f", function()
					vim.lsp.buf.format({ bufnr = event.buf, name = "ruff" })
				end, { buffer = event.buf, desc = "Format with Ruff" })
			end,
		})
	end,
}
