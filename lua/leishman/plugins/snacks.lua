-- The image module: renders images and ```mermaid blocks (via mmdc) in markdown
-- buffers. Needs a kitty-graphics terminal and tmux allow-passthrough.
-- The picker module: only for vim.ui.select, so code actions (gra, <F4>) and other
-- menus are a popup. Files, grep and LSP lists stay with Telescope.
return {
	"folke/snacks.nvim",
	priority = 1000,
	lazy = false,
	init = function()
		-- Inside tmux, snacks' terminal query is answered by tmux, not the outer
		-- terminal; ask tmux which terminal the client is so snacks can use it.
		if not vim.env.TMUX then
			return
		end
		local term = vim.fn.system({ "tmux", "display", "-p", "#{client_termtype}" }):lower()
		for _, name in ipairs({ "kitty", "ghostty", "wezterm" }) do
			if term:find(name, 1, true) then
				vim.env["SNACKS_" .. name:upper()] = "true"
			end
		end
	end,
	opts = {
		image = { enabled = true },
		picker = { enabled = true },
	},
}
