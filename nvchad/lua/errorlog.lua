-- NvChad persists no errors: append every WARN/ERROR notification (LSP failures, plugin
-- stack traces, dashboard/lean noise) to data/logs/error.log so they outlive :messages.
-- Multi-line messages are flattened to one grep-able line each; file rotates at 1 MiB.

local logdir = vim.fn.stdpath "data" .. "/logs"
local logfile = logdir .. "/error.log"
vim.fn.mkdir(logdir, "p")

local level_name = { [vim.log.levels.WARN] = "WARN ", [vim.log.levels.ERROR] = "ERROR" }
local notify = vim.notify

vim.notify = function(msg, level, opts)
  local name = level_name[level or vim.log.levels.INFO]
  if name then
    local st = vim.uv.fs_stat(logfile)
    if st and st.size > 2 ^ 20 then
      vim.uv.fs_unlink(logfile .. ".1")
      vim.uv.fs_rename(logfile, logfile .. ".1")
    end
    -- strip ANSI/OSC junk: terminal-job notifications embed raw escape codes
    local clean = tostring(msg)
      :gsub("\27%][^\a]*\a?", "")
      :gsub("\27%[[%d;?>%-]*[@-~]", "")
      :gsub("[\a\27]", "")
    local text = (clean:gsub("[\r\n]+", " \\n "):gsub("%s+$", ""))
    local f = io.open(logfile, "a")
    if f then
      f:write(("%s %-5s [%s] %s\n"):format(os.date "%Y-%m-%d %H:%M:%S", name, vim.fn.getcwd(), text))
      f:close()
    end
  end
  return notify(msg, level, opts)
end
