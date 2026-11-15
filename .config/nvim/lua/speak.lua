local M = {}

local voice_zh = "zh-CN-XiaoxiaoNeural"
local voice_other = "en-US-EmmaMultilingualNeural"
local rate = "+5%"

local job
local ready = false
local starting = false
local playing = false
local pending

local function send(t)
  if not (job and not job:is_closing()) then
    return false
  end
  local ok = pcall(job.write, job, vim.json.encode(t) .. "\n")
  return ok
end

local function speak(text)
  local voice = text:find "[\227-\234\239]" and voice_zh or voice_other
  if send { cmd = "speak", voice = voice, rate = rate, text = text } then
    starting = true
  end
end

local function on_event(ev)
  local evtype = type(ev) == "table" and ev.event or nil
  if evtype == "ready" then
    ready = true
    if pending and pending ~= "" then
      local text = pending
      pending = nil
      vim.schedule(function() speak(text) end)
    end
  elseif evtype == "start" then
    starting = false
    playing = true
  elseif evtype == "done" then
    starting = false
    playing = false
  elseif evtype == "error" then
    starting = false
    playing = false
    vim.schedule(function()
      vim.notify("speak failed: " .. tostring(ev.message or "?"), vim.log.levels.ERROR)
    end)
  end
end

local function spawn()
  if job and not job:is_closing() then
    return true
  end
  local uvx = vim.fn.exepath "uvx"
  if uvx == "" then
    vim.notify("uvx not found on PATH", vim.log.levels.ERROR)
    return false
  end
  local script = vim.fn.stdpath "config" .. "/scripts/edge_tts_daemon.py"
  local buf = ""
  ready = false
  starting = false
  playing = false
  job = vim.system({ uvx, "--from", "edge-tts", "python", script }, {
    stdin = true,
    stdout = function(_, data)
      if not data then
        return
      end
      buf = buf .. data
      while true do
        local nl = buf:find "\n"
        if not nl then
          break
        end
        local line = buf:sub(1, nl - 1)
        buf = buf:sub(nl + 1)
        local ok, ev = pcall(vim.json.decode, line)
        if ok then
          on_event(ev)
        end
      end
    end,
  }, function()
    job = nil
    ready = false
    starting = false
    playing = false
  end)
  return true
end

function M.toggle(text)
  if starting or playing then
    pending = nil
    send { cmd = "stop" }
    starting = false
    playing = false
    return
  end
  if ready then
    speak(text)
    return
  end
  if spawn() then
    pending = text
    return
  end
end

function M.state()
  return { ready = ready, starting = starting, playing = playing, alive = job ~= nil }
end

return M
