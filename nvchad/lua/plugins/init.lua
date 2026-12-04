return {
  {
    "stevearc/conform.nvim",
    -- event = 'BufWritePre', -- uncomment for format on save
    opts = require "configs.conform",
    keys = {
      {
        "grf",
        function()
          require("conform").format { async = true }
        end,
        mode = "",
        desc = "Format buffer",
      },
      {
        "<leader>F",
        function()
          require("conform").format { async = true }
        end,
        mode = "",
        desc = "Format buffer",
      },
    },
  },

  -- These are some examples, uncomment them if you want to see them work!
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  -- test new blink
  -- { import = "nvchad.blink.lazyspec" },

  -- nvim-treesitter `main` branch: no ensure_installed / highlight opts anymore,
  -- so install parsers and start highlighting ourselves (needs :MasonInstall tree-sitter-cli)
  {
    "nvim-treesitter/nvim-treesitter",
    lazy = false, -- main branch doesn't support lazy-loading
    build = ":TSUpdate", -- NvChad's default also runs TSInstallAll, which main removed
    config = function()
      dofile(vim.g.base46_cache .. "syntax") -- NvChad's highlight groups (its old opts did this)
      dofile(vim.g.base46_cache .. "treesitter")

      require("nvim-treesitter").install {
        "lua", "luadoc", "printf", "vim", "vimdoc",
        "html", "css",
        "go", "gomod", "gowork",
        "markdown", "markdown_inline", "latex",
      }
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(ev)
          pcall(vim.treesitter.start, ev.buf) -- no-op when there's no parser
        end,
      })
    end,
  },
}
