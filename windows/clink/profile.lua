#!/usr/bin/env lua

local p = clink.promptfilter(30)

local GREEN = "\x1b[92m"
local BLUE  = "\x1b[38;2;0;95;255m"
local RESET = "\x1b[0m"

function p:filter(prompt)
    local cwd = clink.get_cwd()
    local drive = cwd:match("^(%a):") or "?"
    local leaf = cwd:match("([^\\]+)$") or ""

    local sep = leaf ~= "" and ":" or ""
    return GREEN .. drive .. RESET .. sep .. BLUE .. leaf .. RESET .. "$ "
end
