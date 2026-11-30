return {
	"obsidian-nvim/obsidian.nvim",
	version = "*",
	ft = "markdown",
	cmd = "Obsidian",
	opts = {
		legacy_commands = false,
		workspaces = { { name = "personal", path = vim.env.OBSIDIAN_VAULT or "~/Obsidian/obsidian-vault" } },
	},
}
