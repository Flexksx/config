return {
	"WhoIsSethDaniel/mason-tool-installer.nvim",
	lazy = false,
	dependencies = { { "mason-org/mason.nvim", opts = {} } },
	opts = { ensure_installed = { "ruff", "ty", "tsc", "tree-sitter-cli" } },
}
