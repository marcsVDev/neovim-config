vim.g.mapleader = " "
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.wrap = false
vim.opt.tabstop = 4
vim.opt.expandtab = true
vim.opt.shiftwidth = 4

local function github(x)
	return "https://github.com/" .. x
end

-- Color scheme
vim.pack.add({
	{ src = github("bluz71/vim-moonfly-colors"), name = "moonfly" },
})
vim.g.moonflyItalics = false
vim.cmd.colorscheme("moonfly")

-- Core plugins (added via runtime pack)
vim.pack.add({
	github("nvim-lua/plenary.nvim"),
	github("nvim-telescope/telescope.nvim"),
	github("nvim-telescope/telescope-fzf-native.nvim"),
	github("nvim-treesitter/nvim-treesitter"),
	github("neovim/nvim-lspconfig"),
	github("williamboman/mason.nvim"),
	github("williamboman/mason-lspconfig.nvim"),
	github("nvimtools/none-ls.nvim"),
	github("hrsh7th/nvim-cmp"),
	github("hrsh7th/cmp-nvim-lsp"),
	github("saadparwaiz1/cmp_luasnip"),
	github("L3MON4D3/LuaSnip"),
	github("rafamadriz/friendly-snippets"),
	github("nvim-neo-tree/neo-tree.nvim"),
	github("MunifTanjim/nui.nvim"),
	github("nvim-tree/nvim-web-devicons"),
	github("nvim-lualine/lualine.nvim"),
})

-- Telescope mapping
local ok_telescope, telescope_builtin = pcall(require, "telescope.builtin")
if ok_telescope then
	vim.keymap.set("n", "<C-e>", telescope_builtin.find_files, {})
end

-- Neo-tree
pcall(function()
	require("neo-tree").setup({ filesystem = {filtered_items = {visible = false, never_show_by_pattern= {"*.uid",},},},window = { width = 35 } })
	vim.keymap.set("n", "<C-p>", ":Neotree filesystem reveal left<CR>")
end)

-- Lualine
pcall(function()
	require("lualine").setup({ options = { theme = "moonfly" } })
end)

-- Treesitter
pcall(function()
	require("nvim-treesitter.configs").setup({
		ensure_installed = { "lua", "python", "c", "cpp", "html", "json", "xml", "sql", "c_sharp", "javascript" },
		highlight = { enable = true },
		indent = { enable = true },
	})
end)

-- Mason + Mason LSPconfig
pcall(function()
	require("mason").setup()
	require("mason-lspconfig").setup({
		ensure_installed = { "lua_ls", "omnisharp", "clangd", "astro", "html", "cssls" },
	})
end)

-- lspconfig setup helpers
local on_attach = function(client, bufnr)
	local opts = { noremap = true, silent = true, buffer = bufnr }
	vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
	vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
	vim.keymap.set("n", "ga", vim.lsp.buf.code_action, opts)
	vim.keymap.set("n", "<leader>f", function() vim.lsp.buf.format({ async = true }) end, opts)
end

-- Compatibility shim: ensure older plugins that expect
-- `client._request_name_to_capability` find a mapping.
-- This prevents errors from plugins (e.g. older null-ls) that
-- index that field directly when it's nil.
vim.api.nvim_create_autocmd("LspAttach", {
	callback = function(args)
		local client = vim.lsp.get_client_by_id(args.data.client_id)
		if not client then
			return
		end
		if client._request_name_to_capability == nil then
			client._request_name_to_capability = {}
			local sc = client.server_capabilities or client.resolved_capabilities or {}
			client._request_name_to_capability["textDocument/formatting"] = sc.documentFormattingProvider == true
			client._request_name_to_capability["textDocument/rangeFormatting"] = sc.documentRangeFormattingProvider == true
			client._request_name_to_capability["textDocument/codeAction"] = (sc.codeActionProvider ~= nil and sc.codeActionProvider ~= false)
			client._request_name_to_capability["textDocument/hover"] = sc.hoverProvider == true
		end
	end,
})

local capabilities = nil
pcall(function()
	capabilities = require("cmp_nvim_lsp").default_capabilities()
end)

local lspconfig_ok, lspconfig = pcall(require, "lspconfig")
local ok_mason_lspconfig, mason_lspconfig = pcall(require, "mason-lspconfig")

