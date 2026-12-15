#!/usr/bin/env lua

local map = vim.keymap.set

vim.cmd([[packadd vim-fugitive]])
map("n", "<space>gg", "<Cmd>G<CR>")
map("n", "<space>gd", ":<c-u>Gvdiffsplit ")
map("n", "g<space>", ":<c-u>G ")

-- git log
map("n", "gl", function()
  local count = vim.v.count
  local log_arg = count > 0 and (" -" .. count) or ""
  return "<Cmd>G log" .. log_arg .. "<CR>"
end, { expr = true, silent = true })
-- fold by files for viewing commits
vim.api.nvim_create_autocmd("User", {pattern="FugitiveCommit", command="setlocal foldmethod=syntax"})
vim.cmd(
  [[
  cabbrev <expr> g (getcmdtype()==':' && getcmdline() == 'g' ? 'G' : 'g')
  cabbrev <expr> git (getcmdtype()==':' && getcmdline() == 'git' ? 'G' : 'g')
  set statusline+=\ %{fugitive#statusline()}
  ]]
)
