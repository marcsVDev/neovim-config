-- Neovim 0.12+ configuration
-- Languages intentionally supported: Python, C, Lua and C# only.
-- Keeps the previous Moonfly visual setup, but removes deprecated LSP APIs.

vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.wrap = false
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.termguicolors = true
vim.opt.signcolumn = "yes"
vim.opt.updatetime = 250
vim.opt.completeopt = { "menu", "menuone", "noselect" }

local function github(repo)
  return "https://github.com/" .. repo
end

-- ============================================================
-- Plugins
-- ============================================================

vim.pack.add({
  { src = github("bluz71/vim-moonfly-colors") },

  { src = github("nvim-lua/plenary.nvim") },
  { src = github("nvim-telescope/telescope.nvim") },
  { src = github("nvim-telescope/telescope-fzf-native.nvim") },

  -- Current nvim-treesitter main rewrite; requires Neovim 0.12+.
  { src = github("nvim-treesitter/nvim-treesitter") },

  -- nvim-lspconfig now supplies server-specific configs for vim.lsp.config().
  { src = github("neovim/nvim-lspconfig") },

  { src = github("mason-org/mason.nvim") },
  { src = github("mason-org/mason-lspconfig.nvim") },

  -- Completion
  { src = github("hrsh7th/nvim-cmp") },
  { src = github("hrsh7th/cmp-nvim-lsp") },
  { src = github("hrsh7th/cmp-buffer") },
  { src = github("hrsh7th/cmp-path") },
  { src = github("saadparwaiz1/cmp_luasnip") },
  { src = github("L3MON4D3/LuaSnip") },
  { src = github("rafamadriz/friendly-snippets") },

  -- Formatting
  { src = github("stevearc/conform.nvim") },

  -- UI kept from the previous configuration
  { src = github("nvim-neo-tree/neo-tree.nvim") },
  { src = github("MunifTanjim/nui.nvim") },
  { src = github("nvim-tree/nvim-web-devicons") },
  { src = github("nvim-lualine/lualine.nvim") },
})

-- ============================================================
-- Theme / UI
-- ============================================================

vim.g.moonflyItalics = false
vim.cmd.colorscheme("moonfly")

pcall(function()
  require("lualine").setup({
    options = {
      theme = "moonfly",
      globalstatus = true,
    },
  })
end)

pcall(function()
  require("neo-tree").setup({
    filesystem = {
      filtered_items = {
        visible = false,
        never_show_by_pattern = { "*.uid" },
      },
    },
    window = {
      width = 35,
    },
  })

  vim.keymap.set("n", "<C-p>", "<cmd>Neotree filesystem reveal left<CR>",
    { silent = true, desc = "File tree" })
end)

pcall(function()
  local telescope = require("telescope.builtin")
  vim.keymap.set("n", "<C-e>", telescope.find_files,
    { silent = true, desc = "Find files" })
  vim.keymap.set("n", "<leader>fg", telescope.live_grep,
    { silent = true, desc = "Live grep" })
end)

-- ============================================================
-- Treesitter (current main API)
-- ============================================================

pcall(function()
  local ts = require("nvim-treesitter")

  ts.setup({})

  -- Install ONLY the requested languages.
  ts.install({
    "python",
    "c",
    "lua",
    "c_sharp",
  })
end)

-- Treesitter's current main branch uses Neovim's native API.
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "python", "c", "lua", "cs" },
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)

    -- Native Treesitter folding.
    vim.opt.foldenable = false
    vim.opt.foldlevel = 99

    -- Treesitter indentation is requested through the plugin's current API.
    local ok, ts = pcall(require, "nvim-treesitter")
    if ok and ts.indentexpr then
      vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

-- ============================================================
-- LSP
-- Neovim 0.11+ native API: vim.lsp.config / vim.lsp.enable
-- No require("lspconfig").server.setup() and no setup_handlers().
-- ============================================================

local capabilities = vim.lsp.protocol.make_client_capabilities()

pcall(function()
  capabilities = require("cmp_nvim_lsp").default_capabilities(capabilities)
end)

local function on_attach(client, bufnr)
  local opts = { noremap = true, silent = true, buffer = bufnr }

  vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
  vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
  vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)
  vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
  vim.keymap.set("n", "gi", vim.lsp.buf.implementation, opts)
  vim.keymap.set("n", "ga", vim.lsp.buf.code_action, opts)
  vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)

  vim.keymap.set("n", "<leader>f", function()
    require("conform").format({
      bufnr = bufnr,
      async = true,
      lsp_format = "fallback",
    })
  end, opts)

  -- Keep semantic completion active when the LSP attaches.
  if client.server_capabilities.completionProvider then
    vim.bo[bufnr].omnifunc = "v:lua.vim.lsp.omnifunc"
  end