if capabilities then
	if lspconfig_ok and lspconfig then
		-- Use lspconfig when available (preserve existing behavior)
		local function setup_server(server_name)
			if lspconfig[server_name] then
				lspconfig[server_name].setup({ on_attach = on_attach, capabilities = capabilities })
			end
		end

		if ok_mason_lspconfig and type(mason_lspconfig.setup_handlers) == "function" then
			mason_lspconfig.setup_handlers({
				function(server_name)
					setup_server(server_name)
				end,
				["lua_ls"] = function()
					if lspconfig.lua_ls then
						lspconfig.lua_ls.setup({
							on_attach = on_attach,
							capabilities = capabilities,
							settings = {
								Lua = {
									runtime = { version = "LuaJIT" },
									diagnostics = { globals = { "vim" } },
									workspace = { library = vim.api.nvim_get_runtime_file("", true), checkThirdParty = false },
									telemetry = { enable = false },
								},
							},
						})
					end
				end,
				["omnisharp"] = function()
					if lspconfig.omnisharp then
						lspconfig.omnisharp.setup({ on_attach = on_attach, capabilities = capabilities })
					end
				end,
			})
		else
			-- Fallback: mason-lspconfig not available or old version; setup common servers manually
			local servers = { "lua_ls", "omnisharp", "clangd", "astro", "html", "cssls" }
			for _, srv in ipairs(servers) do
				if srv == "lua_ls" and lspconfig.lua_ls then
					lspconfig.lua_ls.setup({
						on_attach = on_attach,
						capabilities = capabilities,
						settings = {
							Lua = {
								runtime = { version = "LuaJIT" },
								diagnostics = { globals = { "vim" } },
								workspace = { library = vim.api.nvim_get_runtime_file("", true), checkThirdParty = false },
								telemetry = { enable = false },
							},
						},
					})
				else
					setup_server(srv)
				end
			end
		end
	else
		-- lspconfig not available: use builtin `vim.lsp` to start basic clients
		local servers = { "lua_ls", "omnisharp", "clangd", "astro", "html", "cssls" }
		local cmd_map = {
			lua_ls = { "lua-language-server" },
			omnisharp = { "omnisharp" },
			clangd = { "clangd" },
			astro = { "astro-ls", "--stdio" },
			html = { "html-languageserver", "--stdio" },
			cssls = { "css-languageserver", "--stdio" },
		}
		local ft_map = {
			lua_ls = { "lua" },
			omnisharp = { "cs", "csx" },
			clangd = { "c", "cpp", "objc", "objcpp" },
			astro = { "astro" },
			html = { "html" },
			cssls = { "css", "scss", "less" },
		}

		local function start_server_vimlsp(name)

			local function find_executable(candidates)
				for _, n in ipairs(candidates) do
					if n and n ~= "" then
						local p = vim.fn.exepath(n)
						if p and p ~= "" then
							return p
						end
						local mason_bin = vim.fn.stdpath("data") .. "/mason/bin/" .. n
						if vim.fn.executable(mason_bin) == 1 then
							return mason_bin
						end
					end
				end
				return nil
			end

			local function resolve_cmd(name, spec)
				spec = spec or { name }
				local base = tostring(spec[1] or name)
				local candidates = { base, base:lower() }
				if #base > 0 then
					local cap = base:sub(1,1):upper() .. base:sub(2)
					table.insert(candidates, cap)
				end
				if name == "omnisharp" then
					table.insert(candidates, "OmniSharp")
					table.insert(candidates, "omnisharp-roslyn")
				end

				local exe = find_executable(candidates)
				if not exe then
					return nil
				end
				local final = { exe }
				for i = 2, #spec do
					table.insert(final, spec[i])
				end
				return final
			end

			local spec = cmd_map[name] or { name }
			local cmd = resolve_cmd(name, spec)
			if not cmd then
				vim.schedule(function()
					vim.notify("LSP executable not found for '" .. name .. "'. Skipping start. Install server or ensure it's in PATH (or Mason).", vim.log.levels.WARN)
				end)
				return
			end

			local client_config = {
				name = name,
				cmd = cmd,
				on_attach = on_attach,
				capabilities = capabilities,
				filetypes = ft_map[name] or {},
				root_dir = function()
					return vim.fn.getcwd()
				end,
			}
			if name == "lua_ls" then
				client_config.settings = {
					Lua = {
						runtime = { version = "LuaJIT" },
						diagnostics = { globals = { "vim" } },
						workspace = { library = vim.api.nvim_get_runtime_file("", true), checkThirdParty = false },
						telemetry = { enable = false },
					},
				}
			end

			local ok, client_id = pcall(vim.lsp.start_client, client_config)
			if not ok or not client_id then
				vim.schedule(function()
					vim.notify("Failed to start LSP client for " .. name .. ". Ensure the server binary is installed and in PATH.", vim.log.levels.WARN)
				end)
				return
			end

			-- Attach to existing buffers that match filetypes
			for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
				if vim.api.nvim_buf_is_loaded(bufnr) and vim.api.nvim_buf_get_option(bufnr, "buftype") == "" then
					local bft = vim.api.nvim_buf_get_option(bufnr, "filetype")
					for _, ft in ipairs(client_config.filetypes) do
						if bft == ft then
							pcall(vim.lsp.buf_attach_client, bufnr, client_id)
							break
						end
					end
				end
			end
		end

		for _, srv in ipairs(servers) do
			start_server_vimlsp(srv)
		end
	end
