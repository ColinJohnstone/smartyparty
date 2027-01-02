-- Controllers.
-- On a Switch nothing needs teaching: LOVE for Switch numbers the buttons by where they sit
-- (1 right, 2 bottom, 3 top, 4 left), and turns them for a Joy-Con held sideways.
-- Anywhere else, each controller is taught its buttons on the controllers screen
-- (controls.lua), and the result is remembered for each controller slot.
local I = { layout = {}, saved = {} }
local FILE = "controllers.txt"
local ORDER = { "top", "right", "bottom", "left" }
local DP = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right" }
local RAWDP = { b13 = "left", b14 = "up", b15 = "right", b16 = "down" }     -- Switch button numbers
local POS = { up = "top", down = "bottom", left = "left", right = "right" }
local KEYS = {
  key1 = { up = "up", down = "down", left = "left", right = "right", ["return"] = "ok", kpenter = "ok", space = "ok", backspace = "back" },
  key2 = { w = "up", s = "down", a = "left", d = "right", e = "ok", q = "back" },
}
local stick, moved, axisX, padHeld = {}, {}, {}, {}
local clock, tapped = 0, {}
I.nx = love.system.getOS() == "NX"
I.NXIDS = { "b3", "b1", "b2", "b4" }                      -- top, right, bottom, left
local function nxLayout() return { map = { b3 = "top", b1 = "right", b2 = "bottom", b4 = "left" }, pair = 1, rot = 0, dp = false, auto = true } end
-- Stick pushes also arrive as buttons 17 to 24 on a Switch. They never count as a press.
local function isStick(id) local n = tonumber((id or ""):match("^b(%d+)$")); return I.nx and n and n >= 17 and n <= 24 end

I.emit = function() end       -- (dev, kind, value) kind: face | nav | start
I.unknown = function() end    -- (joystick) a controller that hasn't been set up was used
I.capture = nil               -- while set, the setup screen gets every press: (joystick, id, menu)

function I.dev(j) return "pad" .. j:getID() end
-- Shakes one controller: strength from 0 to 1, for so many seconds. Not every controller can.
I.phone = nil                 -- (dev, seconds) phones.lua buzzes a phone
I.phoneHeld = {}              -- which way each phone is holding left or right
function I.rumble(dev, power, secs)
  if dev:match("^phone") then if I.phone then I.phone(dev, secs) end return end
  for _, j in ipairs(love.joystick.getJoysticks()) do if I.dev(j) == dev then pcall(j.setVibration, j, power, power, secs) end end
end
local function slot(j)
  for i, x in ipairs(love.joystick.getJoysticks()) do if x == j then return j:getGUID() .. "#" .. i end end
  return j:getGUID() .. "#0"
end
-- The controller in one of the Switch's eight slots.
function I.slotDev(n)
  for _, j in ipairs(love.joystick.getJoysticks()) do
    local id, inst = j:getID()
    if (inst or id) == n then return I.dev(j) end
  end
end
function I.known(dev) return I.nx or I.layout[dev] ~= nil end
function I.auto(j) local L = nxLayout(); I.layout[I.dev(j)] = L; return L end

