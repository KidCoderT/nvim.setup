# My NvChad setup, explained

Hey. This is a walkthrough of my Neovim config. It's built on [NvChad](https://nvchad.com) v2.5, but this doc mostly skips what NvChad gives you out of the box. It covers what I **changed, added, and fixed**, and why.

The short version: NvChad is a great base. It's fast and good looking, and it already wires up LSP, completion, Telescope, and a theme system. But I wanted a few more things:

- a dashboard that shows my GitHub work (and a random Pokémon),
- Claude Code running *inside* the editor, with diffs I can accept or reject,
- real language support for Python, Go, TypeScript, Astro, Tailwind, and Lean,
- markdown + LaTeX preview for notes and math,
- a few fixes for Windows quirks and plugins that changed upstream.

Everything below lives in this repo. Feel free to copy any piece of it. Every section ends with a **How to add it** block that has the full file and the steps to drop it into your own NvChad config.

**Starting from zero:** clone the NvChad starter into its own config dir, then copy the files from the sections below into it:

```powershell
git clone https://github.com/NvChad/starter $env:LOCALAPPDATA\nvim-chad
$env:NVIM_APPNAME = "nvim-chad"   # add to your $PROFILE to make it stick
nvim                              # first launch installs everything
```

---

## How this config is laid out

The repo is NvChad's starter template. NvChad itself is pulled in **as a plugin**, so my files only add or override things.

```
nvim-chad/
├── init.lua                 -- bootstrap lazy.nvim, load NvChad, load my stuff
├── .luarc.json              -- NEW: lua_ls workspace (knows about vim, Snacks, plugins)
├── lazy-lock.json           -- NEW: pinned plugin versions
└── lua/
    ├── chadrc.lua           -- NvChad UI/theme settings      (edited)
    ├── options.lua          -- vim options                   (stock)
    ├── autocmds.lua         -- autocmds                      (stock)
    ├── mappings.lua         -- my keymaps                    (edited)
    ├── pokemon.lua          -- NEW: picks a random Pokémon for the dashboard
    ├── configs/
    │   ├── lazy.lua         -- lazy.nvim options             (edited)
    │   ├── lspconfig.lua    -- language servers              (rewritten)
    │   └── conform.lua      -- formatters                    (rewritten)
    └── plugins/
        ├── init.lua         -- conform, lspconfig, treesitter (edited)
        ├── dashboard.lua    -- NEW: snacks.nvim dashboard
        ├── github.lua       -- NEW: lazygit + GitHub pickers
        ├── ai.lua           -- NEW: Claude Code + herdr
        ├── file_explorer.lua-- NEW: mini.files
        ├── markdown_math.lua-- NEW: mdkite preview + $$ pairs
        ├── lean.lua         -- NEW: Lean 4 theorem prover
        └── misc.lua         -- NEW: solarized-osaka (spare theme)
```

A few notes:

- **Every file in `lua/plugins/` is auto-loaded.** `init.lua` calls `{ import = "plugins" }`, so dropping a new file in there is all it takes to add a plugin.
- **It runs as a separate app.** The config dir is `nvim-chad` and plugin data lives in `nvim-chad-data`, so I launch it with `NVIM_APPNAME=nvim-chad`. My other Neovim config stays untouched.
- **`lazy-lock.json` is committed.** Every plugin is pinned to a commit, so the setup can be rebuilt exactly.
- **`.luarc.json`** points `lua_ls` at the Neovim runtime, NvChad's types, lazy.nvim, snacks.nvim, and lean.nvim. I get completion and no "undefined global `vim`/`Snacks`" warnings when editing the config. It's a JSON file, not Lua, so VS Code's Lua extension reads it too.

### How to add it

Create `.luarc.json` in the config root. Swap the paths for your own: the first is your Neovim install's `share/nvim/runtime/lua`, and the rest are under your data dir (`:echo stdpath("data")`).

`.luarc.json`

```json
{
  "runtime.version": "LuaJIT",
  "diagnostics.globals": ["vim", "Snacks"],
  "workspace.checkThirdParty": false,
  "workspace.library": [
    "C:/tools/neovim/nvim-win64/share/nvim/runtime/lua",
    "C:/Users/tejas_uvx2fi9/AppData/Local/nvim-chad-data/lazy/ui/nvchad_types",
    "C:/Users/tejas_uvx2fi9/AppData/Local/nvim-chad-data/lazy/lazy.nvim/lua/lazy",
    "C:/Users/tejas_uvx2fi9/AppData/Local/nvim-chad-data/lazy/snacks.nvim",
    "C:/Users/tejas_uvx2fi9/AppData/Local/nvim-chad-data/lazy/lean.nvim",
    "${3rd}/luv/library"
  ]
}
```

