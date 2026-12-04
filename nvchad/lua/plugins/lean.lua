return {
  "Julian/lean.nvim",
  event = { "BufReadPre *.lean", "BufNewFile *.lean" },

  dependencies = {
    -- optional dependencies:

    -- 'nvim-telescope/telescope.nvim', -- for Lean-specific pickers
    -- 'andymass/vim-matchup',          -- for enhanced % motion behavior
    -- 'andrewradev/switch.vim',        -- for switch support
    -- 'tomtom/tcomment_vim',           -- for commenting
  },

  init = function()
    ---@type lean.Config
    vim.g.lean_config = { -- see the manual for full configuration options
      mappings = true,
    }
  end,

  -- upstream bug: ffi.C.ioctl's symbol lookup raises on Windows (kitty.lua cell_size),
  -- spamming the infoview render loop; pcall it so lean falls back to its default cell size
  build = function()
    local file = require("lazy.core.config").plugins["lean.nvim"].dir .. "/lua/kitty.lua"
    local f = io.open(file, "r")
    if not f then
      vim.notify("lean.nvim patch: cannot open kitty.lua", vim.log.levels.WARN)
      return
    end
    local s = f:read("a")
    f:close()
    if s:find("ok2", 1, true) then
      return -- already patched
    end
    for _, p in ipairs {
      {
        "local rc = ffi.C.ioctl(2, TIOCGWINSZ, ws)",
        "local ok2, rc = pcall(function() return ffi.C.ioctl(2, TIOCGWINSZ, ws) end)",
      },
      { "if rc == 0 and ws.ws_xpixel > 0", "if ok2 and rc == 0 and ws.ws_xpixel > 0" },
    } do
      local i = s:find(p[1], 1, true)
      if not i then
        vim.notify("lean.nvim patch: upstream shape changed, kitty.lua left unpatched", vim.log.levels.WARN)
        return
      end
      s = s:sub(1, i - 1) .. p[2] .. s:sub(i + #p[1])
    end
    f = assert(io.open(file, "w"))
    f:write(s)
    f:close()
  end,
}
