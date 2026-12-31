-- The touch screen. A tap does whatever's under it, as the person who's tapping. That's:
--   whoever joined by tapping, if anyone did;
--   otherwise the only person playing, or everyone, if they share one controller;
--   otherwise whoever's turn it is.
-- Drag to scroll a long list or slide a flag, and tap your own character for the emojis.
return function(K, ref)
  local M = { on = false }                                 -- on: the last thing used was the screen
  local FINGER = "finger"
  M.FINGER = FINGER
  local fingers, last = {}, { t = -9, x = 0, y = 0 }
  local STEP, NEAR = 44, 18                                -- how far to drag for one row, and how near counts as a hit
  local function seats() return K.seats() end

  -- Whose turn it is, if it's only one person's.
  local function turn()
    local s, sh = ref.state(), K.show
    if s == K.climb then return s.phase ~= "setup" and s.turn or nil end
    if s == K.potato then return s.phase ~= "setup" and s.at or nil end
    if s == K.party then return s.phase == "pick" and s.chooser or nil end
    if sh and s == sh.live then
      local c, sd = sh.cur, nil
      if c.phase == "pick" then sd = c.lead
      elseif c.phase == "quiz" or c.title and (sh.order[sh.n] == "warmup") then sd = #sh.quiz.sides == 1 and sh.quiz.sides[1] or nil
      elseif not c.all then sd = c.sd or c.order and c.turn and c.order[c.turn] end
      return sd and sh.active(sd) or nil
    end
    return type(s.who) == "number" and s.who or nil
  end
  function M.dev()
    local only, same = nil, true
    for _, s in ipairs(seats()) do if not s.cpu then
      if s.dev == FINGER then return FINGER end
      if only and only ~= s.dev then same = false end
      only = s.dev
    end end
    if only and same then return only end
    local i = turn()
    if i and seats()[i] then return seats()[i].cpu and "nobody" or seats()[i].dev end
    return "touch"
  end
  -- Can a tap act for this seat?
  function M.mine(i) local s = seats()[i]; return s ~= nil and not s.cpu and s.dev == M.dev() end
  -- Screens ask for presses from "touch". This turns that into the person tapping.
  function M.wrap(s)
    if not s or not s.press or s.tappable then return end
    local press = s.press
    s.tappable = true
    s.press = function(dev, ...) if dev == "touch" then dev = M.dev() end return press(dev, ...) end
  end
  function M.say(button, tap) return M.on and tap or button end

  local function inside(t, x, y, by) return x >= t[1] - by and x <= t[1] + t[3] + by and y >= t[2] - by and y <= t[2] + t[4] + by end
  local function under(x, y)
    local hits = ref.hits()
    for i = #hits, 1, -1 do if inside(hits[i], x, y, 0) then return hits[i] end end
    local best, bd                                         -- just missed something small
    for i = #hits, 1, -1 do
      local t = hits[i]
      if inside(t, x, y, NEAR) then
        local dx, dy = math.max(t[1] - x, 0, x - t[1] - t[3]), math.max(t[2] - y, 0, y - t[2] - t[4])
        local d = dx * dx + dy * dy
        if not bd or d < bd then best, bd = t, d end
      end
    end
    return best
  end
  -- Tapping your own character opens the emojis.
  local function character(x, y)
    if not ref.emojis() then return end
    local best, bd
    for i, s in ipairs(seats()) do if not s.cpu and (s.dev == M.dev() or M.dev() == "touch") then
      local px, py, z = K.wheel.where(i)
      if px and math.abs(x - px) < 34 * z + 14 and y > py - 78 * z - 10 and y < py + 14 then
        local d = math.abs(x - px)
        if not bd or d < bd then best, bd = i, d end
      end
    end end
    if best then K.wheel.tapOpen(best); return true end
  end
  local function act(x, y, f)
    local t = under(x, y)
    if t then
      local r = t[5](x, y)
      if r ~= false then if f and t[6] then f.drag = t[5] end return end
    end
    character(x, y)
  end

  local function down(id, x, y)
    local now = love.timer.getTime()
    -- Some systems send the same tap twice, as a finger and as a mouse.
    if last.id ~= id and now - last.t < 0.12 and math.abs(x - last.x) + math.abs(y - last.y) < 30 then return end
    last = { t = now, x = x, y = y, id = id }
    M.on = true
    if K.wheel.tapped(x, y) then return end
    local f = { x = x, y = y, ly = y, state = ref.state() }
    fingers[id] = f
    if f.state.scroll and not ref.covered() then f.wait = true else act(x, y, f) end
  end
  local function moved(id, x, y)
    local f = fingers[id]
    if not f then return end
    if f.state ~= ref.state() or ref.covered() and not f.wait then fingers[id] = nil; return end
    if f.drag then f.drag(x, y)
    elseif f.wait then
      if math.abs(y - f.y) + math.abs(x - f.x) > 22 then f.moved = true end
      while math.abs(y - f.ly) >= STEP do
        local d = y < f.ly and 1 or -1                     -- drag up to go down the list
        f.ly = f.ly - d * STEP; f.state.scroll(d)
      end
    end
  end
  local function up(id, x, y)
    local f = fingers[id]
    fingers[id] = nil
    if f and f.wait and not f.moved and f.state == ref.state() then act(x, y) end
  end
  function M.pressed(id, px, py) local x, y = ref.at(px, py); down(id, x, y) end
  function M.moved(id, px, py) local x, y = ref.at(px, py); moved(id, x, y) end
  function M.released(id, px, py) local x, y = ref.at(px, py); up(id, x, y) end
  function M.clear() fingers = {} end
  return M
end
