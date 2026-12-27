-- NvChad's own keys; Space c h lists them all.
require "nvchad.mappings"

local map = vim.keymap.set
local code = require "run"

map({ "n", "i" }, "<F5>", code.run, { desc = "code 编译并运行" })
map({ "n", "i" }, "<F6>", code.build, { desc = "code 只编译" })
map("n", "<leader>rr", code.run, { desc = "code 编译并运行" })
map("n", "<leader>rb", code.build, { desc = "code 只编译" })
map("n", "<leader><space>", "<cmd>Telescope find_files<cr>", { desc = "telescope 打开文件" })
map("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "LSP 快速修复" })
map("n", "<leader>q", "<cmd>quit<cr>", { desc = "general 关闭" })
map({ "i", "x" }, "<C-s>", "<cmd>write<cr><esc>", { desc = "general save file" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "terminal 离开输入" })
