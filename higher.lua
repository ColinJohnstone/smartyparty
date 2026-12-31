-- Higher or Lower: is the next one higher or lower than this one? Each right answer in a row is
-- worth more than the last. On your own you have three lives and a best score to beat.
return function(K)
  local A, S, P, C, g, FX = K.A, K.S, K.P, K.C, K.g, K.FX
  local H = K.higher
  local SECS, EACH, LIVES, ROLL = 10, 5, 3, 1.0            -- ROLL: how long the hidden number takes to climb
  H.LENGTH, H.n, H.best = 15, 0, 0
  local function seats() return K.seats() end
  local function total() return SECS * K.relax() end
  local function playing(i) return H.who == nil or H.who == i end
  local function due() return H.who and 1 or #seats() end
  local function ease(k) k = math.max(0, math.min(1, k)); return 1 - (1 - k) ^ 3 end
  function H.load(t) H.best = tonumber(t or "") or 0 end
  function H.heat01() return H.solo and math.min(1, H.n / 30 + (LIVES - H.lives) * 0.2) or H.n / H.LENGTH * 0.95 end
  function H.hostAt() return H.phase == "topic" and "side" or "none" end
  local function stage() return P.stage(H.solo and math.min(3, 1 + math.floor(H.n / 8)) or math.min(3, math.ceil(H.n / H.LENGTH * 3))) end
  local function topic()
    H.topic = K.facts.next("sizes")
    H.a, H.used, H.run = K.facts.first(H.topic), {}, 0
    H.used[H.a] = true
  end
  function H.enter()
    K.newPoints(H)
    for _, s in ipairs(seats()) do s.log.brain = true; s.streak = 0 end
    H.solo, H.lives = #seats() == 1, LIVES
    local n = K.party.on and 10 or 15
    H.LENGTH = H.all and n or math.ceil(n / #seats()) * #seats()
    H.n, H.topic = 0, nil; S.hush(); H.next(); S.talk(4, 0.2, "higher")
  end
  function H.next()
    H.n = H.n + 1
    H.who = nil
    if not H.all then H.who = (H.n - 1) % #seats() + 1 end
    local new = not H.topic or H.run >= EACH
    if new then topic() end
    H.b = K.facts.against(H.topic, H.a, H.used, stage())
    if not H.b then new = true; topic(); H.b = K.facts.against(H.topic, H.a, H.used, stage()) end
    H.used[H.b], H.run = true, H.run + 1
    H.up = H.b.v > H.a.v
    H.phase, H.t, H.left, H.pick, H.count, H.told = new and "topic" or "slide", 0, total(), {}, 0, false
    for _, s in ipairs(seats()) do s.gain, s.ok = nil, nil end
    S.play("whoosh")
  end
  local function reveal() H.phase, H.t, H.told = "reveal", 0, false; S.play("say") end
  local function score()
    H.told = true
    local right, wrong = false, false
    for i, s in ipairs(seats()) do if playing(i) then
      s.ok = H.pick[i] ~= nil and (H.pick[i] == 1) == H.up
      if s.ok then
        s.streak = s.streak + 1; s.gain = 100 * math.min(5, s.streak); s.pts = s.pts + s.gain; right = true
        if s.streak == 5 then
          S.talk(2, 0.5, "streakup")
          local x, y = K.wheel.where(i)
          if x then FX.burst(x, y - 60, C.sun, { n = 34, speed = 420, life = 1.1, size = 9, shape = "star", colors = { C.sun, A.pc[i], C.snow } }) end
        end
      else s.streak, wrong = 0, true end
      K.tally(i, s.ok)
    end end
    if H.solo and wrong then H.lives = H.lives - 1 end
    S.verdict(right, wrong, due())
  end
  local function finish()
    local best, win = K.leaders()
    K.facts.save()
    if H.solo then
      local record = best > H.best
      if record then H.best = best; require("store").write("higher.txt", tostring(best)) end
      K.go(K.results, win, H, nil, nil, record and "A new record!" or "Score to beat: " .. H.best, best .. " points")
      return
    end
    K.go(K.results, win, H, nil, nil, #win == 1 and best .. " points" or nil)
  end
  local function on()
    if H.solo and H.lives <= 0 or not H.solo and H.n >= H.LENGTH then return finish() end
    H.a = H.b; H.next()
  end
  function H.update(dt)
    K.countUp(dt)
    H.t = H.t + dt
    if H.phase == "topic" then if H.t > K.beat(1.7) + 0.3 then H.phase, H.t = "ask", 0; S.play("go") end
    elseif H.phase == "slide" then if H.t > 0.45 then H.phase, H.t = "ask", 0; S.play("go", 0.7) end
    elseif H.phase == "ask" then
      local before = math.ceil(H.left); H.left = H.left - dt
      if H.left < 3 and math.ceil(H.left) ~= before and H.left > 0 then S.play("tick") end
      if H.left <= 0 then reveal() end
    else
      if H.t > ROLL and not H.told then score() end
      if H.t > ROLL + 1 + K.beat(1.8) then on() end
    end
  end
  function H.press(dev, kind, v, p)
    if H.phase == "reveal" then if kind == "face" and v == "right" and H.told and H.t > ROLL + K.beat(0.8) then S.play("move"); on() end return end
    if H.phase ~= "ask" or H.t < 0.1 then return end
    local a = K.answerFrom(kind, v, p)
    a = a == 1 and 1 or a == 3 and 2 or nil                -- top is higher, bottom is lower
    if not a then return end
    for i, s in ipairs(seats()) do
      if (s.dev == dev or dev == "touch" and (due() == 1 or K.cpu.humans() == 1 and not s.cpu)) and playing(i) and not H.pick[i] then
        H.pick[i] = a; H.count = H.count + 1; K.buzz(i)
        if H.count == due() then reveal() end
        return
      end
    end
  end
  -- One of the two cards. shown is the number to print, or nil while it's a secret.
  local W, HT, TOP = 520, 330, 176
  local function card(x, item, shown, k, c)
    K.panel(x, TOP, W, HT, C.deep, 0.97, 20)
    if shown then                                          -- a bar behind it, to the same scale as the other
      local h = (HT - 12) * math.max(0.01, math.min(1, k))
      local lo, hi = { c[1] * 0.18, c[2] * 0.18, c[3] * 0.22, 0.9 }, { c[1] * 0.55, c[2] * 0.55, c[3] * 0.6, 0.9 }
      A.gradient(x + 6, TOP + HT - 6 - h, x + W - 6, TOP + HT - 6 - h, x + W - 6, TOP + HT - 6, x + 6, TOP + HT - 6, hi, hi, lo, lo)
      A.col(c); g.rectangle("fill", x + 6, TOP + HT - 6 - h, W - 12, 4)
    end
    A.fit(item.s, x + 24, TOP + 18, W - 48, 118, "display", 54, C.snow, "center", 22)
    if shown then
      A.fit(K.facts.num(shown), x + 20, TOP + 150, W - 40, 96, "display", 88, C.sun, "center", 30)
      A.text(H.topic.unit, x + 20, TOP + 246, W - 40, "body", 28, C.snow, "center")
    end
  end
  function H.draw()
    local t = K.time()
    A.stage(t, H.solo and H.lives == 1 and 0.6 or H.heat01() * 0.6)
    local head = H.solo and "Number " .. H.n or (H.who and A.names[H.who] .. ": " or "") .. H.n .. " of " .. H.LENGTH
    if H.phase == "topic" then
      local x = (1 - ease(H.t / 0.35)) * 1280 + 240
      K.panel(x, 130, 800, 300, C.ink, 0.95, 24); A.col(C.aurora); g.rectangle("fill", x, 130, 800, 10)
      A.text(head, x, 164, 800, "body", 28, C.mist, "center")
      A.fit(H.topic.name, x + 30, 204, 740, 140, "display", 78, C.aurora, "center", 30)
      A.text(H.topic.more .. " or " .. H.topic.less:lower() .. "?", x, 362, 800, "body", 30, C.snow, "center")
    else
      A.fit(H.topic.name, 160, 26, 960, 66, "display", 56, C.snow, "center", 26)
      A.text(head, 60, 94, 400, "body", 24, C.mist)
      if H.solo then for k = 1, LIVES do K.Z.shape(4, 1090 + k * 40, 108, 30, k <= H.lives and C.sun or C.slate) end if H.best > 0 then A.text("Best " .. H.best, 440, 94, 400, "body", 24, C.mist, "center") end end
      A.col(C.slate); g.rectangle("fill", 60, 146, 1160, 8, 4)
      if H.phase == "ask" then A.col(H.left < 3 and C.hot or C.sun); g.rectangle("fill", 60, 146, 1160 * math.max(0, H.left / total()), 8, 4) end
      local top = math.max(H.a.v, H.b.v)
      local slide = H.phase == "slide" and 1 - ease(H.t / 0.42) or 0
      local r = H.phase == "reveal" and ease(H.t / ROLL) or 0
      -- while it's a secret, the bar behind the first says nothing about the second
      local ka = 0.6 + (H.a.v / top * 0.94 - 0.6) * (H.phase == "reveal" and ease(H.t / ROLL) or 0)
      card(60 + slide * 640, H.a, H.a.v, ka, C.aurora)
      local bx = 700 + slide * 640
      local v = H.b.v * r
      local whole = H.b.v == math.floor(H.b.v)
      if H.phase == "reveal" then v = H.t >= ROLL and H.b.v or whole and math.floor(v) or math.floor(v * 100) / 100 end
      card(bx, H.b, H.phase == "reveal" and v or nil, H.b.v / top * 0.94 * r, H.told and (H.up and C.good or C.hot) or C.sun)
      if H.phase ~= "reveal" then
        for k = 1, 2 do
          local y = TOP + 142 + (k - 1) * 90
          K.panel(bx + 50, y, W - 100, 78, k == 1 and C.good or C.hot, 0.97, 16)
          A.col(C.deep); g.circle("fill", bx + 98, y + 39, 28); A.diamond(bx + 98, y + 39, 13, k == 1 and "top" or "bottom")
          A.fit(k == 1 and H.topic.more or H.topic.less, bx + 140, y, W - 210, 78, "display", 46, C.ink, "left", 20)
          K.hit(bx + 50, y, W - 100, 78, function() H.press("touch", "face", k == 1 and "top" or "bottom") end)
        end
      end
      if slide == 0 then                                   -- the badge between them
        local z = H.told and 1 + 0.4 * math.max(0, 1 - (H.t - ROLL) * 4) or 1
        A.col(C.ink); g.circle("fill", 640, TOP + HT / 2, 50 * z); A.col(H.told and (H.up and C.good or C.hot) or C.slate); g.setLineWidth(6); g.circle("line", 640, TOP + HT / 2, 50 * z)
        if H.told then local d = H.up and -1 or 1; A.col(H.up and C.good or C.hot); g.polygon("fill", 640 - 24, TOP + HT / 2 - 11 * d, 640 + 24, TOP + HT / 2 - 11 * d, 640, TOP + HT / 2 + 20 * d)
        else A.text("or", 590, TOP + HT / 2 - 24, 100, "display", 38, C.snow, "center") end
      end
    end
    K.strip {
      who = H.who, t = H.told and H.t - ROLL or nil,
      mood = function(i) if H.told and playing(i) then return seats()[i].ok and "happy" or "sad" end end,
      done = function(i) return H.phase == "ask" and H.pick[i] ~= nil end,
      note = function(i, s)
        if (s.streak or 0) >= 2 then return s.streak .. " in a row", s.streak >= 5 and C.sun or C.good end
        if H.told and playing(i) and not s.ok then return H.pick[i] and "Said " .. (H.pick[i] == 1 and H.topic.more or H.topic.less):lower() or "Too slow", C.mist end
      end,
    }
    if H.told and H.t > ROLL + K.beat(0.8) then K.nextHint() end
  end
end
