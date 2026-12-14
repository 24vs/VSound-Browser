-- REAPER Nested FX Browser v9 — toolbar launcher/toggle
-- Keep this launcher assigned to the toolbar. The companion browser script runs the gfx window.
local SECTION = "VSoundNestedFXBrowser"
local RUN_KEY = "running_v9"
local CLOSE_KEY = "close_request_v9"

local source = debug.getinfo(1, "S").source
local thisPath = source:sub(1,1) == "@" and source:sub(2) or source
local dir = thisPath:match("^(.*)[/\\]") or "."
local sep = package.config:sub(1,1)
local workerPath = dir .. sep .. "REAPER_Nested_FX_Browser_v9_browser.lua"

if reaper.GetExtState(SECTION, RUN_KEY) == "1" then
  reaper.SetExtState(SECTION, CLOSE_KEY, "1", false)
  return
end

local cmd = reaper.AddRemoveReaScript(true, 0, workerPath, true)
if not cmd or cmd == 0 then
  reaper.ShowMessageBox("Could not register the browser script:\n" .. workerPath .. "\n\nKeep the launcher and browser Lua files in the same folder, then try again.", "Nested FX Browser", 0)
  return
end
reaper.Main_OnCommand(cmd, 0)
