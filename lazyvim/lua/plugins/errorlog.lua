-- Persist every WARN/ERROR notification to data/logs/error.log (snacks history is session-only).
-- Wrap Snacks.notifier.notify rather than vim.notify: snacks and then noice each replace
-- vim.notify, but noice's notify view renders through Snacks.notifier.notify, so plain
-- vim.notify calls *and* noice-captured :messages errors (E5108 etc.) all land here.
-- Multi-line messages are flattened to one grep-able line each; file rotates at 1 MiB.
return {
  "folke/snacks.nvim",
  opts = function()
    local logdir = vim.fn.stdpath("data") .. "/logs"
    local logfile = logdir .. "/error.log"
    vim.fn.mkdir(logdir, "p")

    local level_name = { [vim.log.levels.WARN] = "WARN ", [vim.log.levels.ERROR] = "ERROR" }
    local notifier = require("snacks.notifier")
    local notify = notifier.notify

    notifier.notify = function(msg, level, opts)
      -- noice passes string levels ("error"), plain vim.notify passes numbers
      local name = level_name[type(level) == "string" and vim.log.levels[level:upper()] or level]
      if name then
        local st = vim.uv.fs_stat(logfile)
        if st and st.size > 2 ^ 20 then
          vim.uv.fs_unlink(logfile .. ".1")
          vim.uv.fs_rename(logfile, logfile .. ".1")
        end
        -- strip ANSI/OSC junk: terminal-job notifications embed raw escape codes
        local clean = (type(msg) == "table" and table.concat(msg, "\n") or tostring(msg))
          :gsub("\27%][^\a]*\a?", "")
          :gsub("\27%[[%d;?>%-]*[@-~]", "")
          :gsub("[\a\27]", "")
        local text = (clean:gsub("[\r\n]+", " \\n "):gsub("%s+$", ""))
        local f = io.open(logfile, "a")
        if f then
          f:write(("%s %-5s [%s] %s\n"):format(os.date("%Y-%m-%d %H:%M:%S"), name, vim.fn.getcwd(), text))
          f:close()
        end
      end
      return notify(msg, level, opts)
    end
  end,
}