---

## 1. Foundation

### 1.1 Boot order (`init.lua`)

The stock flow is unchanged: set the leader to **Space**, bootstrap lazy.nvim, load NvChad `v2.5`, import my plugins, apply the theme cache, then options, autocmds, and mappings.

I added one thing at the very top, **before** NvChad loads:

- A `BufAdd` autocmd that drops invalid buffers from `vim.t.bufs`.
  - Why: NvChad's tabufline reads `vim.t.bufs[1]` without checking that it still exists. The snacks dashboard can wipe buffer 1, and then tabufline throws an error the moment you open a file.
  - It's registered first so it runs before NvChad's own handler.

### 1.2 lazy.nvim (`configs/lazy.lua`)

- `defaults.lazy = true`: stock NvChad. Plugins load only when something triggers them.
- **New:** `change_detection = { enabled = true, notify = false }`
  - lazy.nvim still reloads when I save a plugin spec, but stops popping up a notification every time.

### 1.3 Theme (`chadrc.lua`)

- Theme: **`onedark` → `rosepine`**.
- **`transparency = true`**: the terminal background shows through.
- Also cleaned up the stray trailing whitespace and tabs in the file.

`misc.lua` also installs [solarized-osaka.nvim](https://github.com/craftzdog/solarized-osaka.nvim) with `transparent = true`. It stays lazy and unused. It's there in case I want to switch themes.

### How to add it

1. Replace `init.lua` in the config root. The only new part is the `BufAdd` autocmd at the top. It **has to come before** the `require("lazy").setup` call.

`init.lua`

```lua
vim.g.base46_cache = vim.fn.stdpath "data" .. "/base46/"
vim.g.mapleader = " "

-- ponytail: NvChad tabufline's BufAdd handler reads vim.t.bufs[1] without a validity check;
-- the snacks dashboard can wipe buf 1 behind its back. Registered before NvChad so it runs first.
vim.api.nvim_create_autocmd("BufAdd", {
  callback = function()
    if vim.t.bufs then
      vim.t.bufs = vim.tbl_filter(vim.api.nvim_buf_is_valid, vim.t.bufs)
    end
  end,
})

-- bootstrap lazy and all plugins
local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  local repo = "https://github.com/folke/lazy.nvim.git"
  vim.fn.system { "git", "clone", "--filter=blob:none", repo, "--branch=stable", lazypath }
end

vim.opt.rtp:prepend(lazypath)

local lazy_config = require "configs.lazy"

-- load plugins
require("lazy").setup({
  {
    "NvChad/NvChad",
    lazy = false,
    branch = "v2.5",
    import = "nvchad.plugins",
  },

  { import = "plugins" },
}, lazy_config)

-- load theme
dofile(vim.g.base46_cache .. "defaults")
dofile(vim.g.base46_cache .. "statusline")

require "options"
require "autocmds"

vim.schedule(function()
  require "mappings"
end)
```

2. Replace `lua/configs/lazy.lua`. The new part is the `change_detection` block.

`lua/configs/lazy.lua`

```lua
return {
  defaults = { lazy = true },
  install = { colorscheme = { "nvchad" } },
  change_detection = {
    enabled = true,
    notify = false,
  },

  ui = {
    icons = {
      ft = "",
      lazy = "󰂠 ",
      loaded = "",
      not_loaded = "",
    },
  },

  performance = {
    rtp = {
      disabled_plugins = {
        "2html_plugin",
        "tohtml",
        "getscript",
        "getscriptPlugin",
        "gzip",
        "logipat",
        "netrw",
        "netrwPlugin",
        "netrwSettings",
        "netrwFileHandlers",
        "matchit",
        "tar",
        "tarPlugin",
        "rrhelper",
        "spellfile_plugin",
        "vimball",
        "vimballPlugin",
        "zip",
        "zipPlugin",
        "tutor",
        "rplugin",
        "syntax",
        "synmenu",
        "optwin",
        "compiler",
        "bugreport",
        "ftplugin",
      },
    },
  },
}
```

3. Replace `lua/chadrc.lua`, then run `:lua require("base46").load_all_highlights()` (or restart) so the theme recompiles. You can also pick a theme live with `<leader>th`.

`lua/chadrc.lua`

```lua
-- This file needs to have same structure as nvconfig.lua
-- https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua
-- Please read that file to know all available options :(

---@type ChadrcConfig
local M = {}

M.base46 = {
  theme = "rosepine",
  transparency = true,

  -- hl_override = {
  -- 	Comment = { italic = true },
  -- 	["@comment"] = { italic = true },
  -- },
}

-- M.nvdash = { load_on_startup = true }
-- M.ui = {
--       tabufline = {
--          lazyload = false
--      }
-- }

return M
```

4. Optional spare theme: create `lua/plugins/misc.lua`. To actually use it, uncomment `lazy = false` and `priority = 1000`, then run `:colorscheme solarized-osaka`.

`lua/plugins/misc.lua`

```lua
return {
  {
    "craftzdog/solarized-osaka.nvim",
    -- lazy = false,
    -- priority = 1000,
    opts = {
      transparent = true,
    },
  },
}
```

---

## 2. Keymaps (`mappings.lua`)

NvChad's defaults still apply (`;` enters command mode, `jk` leaves insert mode, and so on). These are mine on top:

| Keys | Mode | Action | Notes |
|---|---|---|---|
| `J` / `K` | visual | Move selection down / up | Re-indents as it moves (`gv=gv`) |
| `<leader>p` | visual | Paste without losing the register | Deletes into `"_`, the black hole |
| `<leader>re` | normal | `:restart` Neovim | Uses Neovim's built-in `:restart` |
| `` <C-`> `` | normal, terminal | Toggle a horizontal terminal | Replaces NvChad's `<A-v>`, which I removed |
| `<C-;>` | terminal | Leave terminal mode | Easier than `<C-\><C-n>` |
| `<leader>fh` | normal | Telescope help tags | Fixed version, see below |
| `grf`, `<leader>F` | normal, visual | Format buffer (async) | Defined in `plugins/init.lua` |

Two of these need extra explanation:

- **`` <C-`> `` and `<C-;>` on Windows.** By default, Windows Terminal sends nothing for these key combos. I added `sendInput` actions in Windows Terminal's `settings.json` that send CSI-u sequences (`\e[96;5u` and `\e[59;5u`). Neovim understands those. Without that step, these two maps do nothing.
- **`<leader>fh` help fix.** Telescope's help picker lists docs from *every* installed plugin, including ones lazy.nvim hasn't loaded. But `:help` can only open a tag once its plugin is on the runtimepath, so picking one of those tags failed. My version checks the selected help file. If it lives under `lazy/<plugin>/doc/` and that plugin isn't loaded, it loads the plugin first and then opens the tag.

Try it:
- Select a few lines with `V`, press `J` a few times.
- `<leader>fh`, search `snacks`, open any tag. It works even if snacks hasn't been used yet.

### How to add it

1. Replace `lua/mappings.lua`. NvChad loads it inside `vim.schedule`, after its own maps, which is why `vim.keymap.del` can remove `<A-v>`.

`lua/mappings.lua`

```lua
require "nvchad.mappings"

-- add yours here

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

map("v", "K", ":m '<-2<CR>gv=gv")
map("v", "J", ":m '>+1<CR>gv=gv")

map("x", "<leader>p", [["_dP]], { desc = "paste without copying what was in place" })
map("n", "<leader>re", "<CMD>restart<CR>", { desc = "Restart neovim :restart" })

-- terminal: kill nvchad's <A-v>, ctrl+` toggles horizontal term
vim.keymap.del({ "n", "t" }, "<A-v>")
local function hterm()
  require("nvchad.term").toggle { pos = "sp", id = "htoggleTerm" }
end
-- ponytail: Windows Terminal sends no code for ctrl+` / ctrl+; by default;
-- its settings.json has sendInput actions that send CSI-u (\e[96;5u, \e[59;5u)
map({ "n", "t" }, "<C-`>", hterm, { desc = "terminal toggle horizontal" })
map("t", "<C-;>", "<C-\\><C-n>", { desc = "terminal exit to normal mode" })

-- help_tags lists docs of lazy-loaded plugins too, but :help only finds them once
-- the plugin is on rtp -> load the owning plugin before opening the tag
map("n", "<leader>fh", function()
  require("telescope.builtin").help_tags {
    attach_mappings = function()
      require("telescope.actions.set").select:enhance {
        pre = function()
          local e = require("telescope.actions.state").get_selected_entry()
          local name = e and e.filename and e.filename:match "[/\\]lazy[/\\]([^/\\]+)[/\\]doc[/\\]"
          local p = name and require("lazy.core.config").plugins[name]
          if p and not p._.loaded then
            require("lazy").load { plugins = { name } }
          end
        end,
      }
      return true
    end,
  }
end, { desc = "telescope help page" })

-- map({ "n", "i", "v" }, "<C-s>", "<cmd> w <cr>")
```

2. **Windows Terminal only:** open Settings → *Open JSON file* and add these two entries to the `"actions"` array. Without them, `` <C-`> `` and `<C-;>` never reach Neovim.

```jsonc
"actions": [
  { "command": { "action": "sendInput", "input": "\u001b[96;5u" }, "keys": "ctrl+`" },
  { "command": { "action": "sendInput", "input": "\u001b[59;5u" }, "keys": "ctrl+;" }
]
```

3. Restart Neovim (or `:restart`) and check with `:map <leader>fh`.

---

## 3. Dashboard (`plugins/dashboard.lua` + `pokemon.lua`)

This is the part I spent the most time on. NvChad's own `nvdash` is off, and [snacks.nvim](https://github.com/folke/snacks.nvim)'s dashboard replaces it.

**Layout: two panes.**

Left pane:
- Header, key shortcuts, startup time.
- **A random Pokémon sprite**, with its name and form underneath, e.g. `Pikachu [Normal]`.

Right pane:
- Recent files, recent projects.
- When I'm inside a git repo, three live terminal sections, each refreshed every **5 minutes**:

| Section | Command | Key | Opens |
|---|---|---|---|
| Open Issues | `gh issue list -L 3` | `i` | Snacks GitHub issue picker |
| Open PRs | `gh pr list -L 3` | `P` | Snacks GitHub PR picker |
| Git Status | `git diff --stat` | `G` | lazygit |

- Each section shrinks to fit its output (capped at 6 lines), so an empty issue list doesn't leave a big empty gap. Outside a git repo the three sections are hidden.

**How the Pokémon works.**

- `pokemon.lua` downloads [pokesprite](https://github.com/msikma/pokesprite)'s `pokemon.json` **once**, in the background with `curl`, and caches it in `stdpath("cache")`. It never blocks startup.
- On every launch it picks a random Gen-8 Pokémon *and* a random form (Alolan, Galarian, Gmax...) and builds a `pokeget` command.
  - On the very first launch there's no cache yet, so you get a plain random dex number instead. Forms show up from the next launch on.
- `pokeget` prints the sprite as ANSI half-block characters (`▀▄`), and it has no size flag. So the dashboard:
  1. parses the ANSI colour codes into a pixel grid,
  2. trims empty borders,
  3. scales it with nearest-neighbour: small Pokémon grow to about **16 rows** tall, big ones shrink to **0.8×**, and nothing gets wider than **60** columns,
  4. re-emits it as dashboard text with one highlight group per colour pair.
- Why not just use a snacks `terminal` section? Terminal sections can't be centred exactly. Text sections can.

**Fixes I had to make:**

- **`lazy = false, priority = 1000`.** NvChad makes everything lazy, so without this, snacks never loaded at startup and the dashboard never appeared.
- **Vertically centred panes.** snacks top-aligns both panes. I wrap `Dashboard:render()` so it measures each pane, pads the shorter one so both are centred, renders, and then removes the padding again.
- **Statusline comes back.** snacks sets `laststatus=0` on the dashboard. A `SnacksDashboardOpened` autocmd sets it back to `3`, NvChad's global statusline.

Needs: `pokeget`, `gh` (logged in), `git`, `curl`, `lazygit` on your `PATH`.

### How to add it

1. Install the CLI tools:

```powershell
cargo install pokeget          # the sprite printer
winget install GitHub.cli      # then: gh auth login
winget install JesseDuffield.lazygit
```

2. Create `lua/pokemon.lua`. It picks the Pokémon and builds the `pokeget` command.

`lua/pokemon.lua`

```lua
local URL = "https://raw.githubusercontent.com/msikma/pokesprite/master/data/pokemon.json"
local CACHE = vim.fn.stdpath "cache" .. "/pokemon.json"

