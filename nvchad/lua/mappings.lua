require "nvchad.mappings"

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
vim.cmd("packadd nvim.undotree")
vim.keymap.set("n", "<leader>u", require("undotree").open)
