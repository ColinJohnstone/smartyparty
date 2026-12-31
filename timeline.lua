-- Timeline: four things, one on each button. Press them in the order they happened, earliest
-- first. Everyone plays at once with a controller each; otherwise you take turns.
return function(K)
  local A, S, P, C, g, FX = K.A, K.S, K.P, K.C, K.g, K.FX
  local T = K.timeline
  local SECS, FLY = 25, 0.75
  local SPOTS = { { 410, 238 }, { 700, 336 }, { 410, 434 }, { 120, 336 } }
  T.LENGTH, T.n = 8, 0
  local function seats() return K.seats() end
  local function total() return SECS * K.relax() end
  local function playing(i) return T.who == nil or T.who == i end
  local function due() return T.who and 1 or #seats() end
  local function ease(k) k = math.max(0, math.min(1, k)); return 1 - (1 - k) ^ 3 end
  function T.heat01() return T.n / T.LENGTH * 0.95 end
  function T.last() return T.all and T.n == T.LENGTH or not T.all and T.n > T.LENGTH - #seats() end
  function T.hostAt() return T.phase == "look" and "side" or "none" end
  function T.enter()
    K.newPoints(T)
    for _, s in ipairs(seats()) do s.log.brain = true end  -- it isn't a quiz answer, so it stays out of their averages
    local n = K.party.on and 5 or 8
    T.LENGTH = T.all and n or math.ceil(n / #seats()) * #seats()
    T.n = 0; S.hush(); T.next(); S.talk(4, 0.2, "timeline")
  end
  function T.next()
    T.n = T.n + 1
    T.who = nil
    if not T.all then T.who = (T.n - 1) % #seats() + 1 end
    T.theme = K.facts.next("times")
    T.order = K.facts.four(T.theme, P.stage(math.min(3, math.ceil(T.n / T.LENGTH * 3))))
    T.tile = { 1, 2, 3, 4 }                                -- T.tile[button] is where that one really goes
    repeat K.shuffle(T.tile) until not (T.tile[1] == 1 and T.tile[2] == 2 and T.tile[3] == 3)
    T.phase, T.t, T.left, T.pick, T.at, T.count, T.told = "look", 0, total(), {}, {}, 0, false
    for i, s in ipairs(seats()) do s.gain, s.ok, s.good = nil, nil, nil; T.pick[i] = {} end
    S.play("whoosh")
  end
  -- When nobody else could copy, the tiles show the order you've picked. This says whose.
  function T.open()
    if T.who then return not seats()[T.who].cpu and T.who or nil end
    if K.cpu.humans() == 1 then for i, s in ipairs(seats()) do if not s.cpu then return i end end end
  end
  local function reveal() T.phase, T.t, T.told, T.landed = "reveal", 0, false, 0; S.play("say") end
  local function score()                                   -- once the last one has landed
    T.told = true
    local right, wrong = false, false
    for i, s in ipairs(seats()) do if playing(i) then
      s.good = 0
      for k = 1, 4 do if T.pick[i][k] and T.tile[T.pick[i][k]] == k then s.good = s.good + 1 end end
      s.ok = s.good == 4
      s.gain = (s.good * 50 + (s.ok and 100 + math.floor(100 * math.max(0, 1 - (T.at[i] or total()) / total()) / 10 + 0.5) * 10 or 0)) * (T.last() and 2 or 1)
      s.pts = s.pts + s.gain
      K.tally(i, s.ok, nil, T.at[i])
      if s.ok then right = true else wrong = true end
    end end
    S.verdict(right, wrong, due(), 0); if right then S.talk(2, 0.5, "inorder") end
  end
  local function finish()
    local best, win = K.leaders()
    K.facts.save()
    if #seats() == 1 then return K.go(K.results, win, T, nil, nil, seats()[1].right .. " of " .. T.LENGTH .. " completely right", best .. " points") end
    K.go(K.results, win, T, nil, nil, #win == 1 and best .. " points" or nil)
  end
  local function on() if T.n >= T.LENGTH then finish() else T.next() end end
  local DONE = 4 * FLY + 0.3
  function T.update(dt)
    K.countUp(dt)
    T.t = T.t + dt
    if T.phase == "look" then if T.t > K.beat(1.5) + 0.3 then T.phase, T.t = "ask", 0; S.play("go") end
    elseif T.phase == "ask" then
      local before = math.ceil(T.left); T.left = T.left - dt
      if T.left < 3 and math.ceil(T.left) ~= before and T.left > 0 then S.play("tick") end
      if T.left <= 0 then reveal() end
    else
      local n = math.min(4, math.floor(T.t / FLY))
      if n > T.landed then T.landed = n; S.play("stamp", 0.6) end
      if T.t > DONE and not T.told then score() end
      if T.t > DONE + 1.8 + K.beat(3) then on() end
    end
  end
  function T.press(dev, kind, v, p)
    if T.phase == "reveal" then
      if kind == "face" and v == "right" then if T.told and T.t > DONE + K.beat(0.8) then S.play("move"); on() elseif not T.told and T.t > 0.5 then T.t = DONE; T.landed = 4 end end
      return
    end
    if T.phase ~= "ask" or T.t < 0.2 then return end
    local a = K.answerFrom(kind, v, p)
    if not a then return end
    for i, s in ipairs(seats()) do
      if (s.dev == dev or dev == "touch" and (due() == 1 or T.open() == i)) and playing(i) and not T.at[i] then
        local l = T.pick[i]
        for k, b in ipairs(l) do if b == a then              -- again takes it back, and anything after it
          for q = #l, k, -1 do l[q] = nil end
          S.play("move"); return
        end end
        l[#l + 1] = a
        if #l == 3 then for b = 1, 4 do if b ~= l[1] and b ~= l[2] and b ~= l[3] then l[4] = b; break end end end
        if #l < 4 then S.play("ok", 0.6); K.rumble(i, 0.12, 0.04) else
          T.at[i] = total() - T.left; T.count = T.count + 1; K.buzz(i)
          if T.count == due() then reveal() end
        end
        return
      end
    end
  end
  function T.draw()
    local t = K.time()
    A.stage(t, T.last() and 0.6 or 0.2)
    local head = (T.who and A.names[T.who] .. ": round " or "Round ") .. T.n .. " of " .. T.LENGTH .. (T.last() and ", double points" or "")
    if T.phase == "look" then
      local e = ease(T.t / 0.35)
      K.panel(240 + (1 - e) * 1280, 130, 800, 300, C.ink, 0.95, 24)
      A.col(C.sun); g.rectangle("fill", 240 + (1 - e) * 1280, 130, 800, 10)
      A.text(head, 240 + (1 - e) * 1280, 164, 800, "body", 28, C.mist, "center")
      A.fit(T.theme.name, 270 + (1 - e) * 1280, 200, 740, 110, "display", 78, C.sun, "center", 30)
      A.text("Earliest first", 240 + (1 - e) * 1280, 336, 800, "body", 34, C.snow, "center")
    elseif T.phase == "ask" then
      local me = T.open()
      K.host.asked({ wait = 0 })
      K.panel(110, 34, 1060, 172, C.ink, 0.93, 20)
      K.flag(134, 18, 380, head, C.sun)
      A.fit(T.theme.name, 150, 60, 980, 78, "display", 66, C.snow, "center", 28)
      A.text(K.touch.say("Press", "Tap") .. " them in order, earliest first. " .. K.touch.say("Press", "Tap") .. " one again to take it back.", 134, 146, 1012, "body", 25, C.mist, "center")
      local k = math.max(0, T.left / total())
      A.col(C.slate); g.rectangle("fill", 134, 194, 1012, 8, 4); A.col(T.left < 5 and C.hot or C.sun); g.rectangle("fill", 134, 194, 1012 * k, 8, 4)
      A.text(tostring(math.ceil(math.max(0, T.left))), 1060, 44, 90, "display", 34, T.left < 5 and C.hot or C.snow, "right")
      for b = 1, 4 do
        local x, y = SPOTS[b][1], SPOTS[b][2]
        local z = ease((T.t - b * 0.04) / 0.22)
        local n; if me then for q, c in ipairs(T.pick[me]) do if c == b then n = q end end end
        K.panel(x, y + (1 - z) * 20, 460, 84, n and C.sun or C.snow, 0.97 * z, 18)
        A.col(C.deep, z); g.circle("fill", x + 46, y + 42, 30)
        if n then A.text(tostring(n), x + 16, y + 17, 60, "display", 42, C.sun, "center") else A.diamond(x + 46, y + 42, 14, K.POSN[b]) end
        A.fit(T.order[T.tile[b]].s, x + 86, y + 5, 356, 74, "body", 30, C.ink, "left", 14)
        K.hit(x, y, 460, 84, function() T.press("touch", "face", K.POSN[b]) end)
      end
      K.wheel.hint(875, 522, 560)
    else
      A.text(T.theme.name, 0, 18, 1280, "display", 48, C.snow, "center")
      A.col(C.slate); g.rectangle("fill", 60, 310, 1160, 8, 4)
      A.col(C.sun); g.rectangle("fill", 60, 310, 1160 * math.min(1, T.t / (4 * FLY)), 8, 4)
      for b = 1, 4 do
        local k = T.tile[b]
        local e = ease((T.t - (k - 1) * FLY) / 0.55)
        local x0, y0, x1, y1 = SPOTS[b][1], SPOTS[b][2], 60 + (k - 1) * 295, k % 2 == 1 and 150 or 345
        local w = 460 + (275 - 460) * e
        local x, y = x0 + (x1 - x0) * e, y0 + (y1 - y0) * e
        if e >= 1 then A.col(C.sun); g.rectangle("fill", x1 + 135, k % 2 == 1 and 262 or 314, 5, k % 2 == 1 and 52 or 31); g.circle("fill", x1 + 137, 314, 11) end
        K.panel(x, y, w, 84 + 28 * e, C.snow, 0.5 + 0.47 * e, 16)
        A.fit(T.order[k].s, x + 14, y + 5, w - 28, 74 + 28 * e, "body", 28, C.ink, "center", 14)
        if e > 0.9 then
          local z = 1 + 0.5 * math.max(0, 1 - (T.t - (k - 1) * FLY - 0.5) * 5)
          local yy = k % 2 == 1 and 116 or 486
          g.push(); g.translate(x1 + 137, yy); g.scale(z); A.text(K.facts.year(T.order[k].y), -140, -28, 280, "display", 50, C.sun, "center"); g.pop()
        end
      end
    end
    K.strip {
      who = T.who, t = T.told and T.t - DONE or nil,
      mood = function(i) if T.told and playing(i) then return seats()[i].ok and "happy" or seats()[i].good < 2 and "sad" or nil end end,
      done = function(i) return T.phase == "ask" and T.at[i] ~= nil end,
      note = function(i, s)
        if not playing(i) then return end
        if T.told then return s.ok and "All in order" or s.good .. " in the right place", s.ok and C.good or C.mist end
        if T.phase == "ask" then return T.at[i] and "Locked in" or #T.pick[i] > 0 and #T.pick[i] .. " of 4" or "", T.at[i] and C.good or C.mist end
      end,
    }
    if T.told and T.t > DONE + K.beat(0.8) then K.nextHint() end
  end
end
