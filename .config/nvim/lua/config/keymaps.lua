local map = vim.keymap.set

map({ "n", "x", "o" }, "H", "^", { desc = "Go to first non-blank character" })
map({ "n", "x", "o" }, "L", "$", { desc = "Go to end of line" })
map("n", "J", "gT", { desc = "Previous tab" })
map("n", "K", "gt", { desc = "Next tab" })

map("x", "p", "pgvy", { desc = "Paste and yank the pasted text" })
map("x", "<", "<gv", { desc = "Indent left and keep selection" })
map("x", ">", ">gv", { desc = "Indent right and keep selection" })

-- 可视模式下 d 删除但不覆盖系统剪切板
map("v", "d", '"_d', { desc = "Delete without yanking" })

-- 可视模式下 s 替换选中的内容（不覆盖系统剪切板）
map("v", "s", '"_s', { desc = "Substitute selection" })
