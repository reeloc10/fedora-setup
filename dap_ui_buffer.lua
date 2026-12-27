-- File: dap_ui_buffer.lua
-- SPDX-License-Identifier: Apache-2.0
-- Copyright 2026 reeloc10

local M = {}

function M.new()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "dap-view"

  local function render(snap)
    local lines = {
      string.format("STATE: %s", snap.state or "unknown"),
      "",
      "FRAMES:",
    }
    for i, f in ipairs(snap.frames or {}) do
      local src = f.source and (f.source.path or f.source.name) or "<unknown>"
      lines[#lines + 1] = string.format("  #%d %s (%s:%d)", i - 1, f.name or "?", src, f.line or 0)
    end

    lines[#lines + 1] = ""
    lines[#lines + 1] = "VARIABLES:"
    for _, v in ipairs(snap.variables or {}) do
      lines[#lines + 1] = string.format("  %s = %s (%s)", v.name or "?", v.value or "", v.type or "")
    end

    vim.schedule(function()
      if not vim.api.nvim_buf_is_valid(buf) then return end
      vim.bo[buf].modifiable = true
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
      vim.bo[buf].modifiable = false
    end)
  end

  local function open_split()
    vim.cmd("botright vsplit")
    vim.api.nvim_win_set_buf(0, buf)
  end

  return {
    buf = buf,
    render = render,
    open_split = open_split,
  }
end

return M
