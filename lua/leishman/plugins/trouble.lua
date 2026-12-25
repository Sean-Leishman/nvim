return {
	{
		"folke/trouble.nvim",
		cmd = "Trouble",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		-- A popup with a preview beside it, laid out like Telescope's, instead of a split.
		opts = {
			focus = true,
			win = { type = "float", border = "rounded", title = " Trouble ", position = { 0.5, 0.1 }, size = { width = 0.4, height = 0.8 } },
			preview = { type = "float", border = "rounded", title = " Preview ", position = { 0.5, 0.9 }, size = { width = 0.38, height = 0.8 } },
			keys = { ["<cr>"] = "jump_close", ["<esc>"] = "close" },
			modes = { symbols = { focus = true, win = { position = { 0.5, 0.1 } } } }, -- its own default is a right-hand split
		},
		keys = {
			{ "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", desc = "Diagnostics (Trouble)" },
			{
				"<leader>xX",
				"<cmd>Trouble diagnostics toggle filter.buf=0<cr>",
				desc = "Buffer diagnostics (Trouble)",
			},
			{ "<leader>xs", "<cmd>Trouble symbols toggle<cr>", desc = "Symbols (Trouble)" },
			{ "<leader>xq", "<cmd>Trouble qflist toggle<cr>", desc = "Quickfix list (Trouble)" },
			{ "<leader>xl", "<cmd>Trouble loclist toggle<cr>", desc = "Location list (Trouble)" },
		},
	},
}
