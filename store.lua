-- Saved files (profiles, settings, records).
-- LOVE for Switch keeps saves inside the game's own folder, so deleting that folder to
-- update would delete everyone's profiles. On a Switch everything is therefore kept in one
-- file beside the game folder instead, with a second copy in the usual place.
local M = { nx = love.system.getOS() == "NX" }
-- These keep the game's old name so that everyone's saves carry over.
M.places = { "sdmc:/switch/know-it-alps-saves.txt", "sdmc:/know-it-alps-saves.txt" }
local NAMES = { "profiles.txt", "settings.txt", "sound.txt", "muted.txt", "display.txt", "best.txt", "seen.txt", "packs_off.txt", "categories.txt", "history.txt", "stats.txt", "cats_off.txt", "climb.txt", "brain_race.txt", "brain_test.txt", "potato.txt", "party.txt" }
local HEAD, TAIL = "KNOW-IT-ALPS SAVES 1\n", "END\n"
local data

local function inner(name) if love.filesystem.getInfo(name) then return (love.filesystem.read(name)) end end
local function pack()
  local o = { HEAD }
  for _, n in ipairs(NAMES) do if data[n] then o[#o + 1] = "FILE " .. n .. " " .. #data[n] .. "\n" .. data[n] .. "\n" end end
  o[#o + 1] = TAIL
  return table.concat(o)
end
-- Returns nil unless the file is complete.
local function unpackAll(s)
  if not s or s:sub(1, #HEAD) ~= HEAD then return end
  local at, d = #HEAD + 1, {}
  while s:sub(at, at + #TAIL - 1) ~= TAIL do
    local _, e, n, len = s:find("^FILE (%S+) (%d+)\n", at)
    if not e then return end
    d[n] = s:sub(e + 1, e + len)
    if #d[n] ~= tonumber(len) then return end
    at = e + len + 2
  end
  return d
end
local function slurp(path) local f = io.open(path, "rb"); if not f then return end local s = f:read("*a"); f:close(); return s end
local function flush()
  local s = pack()
  for _, p in ipairs(M.place and { M.place } or M.places) do
    local f = io.open(p, "wb")
    if f then
      local ok = f:write(s); f:close()
      if ok and slurp(p) == s then M.place = p; return true end
    end
  end
end
function M.load()
  data = nil
  if not M.nx then return end
  for _, p in ipairs(M.places) do
    data = unpackAll(slurp(p))
    if data then M.place = p; return end
  end
  data = {}                                    -- first run of this version: bring the old saves across
  local any
  for _, n in ipairs(NAMES) do data[n] = inner(n); any = any or data[n] end
  if any then flush() end
end
function M.read(name) if data then return data[name] end return inner(name) end
function M.write(name, text)
  if data then data[name] = text; pcall(flush) end
  pcall(love.filesystem.write, name, text)
end
function M.remove(name)
  if data then data[name] = nil; pcall(flush) end
  love.filesystem.remove(name)
end
M.load()
return M
