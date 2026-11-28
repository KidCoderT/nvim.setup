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
