-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

local map = vim.keymap.set

-- H 跳转到行首（第一个非空字符）
map({ "n", "v" }, "H", "^", { desc = "Go to first non-blank character" })

-- L 跳转到行末
map({ "n", "v" }, "L", "$", { desc = "Go to end of line" })

-- J 上一个标签页 (buffer)
map("n", "J", "<cmd>bprevious<cr>", { desc = "Prev Buffer" })

-- K 下一个标签页 (buffer)
map("n", "K", "<cmd>bnext<cr>", { desc = "Next Buffer" })

-- 可视模式下 d 删除但不覆盖系统剪切板
map("v", "d", '"_d', { desc = "Delete without yanking" })

-- 可视模式下 s 替换选中的内容（不覆盖系统剪切板）
map("v", "s", '"_s', { desc = "Substitute selection" })