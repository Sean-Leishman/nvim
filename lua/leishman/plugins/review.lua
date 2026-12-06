-- Code review of agent diffs and GitLab MRs with LSP: Sean-Leishman/tuicr-review.nvim.
-- Uses the local checkout in ~/Projects when present (to hack on it), else clones over SSH
-- (the repo is private).
local dev = vim.fn.expand("~/Projects/tuicr-review.nvim")
return {
	"Sean-Leishman/tuicr-review.nvim",
	url = "git@github.com:Sean-Leishman/tuicr-review.nvim.git",
	dir = vim.uv.fs_stat(dev) and dev or nil,
	lazy = false, -- tuicr-popup starts `nvim +Review`, which needs the commands at startup
	config = function()
		require("tuicr_review").setup()
	end,
}
