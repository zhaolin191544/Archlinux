require "nvchad.autocmds"

local autocmd = vim.api.nvim_create_autocmd

-- Parsers are compiled the first time a language is opened.
autocmd("FileType", {
  callback = function(ev)
    local lang = vim.treesitter.language.get_lang(ev.match)
    if not lang or vim.bo[ev.buf].buftype ~= "" or pcall(vim.treesitter.language.inspect, lang) then return end
    local ts = require "nvim-treesitter"
    if not vim.tbl_contains(ts.get_available(), lang) then return end
    ts.install({ lang }):await(vim.schedule_wrap(function()
      if vim.api.nvim_buf_is_valid(ev.buf) then pcall(vim.treesitter.start, ev.buf, lang) end
    end))
  end,
})

-- Typing Chinese: leave the input method in English outside insert mode.
if vim.fn.executable "fcitx5-remote" == 1 then
  autocmd("InsertLeave", { callback = function() vim.system { "fcitx5-remote", "-c" } end })
end

autocmd("TextYankPost", { callback = function() vim.hl.on_yank { timeout = 150 } end })