end

-- none-ls / null-ls compatibility: prefer `none-ls`, fallback to `null-ls`
pcall(function()
	local ok_none, none_ls = pcall(require, "none-ls")
	local nl = none_ls
	if not nl then
		return
	end

	local function try_get(tbl, ...)
		local cur = tbl
		for _, k in ipairs({ ... }) do
			if type(cur) ~= "table" then
				return nil
			end
			cur = cur[k]
			if cur == nil then
				return nil
			end
		end
		return cur
	end

	local clang = try_get(nl, "builtins", "formatting", "clang_format")
	local stylua = try_get(nl, "builtins", "formatting", "stylua")
	local sources = {}
	if clang then
		table.insert(sources, clang)
	end
	if stylua then
		table.insert(sources, stylua)
	end

	if #sources > 0 and type(nl.setup) == "function" then
		nl.setup({ sources = sources })
	end
end)

-- LuaSnip optional dependency check (some snippets/features require `jsregexp`)
local has_jsregexp = pcall(require, "jsregexp")
if not has_jsregexp then
    vim.schedule(function()
        vim.notify("Optional module 'jsregexp' not found. Install it (e.g., via luarocks) if LuaSnip raises errors.", vim.log.levels.WARN)
    end)
end

-- nvim-cmp + luasnip configuration
pcall(function()
	local cmp = require("cmp")
	local luasnip = require("luasnip")
	require("luasnip.loaders.from_vscode").lazy_load()

	cmp.setup({
		snippet = {
			expand = function(args)
				require("luasnip").lsp_expand(args.body)
			end,
		},
		mapping = cmp.mapping.preset.insert({
			["<C-b>"] = cmp.mapping.scroll_docs(-4),
			["<C-f>"] = cmp.mapping.scroll_docs(4),
			["<C-Space>"] = cmp.mapping.complete(),
			["<C-e>"] = cmp.mapping.abort(),
			["<CR>"] = cmp.mapping.confirm({ select = true }),
			["<Tab>"] = cmp.mapping(function(fallback)
				if cmp.visible() then
					cmp.select_next_item()
				elseif luasnip.expand_or_jumpable() then
					luasnip.expand_or_jump()
				else
					fallback()
				end
			end, { "i", "s" }),
			["<S-Tab>"] = cmp.mapping(function(fallback)
				if cmp.visible() then
					cmp.select_prev_item()
				elseif luasnip.jumpable(-1) then
					luasnip.jump(-1)
				else
					fallback()
				end
			end, { "i", "s" }),
		}),
		sources = cmp.config.sources({ { name = "nvim_lsp" }, { name = "luasnip" } }, { { name = "buffer" } }),
		window = { completion = cmp.config.window.bordered(), documentation = cmp.config.window.bordered() },
	})
end)

-- Small helper: map F to format (global fallback)
vim.keymap.set("n", "F", function() pcall(vim.lsp.buf.format) end, { noremap = true, silent = true })
-- Save automatic
vim.api.nvim_create_autocmd({ "InsertLeave", "TextChanged" }, {
  pattern = { "*" },
  command = "silent! wall",
  nested = true,
})
