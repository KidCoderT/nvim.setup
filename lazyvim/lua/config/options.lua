-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
-- render-markdown.nvim shells out to `latex2text` (pylatexenc) for LaTeX/math; on
-- Windows its stdout defaults to cp1252, which cannot encode non-Latin symbols
-- (α, ∫, ...), so formulas with unicode silently fail. Force UTF-8 for child procs.
vim.env.PYTHONIOENCODING = "utf-8"