---@class PokeName
---@field eng string
---@field chs string
---@field jpn string
---@field jpn_ro string

---@class PokeSlug
---@field eng string
---@field jpn string
---@field jpn_ro string

---@class PokeForm
---@field has_female? boolean
---@field has_right? boolean
---@field has_unofficial_female_icon? boolean
---@field is_prev_gen_icon? boolean
---@field is_unofficial_icon? boolean
---@field is_unofficial_legacy_icon? boolean
---@field is_alias_of? string   -- name of another form, e.g. "$", "alola", "gmax"

---@class PokeGen
---@field forms table<string, PokeForm>  -- "$" is the default form

---@class Pokemon
---@field idx string              -- "025"
---@field name PokeName
---@field slug PokeSlug
---@field ["gen-7"]? PokeGen
---@field ["gen-8"]? PokeGen

---@alias PokemonData table<string, Pokemon>  -- keyed by dex number: "001".."898"

math.randomseed(vim.uv.hrtime())

local M = {}

-- Sync read of the cache; nil if it isn't there (or is corrupt).
---@return PokemonData?
local function load_cache()
  local f = io.open(CACHE)
  if not f then
    return nil
  end
  local ok, data = pcall(vim.json.decode, f:read "*a")
  f:close()
  return ok and data or nil