end

-- Common defaults for the four allowed language servers.
vim.lsp.config("*", {
  capabilities = capabilities,
  on_attach = on_attach,
})

-- Lua / Neovim configuration support.
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime = {
        version = "LuaJIT",
      },
      diagnostics = {
        globals = { "vim", "require" },
      },
      workspace = {
        checkThirdParty = false,
        library = {
          vim.env.VIMRUNTIME,
          vim.fn.stdpath("config"),
        },
      },
      telemetry = {
        enable = false,
      },
    },
  },
})

-- Python: Pyright gives completion, diagnostics, navigation, types, etc.
vim.lsp.config("pyright", {
  settings = {
    pyright = {
      disableTaggedHints = true,
    },
    python = {
      analysis = {
        autoSearchPaths = true,
        useLibraryCodeForTypes = true,
        diagnosticMode = "openFilesOnly",
      },
    },
  },
})

-- C: clangd.
vim.lsp.config("clangd", {
  cmd = { "clangd", "--background-index" },
})

-- C#: csharp_ls (csharp-language-server).
-- It is intentionally used instead of the old OmniSharp configuration.
vim.lsp.config("csharp_ls", {
  filetypes = { "cs" },
})

-- Enable ONLY these four LSP servers.
for _, server in ipairs({
  "lua_ls",
  "pyright",
  "clangd",
  "csharp_ls",
}) do
  vim.lsp.enable(server)
end

-- ============================================================
-- Mason
-- Current mason-lspconfig uses automatic_enable and the native
-- vim.lsp.enable() API; setup_handlers() was removed.
-- ============================================================

pcall(function()
  require("mason").setup({
    ui = {
      border = "rounded",
    },
  })

  require("mason-lspconfig").setup({
    ensure_installed = {
      "lua_ls",
      "pyright",
      "clangd",
      "csharp_ls",
    },

    -- Do not enable unrelated servers installed by Mason.
    automatic_enable = {
      "lua_ls",
      "pyright",
      "clangd",
      "csharp_ls",
    },
  })
end)

-- ============================================================
-- Completion / autocomplete
-- ============================================================

pcall(function()
  local cmp = require("cmp")
  local luasnip = require("luasnip")

  require("luasnip.loaders.from_vscode").lazy_load()

  cmp.setup({
    snippet = {
      expand = function(args)
        luasnip.lsp_expand(args.body)
      end,
    },

    completion = {
      autocomplete = {
        cmp.TriggerEvent.TextChanged,
        cmp.TriggerEvent.InsertEnter,
      },
    },

    mapping = cmp.mapping.preset.insert({
      ["<C-b>"] = cmp.mapping.scroll_docs(-4),
      ["<C-f>"] = cmp.mapping.scroll_docs(4),
      ["<C-Space>"] = cmp.mapping.complete(),
      ["<C-e>"] = cmp.mapping.abort(),

      ["<CR>"] = cmp.mapping.confirm({
        behavior = cmp.ConfirmBehavior.Replace,
        select = false,
      }),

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

    sources = cmp.config.sources(
      {
        { name = "nvim_lsp" },
        { name = "luasnip" },
      },
      {
        { name = "path" },
        { name = "buffer" },
      }
    ),

    window = {
      completion = cmp.config.window.bordered(),
      documentation = cmp.config.window.bordered(),
    },
  })
end)

-- ============================================================
-- Formatting
-- Conform uses external formatters when installed.
-- LSP formatting is the fallback.
-- ============================================================

pcall(function()
  require("conform").setup({
    formatters_by_ft = {
      lua = { "stylua" },
      python = { "ruff_format", "black", stop_after_first = true },
      c = { "clang_format" },
      cs = { "csharpier" },
    },

    default_format_opts = {
      lsp_format = "fallback",
    },

    format_on_save = {
      timeout_ms = 1000,
      lsp_format = "fallback",
    },
  })
end)

-- Manual formatting fallback.
vim.keymap.set("n", "F", function()
  require("conform").format({
    async = true,
    lsp_format = "fallback",
  })
end, { noremap = true, silent = true, desc = "Format buffer" })

-- ============================================================
-- Save
-- ============================================================

vim.api.nvim_create_autocmd({ "InsertLeave", "TextChanged" }, {
  pattern = { "*" },
  callback = function()
    pcall(vim.cmd, "silent! wall")
  end,
})
