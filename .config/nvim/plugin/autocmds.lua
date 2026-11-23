#!/usr/bin/env lua

local au = vim.api.nvim_create_autocmd
local group = vim.api.nvim_create_augroup("TlGroup", { clear = true })

-- {{{ don't auto-insert comment char on linebreak
au("FileType",
  {
    pattern = "*",
    group = group,
    command = [[set formatoptions-=ro]]
  }) -- }}}
-- {{{ basic config for terminal buffer https://github.com/neovim/neovim/issues/14986
au("TermOpen",
  {
    pattern = "*",
    group = group,
    command = [[setlocal statusline=channel:\ %{&channel}]]
  }) -- }}}

-- {{{ auto save
au({ "FocusLost", "BufLeave" }, {
  pattern = "*",
  group = group,
  command = "silent! update",
}) -- }}}

-- -- {{{ q/, q: -- cursor_up_when_entering_cmdwin
-- au("CmdwinEnter",
--   {
--     group = group,
--     command = [[normal! k]]
--   }) -- }}}

-- au("TextYankPost", {
--   group = group,
--   callback = function()
--     vim.highlight.on_yank { higroup = "IncSearch", timeout = 200 }
--   end,
-- })

-- au("BufEnter", { pattern = "term://*", command = 'startinsert' })
-- Output is followed if cursor is on the last line.
-- au("BufLeave", { pattern = "term://*", command = 'normal G' })

-- lsp document highlight {{{
-- :help vim.lsp.buf.document_highlight()

au("LspAttach", {
  group = group,
  callback = function(event)
    local bufnr = event.buf
    local client = vim.lsp.get_client_by_id(event.data.client_id)

    if not client then
      return
    end

    if client:supports_method("textDocument/documentHighlight") then
      au({ "CursorHold", "CursorHoldI" }, {
        group = group,
        buffer = bufnr,
        callback = vim.lsp.buf.document_highlight,
      })

      au({"CursorMoved", "CursorMovedI"}, {
        group = group,
        buffer = bufnr,
        callback = vim.lsp.buf.clear_references,
      })
    end
  end,
})

-- }}}

