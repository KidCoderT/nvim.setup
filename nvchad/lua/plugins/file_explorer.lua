return {
  {
    "nvim-mini/mini.files",
    version = "*",
    opts = {},
    keys = {
      {
        "<leader>fe",
        function()
          require("mini.files").open()
        end,
        desc = "Open mini.files",
      },
    },
  },
}
