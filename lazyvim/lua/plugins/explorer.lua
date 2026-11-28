return {
  {
    "folke/snacks.nvim",
    priority = 1000,
    -- lazy = false,

    ---@type snacks.Config
    opts = {
      explorer = { enabled = false },
      picker = {
        enabled = false,
        tree = true, -- Show full file tree directory structure
        follow_file = true, -- Automatically focus current buffer's file
        git_status = true, -- Display git status symbols
        diagnostics = true, -- Show diagnostics indicators
        sources = {
          explorer = {
            hidden = true, -- Always show hidden files by default
            ignored = true, -- Always show ignored files by default
          },
        },
      },
    },
    -- keys = {
    --   {
    --     "<leader>e",
    --     function()
    --       Snacks.picker.explorer()
    --     end,
    --     desc = "File Explorer",
    --   },
    -- },
  },
}