end

-- Async download into the cache; doesn't freeze the editor.
local function download()
  vim.system({ "curl", "-fsSL", "-o", CACHE, URL }, {}, function(res)
    if res.code ~= 0 then
      vim.schedule(function()
        vim.notify("pokemon.json download failed: " .. (res.stderr or ""), vim.log.levels.WARN)
      end)
    end
  end)
end

---@param data PokemonData
---@return string idx, string name, string form
local function pick(data)
  ---@type Pokemon[]
  local pool = vim.tbl_filter(function(p)
    return p["gen-8"] ~= nil
  end, vim.tbl_values(data))

  local mon = pool[math.random(#pool)]
  local forms = vim.tbl_keys(mon["gen-8"].forms)
  local form = forms[math.random(#forms)]
  return mon.idx, mon.name.eng, form == "$" and "" or form
end

-- A ready-to-run pokeget command. Sync, so the dashboard can call it while drawing.
---@return string, string
function M.command()
  local data = load_cache()
  if not data then
    download() -- ponytail: first launch gets a plain random mon; forms show up from the next launch
    return ("pokeget %d --hide-name"):format(math.random(1, 898)), "%RANDOM%"
  end
  local idx, name, form = pick(data)
  return ("pokeget %s --form %q --hide-name"):format(idx, form), ("%s [%s]"):format(name, form ~= "" and form or "Normal")
end

return M
```

3. Create `lua/plugins/dashboard.lua`. It parses and scales the sprite, defines the snacks dashboard, and patches the pane centring and the statusline.

`lua/plugins/dashboard.lua`

```lua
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
```

4. Add the `BufAdd` guard from section 1 to `init.lua`, or tabufline will throw errors when the dashboard closes.
5. Restart. The first launch downloads `pokemon.json` in the background, so forms appear from the second launch on. To get the dashboard back, run `:lua Snacks.dashboard()`.

---

## 4. Git & GitHub (`plugins/github.lua`)

This builds on the same snacks.nvim spec, adding `lazygit`, `gh`, and `picker`. NvChad's gitsigns still handles the signs in the gutter.

| Keys | Action |
|---|---|
| `<leader>gg` | lazygit |
| `<leader>gl` | lazygit log |
| `<leader>gi` / `<leader>gI` | GitHub issues: open / all |
| `<leader>gp` / `<leader>gP` | GitHub PRs: open / all |

- Why: I can triage issues and review PRs without leaving the editor. Combined with the dashboard, opening Neovim in a repo shows me what needs attention right away.

### How to add it

Create `lua/plugins/github.lua`. lazy.nvim merges it with the snacks spec in `dashboard.lua`, so the `opts` tables combine and snacks is still set up only once. You need `gh auth login` and `lazygit` on `PATH`.

`lua/plugins/github.lua`

```lua
return {
  {
    "folke/snacks.nvim",
    ---@type snacks.Config
    opts = {
      lazygit = { enabled = true },
      gh = { enabled = true },
      picker = { enabled = true },
    },
    keys = {
      { "<leader>gg", function() Snacks.lazygit() end, desc = "Lazygit" },
      { "<leader>gl", function() Snacks.lazygit.log() end, desc = "Lazygit log" },
      { "<leader>gi", function() Snacks.picker.gh_issue() end, desc = "GitHub Issues (open)" },
      { "<leader>gI", function() Snacks.picker.gh_issue { state = "all" } end, desc = "GitHub Issues (all)" },
      { "<leader>gp", function() Snacks.picker.gh_pr() end, desc = "GitHub Pull Requests (open)" },
      { "<leader>gP", function() Snacks.picker.gh_pr { state = "all" } end, desc = "GitHub Pull Requests (all)" },
    },
  },
}
```

---

## 5. Agentic coding (`plugins/ai.lua`)

### 5.1 Claude Code

[claudecode.nvim](https://github.com/coder/claudecode.nvim) runs Claude Code in a split and connects it to Neovim the same way the VS Code extension does. Claude sees my current selection and open files. When it edits a file, the change shows up as a **native Neovim diff** that I accept or reject.

| Keys | Action |
|---|---|
| `<leader>ac` | Toggle Claude |
| `<leader>af` | Focus Claude |
| `<leader>ar` | Resume a past session (`--resume`) |
| `<leader>aC` | Continue the last session (`--continue`) |
| `<leader>am` | Pick a model |
| `<leader>ab` | Add the current buffer to context |
| `<leader>as` | Visual: send selection · file tree: add file |
| `<leader>aa` / `<leader>ad` | Accept / deny Claude's diff |

- **The `cmd = { ... }` list matters.** If a plugin spec only has `keys`, lazy.nvim doesn't load it until you press one of those keys. That meant `:ClaudeCode` didn't exist on a fresh start. Listing the commands makes lazy.nvim create stubs for them that load the plugin on first use.
- `<leader>as` works in NvimTree, neo-tree, oil, mini.files, netrw, and the snacks explorer.

### 5.2 herdr

[herdr.nvim](https://github.com/raymondware/herdr.nvim) is a toggle terminal plus an agent status view.

| Keys | Action |
|---|---|
| `<C-g>` | Toggle herdr terminal |
| `<leader>ha` | Agent status |

- **Loaded on `VeryLazy`, not on a command.** lazy.nvim only adds a plugin to the runtimepath once it loads. With command-based loading, `:checkhealth herdr` said "no healthcheck found" and the lualine component stayed empty.
- **`keymaps = { toggle = false }`.** lazy's `keys` owns `<C-g>`. If herdr's setup *also* mapped it, there'd be two owners racing for the same key.
- **`agents = { auto_start = false }`.** It loads early, but doesn't start polling in the background until I ask for it.

Try it:
- Open a file, select a function, `<leader>as`, and ask Claude to refactor it. Review the diff, then `<leader>aa` or `<leader>ad`.

### How to add it

1. Install the [Claude Code CLI](https://docs.claude.com/en/docs/claude-code) so `claude` is on `PATH`. Install herdr too if you want the second plugin; otherwise delete its spec.
2. Create `lua/plugins/ai.lua`:

`lua/plugins/ai.lua`

```lua
return {
  {
    "coder/claudecode.nvim",
    dependencies = { "folke/snacks.nvim" },
    config = true,
    -- `cmd` lets lazy.nvim create command stubs that load the plugin on first use,
    -- so `:ClaudeCode` and friends work on a fresh start. Without it, a keys-only
    -- spec defers loading until a <leader>a* mapping is pressed and the commands
    -- would not exist yet.
    cmd = {
      "ClaudeCode",
      "ClaudeCodeFocus",
      "ClaudeCodeSelectModel",
      "ClaudeCodeAdd",
      "ClaudeCodeSend",
      "ClaudeCodeTreeAdd",
      "ClaudeCodeStatus",
      "ClaudeCodeStart",
      "ClaudeCodeStop",
      "ClaudeCodeOpen",
      "ClaudeCodeClose",
      "ClaudeCodeDiffAccept",
      "ClaudeCodeDiffDeny",
      "ClaudeCodeCloseAllDiffs",
    },
    keys = {
      { "<leader>a", nil, desc = "AI/Claude Code" },
      { "<leader>ac", "<cmd>ClaudeCode<cr>", desc = "Toggle Claude" },
      { "<leader>af", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude" },
      { "<leader>ar", "<cmd>ClaudeCode --resume<cr>", desc = "Resume Claude" },
      { "<leader>aC", "<cmd>ClaudeCode --continue<cr>", desc = "Continue Claude" },
      { "<leader>am", "<cmd>ClaudeCodeSelectModel<cr>", desc = "Select Claude model" },
      { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add current buffer" },
      { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send to Claude" },
      {
        "<leader>as",
        "<cmd>ClaudeCodeTreeAdd<cr>",
        desc = "Add file",
        ft = { "NvimTree", "neo-tree", "oil", "minifiles", "netrw", "snacks_picker_list" },
      },
      -- Diff management
      { "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
      { "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
    },
  },
  {
    "raymondware/herdr.nvim",
    -- VeryLazy, not cmd/keys: lazy.nvim only puts a plugin's directory on
    -- runtimepath when it loads, so a cmd-lazy herdr makes ":checkhealth herdr"
    -- report "no healthcheck found" and leaves the lualine component empty
    -- until the first toggle.
    event = "VeryLazy",
    keys = {
      {
        "<C-g>",
        function()
          require("herdr").toggle()
        end,
        desc = "herdr: toggle terminal",
      },
      {
        "<leader>ha",
        function()
          require("herdr").agents()
        end,
        desc = "herdr: agent status",
      },
    },
    config = function()
      require("herdr").setup {
        -- lazy's `keys` above owns the mappings, so setup() must not also claim
        -- one; two owners on the same lhs is a race nobody wins.
        keymaps = { toggle = false },
        -- Loading early must not mean polling early: no subprocess runs until
        -- :HerdrAgents or :HerdrPoll start asks for one.
        agents = { auto_start = false },
      }
    end,
  },
}
```

3. Restart, run `:ClaudeCode`, and check the connection with `:ClaudeCodeStatus`. For herdr, run `:checkhealth herdr`.

---

## 6. Navigation (`plugins/file_explorer.lua`)

- NvChad's **nvim-tree** (`<C-n>`) and **Telescope** (`<leader>ff`, `<leader>fw`, ...) are unchanged.
- **New:** [mini.files](https://github.com/nvim-mini/mini.files) on `<leader>fe`. It's a Miller-column explorer where you rename, move, or delete files by editing the listing like a normal buffer, then saving with `=`. I find it faster than a tree for quick file shuffling.

### How to add it

Create `lua/plugins/file_explorer.lua`. It loads on the first `<leader>fe`. Inside the explorer: `l`/`h` go in/out, `g?` shows help, `=` saves your edits.

`lua/plugins/file_explorer.lua`

```lua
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
```

---

## 7. Syntax: Treesitter (`plugins/init.lua`)

nvim-treesitter's `main` branch is a rewrite. It **removed** `ensure_installed`, the `highlight` option, and `:TSInstallAll`, which NvChad's default spec relies on. So I override the spec:

- `lazy = false`: the `main` branch doesn't support lazy-loading.
- `build = ":TSUpdate"`, replacing NvChad's build step, which called the removed command.
- Manually load NvChad's `syntax` and `treesitter` highlight caches. NvChad's old spec used to do this.
- Install parsers: **lua, luadoc, printf, vim, vimdoc, html, css, markdown, markdown_inline, latex**.
- A `FileType` autocmd runs `vim.treesitter.start()` on every buffer. It's wrapped in `pcall`, so filetypes without a parser are skipped silently.

Needs: `tree-sitter-cli` (`:MasonInstall tree-sitter-cli`).

### How to add it

1. `:MasonInstall tree-sitter-cli`. Building parsers also needs a C compiler on `PATH` (e.g. `winget install zig.zig` or MSVC build tools).
2. Replace `lua/plugins/init.lua`. It holds the treesitter override, plus the conform keymaps and the lspconfig hook used in section 8.

`lua/plugins/init.lua`

```lua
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
```

3. Restart, then run `:TSUpdate`. To add a language, put its parser name in the `install { ... }` list. Check with `:checkhealth nvim-treesitter`.

---

## 8. Code smarts

### 8.1 Language servers (`configs/lspconfig.lua`)

NvChad's defaults still provide the completion capabilities, the LSP keymaps (`gd`, `gD`, `<leader>ra`...), and `lua_ls`. I use Neovim 0.11+'s `vim.lsp.config` / `vim.lsp.enable` API instead of the old `lspconfig.x.setup{}`.

| Server | Language | Tweaks |
|---|---|---|
| `html`, `cssls` | HTML, CSS | stock |
| `basedpyright` | Python | Uses the project's `.venv\Scripts\python.exe` if it exists; type checking `standard` |
| `ruff` | Python | Lint + fixes; **hover disabled** so basedpyright owns hover |
| `gopls` | Go | `completeUnimported`, `usePlaceholders`, `staticcheck`, `gofumpt` |
| `ts_ls` | JS / TS | stock |
| `astro` | Astro | stock (also formats `.astro`) |
| `tailwindcss` | Tailwind | stock |

- **The `.venv` lookup** uses the Windows layout (`Scripts/`, not `bin/`). With it, basedpyright resolves imports in `uv` projects without needing to activate anything first.
- **Inlay hints are on globally.** Toggle with `:lua vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())`.

Install the servers through `:Mason`.

#### How to add it

1. Install the servers:

```vim
:MasonInstall basedpyright ruff gopls typescript-language-server astro-language-server tailwindcss-language-server html-lsp css-lsp lua-language-server
```

`gopls` needs Go installed first (`winget install GoLang.Go`).

2. Replace `lua/configs/lspconfig.lua`. `plugins/init.lua` already loads it from the `nvim-lspconfig` spec. Server names match the files in nvim-lspconfig's `lsp/` folder, so adding a server is one more string in `vim.lsp.enable { ... }`.

`lua/configs/lspconfig.lua`

```lua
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
```

3. Open a file and run `:checkhealth vim.lsp` to see which clients attached.

### 8.2 Formatting (`configs/conform.lua`)

| Filetype | Formatters |
|---|---|
| Lua | `stylua` |
| Python | `ruff_organize_imports` → `ruff_format` |
| Go | `goimports` → `gofumpt` |
| JS / TS / JSX / TSX | `prettier` |
| Anything else (e.g. Astro) | the attached LSP |

- **Format-on-save is off, on purpose.** I format with `grf` or `<leader>F`. conform has no `enabled = false` switch: setting `format_on_save` to *any* table turns it on, so the key is simply left out.
- `lsp_format = "fallback"`: if none of the listed formatters are installed, it uses the LSP's formatting instead.

#### How to add it

1. `:MasonInstall stylua prettier goimports gofumpt` (ruff is already installed from 8.1).
2. Replace `lua/configs/conform.lua`. The `grf` / `<leader>F` keys live in the conform spec in `plugins/init.lua` (section 7).

`lua/configs/conform.lua`

```lua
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
```

3. Run `:ConformInfo` in a buffer to see which formatter will run. If you want format-on-save after all, add `format_on_save = { timeout_ms = 500 }` to the options and uncomment `event = 'BufWritePre'` in the spec.

### 8.3 Lean 4 (`plugins/lean.lua`)

- [lean.nvim](https://github.com/Julian/lean.nvim) loads only when a `.lean` file is opened.
- `mappings = true` turns on its default keymaps: the infoview, goal display, and Unicode abbreviations like `\alpha` → `α`.

#### How to add it

1. Install Lean through [elan](https://github.com/leanprover/elan), then start a project with `lake new myproj math`.
2. Create `lua/plugins/lean.lua`:

`lua/plugins/lean.lua`

```lua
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
}
```

3. Open a `.lean` file inside the project. The infoview opens on the right. Run `:checkhealth lean` if it doesn't.

---

## 9. Notes & math (`plugins/markdown_math.lua`)

- [mdkite.nvim](https://github.com/selimacerbas/mdkite.nvim) (+ kitehost.nvim) shows a live markdown preview in the browser. It replaces render-markdown.nvim, which I dropped.
  - `instance_mode = "takeover"`: one browser tab, reused, on port **8421**.
  - Dark theme, **300 ms** debounce, opens the browser automatically.
  - Loads on markdown files or `:MdKite`. `:MdKite` starts the preview; `:MdKite stop`, `refresh`, and `toggle` do what they say.
- [mini.pairs](https://github.com/nvim-mini/mini.pairs): typing `$` inserts `$$` (unless it's escaped as `\$`), for inline LaTeX.
  - Only in markdown and tex buffers, and only for `$`. Brackets and quotes stay with NvChad's nvim-autopairs.
- The `markdown`, `markdown_inline`, and `latex` Treesitter parsers (section 7) handle highlighting.

### How to add it

1. Make sure `markdown`, `markdown_inline`, and `latex` are in the treesitter `install { ... }` list (section 7).
2. Create `lua/plugins/markdown_math.lua`:

`lua/plugins/markdown_math.lua`

```lua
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
```

3. Open a `.md` file, run `:MdKite`, and the browser opens on `localhost:8421`. In insert mode, `$` should give you `$|$`.

---

## Known rough edges

Things I've noticed and not cleaned up yet:

- **Go tooling isn't installed.** Mason can't build `gopls`, `gofumpt`, or `goimports` without `go` on `PATH`. Install Go, then `:MasonInstall gopls gofumpt goimports`.
- `.luarc.json` has absolute paths to my machine. Change them if you clone this.

Fixed since the first version of this doc:
- **HTML LSP crash.** The html server asked Neovim for `css` settings, got `null`, and crashed with `Cannot read properties of null (reading 'validProperties')`. `lspconfig.lua` now gives it an empty `css.lint` table.
- **mini.pairs and mdkite never loaded**, because they had no lazy trigger. mdkite now loads on markdown files or `:MdKite`. mini.pairs loads on markdown/tex and maps only `$` → `$$`, per buffer, so it no longer fights NvChad's nvim-autopairs.
- Removed the redundant `{ import = "plugins.dashboard" }` and fixed the `evenf` → `event` typo.

---

## External tools checklist

| Tool | Why |
|---|---|
| Neovim **0.12+** | `:restart`, `vim.lsp.config`/`enable` |
| `git`, `curl` | lazy.nvim bootstrap, Pokémon data |
| `gh` (authenticated) | Dashboard issues/PRs, GitHub pickers |
| `lazygit` | `<leader>gg` |
| `pokeget` | Dashboard sprite |
| `claude` (Claude Code CLI) | claudecode.nvim |
| `tree-sitter-cli` | Treesitter `main` branch parser builds |
| A Nerd Font | Icons |
| Windows Terminal `sendInput` actions | `` <C-`> `` and `<C-;>` |
| Mason: `stylua`, `ruff`, `basedpyright`, `gopls`, `goimports`, `gofumpt`, `prettier`, `typescript-language-server`, `astro-language-server`, `tailwindcss-language-server` | LSP + formatting |
| Lean 4 (`elan`) | lean.nvim |

---

## Wrapping up

NvChad gave me a solid, good-looking base. Most of my changes are about turning the editor into a place where I can see my GitHub work at a glance, talk to an agent without switching windows, and review its diffs like any other code. The rest is fixing things that changed upstream (treesitter `main`, snacks vs. tabufline) and getting keys to work on Windows.

If you want to borrow something, the dashboard (`dashboard.lua` + `pokemon.lua`) and the `ai.lua` spec are the most self-contained pieces. Drop them into your own `lua/plugins/` and go.

Thanks for reading!
