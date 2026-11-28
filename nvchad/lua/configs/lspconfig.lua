-- NvChad defaults: cmp capabilities, keymaps (gd, gD, <leader>ra ...), lua_ls
require("nvchad.configs.lspconfig").defaults()

-- lua_ls library (snacks, lean, vim runtime) lives in /.luarc.json so VS Code's Lua ext sees it too

-- Python: use the uv project's .venv (Windows layout) so imports resolve
vim.lsp.config("basedpyright", {
  before_init = function(_, config)
    local py = config.root_dir and (config.root_dir .. "/.venv/Scripts/python.exe")
    if py and vim.uv.fs_stat(py) then
      config.settings.python = vim.tbl_extend("force", config.settings.python or {}, { pythonPath = py })
    end
  end,
  settings = {
    basedpyright = { analysis = { typeCheckingMode = "standard" } },
  },
})

-- ruff lints/fixes; let basedpyright own hover
vim.lsp.config("ruff", {
  on_attach = function(client)
    client.server_capabilities.hoverProvider = false
  end,
})

-- html server lints embedded <style> with our "css" settings; nvim answers null for a
-- missing section and the server crashes on null.validProperties -> give it a table
vim.lsp.config("html", {
  settings = { css = { lint = { validProperties = {} } } },
})

vim.lsp.config("gopls", {
  settings = {
    gopls = { completeUnimported = true, usePlaceholders = true, staticcheck = true, gofumpt = true },
  },
})

vim.lsp.enable {
  "html",
  "cssls",
  "basedpyright",
  "ruff",
  "gopls",
  "ts_ls", -- javascript + typescript
  "astro",
  "tailwindcss",
}

vim.lsp.inlay_hint.enable(true) -- toggle: :lua vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
