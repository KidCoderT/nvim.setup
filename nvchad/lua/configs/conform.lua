local options = {
  formatters_by_ft = {
    lua = { "stylua" },
    python = { "ruff_organize_imports", "ruff_format" },
    go = { "goimports", "gofumpt" },
    javascript = { "prettier" },
    typescript = { "prettier" },
    javascriptreact = { "prettier" },
    typescriptreact = { "prettier" },
    -- astro: no entry -> falls back to astro LSP formatting
  },

  -- format_on_save omitted = off (conform has no `enabled` key; any table turns it ON)
  default_format_opts = {
    -- If NONE of the formatters above are installed, use your attached LSP
    lsp_format = "fallback",
  },
}

return options