function I.load(read)
  for line in ((read(FILE) or "") .. "\n"):gmatch("(.-)\n") do
    local v = {}
    for x in (line .. "\t"):gmatch("(.-)\t") do v[#v + 1] = x end
    if #v == 8 then I.saved[v[1]] = { map = { [v[2]] = "top", [v[3]] = "right", [v[4]] = "bottom", [v[5]] = "left" }, pair = tonumber(v[6]) or 1, rot = tonumber(v[7]) or 0, dp = v[8] == "1" } end
  end
end
-- ids: the four button ids, in the order top, right, bottom, left.
function I.teach(j, ids, pair, rot, dp)
  local L = { map = {}, pair = pair, rot = rot, dp = dp }
  for i, id in ipairs(ids) do L.map[id] = ORDER[i] end
  I.layout[I.dev(j)] = L
  if I.nx then return end                                -- any controller can turn up in any slot, so only for now
  I.saved[slot(j)] = L
  local out = {}
  for k, s in pairs(I.saved) do
    local at = {}
    for id, p in pairs(s.map) do at[p] = id end
    out[#out + 1] = table.concat({ k, at.top, at.right, at.bottom, at.left, s.pair, s.rot, s.dp and "1" or "0" }, "\t")
  end
  require("store").write(FILE, table.concat(out, "\n"))
end
local function layout(j)
  local dev = I.dev(j)
  if not I.layout[dev] then if I.nx then I.auto(j) else I.layout[dev] = I.saved[slot(j)] end end
  return I.layout[dev], dev
end

-- Plus and minus are never used as answer buttons.
local function isMenu(j, id)
  if not j:isGamepad() then return id == "b11" or id == "b12" end
  for _, n in ipairs { "start", "back" } do
    local ok, kind, i = pcall(j.getGamepadMapping, j, n)
    if ok and kind == "button" and id == "b" .. i then return true end
  end
  return false
end

local function press(j, id)
  if isStick(id) or love.timer.getTime() < (I.quiet or 0) then return end
  I.last = j
  local menu = isMenu(j, id)
  if I.capture then return I.capture(j, id, menu) end
  local L, dev = layout(j)
  if menu then return I.emit(dev, "start") end
  if not L then return I.unknown(j) end
  if L.map[id] then I.emit(dev, "face", L.map[id])
  elseif not L.dp and not j:isGamepad() and RAWDP[id] then I.emit(dev, "nav", RAWDP[id], POS[RAWDP[id]]) end
end
function I.joystickpressed(j, n) press(j, "b" .. n) end
function I.joystickhat(j, h, d) if d == "u" or d == "d" or d == "l" or d == "r" then press(j, "h" .. h .. d) end end
-- Only the d-pad comes through here; everything else is read by button number.
function I.gamepadpressed(j, b)
  if not DP[b] or love.timer.getTime() < (I.quiet or 0) then return end
  if I.capture then return I.capture(j, nil, false, true) end
  local L, dev = layout(j)
  if L and not L.dp then
    -- A sideways Joy-Con's stick arrives as d-pad presses, so brushing a corner counts twice.
    local t = tapped[dev]
    if t and clock - t.at < 0.13 and t.b ~= b then return end
    tapped[dev] = { at = clock, b = b }
    I.emit(dev, "nav", DP[b], POS[DP[b]])
  end
end

function I.keypressed(k)
  if k == "escape" then return I.emit("key1", "start") end
  local f = ({ i = "top", l = "right", k = "bottom", j = "left" })[k]
  if f then return I.emit("key1", "face", f) end
  for dev, map in pairs(KEYS) do
    local v = map[k]
    if v == "ok" then I.emit(dev, "face", "right")
    elseif v == "back" then I.emit(dev, "face", "bottom")
    elseif v then I.emit(dev, "nav", v, POS[v]) end
  end
end

-- Stick position with this controller's own turn applied, so up is always up.
function I.stick(j, L)
  local a = (L.pair - 1) * 2
  if j:getAxisCount() < a + 2 then return 0, 0 end
  local x, y = j:getAxis(a + 1), j:getAxis(a + 2)
  if L.rot == 1 then return -y, x elseif L.rot == -1 then return y, -x elseif L.rot == 2 then return -x, -y end
  return x, y
end
-- The controller's other stick, usually the right one. Off a Switch, a trigger can sit where that
-- stick would be, so only a controller LOVE knows the layout of is asked.
function I.other(j, L)
  if I.nx then
    if j:getAxisCount() < 4 then return 0, 0 end
    return I.stick(j, { pair = 3 - L.pair, rot = L.rot })
  end
  if not j:isGamepad() or L.rot ~= 0 then return 0, 0 end
  local side = L.pair == 1 and "right" or "left"
  return j:getGamepadAxis(side .. "x"), j:getGamepadAxis(side .. "y")
end
-- The d-pad, or a sideways Joy-Con's stick: -1, 0 or 1 each way.
function I.pad(j)
  local u, d, l, r
  if j:isGamepad() then u, d, l, r = j:isGamepadDown("dpup"), j:isGamepadDown("dpdown"), j:isGamepadDown("dpleft"), j:isGamepadDown("dpright") end
  if I.nx or not j:isGamepad() and j:getButtonCount() >= 16 then u, d, l, r = u or j:isDown(14), d or j:isDown(16), l or j:isDown(13), r or j:isDown(15) end
  return (r and 1 or 0) - (l and 1 or 0), (d and 1 or 0) - (u and 1 or 0)
end
-- Who's holding the reaction wheel open, and where they're pointing: { dev = { x, y } }.
function I.wheel()
  local o = {}
  if I.capture then return o end
  local down = love.keyboard.isDown
  local function key(yes, no) return (down(yes) and 1 or 0) - (down(no) and 1 or 0) end
  if down("r") then o.key1 = { key("right", "left"), key("down", "up") } end
  if down("f") then o.key2 = { key("d", "a"), key("s", "w") } end
  for _, j in ipairs(love.joystick.getJoysticks()) do
    local L, dev = layout(j)
    if L then
      local on
      if I.nx then on = j:isDown(9) or j:isDown(10)
      elseif j:isGamepad() then on = j:getGamepadAxis("triggerleft") > 0.5 or j:getGamepadAxis("triggerright") > 0.5 end
      if on then
        -- Either stick will do. A Joy-Con held sideways has no stick to read at all: the Switch
        -- sends its stick as d-pad presses, so those count too (and so does a real d-pad).
        local x, y = I.stick(j, L)
        if x * x + y * y < 0.25 and j:getAxisCount() >= 4 then
          local a, b = I.stick(j, { pair = 3 - L.pair, rot = L.rot })
          if a * a + b * b > x * x + y * y then x, y = a, b end
        end
        local px, py = I.pad(j)
        if (px ~= 0 or py ~= 0) and x * x + y * y < 0.25 then x, y = px, py end
        o[dev] = { x, y }
      end
    end
  end
  return o
end
I.block = function() return false end                      -- (dev) true while that player's wheel is open
-- -1..1 while a player holds left or right.
function I.held(dev)
  if I.block(dev) then return 0 end
  if I.phoneHeld[dev] then return I.phoneHeld[dev] end
  if dev == "key1" then return (love.keyboard.isDown("right") and 1 or 0) - (love.keyboard.isDown("left") and 1 or 0) end
  if dev == "key2" then return (love.keyboard.isDown("d") and 1 or 0) - (love.keyboard.isDown("a") and 1 or 0) end
  return axisX[dev] or 0
end

-- Menus: push a stick well over, in one clear direction, then let go before the next step. Both
-- sticks do it. key says which stick, and it has to have been let go once before it counts.
local function steer(dev, key, x, y)
  local big, small = math.max(math.abs(x), math.abs(y)), math.min(math.abs(x), math.abs(y))
  local s = stick[key] or {}
  stick[key] = s
  if big < 0.35 then s.dir, s.rested = nil, true; return end
  local dir = math.abs(x) >= math.abs(y) and (x > 0 and "right" or "left") or (y > 0 and "down" or "up")
  local last = moved[dev] or -9                            -- shared, so the two together don't count twice
  if s.rested and not s.dir and big > 0.72 and small < big * 0.6 and clock - last > 0.18 then
    s.dir, s.at, moved[dev] = dir, clock, clock
    I.emit(dev, "nav", dir)
  elseif s.dir and I.rep and dir == s.dir and big > 0.72 and clock - s.at > 0.55 and clock - last > 0.17 then
    moved[dev] = clock                                     -- held over: step along, for long lists
    I.emit(dev, "nav", dir)
  end
end
function I.update(dt)
  clock = clock + (dt or 0)
  if I.capture then return end
  for _, j in ipairs(love.joystick.getJoysticks()) do
    local L, dev = layout(j)
    if L then
      local x, y = I.stick(j, L)
      local rx, ry = I.other(j, L)
      axisX[dev] = math.abs(x) > 0.3 and x or math.abs(rx) > 0.3 and rx or 0
      if axisX[dev] == 0 and not L.dp then
        axisX[dev] = (I.pad(j))
      end
      -- Holding the d-pad (or a sideways Joy-Con's stick) steps along long lists, like a full stick does.
      if I.rep and not L.dp then
        local px, py = I.pad(j)
        local way = px ~= 0 and py == 0 and (px > 0 and "right" or "left") or py ~= 0 and px == 0 and (py > 0 and "down" or "up") or nil
        local h = padHeld[dev]
        if not way then padHeld[dev] = nil
        elseif not h or h.way ~= way then padHeld[dev] = { way = way, at = clock, last = clock }
        elseif clock - h.at > 0.55 and clock - h.last > 0.17 then h.last = clock; I.emit(dev, "nav", way) end
      end
      steer(dev, dev, x, y)
      steer(dev, dev .. "b", rx, ry)
    end
  end
end
return I
