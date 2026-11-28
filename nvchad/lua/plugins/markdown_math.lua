return {
  -- 1. Treesitter parsers (markdown, markdown_inline, latex) are installed in plugins/init.lua

  -- 2. Deprecated: render-markdown.nvim replaced by mdkite.nvim
  -- { "MeanderingProgrammer/render-markdown.nvim", enabled = false },
  {
    "selimacerbas/mdkite.nvim",
    -- a kitehost.nvim checkout under another dir name needs its spec to
    -- say name = "kitehost.nvim", or lazy.nvim clones upstream beside it
    dependencies = { "selimacerbas/kitehost.nvim" },
    -- NvChad sets defaults.lazy = true; without a trigger this never loaded
    ft = "markdown",
    cmd = "MdKite",
    -- kitehost.nvim v2.0.0 or newer, the first release with its Host check
    config = function()
      require("mdkite").setup({
        -- all optional; sane defaults shown
        instance_mode = "takeover", -- "takeover" (one tab) or "multi" (tab per instance)
        port = 0, -- 0 = auto (8421 for takeover, OS-assigned for multi)
        open_browser = true,
        default_theme = "dark", -- "dark" or "light"; initial preview theme
        debounce_ms = 300,
      })
    end,
  },

  {
    -- only `$` → `$$`, only in markdown/tex: NvChad's nvim-autopairs owns ( [ { " ',
    -- and a global setup() would steal those maps and pair `$` in shell/JS too
    "nvim-mini/mini.pairs",
    ft = { "markdown", "tex" },
    config = function()
      local function dollar(buf)
        require("mini.pairs").map_buf(buf, "i", "$", {
          action = "closeopen",
          pair = "$$",
          neigh_pattern = "[^\\].",
          register = { cr = false },
        })
      end
      dollar(0) -- the buffer whose FileType triggered the load
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "markdown", "tex" },
        callback = function(ev)
          dollar(ev.buf)
        end,
      })
    end,
  },
}
