-- File: run_abstracted_lldb_dap_smoke.lua
-- SPDX-License-Identifier: Apache-2.0
-- Copyright 2026 reeloc10

package.path = "/fedora-setup/?.lua;" .. package.path

local DapClient = require("dap_client")

local disconnected = false
local exit_timer = nil
local quitting = false
local client

local function close_exit_timer()
  if exit_timer then
    if not exit_timer:is_closing() then
      exit_timer:stop()
      exit_timer:close()
    end
    exit_timer = nil
  end
end

local function quit_headless(code)
  if quitting then return end
  quitting = true
  close_exit_timer()
  vim.schedule(function()
    vim.cmd(code == 0 and "qa!" or "cq!")
  end)
end

client = DapClient.new({
  cmd = "/sysroot/usr/bin/lldb-dap",
  args = { "--no-lldbinit" },
  adapter_id = "lldb-dap",
  on_log = function(msg)
    print(msg)
  end,
  on_snapshot = function(snap)
    print(string.format(
      "[snap] state=%s locals_ready=%s disconnecting=%s frames=%d vars=%d",
      tostring(snap.state),
      tostring(snap.locals_ready),
      tostring(snap.disconnecting),
      #(snap.frames or {}),
      #(snap.variables or {})
    ))
    if snap.state == "stopped" and snap.locals_ready and not disconnected then
      print("FRAMES: " .. vim.inspect(snap.frames))
      print("VARS:   " .. vim.inspect(snap.variables))
      disconnected = true
      client:disarm_timeout()
      client:disconnect(true)
      close_exit_timer()
      exit_timer = vim.uv.new_timer()
      exit_timer:start(1500, 0, function()
        client:stop(true)
        quit_headless(0)
      end)
    elseif snap.state == "disconnected" then
      client:stop(false)
      quit_headless(0)
    elseif snap.state == "exited" and not snap.disconnecting then
      client:stop(false)
      quit_headless(0)
    elseif snap.state == "error" then
      client:stop(true)
      quit_headless(1)
    end
  end,
})

client:start({
  launch = {
    program = "/workspace/oop_demo.bin",
    cwd = "/workspace",
    stopOnEntry = false,
  },
  breakpoints = { { name = "main" } },
}, 10000)
