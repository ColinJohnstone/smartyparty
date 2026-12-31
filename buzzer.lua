-- Buzzer Battle: the question appears a word at a time, and it's worth less with every word.
-- Press any button to buzz, then pick the answer. Get it wrong and you're locked out of that
-- question and lose 100, and it carries on for everyone else.
return function(K)
  local A, S, P, C, g, FX = K.A, K.S, K.P, K.C, K.g, K.FX
  local B = K.buzzer
  local THINK, PICK, LAST, COST, HOLD = 7, 6, 3, 100, 0.28 -- HOLD: so the press that buzzed doesn't answer too
  local SPOTS = { { 410, 238 }, { 700, 336 }, { 410, 434 }, { 120, 336 } }
  B.LENGTH, B.n = 12, 0
  local function seats() return K.seats() end
  local function think() return THINK * K.relax() end
  local function pick() return PICK * K.relax() end
  local function per() return (0.18 + K.beat(0.16)) * K.relax() ^ 0.5 end      -- seconds for each word
  B.per = per
  function B.heat01() return B.n / B.LENGTH * 0.95 end
  function B.double() return B.n > B.LENGTH - LAST end
  -- The answers stay hidden until somebody buzzes, so it has to make sense without them.
  function B.fits(q)
    local l = q.q:lower()
    if l:find("of these") or l:find("following") or l:find("which one") or l:find("odd one") then return false end
    local _, n = q.q:gsub("%S+", ""); return n >= 8
  end
  function B.enter()
    K.newPoints(B)
    B.LENGTH = K.party.on and 9 or 12
    B.n = 0; S.hush(); B.next(); S.talk(4, 0.2, "buzzer", "c_" .. B.q.cat)
  end
  function B.next()
    B.n = B.n + 1
    local q = P.draw(nil, math.min(3, math.ceil(B.n / B.LENGTH * 3)), 0, nil, nil, B.fits)
    B.q = K.arm(q, "Question " .. B.n .. " of " .. B.LENGTH .. (B.double() and ", double points" or ""))
    B.words, B.ends = 0, {}
    local at = 1
    while true do local a, b = q.q:find("%S+", at); if not a then break end B.ends[#B.ends + 1] = b; at = b + 1 end
    B.phase, B.t, B.read, B.left = "card", 0, 0, think()
    B.by, B.open, B.struck, B.out, B.won, B.fast = nil, false, {}, {}, nil, nil
    for _, s in ipairs(seats()) do s.gain, s.ok = nil, nil end
  end
  function B.worth()                                       -- 300 for the first word, down to 100 with all of them
    local n = #B.ends
    return math.floor((300 - 200 * math.max(0, B.words - 1) / math.max(1, n - 1)) / 10 + 0.5) * 10 * (B.double() and 2 or 1)
  end
  local function left() local n = 0; for i in ipairs(seats()) do if not B.out[i] then n = n + 1 end end return n end
  local function reveal(i)
    B.phase, B.t, B.won, B.q.show, B.open = "reveal", 0, i, true, true
    if i then
      local s = seats()[i]
      s.ok, s.gain = true, B.worth(); s.pts = s.pts + s.gain
      K.tally(i, true, B.q.cat, B.fast)
      local x, y = K.wheel.where(i)
      if x and s.gain >= 200 then FX.burst(x, y - 60, C.sun, { n = 34, speed = 420, life = 1.1, size = 9, shape = "star", colors = { C.sun, A.pc[i], C.snow } }) end
      S.verdict(true, false, 1)
    elseif next(B.out) == nil then S.play("wrong"); S.talk(1, 0.6, "none" .. love.math.random(3)) end
  end
  local function miss()                                    -- wrong, or too slow after buzzing
    local i = B.by
    local s = seats()[i]
    B.out[i], B.by, s.ok = true, nil, false
    local was = s.pts
    s.pts = math.max(0, s.pts - COST); s.gain = s.pts - was
    B.missed = K.time()
    K.tally(i, false, B.q.cat)
    S.play("wrong")
    local n = 0; for _ in pairs(B.struck) do n = n + 1 end
    if left() == 0 or n >= 3 then reveal() else
      B.phase, B.t, B.left = "read", 0, math.max(B.left, 4 * K.relax())
      S.talk(2, 0.35, "lockout")
    end
  end
  local function finish()
    local best, win = K.leaders()
    K.go(K.results, win, B, nil, nil, #win == 1 and best .. " points" or nil)
  end
  local function on() if B.n >= B.LENGTH then finish() else B.next() end end
  local function countdown(dt) local before = math.ceil(B.left); B.left = B.left - dt; if B.left < 3 and math.ceil(B.left) ~= before and B.left > 0 then S.play("tick") end end
  function B.update(dt)
    K.countUp(dt)
    B.t = B.t + dt
    if B.phase == "card" then
      B.q.wait = B.q.wait - dt
      if B.q.wait <= B.q.read then B.q.wait = 0; B.phase, B.t = "read", 0; S.play("say") end
    elseif B.phase == "read" then
      if B.words < #B.ends then
        B.read = B.read + dt
        B.words = math.min(#B.ends, 1 + math.floor(B.read / per()))
      else countdown(dt); if B.left <= 0 then reveal() end end
    elseif B.phase == "buzz" then
      local before = math.ceil(B.hold); B.hold = B.hold - dt
      if B.hold < 3 and math.ceil(B.hold) ~= before and B.hold > 0 then S.play("tick") end
      if B.hold <= 0 then miss() end
    elseif B.t > 1.6 + K.beat(2.6) then on() end
  end
  function B.press(dev, kind, v, p)
    if B.phase == "reveal" then if kind == "face" and v == "right" and B.t > K.beat(1.1) then S.play("move"); on() end return end
    local a = K.answerFrom(kind, v, p)
    if not a then return end
    if B.phase == "read" and B.words > 0 then
      for i, s in ipairs(seats()) do
        if s.dev == dev and not B.out[i] then
          B.phase, B.t, B.by, B.open, B.hold, B.fast = "buzz", 0, i, true, pick(), B.read
          K.buzz(i); FX.shake(2); S.talk(3, 0.12, K.called(i))
          return
        end
      end
    elseif B.phase == "buzz" and B.t > HOLD then
      local s = seats()[B.by]
      if s.dev ~= dev and dev ~= "touch" or B.struck[a] then return end
      if a == B.q.correct then reveal(B.by) else B.struck[a] = true; miss() end
    end
  end
  ------------------------------------------------------------- drawing
  -- The question, laid out as if it were all there, so the words don't jump about as they arrive.
  local function lines(q)
    if B.laid and B.laid.q == q then return B.laid end
    local size, f, l = 40, nil, nil
    repeat f = A.font("body", size); _, l = f:getWrap(q.q, 960); size = size - 2 until #l * f:getHeight() <= 124 or size < 18
    B.laid = { q = q, size = size + 2, l = l }
    return B.laid
  end
  local function words(q)
    local lay = lines(q)
    local f = A.font("body", lay.size)
    local h, upto = f:getHeight(), B.phase == "reveal" and #q.q or B.ends[B.words] or 0
    local y, at = 62 + (124 - #lay.l * h) / 2, 0
    g.setFont(f)
    for _, l in ipairs(lay.l) do
      local x = 640 - f:getWidth((l:gsub("%s+$", ""))) / 2
      local n = math.max(0, math.min(#l, upto - at))
      A.col(C.snow); g.print(l:sub(1, n), math.floor(x), y)
      at = at + #l; y = y + h
    end
  end
  function B.draw()
    local t, q = K.time(), B.q
    A.stage(t, B.double() and 0.6 or 0.2)
    if B.phase == "card" then K.drawQuestion(q)
    else
      local cc = K.catColor(q.cat)
      K.host.asked({ wait = 0 })
      K.panel(110, 34, 1060, 172, C.ink, 0.93, 20)
      K.flag(134, 18, 260, q.cat, cc); K.flag(404, 18, 110, ({ "Easy", "Medium", "Hard" })[q.d], C.snow)
      if B.double() then K.flag(524, 18, 170, "Double points", C.sun) end
      words(q)
      if B.phase ~= "reveal" then
        local k = B.phase == "buzz" and B.hold / pick() or B.words < #B.ends and 1 or B.left / think()
        A.col(C.slate); g.rectangle("fill", 134, 194, 1012, 8, 4)
        A.col(B.phase == "buzz" and A.pc[B.by] or k < 0.4 and C.hot or cc); g.rectangle("fill", 134, 194, 1012 * math.max(0, k), 8, 4)
      end
      if not B.open and B.phase == "read" then              -- a big number, falling
        local w = B.worth()
        local z = 1 + 0.06 * math.max(0, 1 - (B.read % per()) / per())
        local pulse = 0.5 + 0.5 * math.sin(t * 6)
        A.col(cc, 0.10 + 0.08 * pulse); g.circle("fill", 640, 366, 150 + 8 * pulse)
        A.col(C.ink, 0.95); g.circle("fill", 640, 366, 126)
        A.col(C.slate); g.setLineWidth(12); g.circle("line", 640, 366, 126)
        A.col(cc); g.arc("line", "open", 640, 366, 126, -math.pi / 2, -math.pi / 2 + 2 * math.pi * math.max(0.004, (w / (B.double() and 2 or 1) - 100) / 200))
        g.push(); g.translate(640, 356); g.scale(z); A.text(tostring(w), -120, -46, 240, "display", 82, C.sun, "center"); g.pop()
        A.text("points", 540, 406, 200, "body", 24, C.mist, "center")
        A.text(K.touch.say("Press any button to buzz", "Tap to buzz"), 0, 506, 1280, "body", 28, C.snow, "center", 0.6 + 0.4 * pulse)
      else
        for i = 1, 4 do
          local x, y = SPOTS[i][1], SPOTS[i][2]
          local c, tc, al = C.snow, C.ink, 1
          if q.show then if i == q.correct then c = C.good else c, tc, al = C.slate, C.snow, 0.7 end
          elseif B.struck[i] then c, tc, al = C.slate, C.mist, 0.5 elseif B.phase == "read" then al = 0.8 end
          local k = B.phase == "buzz" and next(B.struck) == nil and math.max(0, math.min(1, (B.t - (i - 1) * 0.03) / 0.16)) or 1
          local z = (q.show and i == q.correct and 1 + 0.07 * math.sin(math.min(1, B.t / 0.4) * math.pi) or 1) * (0.7 + 0.3 * k)
          if k > 0 then
            g.push(); g.translate(x + 230, y + 42); g.scale(z); g.translate(-230, -42)
            K.panel(0, 0, 460, 84, c, al, 18)
            A.col(C.deep); g.circle("fill", 46, 42, 30)
            if q.show and i == q.correct then A.tick(46, 42, 26, C.good) elseif B.struck[i] then A.cross(46, 42, 16, C.bad) else A.diamond(46, 42, 14, K.POSN[i]) end
            A.fit(q.opts[i], 86, 5, 356, 74, "body", 30, tc, "left", 14)
            g.pop()
            K.hit(x, y, 460, 84, function() B.press("touch", "face", K.POSN[i]) end)
          end
          if q.show and i == q.correct and not q.sparked then q.sparked = true; FX.edge(x, y, 460, 84, C.good, 34); FX.ring(x + 230, y + 42, C.good, 270, 0.45) end
        end
        local say, c = nil, C.sun                          -- who's got it, or what it's worth now
        if B.phase == "buzz" then say, c = A.names[B.by], A.pc[B.by]
        elseif B.phase == "read" then say = "Anyone else? " .. B.worth()
        elseif not B.won then say, c = next(B.out) and "Nobody got it" or "Nobody buzzed", C.mist end
        if say then
          local z = B.phase == "buzz" and 1 + 0.35 * math.max(0, 1 - B.t * 5) or 1
          g.push(); g.translate(1010, 32); g.scale(z); A.col(c); g.rectangle("fill", -136, -24, 272, 48, 8); A.fit(say, -126, -24, 252, 48, "display", 32, C.ink, "center", 14); g.pop()
        end
      end
      if B.phase == "read" then K.hit(0, 0, 1280, 530, function() B.press("touch", "face", "right") end) end
    end
    K.strip {
      who = B.phase == "buzz" and B.by or nil,
      t = B.phase == "reveal" and B.t or B.missed and t - B.missed < 1.8 and B.phase ~= "card" and t - B.missed or nil,
      mood = function(i) if B.phase == "reveal" then return i == B.won and "happy" or B.out[i] and "sad" or nil end return B.by == i and B.phase == "buzz" and "cheer" or B.out[i] and "sad" or nil end,
      note = function(i) if B.out[i] then return "Locked out", C.bad elseif B.phase == "buzz" and B.by == i then return "Buzzed at word " .. B.words, C.sun end end,
    }
    if B.phase == "reveal" and B.t > K.beat(1.1) then K.nextHint() end
  end
end
