-- Picture This: nothing but pictures and tunes, for one to eight players. Everybody answers at
-- once if they each have a controller; otherwise players take turns. Faster is worth more.
return function(K)
  local A, S, P, C, g, FX = K.A, K.S, K.P, K.C, K.g, K.FX
  local R = K.picture
  local SECS, LAST = 15, 3                                 -- the last three questions are worth double
  R.LENGTH, R.n = 12, 0
  local function seats() return K.seats() end
  local function total() return SECS * K.relax() end
  function R.enter()
    R.all = true
    local seen = {}
    for _, s in ipairs(seats()) do K.newLog(s); s.pts, s.shown, s.gain = 0, 0, nil; if seen[s.dev] then R.all = false end seen[s.dev] = true end
    local n = K.party.on and 9 or 12
    R.LENGTH = R.all and n or math.ceil(n / #seats()) * #seats()
    R.n = 0; S.hush(); R.ask()
  end
  local function double() return R.n > R.LENGTH - LAST end
  function R.ask()
    R.n = R.n + 1
    local stage = math.min(3, math.ceil(R.n / R.LENGTH * 3))
    local want = R.n % 4 == 3 and P.canHear() and "tune" or "picture"
    local q = P.media(nil, stage, want) or P.media(nil, stage, "any") or P.draw(nil, stage, 0)
    R.who = nil                                            -- nil means everybody
    if not R.all then R.who = (R.n - 1) % #seats() + 1 end
    R.q = K.arm(q, (R.who and A.names[R.who] .. ": question " or "Question ") .. R.n .. " of " .. R.LENGTH .. (double() and ", double points" or ""))
    R.phase, R.left, R.t, R.pick, R.count = "ask", total(), 0, {}, 0
  end
  local function playing(i) return R.who == nil or R.who == i end
  local function due() return R.who and 1 or #seats() end
  local function reveal()
    R.phase, R.t, R.q.show = "reveal", 0, true
    local right, wrong = false, false
    for i, s in ipairs(seats()) do
      s.gain = nil
      if playing(i) then
        local p = R.pick[i]
        s.ok = p ~= nil and p.i == R.q.correct
        K.tally(i, s.ok, R.q.cat, p and p.at)
        if s.ok then
          right = true
          s.gain = math.floor((R.q.d + 1) * 100 * (double() and 2 or 1) * (0.5 + 0.5 * math.max(0, 1 - p.at / total())) / 10 + 0.5) * 10
          s.pts = s.pts + s.gain
        else wrong = true end
      end
    end
    S.verdict(right, wrong, due())
  end
  local function finish()
    local best, win = -1, {}
    for i, s in ipairs(seats()) do if s.pts > best then best, win = s.pts, { i } elseif s.pts == best then win[#win + 1] = i end end
    if #seats() == 1 then return K.go(K.results, win, R, nil, nil, seats()[1].right .. " of " .. R.LENGTH .. " right", best .. " points") end
    K.go(K.results, win, R, nil, nil, #win == 1 and best .. " points" or nil)
  end
  local function on() if R.n >= R.LENGTH then finish() else R.ask() end end
  function R.update(dt)
    for _, s in ipairs(seats()) do s.shown = s.shown + (s.pts - s.shown) * math.min(1, dt * 6) end
    if R.phase == "ask" and K.waiting(R.q, dt) then return end
    R.t = R.t + dt
    if R.phase == "ask" then
      local before = math.ceil(R.left); R.left = R.left - dt
      if R.left < 3 and math.ceil(R.left) ~= before and R.left > 0 then S.play("tick") end
      if R.left <= 0 then reveal() end
    elseif R.t > 2 + K.beat(3) then on() end
  end
  function R.press(dev, kind, v, p)
    if R.phase == "reveal" then if kind == "face" and v == "right" and R.t > K.beat(1.4) then S.play("move"); on() end return end
    if R.q.wait > 0 or R.t < 0.05 then return end
    local a = K.answerFrom(kind, v, p)
    if not a then return end
    for i, s in ipairs(seats()) do
      if (s.dev == dev or dev == "touch" and due() == 1) and playing(i) and not R.pick[i] then
        R.count = R.count + 1; R.pick[i] = { i = a, at = total() - R.left }; K.buzz(i)
        if R.count == due() then reveal() end
        return
      end
    end
  end
  function R.draw()
    A.stage(K.time(), double() and 0.6 or 0.15)
    K.drawQuestion(R.q, R.left, total(), R.pick)
    if double() and R.q.wait <= R.q.read then K.flag(604, 18, 170, "Double points", C.sun) end
    local list = seats()
    local n = #list
    local w = math.min(290, 1220 / n - 10)
    local top = 1
    for _, s in ipairs(list) do top = math.max(top, s.pts) end
    for i, s in ipairs(list) do
      local x = 640 + (i - (n + 1) / 2) * (w + 10)
      local l, col = x - w / 2, A.pc[i]
      local shown = R.q.show and playing(i)
      if R.who == i then A.col(col, 0.24); g.polygon("fill", x - 26, 520, x + 26, 520, x + w / 2, 628, l, 628) end
      A.climber(i, x, 632, 1.35, shown and (s.ok and "happy" or "sad"), K.time() + i)
      K.panel(l, 628, w, 82, C.deep, 0.97, 14)
      A.col(col); g.rectangle("fill", l, 628, w, 6)
      A.fit(A.names[i], l + 10, 636, w - 20, 30, "display", 25, col, "center", 12)
      A.text(tostring(math.floor(s.shown + 0.5)), l, 660, w, "display", 32, C.snow, "center")
      A.col(C.slate); g.rectangle("fill", l + 12, 700, w - 24, 5); A.col(col); g.rectangle("fill", l + 12, 700, (w - 24) * s.shown / top, 5)
      if R.phase == "ask" and R.pick[i] then A.col(C.sun); g.circle("fill", x + 46, 560, 14); A.tick(x + 46, 560, 12, C.ink) end
      if shown and s.gain and R.t < 1.8 then
        local z = 1 + 0.5 * math.max(0, 1 - R.t * 5)
        g.push(); g.translate(x, 546 - R.t * 16); g.scale(z); A.text("+" .. s.gain, -80, -18, 160, "display", 34, C.good, "center", math.min(1, (1.8 - R.t) * 2)); g.pop()
      end
    end
    if R.phase == "reveal" and R.t > K.beat(1.4) then A.col(C.ink, 0.85); g.rectangle("fill", 1060, 524, 110, 42); K.hint(1068, 525, "right", "Next") elseif R.phase == "ask" then K.wheel.hint(875, 522, 560) end
  end
end
