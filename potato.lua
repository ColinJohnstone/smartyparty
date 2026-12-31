-- Hot Potato: a bomb goes round. Whoever's holding it has to get a question right to pass it on.
-- Nobody knows how long the fuse is. When it blows, the holder loses a life. Last one in wins.
return function(K)
  local A, S, P, C, g, FX = K.A, K.S, K.P, K.C, K.g, K.FX
  local B = K.potato
  local FUSES = { { "Short", 9, 18 }, { "Normal", 15, 30 }, { "Long", 25, 42 } }
  B.lives, B.fuse = 2, 2
  local function seats() return K.seats() end
  local function R(a, b) return love.math.random(a, b) end
  function B.load(t) local a, b = (t or ""):match("^(%d) (%d)"); B.lives, B.fuse = math.max(1, math.min(3, tonumber(a) or 2)), math.max(1, math.min(3, tonumber(b) or 2)) end
  local function alive() local n = 0; for _, s in ipairs(seats()) do if not s.out then n = n + 1 end end return n end
  function B.full() return K.party.on and (#seats() <= 4 and 2 or 1) or B.lives end      -- lives each at the start
  local function nextUp(i) for _ = 1, #seats() do i = i % #seats() + 1; if not seats()[i].out then return i end end return i end
  -- Lights a new bomb. The fuse burns only while there's something for the holder to do.
  local function light()
    local f = FUSES[K.party.on and 2 or B.fuse]
    B.total, B.burn, B.pulse = (f[2] + love.math.random() * (f[3] - f[2])) * (K.relax() == 2 and 1.6 or 1), 0, 0
    B.from, B.phase, B.t, B.q = nil, "pass", 0, nil
    S.play("whoosh"); if B.booms > 0 then S.talk(3, 0.3, K.called(B.at), "bomb") end
  end
  local function start()
    for _, s in ipairs(seats()) do K.newLog(s); s.hearts, s.out, s.hit = B.full(), nil, nil end
    B.booms, B.n, B.at = 0, 0, R(1, #seats())
    B.max = B.full() * #seats() - 1
    S.hush(); light(); S.talk(4, 0.3, "hot")
  end
  function B.enter()
    if K.party.on then return start() end
    B.phase, B.t, B.row = "setup", 0, 3
  end
  function B.heat01() return B.phase == "setup" and 0 or B.booms / math.max(1, B.max) end
  local function ask()
    B.n = B.n + 1
    local q = P.draw(nil, B.n <= 4 and 1 or 2, 0, nil, 85) -- short ones, words only
    q.wait, q.read, q.intro, q.goAt = 0, 1, 1, K.time()
    B.q, B.phase, B.t, B.held = q, "ask", 0, B.held or 0
    S.play("say")
  end
  local function pass()
    B.from, B.at = B.at, nextUp(B.at)
    B.phase, B.t = "pass", 0; S.play("whoosh")
  end
  local function boom()
    local s = seats()[B.at]
    K.rumble(B.at, 1, 0.5)
    s.hearts, s.hit = s.hearts - 1, K.time(); B.booms = B.booms + 1
    B.phase, B.t = "boom", 0
    if B.q then B.q.show = true end
    S.stop("fuse"); S.play("boom"); FX.shake(16); FX.flash(C.hot, 0.35)
    local x, y, z = K.wheel.where(B.at)
    if x then
      FX.burst(x, y - 70, C.hot, { n = 46, speed = 560, life = 0.9, size = 10, shape = "spark", colors = { C.hot, C.sun, C.snow } })
      FX.burst(x, y - 60, C.mist, { n = 14, speed = 140, life = 1.3, size = 20, shape = "puff", grav = -30 }); FX.ring(x, y - 60, C.sun, 260, 0.6, 12)
    end
    if s.hearts <= 0 then s.out = B.booms end
    if alive() == 2 and s.out and #seats() > 2 then S.talk(3, 0.9, "laststand")
    elseif s.out and alive() > 1 then S.talk(3, 0.8, K.called(B.at), "out") else S.talk(3, 0.8, "boom" .. R(1, 3)) end
  end
  local function after()
    if alive() <= 1 then
      for i, s in ipairs(seats()) do if not s.out then return K.go(K.results, { i }, B, nil, nil, "Last one standing") end end
    end
    B.at = nextUp(B.at); light()
  end
  function B.update(dt)
    B.t = B.t + dt
    if B.phase == "setup" then return end
    if B.phase == "ask" or B.phase == "wrong" then         -- the fuse
      B.burn = B.burn + dt
      local k = B.burn / B.total
      local was = math.floor(B.pulse); B.pulse = B.pulse + dt * (1.3 + 5.2 * k * k)
      if math.floor(B.pulse) ~= was then S.play("fuse", 0.8 + 0.5 * k) end
      if B.burn >= B.total then return boom() end
    end
    if B.phase == "pass" and B.t > (B.from and 0.75 or (B.booms == 0 and 1.6 + K.beat(1.4) or 1.5)) then ask()
    elseif B.phase == "right" and B.t > 0.55 then pass()
    elseif B.phase == "wrong" and B.t > 1.5 then ask()
    elseif B.phase == "boom" and B.t > 1.8 + K.beat(1.2) then after() end
  end
  local function rows()
    return {
      { "Lives", { "1", "2", "3" }, B.lives, function(k) B.lives = k end },
      { "Fuse", { "Short", "Normal", "Long" }, B.fuse, function(k) B.fuse = k end },
    }
  end
  local function begin() require("store").write("potato.txt", B.lives .. " " .. B.fuse); start() end
  function B.press(dev, kind, v, p)
    if B.phase == "setup" then return K.setupPress(B, rows(), begin, kind, v) end
    if B.phase ~= "ask" or B.t < 0.25 then return end
    local s = seats()[B.at]
    if dev ~= s.dev and dev ~= "touch" then return end
    local a = K.answerFrom(kind, v, p)
    if not a then return end
    local ok = a == B.q.correct
    B.q.show, B.q.locked, B.pick = true, a, { [B.at] = { i = a } }
    K.tally(B.at, ok, B.q.cat, B.t)
    B.phase, B.t = ok and "right" or "wrong", 0
    S.play(ok and "right" or "wrong", ok and 0.7 or 0.8)
  end
  -- k is how far the fuse has burned: the bomb swells faster and glows hotter as it goes.
  local function bomb(x, y, r, k, t, pulse)
    local beat = pulse and math.max(0, 1 - (pulse % 1) * 2.2) or 0
    local z = 1 + beat * (0.06 + 0.16 * k)
    g.push(); g.translate(x, y); g.scale(z * r / 50)
    A.col(C.hot, 0.10 + 0.25 * k * (0.5 + beat)); g.circle("fill", 0, 0, 74 + 14 * beat)
    A.col(C.ink); g.circle("fill", 0, 0, 54)
    A.col({ 0.13 + 0.55 * k * (0.5 + 0.5 * beat), 0.17, 0.22, 1 }); g.circle("fill", 0, 0, 49)
    A.col(C.snow, 0.28); g.ellipse("fill", -17, -20, 14, 9)
    g.push(); g.rotate(0.45); A.col(C.ink); g.rectangle("fill", -15, -66, 30, 20, 4); A.col(C.slate); g.rectangle("fill", -11, -62, 22, 16, 3); g.pop()
    A.col(C.mist); g.setLineWidth(6); g.line(26, -54, 34, -68, 46, -72, 56, -84)
    local f = 1 + 0.3 * math.sin(t * 31)
    A.col(C.hot); g.circle("fill", 56, -86, 13 * f); A.col(C.sun); g.circle("fill", 56, -86, 8 * f); A.col(C.snow); g.circle("fill", 56, -86, 4)
    for q = 0, 5 do local a = q * 1.05 + t * 7; A.col(C.sun, 0.8); g.setLineWidth(3); g.line(56 + math.cos(a) * 15, -86 + math.sin(a) * 15, 56 + math.cos(a) * 23 * f, -86 + math.sin(a) * 23 * f) end
    g.pop()
  end
  B.bomb = bomb
  local function heart(x, y, s, c, a)
    A.col(c, a); g.circle("fill", x - s * 0.26, y - s * 0.14, s * 0.30); g.circle("fill", x + s * 0.26, y - s * 0.14, s * 0.30); g.polygon("fill", x - s * 0.53, y - 0.02 * s, x + s * 0.53, y - 0.02 * s, x, y + s * 0.55)
  end
  local function spotFor(i) local n = #seats(); local w = math.min(170, 1160 / n); return 640 + (i - (n + 1) / 2) * w, w end
  function B.draw()
    local t = K.time()
    if B.phase == "setup" then
      K.setupDraw(B, rows(), begin, "Hot Potato", "Answer right to pass the bomb. Don't be holding it when it blows.",
        ({ "One life each: it's over fast.", "Two lives each.", "Three lives each, for a longer game." })[B.lives] .. " " .. ({ "Fuses last 9 to 18 seconds.", "Fuses last 15 to 30 seconds.", "Fuses last 25 to 42 seconds." })[B.fuse])
      local k = (t * 0.16) % 1
      A.spot(1050, 590, 340, 330, C.hot, 0.3); bomb(1040, 420, 120, k, t, t * (1.3 + 3 * k)); return
    end
    local k = B.phase == "boom" and 0 or B.burn / B.total
    A.stage(t, 0.12 + 0.85 * k)
    local list = seats()
    local showQ = B.q and (B.phase == "ask" or B.phase == "right" or B.phase == "wrong" or B.phase == "boom")
    if showQ then K.drawQuestion(B.q, nil, 1, (B.phase == "right" or B.phase == "wrong") and B.pick or nil)
    else
      local e = 1 - (1 - math.min(1, B.t / 0.25)) ^ 3
      A.fit(A.names[B.at], 100, 120 - (1 - e) * 30, 1080, 170, "display", 150, A.pc[B.at], "center", 50)
      A.text(B.from and "Your turn!" or B.booms == 0 and "has the bomb first" or "has the next bomb", 0, 292, 1280, "body", 34, C.snow, "center", e)
    end
    A.col(C.ink, 0.72); g.rectangle("fill", 40, 536, 1200, 176, 12)
    local bx, by
    for i, s in ipairs(list) do
      local x, w = spotFor(i)
      local now = i == B.at and not s.out
      if now then A.spot(x, 662, math.min(150, w), 150, A.pc[i], 0.5) end
      local z = #list <= 4 and 1.25 or 1.05
      local mood = s.out and "sad" or B.phase == "boom" and (i == B.at and "sad" or "happy") or now and B.phase == "right" and "happy" or now and B.phase == "wrong" and "sad" or nil
      local jump = B.phase == "boom" and i == B.at and math.max(0, math.sin(math.min(1, B.t / 0.5) * math.pi)) * 40 or 0
      A.climber(i, x, 664 - jump, s.out and z * 0.8 or z, mood, t + i)
      if s.out then A.col(C.ink, 0.55); g.rectangle("fill", x - w / 2 + 4, 580, w - 8, 88) end
      A.fit(A.names[i], x - w / 2 + 4, 668, w - 8, 24, "display", 22, s.out and C.mist or A.pc[i], "center", 10)
      for h = 1, B.full() do
        local hx = x + (h - (B.full() + 1) / 2) * 20
        local on = h <= s.hearts
        local pop = not on and h == s.hearts + 1 and s.hit and math.max(0, 1 - (t - s.hit) * 1.6) or 0
        heart(hx, 700 - pop * 14, 15 * (1 + pop), on and C.hot or pop > 0 and C.snow or C.slate, on and 1 or math.max(0.7, pop))
      end
      if i == B.at then bx, by = x, 664 - 62 * z - 28 end
    end
    if B.phase ~= "boom" and bx then
      if B.phase == "pass" then
        local e = math.min(1, B.t / 0.6)
        if B.from then
          local fx = spotFor(B.from)
          local far = math.min(1, math.abs(bx - fx) / 600)
          bx, by = fx + (bx - fx) * e, by - math.sin(e * math.pi) * (50 + 150 * far)
        else by = by - (1 - e) ^ 2 * 300 end
      end
      bomb(bx, by, 27, k, t, B.pulse)
    end
    if B.phase == "boom" then
      local s = list[B.at]
      A.col(C.ink, 0.9); g.rectangle("fill", 300, 540, 680, 46, 8)
      A.fit(A.names[B.at] .. (s.out and " is out!" or ": " .. s.hearts .. (s.hearts == 1 and " life left" or " lives left")), 310, 540, 660, 46, "display", 32, C.sun, "center", 16)
    end
  end
end
