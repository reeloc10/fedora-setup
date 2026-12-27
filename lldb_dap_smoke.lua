-- File: lldb_dap_smoke.lua
-- SPDX-License-Identifier: Apache-2.0
-- Copyright 2026 reeloc10

local uv = vim.uv or vim.loop

local lldb_dap = "/sysroot/usr/bin/lldb-dap"
local program = "/workspace/oop_demo.bin"
local cwd = "/workspace"

local stdin = uv.new_pipe(false)
local stdout = uv.new_pipe(false)
local stderr = uv.new_pipe(false)

local seq = 0
local buf = ""
local handle

local function send(command, args)
  seq = seq + 1
  local body = vim.json.encode({
    seq = seq,
    type = "request",
    command = command,
    arguments = args or {},
  })
  local frame = string.format("Content-Length: %d\r\n\r\n%s", #body, body)
  stdin:write(frame)
  print(string.format(">>> [%d] %s", seq, command))
end

local function shutdown(code)
  if handle and not handle:is_closing() then
    handle:kill("sigterm")
  end
  os.exit(code or 0)
end

local function on_message(msg)
  if msg.type == "response" then
    print(string.format("<<< RESPONSE [%s] success=%s", msg.command, tostring(msg.success)))
    if not msg.success then
      print(vim.inspect(msg))
      shutdown(1)
    end
    if msg.command == "initialize" then
      send("launch", {
        program = program,
        cwd = cwd,
        stopOnEntry = false,
      })
      send("setFunctionBreakpoints", {
        breakpoints = { { name = "main" } },
      })
      send("configurationDone", {})
    elseif msg.command == "threads" then
      local threads = (msg.body and msg.body.threads) or {}
      if threads[1] then
        send("stackTrace", { threadId = threads[1].id, startFrame = 0, levels = 5 })
      else
        send("disconnect", { terminateDebuggee = true })
      end
    elseif msg.command == "stackTrace" then
      print(vim.inspect(msg.body and msg.body.stackFrames or msg.body))
      send("disconnect", { terminateDebuggee = true })
    elseif msg.command == "disconnect" then
      shutdown(0)
    end
  elseif msg.type == "event" then
    print(string.format("<<< EVENT %s", msg.event))
    if msg.event == "stopped" then
      print(vim.inspect(msg.body))
      send("threads", {})
    elseif msg.event == "terminated" or msg.event == "exited" then
      print(vim.inspect(msg.body))
      shutdown(0)
    end
  end
end

local function feed(chunk)
  buf = buf .. chunk
  while true do
    local header_end = buf:find("\r\n\r\n", 1, true)
    if not header_end then break end
    local header = buf:sub(1, header_end - 1)
    local len_str = header:match("Content%-Length:%s*(%d+)")
    if not len_str then
      buf = buf:sub(header_end + 4)
      break
    end
    local content_len = tonumber(len_str)
    local msg_start = header_end + 4
    local msg_end = msg_start + content_len - 1
    if #buf < msg_end then break end
    local raw = buf:sub(msg_start, msg_end)
    buf = buf:sub(msg_end + 1)
    local ok, decoded = pcall(vim.json.decode, raw)
    if ok then
      on_message(decoded)
    else
      print("JSON decode error: " .. raw)
    end
  end
end

handle = uv.spawn(lldb_dap, {
  args = { "--no-lldbinit" },
  stdio = { stdin, stdout, stderr },
}, function(code, signal)
  print(string.format("lldb-dap exited: code=%d signal=%d", code, signal))
end)

stdout:read_start(function(err, data)
  assert(not err, err)
  if data then feed(data) end
end)

stderr:read_start(function(err, data)
  if data then io.stderr:write("[lldb-dap stderr] " .. data) end
end)

send("initialize", {
  clientID = "nvim-lua-smoke",
  adapterID = "lldb-dap",
  pathFormat = "path",
  linesStartAt1 = true,
  columnsStartAt1 = true,
})

-- Keep event loop alive until shutdown() or 10s timeout
local timer = uv.new_timer()
timer:start(10000, 0, function()
  print("TIMEOUT waiting for DAP response/event")
  shutdown(1)
end)
