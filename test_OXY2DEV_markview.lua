-- File: test_OXY2DEV_markview.lua
-- SPDX-License-Identifier: Apache-2.0
-- Copyright 2026 reeloc10

-- Prepend your pinned clone directly to runtimepath
vim.opt.rtp:prepend("/external_markview.nvim")

-- Minimal setup (zero external icon plugins needed)
require("markview").setup({
  preview = {
    icon_provider = "internal",
  },
})

-- Match the conceal behavior markview expects for markdown buffers
vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function(args)
    vim.wo[0].conceallevel = 2
    vim.wo[0].concealcursor = "c"
    pcall(vim.treesitter.start, args.buf)
  end,
})
