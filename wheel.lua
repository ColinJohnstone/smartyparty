-- The reaction wheel. Hold ZL or ZR (SL or SR on a Joy-Con held sideways), point the stick at
-- an emoji and let go to send it. Letting go with the stick in the middle sends nothing.
return function(K)
  local A, I, S, C, g, FX = K.A, K.I, K.S, K.C, K.g, K.FX
  local W = {}
  local open, shut, sent = {}, {}, {}                                -- by controller; by seat
  local sheet, quads
  local SIZE, N = 128, 8
  local function load()
    local ok, im = pcall(g.newImage, "art/emoji.png")
    sheet, quads = ok and im or false, {}
    if not ok then return end
    for r = 0, #A.emotes - 1 do for c = 0, N - 1 do quads[r * N + c + 1] = g.newQuad(c * SIZE, r * SIZE, SIZE, SIZE, im:getDimensions()) end end
  end
  function W.emoji(set, i, x, y, size, a, turn)
    if sheet == nil then load() end
    if not sheet then return end
    g.setColor(1, 1, 1, a or 1); g.draw(sheet, quads[(set - 1) * N + i], x, y, turn or 0, size / SIZE, size / SIZE, SIZE / 2, SIZE / 2)
  end
  local function setOf(seat) local p = K.seats()[seat] and K.seats()[seat].prof; return p and p.emote or 1 end
  -- Where a player is standing right now, if they're on the screen.
  local function where(seat)
    local p = A.at[seat]
    if p and love.timer.getTime() - p.t < 0.5 then return p.x, p.y, p.s end
  end
  W.where = where
  function W.send(seat, i)
    local now = K.time()
    if sent[seat] and now - sent[seat].t < 0.5 then return end
    local x, y, s = where(seat)
    if not x then return end
    sent[seat] = { t = now, i = i, set = setOf(seat), x = x, y = y - 62 * s }
    S.play("say"); FX.burst(x, y - 70 * s, A.pc[seat], { n = 9, speed = 190, life = 0.5, size = 6, shape = "star", grav = 200 })
  end
  function W.clear() sent, open = {}, {} end
  -- By touch: tap your character to open it, then an emoji to send it, or anywhere else to close it.
  local TAP = "tap"
  function W.tapOpen(seat) open[TAP] = { seat = seat, t = 0, tap = true }; W.used = true; S.play("open") end
  local function middle(o)
    local x, y, s = where(o.seat)
    if not x then return end
    local r = #K.seats() > 5 and not o.tap and 62 or o.tap and 92 or 76
    local pad = r + 34
    return math.max(pad, math.min(1280 - pad, x)), math.max(pad, math.min(720 - pad, y - 34 * s)), r
  end
  function W.tapped(px, py)
    local o = open[TAP]
    if not o then return false end
    open[TAP] = nil
    local x, y, r = middle(o)
    if x then
      local dx, dy = px - x, py - y
      local d = math.sqrt(dx * dx + dy * dy)
      if d > r * 0.4 and d < r + 40 then W.send(o.seat, math.floor((math.atan2(dy, dx) + math.pi / 2) / (math.pi / 4) + 0.5) % N + 1) else S.play("move") end
    end
    return true
  end
  -- True while it's open, and for a moment after, so the stick springing back can't answer or move anything.
  function W.busy(dev) return open[dev] ~= nil or (shut[dev] or -9) > love.timer.getTime() - 0.3 end
  local function seatOf(dev) for i, s in ipairs(K.seats()) do if s.dev == dev and not s.cpu then return i end end end

  function W.update(dt, allowed)
    local held = I.wheel()                                 -- { dev = { x, y } } for everyone holding it
    for dev, v in pairs(held) do
      local seat = seatOf(dev)
      if allowed and seat and where(seat) then
        local o = open[dev]
        if not o then o = { seat = seat, t = 0 }; open[dev] = o; S.play("open") end
        o.t, W.used = o.t + dt, true
        local big = math.sqrt(v[1] * v[1] + v[2] * v[2])
        if big > 0.5 then
          local i = math.floor((math.atan2(v[2], v[1]) + math.pi / 2) / (math.pi / 4) + 0.5) % N + 1
          -- Moving from one to the next has to last a moment: a stick springing back from a corner
          -- passes over its neighbour on the way.
          if i == o.i then o.to = nil
          elseif not o.i or o.to == i and o.toT > 0.05 then o.i, o.to = i, nil; S.play("move")
          elseif o.to == i then o.toT = o.toT + dt else o.to, o.toT = i, 0 end
          o.off = 0
        elseif o.i then                                    -- the stick springs back just before the button's let go
          o.off = (o.off or 0) + dt
          if o.off > 0.22 then o.i = nil end
        end
      end
    end
    for dev, o in pairs(open) do
      if o.tap then
        o.t = o.t + dt
        if not allowed or o.t > 5 or not where(o.seat) then open[dev] = nil end
      elseif not held[dev] or not allowed then
        open[dev] = nil; shut[dev] = love.timer.getTime()
        if allowed and o.i then W.send(o.seat, o.i) end
      end
    end
  end

  function W.draw()
    local now = K.time()
    for seat, m in pairs(sent) do                          -- on their way up
      local k = (now - m.t) / 2.3
      if k >= 1 then sent[seat] = nil
      elseif where(seat) then
        local pop = math.min(1, k * 9)
        local z = 78 * (pop + 0.45 * math.sin(pop * math.pi))
        local a = math.min(1, (1 - k) * 4)
        local x = math.max(50, math.min(1230, m.x)) + math.sin(k * 9) * 9
        local y = m.y - 26 - k * 74
        A.col(C.ink, 0.35 * a); g.ellipse("fill", x, y + z * 0.5, z * 0.3, 6)
        W.emoji(m.set, m.i, x, y, z, a, math.sin(k * 14) * 0.16)
      end
    end
    for dev, o in pairs(open) do
      local x, y, s = where(o.seat)
      if x then
        local k = math.min(1, o.t / 0.13); k = 1 - (1 - k) ^ 2
        local r
        x, y, r = middle(o); r = r * k
        A.col(C.ink, 0.9); g.circle("fill", x, y, r + 30)
        A.col(A.pc[o.seat]); g.setLineWidth(4); g.circle("line", x, y, r + 30)
        if o.i then
          local a = (o.i - 1) * math.pi / 4 - math.pi / 2
          A.col(A.pc[o.seat], 0.5); g.arc("fill", x, y, r + 28, a - math.pi / 8, a + math.pi / 8)
        end
        A.col(C.deep); g.circle("fill", x, y, r * 0.4)
        for i = 1, N do
          local a = (i - 1) * math.pi / 4 - math.pi / 2
          local on = o.i == i
          W.emoji(setOf(o.seat), i, x + math.cos(a) * r, y + math.sin(a) * r, (on and 58 or o.tap and 50 or 40) * k, on and 1 or 0.9)
        end
        if o.i then W.emoji(setOf(o.seat), o.i, x, y, 40 * k) end
      end
    end
  end
  -- "Hold ZR to react", until somebody has tried it.
  function W.hint(x, y, w)
    if W.used then return end
    A.col(C.ink, 0.82); g.rectangle("fill", x - w / 2, y, w, 34)
    local words = K.touch.on and "Tap your character for emojis" or I.nx and "Hold ZL or ZR for emojis (SL or SR on a sideways Joy-Con)" or "Hold R, or a controller's trigger, for emojis"
    W.emoji(1, 1, x - w / 2 + 24, y + 17, 26); A.fit(words, x - w / 2 + 44, y, w - 56, 34, "body", 19, C.snow, "center", 11)
  end
  return W
end
