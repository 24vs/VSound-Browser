-- VSound Nested FX Browser: local sidecar storage
-- This module deliberately does NOT read or write REAPER ExtState.
-- Keep it beside REAPER_Nested_FX_Browser_v9_browser.lua.

local Storage = {}
local source = debug.getinfo(1, "S").source or ""
local path = source:sub(1, 1) == "@" and source:sub(2) or ""
local dir = path:match("^(.*[\\\\/])")
if not dir then error("Cannot determine folder for browser data file") end
local DATA_PATH = dir .. "VSound_Nested_FX_Browser_Public_Data.ini"

local data = { map = {}, folders = {}, order = {}, settings = {} }
local dataFileExists = false

local function hexEncode(s)
  local out = {}
  s = tostring(s or "")
  for i = 1, #s do out[#out + 1] = string.format("%02X", s:byte(i)) end
  return table.concat(out)
end
local function hexDecode(s)
  if not s or (#s % 2) ~= 0 or s:find("[^%x]") then return nil end
  return (s:gsub("..", function(pair) return string.char(tonumber(pair, 16)) end))
end

local function loadFile()
  local f = io.open(DATA_PATH, "rb")
  if not f then return end
  dataFileExists = true
  for line in f:lines() do
    local kind, a, b = line:match("^([MFOS])\t([%x]*)\t?([%x]*)$")
    if kind == "M" then
      local k, v = hexDecode(a), hexDecode(b)
      if k and v then data.map[k] = v end
    elseif kind == "F" then
      local v = hexDecode(a)
      if v and v ~= "" then data.folders[v] = true end
    elseif kind == "O" then
      local v = hexDecode(a)
      if v and v ~= "" then data.order[#data.order + 1] = v end
    elseif kind == "S" then
      local k, v = hexDecode(a), hexDecode(b)
      if k and v then data.settings[k] = v end
    end
  end
  f:close()
end

local function saveFile()
  local tmp = DATA_PATH .. ".tmp"
  local f, err = io.open(tmp, "wb")
  if not f then return false, err end
  local keys = {}
  for k in pairs(data.map) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do f:write("M\t", hexEncode(k), "\t", hexEncode(data.map[k]), "\n") end
  local folders = {}
  for v in pairs(data.folders) do folders[#folders + 1] = v end
  table.sort(folders, function(a,b) return a:lower() < b:lower() end)
  for _, v in ipairs(folders) do f:write("F\t", hexEncode(v), "\n") end
  for _, v in ipairs(data.order) do f:write("O\t", hexEncode(v), "\n") end
  keys = {}
  for k in pairs(data.settings) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do f:write("S\t", hexEncode(k), "\t", hexEncode(data.settings[k]), "\n") end
  f:flush()
  f:close()
  local backup = DATA_PATH .. ".bak"
  os.remove(backup)
  local hadOld = os.rename(DATA_PATH, backup)
  local ok, renameErr = os.rename(tmp, DATA_PATH)
  if not ok then
    if hadOld then os.rename(backup, DATA_PATH) end
    os.remove(tmp)
    return false, renameErr
  end
  os.remove(backup)
  dataFileExists = true
  return true
end

loadFile()

function Storage.needsLegacyImport()
  return not dataFileExists
end

function Storage.importLegacy(legacy)
  if dataFileExists then return false end
  legacy = legacy or {}
  for line in ((legacy.map or "") .. "\n"):gmatch("(.-)\n") do
    local tab = line:find("\t", 1, true)
    if tab then
      local k, v = line:sub(1, tab - 1), line:sub(tab + 1)
      if k ~= "" then data.map[k] = v end
    end
  end
  for line in ((legacy.folders or "") .. "\n"):gmatch("(.-)\n") do
    if line ~= "" then data.folders[line] = true end
  end
  for line in ((legacy.order or "") .. "\n"):gmatch("(.-)\n") do
    if line ~= "" then data.order[#data.order + 1] = line end
  end
  for k, v in pairs(legacy.settings or {}) do
    if v and v ~= "" then data.settings[k] = v end
  end
  saveFile()
  return true
end

function Storage.loadMap()
  local out = {}
  for k, v in pairs(data.map) do out[k] = v end
  return out
end
function Storage.saveMap(map)
  data.map = {}
  for k, v in pairs(map or {}) do data.map[k] = tostring(v) end
  return saveFile()
end
function Storage.loadFolders()
  local out = {}
  for k, v in pairs(data.folders) do out[k] = v end
  return out
end
function Storage.loadFolderOrder()
  local out = {}
  for i, v in ipairs(data.order) do out[i] = v end
  return out
end
function Storage.saveFolderOrder(order)
  data.order = {}
  for _, v in ipairs(order or {}) do data.order[#data.order + 1] = v end
  return saveFile()
end
function Storage.saveFolders(set, order)
  data.folders = {}
  for folder in pairs(set or {}) do if folder ~= "" then data.folders[folder] = true end end
  data.order = {}
  local seen = {}
  for _, folder in ipairs(order or {}) do
    if data.folders[folder] and not seen[folder] then
      data.order[#data.order + 1] = folder
      seen[folder] = true
    end
  end
  local missing = {}
  for folder in pairs(data.folders) do if not seen[folder] then missing[#missing + 1] = folder end end
  table.sort(missing, function(a,b) return a:lower() < b:lower() end)
  for _, folder in ipairs(missing) do data.order[#data.order + 1] = folder end
  saveFile()
  return Storage.loadFolderOrder()
end
function Storage.getSetting(key)
  return data.settings[key]
end
function Storage.setSetting(key, value)
  data.settings[key] = tostring(value or "")
  return saveFile()
end

return Storage
