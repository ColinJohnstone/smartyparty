-- Wager: see the category, bet some of your points, then answer. Bets stay hidden until
-- everyone's in. Everybody plays at once with a controller each; otherwise you take turns.
return function(K)
  local A, S, P, C, g, FX = K.A, K.S, K.P, K.C, K.g, K.FX
  local W = K.wager
  local START, SECS, BET = 1000, 15, 14
  -- one for each button: top, right, bottom, left
  local BETS = { { "All in", 1, "Everything" }, { "Half", 0.5, "Half your points" }, { "A quarter", 0.25, "A quarter of them" }, { "Play safe", 0.1, "Just a tenth" } }
  local DIFF = { "Easy", "Medium", "Hard" }
  W.BETS, W.LENGTH, W.n = BETS, 8, 0
  local function seats() return K.seats() end
  local function total() return SECS * K.relax() end
  local function stake(s, b) if b == 1 then return s.pts end return math.max(10, math.min(s.pts, math.floor(s.pts * BETS[b][2] / 10 + 0.5) * 10)) end
  local function playing(i) return W.who == nil or W.who == i end
  local function due() return W.who and 1 or #seats() end
  function W.heat01() return W.n / W.LENGTH * 0.95 end
  function W.enter()
    W.all = true
    local seen = {}
    for _, s in ipairs(seats()) do K.newLog(s); s.pts, s.shown, s.gain, s.bet = START, START, nil, nil; if seen[s.dev] then W.all = false end seen[s.dev] = true end
    local n = K.party.on and 6 or 8
    W.LENGTH = W.all and n or math.ceil(n / #seats()) * #seats()
    W.n = 0; S.hush(); W.next(); S.talk(4, 0.2, "wager")
  end
  function W.next()
    W.n = W.n + 1
    W.who = nil
    if not W.all then W.who = (W.n - 1) % #seats() + 1 end
    W.q = P.draw(nil, math.min(3, math.ceil(W.n / W.LENGTH * 3)), 0.6)
    W.last = W.n == W.LENGTH or not W.all and W.n > W.LENGTH - #seats()      -- everyone's last chance
    W.phase, W.t, W.left, W.pick, W.count = "bet", 0, BET * K.relax(), {}, 0
    for i, s in ipairs(seats()) do
      s.bet, s.gain, s.loan, s.betB, s.ok = nil, nil, nil, nil, nil
      if playing(i) and s.pts < 100 then s.pts, s.loan = 100, true end      -- nobody's ever out of it
    end
    S.play("whoosh"); if W.n > 1 then S.talk(3, 0.3, W.last and "lastbet" or "c_" .. W.q.cat, not W.last and W.n == 2 and "bets" or nil) end
  end
  local function show()                                    -- all the bets are in: turn them over
    W.phase, W.t = "shown", 0
    local brave
    for i, s in ipairs(seats()) do if playing(i) then
      if not s.bet then s.betB, s.bet = 4, stake(s, 4) end
      if s.betB == 1 and s.pts >= 500 then brave = brave or i end
    end end
    S.play("stamp"); if brave then S.talk(3, 0.4, K.called(brave), "allin") end
  end
  local function ask()
    local q = W.q
    q.intro, q.read = 0.01, K.beat(1.7); q.wait = q.read
    W.phase, W.t, W.left, W.count = "ask", 0, total(), 0; S.play("say")
  end
  local function reveal()
    W.phase, W.t, W.q.show = "reveal", 0, true
    local right, wrong = false, false
    for i, s in ipairs(seats()) do if playing(i) then
      local p = W.pick[i]
      s.ok = p ~= nil and p.i == W.q.correct
      K.tally(i, s.ok, W.q.cat, p and p.at)
      s.gain = s.ok and s.bet or -s.bet
      s.pts = s.pts + s.gain
      if s.ok then right = true else wrong = true end
      if s.betB == 1 and s.bet >= 500 then
        local x, y = K.wheel.where(i)
        if x and s.ok then FX.burst(x, y - 60, C.sun, { n = 40, speed = 430, life = 1.1, size = 9, shape = "star", colors = { C.sun, A.pc[i], C.snow } }) elseif x then FX.shake(6) end
      end
    end end
    S.verdict(right, wrong, due())
  end
  local function finish()
    local best, win = -1, {}
    for i, s in ipairs(seats()) do if s.pts > best then best, win = s.pts, { i } elseif s.pts == best then win[#win + 1] = i end end
    K.go(K.results, win, W, nil, nil, #win == 1 and best .. " points" or nil)
  end
  local function on() if W.n >= W.LENGTH then finish() else W.next() end end
  local function countdown(dt) local before = math.ceil(W.left); W.left = W.left - dt; if W.left < 3 and math.ceil(W.left) ~= before and W.left > 0 then S.play("tick") end end
  function W.update(dt)
    for _, s in ipairs(seats()) do s.shown = s.shown + (s.pts - s.shown) * math.min(1, dt * 6) end
    if W.phase == "ask" and K.waiting(W.q, dt) then return end
    W.t = W.t + dt
    if W.phase == "bet" then countdown(dt); if W.left <= 0 then show() end
    elseif W.phase == "shown" then if W.t > K.beat(1.8) then ask() end
    elseif W.phase == "ask" then countdown(dt); if W.left <= 0 then reveal() end
    elseif W.t > 2.4 + K.beat(3) then on() end
  end
  function W.press(dev, kind, v, p)
    if W.phase == "reveal" then if kind == "face" and v == "right" and W.t > K.beat(1.4) then S.play("move"); on() end return end
    if W.phase == "shown" or W.phase == "ask" and W.q.wait > 0 or W.t < (W.phase == "bet" and 0.5 or 0.05) then return end
    local a = K.answerFrom(kind, v, p)
    if not a then return end
    for i, s in ipairs(seats()) do
      if (s.dev == dev or dev == "touch" and due() == 1) and playing(i) then
        if W.phase == "bet" and not s.bet then
          s.betB, s.bet = a, stake(s, a); W.count = W.count + 1; K.buzz(i)
          if W.count == due() then show() end
          return
        elseif W.phase == "ask" and not W.pick[i] then
          W.count = W.count + 1; W.pick[i] = { i = a, at = total() - W.left }; K.buzz(i)
          if W.count == due() then reveal() end
          return
        end
      end
    end
  end
  local SPOTS = { { 410, 238 }, { 700, 336 }, { 410, 434 }, { 120, 336 } }
  function W.draw()
    local t = K.time()
    A.stage(t, W.last and 0.6 or 0.2)
    if W.phase == "bet" or W.phase == "shown" then
      local q, cc = W.q, K.catColor(W.q.cat)
      local e = 1 - (1 - math.min(1, W.t / 0.35)) ^ 3
      K.panel(110, 34 - (1 - e) * 200, 1060, 190, C.ink, 0.94, 20)
      A.col(cc); g.rectangle("fill", 110, 34 - (1 - e) * 200, 14, 170)
      local y = -(1 - e) * 200
      A.text((W.who and A.names[W.who] .. ": question " or "Question ") .. W.n .. " of " .. W.LENGTH .. (W.last and ", the last bet" or ""), 0, 44 + y, 1280, "body", 24, W.last and C.sun or C.mist, "center")
      A.fit(q.cat, 160, 74 + y, 960, 90, "display", 84, cc, "center", 30)
      A.text(DIFF[q.d] .. (q.kind == "tune" and ", a tune" or q.kind == "picture" and ", a picture" or "") .. ". How sure are you?", 0, 172 + y, 1280, "body", 28, C.snow, "center")
      if W.phase == "bet" then
        local k = math.max(0, W.left / (BET * K.relax()))
        A.col(C.slate); g.rectangle("fill", 150, 212, 980, 7, 3); A.col(W.left < 4 and C.hot or cc); g.rectangle("fill", 150, 212, 980 * k, 7, 3)
        for b = 1, 4 do
          local x, yy = SPOTS[b][1], SPOTS[b][2]
          local z = math.max(0, math.min(1, (W.t - 0.15 - b * 0.05) / 0.2))
          if z > 0 then
            K.panel(x, yy + (1 - z) * 20, 460, 84, b == 1 and C.hot or C.snow, 0.97 * z, 16)
            A.col(C.deep, z); g.circle("fill", x + 46, yy + 42, 30); A.diamond(x + 46, yy + 42, 14, K.POSN[b])
            A.text(BETS[b][1], x + 92, yy + 8, 350, "display", 38, C.ink, "left", z)
            A.text(BETS[b][3] .. (W.who and ": " .. stake(seats()[W.who], b) or ""), x + 92, yy + 50, 350, "body", 21, C.ink, "left", z)
            K.hit(x, yy, 460, 84, function() W.press("touch", "face", K.POSN[b]) end)
          end
        end
      else A.text("The bets are in!", 0, 330, 1280, "display", 70, C.sun, "center", math.min(1, W.t * 5)) end
    else K.drawQuestion(W.q, W.left, total(), W.pick) end
    local list = seats()
    local n = #list
    local w = math.min(290, 1220 / n - 10)
    local top = 1
    for _, s in ipairs(list) do top = math.max(top, s.pts) end
    for i, s in ipairs(list) do
      local x = 640 + (i - (n + 1) / 2) * (w + 10)
      local l, col = x - w / 2, A.pc[i]
      local shown = W.phase == "reveal" and playing(i)
      if W.who == i then A.col(col, 0.24); g.polygon("fill", x - 26, 530, x + 26, 530, x + w / 2, 616, l, 616) end
      A.climber(i, x - (n <= 6 and w * 0.22 or 0), 616, 1.15, shown and (s.ok and "happy" or "sad"), t + i)
      K.panel(l, 612, w, 98, C.deep, 0.97, 14)
      A.col(col); g.rectangle("fill", l, 612, w, 6)
      A.fit(A.names[i], l + 10, 619, w - 20, 26, "display", 23, col, "center", 12)
      A.text(tostring(math.floor(s.shown + 0.5)), l, 642, w, "display", 32, s.shown == top and n > 1 and C.sun or C.snow, "center")
      local note, nc = "", C.mist
      if playing(i) then
        if W.phase == "bet" then
          if s.bet then note, nc = "Bet is in", C.good
          elseif s.loan then note, nc = "Topped up to 100", C.sun
          else
            local c = s.prof and s.prof.cats and s.prof.cats[W.q.cat]
            note = c and c[2] >= 5 and math.floor(100 * c[1] / c[2] + 0.5) .. "% right in this" or ""
          end
        elseif W.phase == "reveal" then note, nc = "", C.snow
        else note, nc = (s.betB == 1 and "All in: " or "Bet: ") .. s.bet, s.betB == 1 and C.hot or C.sun end
      end
      if note ~= "" then A.fit(note, l + 6, 682, w - 12, 24, "body", 20, nc, "center", 11) end
      if (W.phase == "bet" and s.bet or W.phase == "ask" and W.pick[i]) then A.col(C.sun); g.circle("fill", x + 46, 556, 14); A.tick(x + 46, 556, 12, C.ink) end
      if shown and s.gain then
        local z = 1 + 0.5 * math.max(0, 1 - W.t * 5)
        g.push(); g.translate(x, 692); g.scale(z); A.fit((s.gain >= 0 and "+" or "") .. s.gain, -w / 2 + 6, -16, w - 12, 32, "display", 28, s.gain >= 0 and C.good or C.bad, "center", 12); g.pop()
      end
    end
    if W.phase == "reveal" and W.t > K.beat(1.4) then A.col(C.ink, 0.85); g.rectangle("fill", 1060, 524, 110, 42); K.hint(1068, 525, "right", "Next") elseif W.phase == "ask" then K.wheel.hint(875, 522, 560) end
  end
end
