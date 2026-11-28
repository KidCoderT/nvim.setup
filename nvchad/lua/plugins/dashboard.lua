-- pokeget has no size flag: parse its half-block ANSI into pixels, scale (nearest neighbour),
-- and re-emit as dashboard text so snacks can center it exactly (a terminal section can't)
local function pokemon()
  local px, w = {}, 0 -- px[y][x] = "#rrggbb" | nil
  local cmd, details =  require("pokemon").command()
  for _, line in ipairs(vim.fn.systemlist(cmd)) do
    local top, bot, x, fg, bg, i = {}, {}, 0, nil, nil, 1
    while i <= #line do
      local s, e, kind, r, g, b = line:find("^\27%[(%d+);2;(%d+);(%d+);(%d+)m", i)
      if s then
        local c = ("#%02x%02x%02x"):format(r, g, b)
        if kind == "38" then
          fg = c
        else
          bg = c
        end
        i = e + 1
      elseif line:find("^\27%[0m", i) then
        fg, bg, i = nil, nil, i + 4
      else
        local ch = line:match("^[\1-\127\194-\244][\128-\191]*", i) or line:sub(i, i)
        x = x + 1
        if ch == "▄" then
          top[x], bot[x] = bg, fg
        elseif ch == "▀" then
          top[x], bot[x] = fg, bg
        else
          top[x], bot[x] = bg, bg
        end
        i = i + #ch
      end
    end
    w = math.max(w, x)
    px[#px + 1], px[#px + 2] = top, bot
  end

  -- trim empty borders
  local x0, x1, y0, y1 = math.huge, 0, math.huge, 0
  for y, row in ipairs(px) do
    for x = 1, w do
      if row[x] then
        x0, x1, y0, y1 = math.min(x0, x), math.max(x1, x), math.min(y0, y), math.max(y1, y)
      end
    end
  end
  if x1 == 0 then
    return { { "" } }, ""
  end
  -- small mons grow to ~32px (16 rows) tall, big ones shrink to 0.8; never wider than the pane
  local h = y1 - y0 + 1
  local scale = math.min(h < 40 and 32 / h or 0.8, 60 / (x1 - x0 + 1))
  local W, H = math.floor((x1 - x0 + 1) * scale), math.floor((y1 - y0 + 1) * scale)
  local function at(x, y)
    return px[y0 + math.floor((y - 1) / scale)][x0 + math.floor((x - 1) / scale)]
  end

  local out = {}
  for y = 1, H, 2 do
    if y > 1 then
      out[#out + 1] = { "\n" }
    end
    for x = 1, W do
      local t, b = at(x, y), y + 1 <= H and at(x, y + 1) or nil
      if not t and not b then
        out[#out + 1] = { " " }
      else
        local hl = ("Poke%s%s"):format((t or "x"):sub(2), (b or "x"):sub(2))
        vim.api.nvim_set_hl(0, hl, { fg = b or t, bg = b and t or nil })
        out[#out + 1] = { b and "▄" or "▀", hl = hl }
      end
    end
  end
  return out, details
end

return {
  {
    "folke/snacks.nvim",
    -- NvChad sets defaults.lazy = true, so without this snacks never loads at startup
    lazy = false,
    priority = 1000,
    config = function(_, opts)
      local D = require("snacks.dashboard").Dashboard
      local render = D.render

      function D:render()
        local heights, tallest = {}, 0
        for i, pane in ipairs(self.panes) do
          local height = 0
          for _, item in ipairs(pane) do
            height = height + #self:format(item)
          end
          heights[i] = height
          tallest = math.max(tallest, height)
        end

        local padded = {}
        for i, pane in ipairs(self.panes) do
          local top = math.floor((tallest - heights[i]) / 2)
          if top > 0 and heights[i] > 0 then
            table.insert(pane, 1, { text = " ", padding = top - 1 })
            padded[#padded + 1] = pane
          end
        end

        local ok, err = pcall(render, self)
        for _, pane in ipairs(padded) do
          table.remove(pane, 1)
        end
        if not ok then
          error(err, 0)
        end
      end

      -- snacks forces laststatus=0 on the startup dashboard; bring NvChad's global statusline back
      vim.api.nvim_create_autocmd("User", {
        pattern = "SnacksDashboardOpened",
        callback = function()
          vim.o.laststatus = 3
        end,
      })

      require("snacks").setup(opts)
    end,

    ---@type snacks.Config
    opts = {
      dashboard = {
        enabled = true,
        sections = {
          { section = "header" },
          { section = "keys", padding = 1 },
          { section = "startup", padding = 1 },
          function()
            local sprite, details = pokemon()
            return {
              { text = sprite, align = "center", padding = 1 },
              { text = { { details, hl = "SnacksDashboardDesc" } }, align = "center", padding = 1 },
            }
          end,
          { pane = 2, icon = " ", title = "Recent Files", section = "recent_files", indent = 2, padding = 1 },
          { pane = 2, icon = " ", title = "Projects", section = "projects", indent = 2, padding = 1 },
          function()
            local in_git = Snacks.git.get_root() ~= nil

            local cmds = {
              {
                icon = " ",
                title = "Open Issues",
                cmd = "gh issue list -L 3",
                key = "i",
                action = function()
                  Snacks.picker.gh_issue()
                end,
                height = 6,
              },
              {
                icon = " ",
                title = "Open PRs",
                cmd = "gh pr list -L 3",
                key = "P",
                action = function()
                  Snacks.picker.gh_pr()
                end,
                height = 6,
              },
              {
                icon = " ",
                title = "Git Status",
                cmd = "git --no-pager diff --stat -B -M -C",
                key = "G",
                action = function()
                  Snacks.lazygit()
                end,
                height = 6,
              },
            }

            for index, value in ipairs(cmds) do
              local git_height = in_git and math.max(1, math.min(#vim.fn.systemlist(value.cmd), value.height)) or 1
              cmds[index].height = git_height
            end

            return vim.tbl_map(function(cmd)
              return vim.tbl_extend("force", {
                pane = 2,
                section = "terminal",
                enabled = in_git,
                padding = 1,
                ttl = 5 * 60,
                indent = 3,
              }, cmd)
            end, cmds)
          end,
        },
      },
    },
  },
}
