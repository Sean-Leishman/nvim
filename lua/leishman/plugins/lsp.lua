return {
	{
		"williamboman/mason.nvim",
		build = ":MasonUpdate",
		commit = "4da89f3",
		config = function()
			require("mason").setup()
			-- Formatters for conform: mason-lspconfig only installs language servers.
			-- Not mason's is_installed(), which stays true after an install that was cut short.
			local missing = vim.tbl_filter(function(name)
				return vim.fn.executable(name) == 0
			end, { "ruff", "stylua" })
			if #missing > 0 then
				local registry = require("mason-registry")
				registry.refresh(function()
					for _, name in ipairs(missing) do
						registry.get_package(name):install()
					end
				end)
			end
		end,
	},
	{
		"williamboman/mason-lspconfig.nvim",
		dependencies = { "williamboman/mason.nvim", "neovim/nvim-lspconfig", "hrsh7th/cmp-nvim-lsp" },
		commit = "1a31f82",
		event = { "BufReadPre", "BufNewFile" },
		config = function()
			local lsp_capabilities = require("cmp_nvim_lsp").default_capabilities()
			local default_setup = function(server)
				vim.lsp.config(server, {
					capabilities = lsp_capabilities,
				})
			end
			require("mason-lspconfig").setup({
				ensure_installed = { "clangd", "lua_ls", "pyright", "rust_analyzer" },
				automatic_installation = true,
				handlers = {
					default_setup,
					lua_ls = function()
						vim.lsp.config("lua_ls", {
							capabilities = lsp_capabilities,
						})
					end,
				},
			})

			-- Enable the servers; Neovim auto-starts each one for its filetypes
			-- (filetypes come from nvim-lspconfig's bundled lsp/ configs). This
			-- replaces the old `:LspStart` autocmd: that command was removed
			-- upstream, so on nvim 0.11+ it errored with E492 on every file open
			-- and no LSP ever attached.
			vim.lsp.enable({ "clangd", "lua_ls", "pyright", "rust_analyzer" })
		end,
	},
	{
		"hrsh7th/nvim-cmp",
		event = "InsertEnter",
		dependencies = {
			"hrsh7th/cmp-buffer",
			"hrsh7th/cmp-path",
			"saadparwaiz1/cmp_luasnip",
			"rafamadriz/friendly-snippets",
			"onsails/lspkind.nvim",
			"L3MON4D3/LuaSnip",
			"hrsh7th/cmp-nvim-lsp-signature-help",
		},
		config = function()
			local cmp = require("cmp")
			local luasnip = require("luasnip")
			local lspkind = require("lspkind")
			require("luasnip.loaders.from_vscode").lazy_load()

			cmp.setup({
				snippet = {
					expand = function(args)
						luasnip.lsp_expand(args.body)
					end,
				},
				window = {
					completion = cmp.config.window.bordered(),
					documentation = cmp.config.window.bordered(),
				},
				mapping = cmp.mapping.preset.insert({
					["<C-k>"] = cmp.mapping.select_prev_item(),
					["<C-j>"] = cmp.mapping.select_next_item(),
					["<C-u>"] = cmp.mapping.scroll_docs(-4),
					["<C-d>"] = cmp.mapping.scroll_docs(4),
					["<C-Space>"] = cmp.mapping.complete(),
					["<C-e>"] = cmp.mapping.abort(),
					["<Enter>"] = cmp.mapping.confirm({ select = true }),
						-- Jump between snippet placeholders (clangd's `vector<typename>`
						-- or a function's arg1 -> arg2), and select-next when the menu is
						-- open. `s` mode is required: a selected placeholder is select mode.
						["<Tab>"] = cmp.mapping(function(fallback)
							if cmp.visible() then
								cmp.select_next_item()
							elseif luasnip.locally_jumpable(1) then
								luasnip.jump(1)
							else
								fallback()
							end
						end, { "i", "s" }),
						["<S-Tab>"] = cmp.mapping(function(fallback)
							if cmp.visible() then
								cmp.select_prev_item()
							elseif luasnip.locally_jumpable(-1) then
								luasnip.jump(-1)
							else
								fallback()
							end
						end, { "i", "s" }),
				}),

				-- Two groups: LSP + snippets win; buffer/path only fill in when the
				-- first group is empty. Keeps clangd results from being diluted by
				-- plain buffer-word matches.
				sources = cmp.config.sources({
					{ name = "nvim_lsp" },
					{ name = "nvim_lsp_signature_help" },
					{ name = "luasnip" },
				}, {
					{ name = "buffer", keyword_length = 3 },
					{ name = "path" },
				}),
				formatting = {
					format = lspkind.cmp_format({
						maxwidth = 150,
						ellipsis_char = "...",
					}),
				},
				experimental = { ghost_text = true },
			})
		end,
	},
	{
		"neovim/nvim-lspconfig",
		dependencies = { "hrsh7th/cmp-nvim-lsp" },
		config = function()
			vim.keymap.set("n", "gl", "<cmd>lua vim.diagnostic.open_float()<cr>")
			vim.keymap.set("n", "[d", "<cmd>lua vim.diagnostic.goto_prev()<cr>")
			vim.keymap.set("n", "]d", "<cmd>lua vim.diagnostic.goto_next()<cr>")

			vim.keymap.set("n", "K", "<cmd>lua vim.lsp.buf.hover()<cr>", opts)
			-- Lists of places open in a Telescope popup with a preview, not the quickfix
			-- window; a single result is jumped to. File names only, so the code fits: the
			-- preview's title has the path.
			for lhs, list in pairs({
				gd = "lsp_definitions",
				gi = "lsp_implementations",
				gri = "lsp_implementations",
				go = "lsp_type_definitions",
				grt = "lsp_type_definitions",
				grr = "lsp_references",
				gO = "lsp_document_symbols",
			}) do
				vim.keymap.set("n", lhs, function()
					require("telescope.builtin")[list]({ path_display = { "tail" }, trim_text = true })
				end, { desc = "Telescope " .. list })
			end
			-- Telescope has no list of declarations: show it the quickfix list.
			vim.keymap.set("n", "gD", function()
				vim.lsp.buf.declaration({
					on_list = function(list)
						vim.fn.setqflist({}, " ", list)
						if #list.items == 1 then
							return vim.cmd.cfirst()
						end
						require("telescope.builtin").quickfix({ prompt_title = list.title, path_display = { "tail" }, trim_text = true })
					end,
				})
			end, { desc = "Declaration" })
			-- `gr` (references) is intentionally NOT mapped: Neovim 0.11 ships a
			-- built-in `grr` for references, and a custom `gr` mapping just shadows
			-- the `gr*` prefix (grr/gra/grn/gri/grt), adding a timeoutlen delay.
			vim.keymap.set("n", "gs", "<cmd>lua vim.lsp.buf.signature_help()<cr>", opts)
			vim.keymap.set("n", "<F2>", "<cmd>lua vim.lsp.buf.rename()<cr>", opts)
			vim.keymap.set({ "n", "x" }, "<F3>", "<cmd>lua vim.lsp.buf.format({async=true})<cr>", opts)
			vim.keymap.set("n", "<F4>", "<cmd>lua vim.lsp.buf.code_action()<cr>", opts)

			-- clangd: smart compile_commands.json discovery + rich flag set.
			-- Ported from the old after/plugin/lsp.lua (pre lazy.nvim migration).
			local function find_compile_commands_recursive(dir, max_depth)
				max_depth = max_depth or 3
				if max_depth <= 0 then
					return nil
				end

				local candidates = {
					dir .. "/compile_commands.json",
					dir .. "/build/compile_commands.json",
					dir .. "/build/debug/compile_commands.json",
					dir .. "/build/release/compile_commands.json",
					dir .. "/out/build/debug/compile_commands.json",
					dir .. "/out/build/release/compile_commands.json",
					dir .. "/build/clang19-debug/compile_commands.json",
					dir .. "/build/clang19-release/compile_commands.json",
					dir .. "/.build/compile_commands.json",
					dir .. "/cmake-build-debug/compile_commands.json",
					dir .. "/cmake-build-release/compile_commands.json",
				}

				for _, path in ipairs(candidates) do
					if vim.fn.filereadable(path) == 1 then
						return vim.fn.fnamemodify(path, ":h")
					end
				end

				local parent = vim.fn.fnamemodify(dir, ":h")
				if parent ~= dir then
					return find_compile_commands_recursive(parent, max_depth - 1)
				end

				return nil
			end

			local clangd_root_markers = {
				".git",
				".hg",
				".svn",
				"CMakeLists.txt",
				"Makefile",
				"makefile",
				".clangd",
				".clang-format",
				".clang-tidy",
				"compile_commands.json",
				"compile_flags.txt",
				"configure.ac",
				"configure.in",
				"meson.build",
				"BUILD.bazel",
				"WORKSPACE",
			}

			local function get_project_root(bufnr)
				local bufname = vim.api.nvim_buf_get_name(bufnr or 0)
				local dirname = vim.fn.fnamemodify(bufname, ":p:h")

				local function find_root(path)
					for _, pattern in ipairs(clangd_root_markers) do
						if vim.fn.glob(path .. "/" .. pattern) ~= "" then
							return path
						end
					end
					local parent = vim.fn.fnamemodify(path, ":h")
					if parent == path then
						return nil
					end
					return find_root(parent)
				end

				return find_root(dirname) or dirname
			end

			local function build_clangd_cmd(bufnr)
				local project_root = get_project_root(bufnr)
				local compile_commands_dir = find_compile_commands_recursive(project_root)

				-- Prefer mason's clangd (kept up to date) over a possibly ancient
				-- system clangd on PATH.
				local clangd_bin = "clangd"
				local mason_clangd = vim.fn.expand("$HOME/.local/share/nvim/mason/bin/clangd")
				if vim.fn.executable(mason_clangd) == 1 then
					clangd_bin = mason_clangd
				end

				local cmd = {
					clangd_bin,
					"--background-index",
					"--clang-tidy",
					"--header-insertion=iwyu",
					"--completion-style=detailed",
					"--function-arg-placeholders",
					"--fallback-style=llvm",
					"--all-scopes-completion",
					"--log=verbose",
					"--pretty",
					"--pch-storage=memory",
					"--query-driver=/usr/bin/clang*,/usr/local/bin/clang*",
				}

				if compile_commands_dir then
					table.insert(cmd, "--compile-commands-dir=" .. compile_commands_dir)
				end
				-- No compile_commands.json: clangd falls back to its own heuristics
				-- plus the compilers found via --query-driver. (The old
				-- "--extra-arg=-I<dir>" fallback was invalid — --extra-arg is a
				-- clang-tidy flag, not a clangd one, and made clangd exit on start.)

				return cmd
			end

			local function set_clangd_config(bufnr)
				vim.lsp.config("clangd", {
					cmd = build_clangd_cmd(bufnr),
					root_markers = clangd_root_markers,
					init_options = {
						usePlaceholders = true,
						completeUnimported = true,
						clangdFileStatus = true,
					},
				})
			end

			-- Initial config (buffer 0); refreshed per-project below.
			set_clangd_config(0)

			-- Recompute the clangd cmd for the current buffer's project BEFORE the
			-- filetype autocmd (BufRead/BufNewFile) fires `LspStart clangd`. This
			-- replaces the old lspconfig `on_new_config` hook.
			vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile" }, {
				pattern = { "*.c", "*.cc", "*.cpp", "*.cxx", "*.h", "*.hpp", "*.hxx" },
				callback = function(ev)
					set_clangd_config(ev.buf)
				end,
			})

			-- clangd buffer-local keymaps + helper commands.
			vim.api.nvim_create_autocmd("LspAttach", {
				callback = function(ev)
					local client = vim.lsp.get_client_by_id(ev.data.client_id)
					if not client or client.name ~= "clangd" then
						return
					end
					local bufnr = ev.buf
					local bufopts = { buffer = bufnr, silent = true }

					vim.keymap.set("n", "<space>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", bufopts)
					vim.keymap.set("n", "<space>ct", function()
						vim.lsp.buf.typehierarchy("subtypes")
					end, bufopts)

					vim.api.nvim_buf_create_user_command(bufnr, "ClangdFindCompileCommands", function()
						local project_root = get_project_root(bufnr)
						local dir = find_compile_commands_recursive(project_root)
						if dir then
							print("Found compile_commands.json in: " .. dir)
							local file = dir .. "/compile_commands.json"
							local out = vim.fn.system(
								"jq length " .. vim.fn.shellescape(file) .. " 2>/dev/null || echo 'Cannot read file'"
							)
							print("Number of compilation units: " .. vim.trim(out))
						else
							print("No compile_commands.json found in project")
							print(
								"Try: cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && ln -sf build/compile_commands.json ."
							)
						end
					end, {})
				end,
			})
			vim.lsp.config("clang-format", {})
			vim.lsp.config("rust_analyzer", {})
			vim.lsp.config("pyright", {
				on_attach = on_attach,
				settings = {
					python = {
						analysis = {
							autoSearchPaths = true,
							useLibraryCodeForTypes = true,
						},
					},
				},
			})
		end,
	},
}
