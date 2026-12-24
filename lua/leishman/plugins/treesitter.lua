return {
	{
		"nvim-treesitter/nvim-treesitter",
		lazy = false, -- it does not support lazy-loading
		build = ":TSUpdate",
		config = function()
			require("nvim-treesitter").install({
				"bash",
				"c",
				"cpp",
				"diff",
				"html",
				"javascript",
				"jsdoc",
				"json",
				"lua",
				"luadoc",
				"luap",
				"markdown",
				"markdown_inline",
				"printf",
				"python",
				"query",
				"regex",
				"rust",
				"toml",
				"tsx",
				"typescript",
				"vim",
				"vimdoc",
				"xml",
				"yaml",
			})
			vim.api.nvim_create_autocmd("FileType", {
				callback = function()
					-- Errors for a filetype with no parser, which then keeps the regex highlighting.
					pcall(vim.treesitter.start)
				end,
			})
		end,
	},
}
