-- Brain Race: everyone has their own panel of quick puzzles, solved at their own speed and their
-- own level. First to the target wins. Brain Test: one player, five games, a grade to beat.
return function(K)
  local A, S, C, g, FX, F = K.A, K.S, K.C, K.g, K.FX, K.F
  local Z = require("puzzles")(A)
  local B, T = K.brain, K.test
  K.Z = Z
  local R = love.math.random
  local LEVELS = { { "Junior", "Gentle puzzles" }, { "Classic", "Good for most people" }, { "Sharp", "Quick and tricky" }, { "Genius", "No mercy" } }
  local TARGETS = { 60, 100, 150 }
  local SECS = 25
  local INDEX = { top = 1, right = 2, bottom = 3, left = 4 }
  local KCOL = { A.hex "FF8A3D", A.hex "F06FA6", A.hex "4FA8FF", A.hex "35CFA0", A.hex "A97BFF" }
  local function seats() return K.seats() end
  local function ease(k) k = math.max(0, math.min(1, k)); return 1 - (1 - k) ^ 3 end
  local function answer(kind, v, p) return kind == "face" and INDEX[v] or kind == "nav" and p and INDEX[p] or nil end

  ---------------------------------------------------------------- one player's puzzles (used by both)
  -- s.puz is the puzzle, s.pt how long it's been up, s.res the result being shown.
  local function level(s) return math.min(6, s.base + math.min(2, math.floor((s.streak or 0) / 3))) end
  local function deal(s, game, L) s.puz, s.pt, s.res = Z.new(game, L), 0, nil end
  local function ready(s) return s.puz and not s.res and s.pt > (s.puz.hold or 0) + 0.12 end
  -- Feeds in one answer. done(ok) is called straight away.
  local function answered(s, i, a, done)
    if not ready(s) or not s.puz.opts[a] then return end
    local ok = a == s.puz.correct
    s.res = { ok = ok, a = a, t = 0 }
    s.tries = s.tries + 1
    local l = s.log; s.asked = s.asked + 1
    local kind = Z.KINDS[Z.list[s.puz.game].kind]
    local c = l.cats[kind] or { 0, 0 }; l.cats[kind] = c; c[2] = c[2] + 1
    if ok then
      s.streak = s.streak + 1; s.right = s.right + 1; c[1] = c[1] + 1
      l.run = l.run + 1; l.best = math.max(l.best, l.run); l.time, l.timed = l.time + s.pt - (s.puz.hold or 0), l.timed + 1
    else s.streak, l.run = 0, 0 end
    S.play(ok and "ok" or "no", 0.7)
    done(ok)
  end
  local function step(s, dt, next)
    if not s.puz then return end
    if s.res then s.res.t = s.res.t + dt; if s.res.t > (s.res.ok and 0.3 or 1.05) then next() end else s.pt = s.pt + dt end
  end
  local function fresh(s) K.newLog(s); s.log.brain = true; s.streak, s.tries = 0, 0 end

  -- Where answer k sits. Tall, narrow panels get bigger answers, spread further apart.
  local TALL = { { 150, 240 }, { 248, 322 }, { 150, 404 }, { 52, 322 } }
  local function shapeOf(w, h) local tl = h / w > 1.45; local tall = tl and 446 or 350; return tl, tall, math.min(w / 300, h / tall) end
  local function spot(p, k, tl) if p.big then return Z.BIG[k][1], Z.BIG[k][2] + (tl and 48 or 0) elseif tl then return TALL[k][1], TALL[k][2] end return Z.SPOT[k][1], 200 + Z.SPOT[k][2] end
  -- Draws a puzzle to fit a box.
  local function draw(s, x, y, w, h, col)
    local p = s.puz
    if not p then return end
    local tl, tall, z = shapeOf(w, h)
    g.push(); g.translate(x + (w - 300 * z) / 2, y + (h - tall * z) / 2); g.scale(z)
    local res = s.res
    local open = s.pt > (p.hold or 0)
    if p.ask then                                          -- count only one kind: say which, under the picture
      g.push(); g.translate(22, 0); g.scale(0.85); p.draw(s.pt); g.pop()
      A.text("How many", 60, 169, 110, "body", 21, C.sun, "right"); Z.thing(p.ask, 194, 181, 32)
    elseif not p.big then p.draw(s.pt) end
    for i = 1, 4 do
      local o = p.opts[i]
      if o and open then
        local cx, cy, ow, oh
        if p.big and not p.words then cx, cy = spot(p, i, tl); ow, oh = 104, 104
        elseif p.big then cx, cy = spot(p, i, tl); cx, ow, oh = 150 + (cx - 150) * 0.88, 128, tl and 90 or 74
        else cx, cy = spot(p, i, tl); ow, oh = tl and 98 or o.text and 94 or 84, tl and 76 or 46 end
        local c, a = C.snow, 0.96
        if not o.text then c = C.deep end
        if res then
          if i == p.correct then c = C.good; a = 1 elseif i == res.a then c = C.bad else a = 0.35 end
        end
        local k = res and i == p.correct and 1 + 0.1 * math.sin(math.min(1, res.t / 0.25) * math.pi) or ease((s.pt - (p.hold or 0)) / 0.12) * 0.1 + 0.9
        g.push(); g.translate(cx, cy); g.scale(k)
        A.col(C.ink, 0.5); g.rectangle("fill", -ow / 2 + 2, -oh / 2 + 3, ow, oh, 7); A.col(c, a); g.rectangle("fill", -ow / 2, -oh / 2, ow, oh, 7)
        if not o.text then A.col(C.mist, 0.5); g.setLineWidth(1.5); g.rectangle("line", -ow / 2, -oh / 2, ow, oh, 7); o.draw(0, 0, p.big and 80 or tl and 64 or 41)
        else A.fit(o.text, -ow / 2 + 5, -oh / 2, ow - 10, oh, "display", (p.words or tl) and 42 or 32, C.ink, "center", 12) end
        g.pop()
      end
    end
    if res then
      local k = math.min(1, res.t / 0.12)
      if res.ok then A.tick(150, p.big and (tl and 220 or 172) or 95, 90 * k, C.good) else A.cross(150, p.big and (tl and 220 or 172) or 95, 76 * k, C.bad) end
    end
    g.pop()
  end

  ---------------------------------------------------------------- the race
  local function own() local seen = {}; for _, s in ipairs(seats()) do if seen[s.dev] then return false end seen[s.dev] = true end return true end
  B.canPlay = own
  B.target = 2
  function B.load(t) local a = tonumber((t or ""):match("^(%d)")); if a and TARGETS[a] then B.target = a end end
  function B.goal() return K.party.on and 60 or TARGETS[B.target] end
  function B.enter()
    B.phase, B.t, B.round, B.used = "setup", 0, 0, {}
    for i, s in ipairs(seats()) do
      s.base = s.base or (s.prof and s.prof.brain) or (s.cpu and K.cpu.level + (K.cpu.level == 1 and 0 or 0)) or 2
      s.ready, s.pts, s.shown, s.puz = s.cpu or false, 0, 0, nil
      fresh(s)
    end
  end
  local function spin()
    B.round = B.round + 1
    if #B.used >= #Z.list then B.used = {} end
    local kinds = {}; for _, i in ipairs(B.used) do kinds[Z.list[i].kind] = (kinds[Z.list[i].kind] or 0) + 1 end
    local best, few = {}, 99                               -- a game not played yet, from the kind played least
    for i, q in ipairs(Z.list) do
      local was = false; for _, u in ipairs(B.used) do if u == i then was = true end end
      if not was then local n = kinds[q.kind] or 0; if n < few then best, few = { i }, n elseif n == few then best[#best + 1] = i end end
    end
    B.game = best[R(#best)]; B.used[#B.used + 1] = B.game
    B.phase, B.t, B.left, B.ticked = "spin", 0, SECS, 0
    for _, s in ipairs(seats()) do s.puz, s.res, s.streak, s.gain = nil, nil, 0, 0 end
    S.play("whoosh")
  end
  local SPIN, SHOW = 1.7, 3.6
  local function win(i) K.go(K.results, { i }, B, nil, nil, "First to " .. B.goal() .. " points") end
  local function play() B.phase, B.t = "play", 0; S.play("go"); for _, s in ipairs(seats()) do deal(s, B.game, level(s)) end end
  function B.update(dt)
    B.t = B.t + dt
    for _, s in ipairs(seats()) do s.shown = s.shown + (s.pts - s.shown) * math.min(1, dt * 7) end
    if B.phase == "setup" then
      local all = B.t > 0.3; for _, s in ipairs(seats()) do if not s.ready then all = false end end
      if all then if not K.party.on then require("store").write("brain_race.txt", tostring(B.target)) end; F.save(); spin() end
    elseif B.phase == "spin" then
      local n = math.floor(B.t / 0.09); if B.t < SPIN and n ~= B.ticked then B.ticked = n; if n % 2 == 0 then S.play("move") end end
      if B.t >= SPIN and not B.landed then B.landed = true; S.play("stamp"); S.talk(3, 0.15, "bz" .. B.game) end
      if B.t > SHOW + K.beat(0.6) then B.landed = nil; play() end
    elseif B.phase == "play" then
      local before = math.ceil(B.left); B.left = B.left - dt
      if B.left < 3 and math.ceil(B.left) ~= before and B.left > 0 then S.play("tick") end
      for _, s in ipairs(seats()) do step(s, dt, function() deal(s, B.game, level(s)) end) end
      if B.left <= 0 then B.phase, B.t = "end", 0; S.play("sting") end
    elseif B.phase == "end" and B.t > 3.4 then spin()
    elseif B.phase == "won" and B.t > 1.6 then win(B.winner) end
  end
  function B.press(dev, kind, v, p)
    if B.phase == "setup" then
      if B.t < 0.2 then return end
      for i, s in ipairs(seats()) do if s.dev == dev and not s.cpu or dev == "touch" and not s.ready and not s.cpu then
        if s.ready then if kind == "face" and v == "bottom" then s.ready = false; S.play("move") end return end
        if kind == "nav" and (v == "left" or v == "right") then s.base = (s.base - 1 + (v == "left" and -1 or 1)) % #LEVELS + 1; if s.prof then s.prof.brain = s.base end S.play("move")
        elseif K.party.on and v ~= "right" then return
        elseif kind == "nav" or kind == "face" and v == "top" then B.target = B.target % #TARGETS + 1; S.play("move")
        elseif v == "right" then s.ready = true; K.buzz(i)
        elseif v == "bottom" then S.play("move"); K.go(K.modes) end
        return
      end end
      return
    end
    if B.phase == "end" and kind == "face" and v == "right" and B.t > 1.2 then S.play("move"); return spin() end
    if B.phase ~= "play" then return end
    local a = answer(kind, v, p)
    if not a then return end
    for i, s in ipairs(seats()) do if s.dev == dev then
      answered(s, i, a, function(ok)
        if not ok then return end
        local gain = 2 + math.min(2, math.floor((s.streak - 1) / 3))      -- keep a run going and each one's worth more
        s.gain, s.pts, s.popT = s.gain + gain, s.pts + gain, K.time()
        s.pop = gain
        local x, y, z = K.wheel.where(i)
        if x then FX.burst(x, y - 30 * z, A.pc[i], { n = 5, speed = 170, life = 0.45, size = 5, shape = "star", grav = 250 }) end
        if s.pts >= B.goal() then
          B.phase, B.t, B.winner = "won", 0, i; S.play("stamp"); FX.shake(6); FX.flash(A.pc[i], 0.3)
          if x then FX.burst(x, y - 30, A.pc[i], { n = 40, speed = 420, life = 1.1, size = 9, colors = { A.pc[i], C.sun, C.snow } }) end
        end
      end)
      return
    end end
  end
  -- Where each panel goes: side by side for up to four, then two rows.
  local function place(i, n)
    local cols = n <= 4 and n or math.ceil(n / 2)
    local rows = n <= 4 and 1 or 2
    local w, h = 1240 / cols, 640 / rows
    local r = math.floor((i - 1) / cols)
    local inrow = r == 0 and cols or n - cols
    return 640 + ((i - 1) % cols - inrow / 2) * w + 5, 66 + r * h, w - 10, h - 10
  end
  local function card(game, x, y, w, h, k)                 -- a game's name plate
    local q = Z.list[game]
    K.panel(x, y, w, h, C.ink, 0.97, 18); A.col(KCOL[q.kind]); g.rectangle("fill", x, y, w, 10)
    A.text(Z.KINDS[q.kind], x, y + 26, w, "body", 24, KCOL[q.kind], "center"); A.fit(q.name, x + 20, y + 58, w - 40, 84, "display", 76, C.snow, "center", 30)
    if k then A.fit(q.how, x + 30, y + 150, w - 60, 40, "body", 27, C.mist, "center", 16) end
  end
  function B.draw()
    local list, n, t = seats(), #seats(), K.time()
    A.stage(t, math.min(1, B.round / 7))
    if B.phase == "setup" then
      K.header("Brain Race", nil, true)
      A.text("Everyone gets their own puzzles. Pick a level that's fair for you: points are the same on all of them.", 54, 104, 1180, "body", 24, C.mist)
      local w = math.min(290, 1240 / n)
      for i, s in ipairs(list) do
        local x = 640 + (i - (n + 1) / 2) * w
        K.panel(x - w / 2 + 5, 160, w - 10, 390, C.deep, 0.96, 16); A.col(A.pc[i]); g.rectangle("fill", x - w / 2 + 5, 160, w - 10, 6)
        A.climber(i, x, 350, math.min(2.2, w / 66), s.ready and "cheer" or nil, t + i)
        A.fit(A.names[i], x - w / 2 + 12, 366, w - 24, 40, "display", 34, A.pc[i], "center", 14)
        A.fit(LEVELS[s.base][1], x - w / 2 + 34, 410, w - 68, 44, "display", 36, C.sun, "center", 14)
        A.fit(LEVELS[s.base][2], x - w / 2 + 12, 454, w - 24, 26, "body", 18, C.mist, "center", 10)
        if not s.ready then A.col(C.sun); g.polygon("fill", x - w / 2 + 14, 433, x - w / 2 + 28, 423, x - w / 2 + 28, 443); g.polygon("fill", x + w / 2 - 14, 433, x + w / 2 - 28, 423, x + w / 2 - 28, 443) end
        A.fit(s.ready and "Ready!" or "Ready?", x - w / 2 + 12, 494, w - 24, 44, "display", 30, s.ready and C.good or C.snow, "center", 14)
        K.hit(x - w / 2 + 5, 160, w - 10, 390, function() if s.cpu then return end if s.ready then s.ready = false else s.base = s.base % #LEVELS + 1 end S.play("move") end)
        if not s.cpu and not s.ready then K.hit(x - w / 2 + 5, 488, w - 10, 62, function() s.ready = true; K.buzz(i) end) end
      end
      A.text("First to " .. B.goal() .. " points", 0, 566, 1280, "display", 34, C.sun, "center")
      local x = K.hint(400, 628, "right", "Ready")
      if K.party.on then return end                        -- the party sets the target
      K.hint(K.hint(x, 628, "top", "Change target"), 628, "bottom", "Back")
      return
    end
    if B.phase == "spin" then
      local k = B.t
      if k < SPIN then
        local i = math.floor(k / 0.09 * (1.25 - k * 0.3)) % #Z.list + 1
        card(i, 300, 150, 680, 170)
      else card(B.game, 300 - 10 * math.max(0, 1 - (k - SPIN) * 5), 150, 680, 210, true) end
      A.text("Round " .. B.round, 0, 88, 1280, "display", 38, C.sun, "center")
      local w = math.min(290, 1240 / n)
      for i, s in ipairs(list) do
        local x = 640 + (i - (n + 1) / 2) * w
        A.climber(i, x, 560, math.min(1.9, w / 72), nil, t + i); A.fit(A.names[i], x - w / 2 + 6, 574, w - 12, 34, "display", 28, A.pc[i], "center", 12); A.text(tostring(s.pts), x - w / 2, 606, w, "display", 34, C.snow, "center")
      end
      return
    end
    local left = math.max(0, B.left)
    A.col(C.ink, 0.9); g.rectangle("fill", 20, 14, 1240, 42, 6)
    A.fit(Z.list[B.game].name, K.touch.on and 78 or 36, 14, K.touch.on and 290 or 330, 42, "display", 30, KCOL[Z.list[B.game].kind], "left", 16)
    A.text("First to " .. B.goal(), 960, 20, 280, "body", 22, C.sun, "right")
    A.col(C.slate); g.rectangle("fill", 390, 29, 500, 12, 5); A.col(left < 5 and C.hot or C.aurora); g.rectangle("fill", 390, 29, 500 * left / SECS, 12, 5)
    A.text(tostring(math.ceil(left)), 896, 12, 60, "display", 32, left < 5 and C.hot or C.snow, "center")
    local top = 0; for _, s in ipairs(list) do top = math.max(top, s.pts) end
    for i, s in ipairs(list) do
      local x, y, w, h = place(i, n)
      local col = A.pc[i]
      local won = B.phase == "won" and B.winner == i
      K.panel(x, y, w, h, won and C.deep or C.ink, 0.9, 14)
      A.col(col); g.rectangle("fill", x, y, w, 5)
      local small = n > 4
      local hh = small and 62 or 92
      A.climber(i, x + (small and 34 or 52), y + hh - 4, small and 0.8 or 1.25, won and "happy" or s.res and (s.res.ok and "happy" or "sad") or nil, t + i)
      local nx = x + (small and 66 or 100)
      A.fit(A.names[i], nx, y + 8, w - (nx - x) - 84, small and 26 or 36, "display", small and 24 or 32, col, "left", 11)
      A.text(tostring(math.floor(s.shown + 0.5)), x + w - 92, y + (small and 6 or 10), 80, "display", small and 30 or 40, C.snow, "right")
      A.col(C.slate); g.rectangle("fill", nx, y + (small and 42 or 58), w - (nx - x) - 14, 9, 4); A.col(col); g.rectangle("fill", nx, y + (small and 42 or 58), (w - (nx - x) - 14) * math.min(1, s.shown / B.goal()), 9, 4)
      if not small then for q = 1, 6 do A.col(q <= math.min(6, s.streak) and C.sun or C.slate, q <= math.min(6, s.streak) and 1 or 0.6); g.circle("fill", nx + 6 + (q - 1) * 17, y + 80, 5) end end
      if B.phase == "end" then
        A.text("+" .. s.gain, x, y + h * 0.42, w, "display", small and 50 or 76, col, "center"); if s.pts == top then A.text("In the lead", x, y + h * 0.42 + (small and 54 or 84), w, "body", small and 20 or 26, C.sun, "center") end
      else draw(s, x + 8, y + hh + 2, w - 16, h - hh - 8, col) end
      if s.popT and t - s.popT < 0.7 then local k = (t - s.popT) / 0.7; A.text("+" .. s.pop, x + w - 96, y + (small and 26 or 44) - k * 14, 84, "display", small and 24 or 32, C.good, "right", 1 - k) end
      K.hit(x, y, w, h, function(mx, my)                   -- a tap picks the nearest answer
        if not s.puz or s.cpu or B.phase ~= "play" then return false end
        local tl, tall, z = shapeOf(w - 16, h - hh - 8); local ox, oy = x + 8 + ((w - 16) - 300 * z) / 2, y + hh + 2 + ((h - hh - 8) - tall * z) / 2
        local best, bd; for k = 1, 4 do local q = { spot(s.puz, k, tl) }; local d = (ox + q[1] * z - mx) ^ 2 + (oy + q[2] * z - my) ^ 2; if not bd or d < bd then best, bd = k, d end end
        if bd < (78 * z) ^ 2 then B.press(s.dev, "face", K.POSN[best]) else return false end
      end)
    end
    if B.phase == "end" and B.t > 1.2 then A.col(C.ink, 0.92); g.rectangle("fill", 560, 662, 170, 46); K.hint(572, 665, "right", "Next") end
  end

  ---------------------------------------------------------------- the test
  local GRADES = { { 2600, "S" }, { 2100, "A+" }, { 1700, "A" }, { 1300, "B" }, { 900, "C" }, { 500, "D" }, { 0, "E" } }
  local WORDS = { S = "Off the charts", ["A+"] = "Brilliant", A = "Sharp as a tack", B = "Nicely done", C = "Warming up", D = "Bit sleepy today", E = "Have a coffee, then try again" }
  local bests = {}
  function T.load(t) bests = {}; for l in ((t or "") .. "\n"):gmatch("(.-)\n") do local n, v = l:match("^(.*)\t(%d+)$"); if n then bests[n] = tonumber(v) end end end
  local function key() local p = seats()[T.who].prof; return p and p.name or "*" end
  local function save() local o = {}; for n, v in pairs(bests) do o[#o + 1] = n .. "\t" .. v end require("store").write("brain_test.txt", table.concat(o, "\n")) end
  local function begin(i)
    T.who, T.n, T.total, T.kinds = i, 0, 0, {}
    fresh(seats()[i]); T.next()
  end
  function T.enter()
    T.list = {}; for i, s in ipairs(seats()) do if not s.cpu then T.list[#T.list + 1] = i end end
    if #T.list < 2 then return begin(T.list[1] or 1) end
    T.phase, T.t, T.at, T.n = "who", 0, 1, 0
    for k, i in ipairs(T.list) do if i == T.who then T.at = k end end
  end
  function T.next()
    T.n = T.n + 1
    local o = {}; for i, q in ipairs(Z.list) do if q.kind == T.n then o[#o + 1] = i end end
    T.game = o[R(#o)]; T.phase, T.t, T.left, T.level, T.run, T.kinds[T.n] = "intro", 0, SECS, 1, 0, 0
    local s = seats()[T.who]; s.puz, s.res, s.streak = nil, nil, 0
    S.play("whoosh"); S.talk(3, 0.4, "bz" .. T.game)
  end
  function T.update(dt)
    T.t = T.t + dt
    if T.phase == "intro" and T.t > 1.6 + K.beat(1.2) then T.phase, T.t = "play", 0; S.play("go"); deal(seats()[T.who], T.game, T.level)
    elseif T.phase == "play" then
      local s = seats()[T.who]
      local before = math.ceil(T.left); T.left = T.left - dt
      if T.left < 3 and math.ceil(T.left) ~= before and T.left > 0 then S.play("tick") end
      step(s, dt, function() deal(s, T.game, T.level) end)
      if T.left <= 0 then
        if T.n < #Z.KINDS then T.next()
        else
          T.phase, T.t = "done", 0
          T.old = bests[key()]; T.record = T.total > (T.old or 0)
          if T.record then bests[key()] = T.total; save() end
          S.hush(); S.play("win"); S.talk(4, 1.4, T.record and T.old and "record" or "played")
        end
      end
    elseif T.phase == "done" then A.cheer = 1 end
  end
  function T.press(dev, kind, v, p)
    if T.phase == "who" then
      if kind == "nav" then T.at = (T.at - 1 + ((v == "right" or v == "down") and 1 or -1)) % #T.list + 1; S.play("move")
      elseif v == "right" and T.t > 0.15 then S.play("ok"); begin(T.list[T.at]) elseif v == "bottom" then S.play("move"); K.go(K.modes) end
      return
    end
    if T.phase == "done" then
      if kind == "face" and T.t > 1 then if v == "right" then S.play("ok"); K.go(T) elseif v == "bottom" then S.play("move"); K.go(K.modes) end end
      return
    end
    local s = seats()[T.who]
    if dev ~= "touch" and dev ~= s.dev or T.phase ~= "play" then return end
    local a = answer(kind, v, p)
    if not a then return end
    answered(s, T.who, a, function(ok)
      if ok then
        local gain = 12 + T.level * 8
        T.total, T.kinds[T.n] = T.total + gain, T.kinds[T.n] + gain
        T.run = T.run + 1; if T.run >= 2 then T.run = 0; T.level = math.min(6, T.level + 1) end
        s.pop, s.popT = gain, K.time()
      else T.run = 0; T.level = math.max(1, T.level - 1) end
    end)
  end
  local function grade(v) for _, q in ipairs(GRADES) do if v >= q[1] then return q[2] end end end
  T.grade = grade
  function T.best(name) return bests[name] end
  function T.draw()
    local t = K.time()
    if T.phase == "who" then
      return K.drawWho(T.list, T.at, "Who's taking the test?", "Brain Test is for one player. " .. K.touch.say("Left and right to choose.", "Tap whoever's playing."), (function() local i = T.list[T.at]; local p = seats()[i].prof; local b = bests[p and p.name or "*"]; return b and "Best so far: " .. b .. ", grade " .. grade(b) or "No test taken yet" end)(),
        function(k) T.at = k; S.play("ok"); begin(T.list[k]) end)
    end
    A.stage(t, 0.15 + T.n * 0.12)
    local col = A.pc[T.who]
    if T.phase == "done" then
      local k = ease(T.t / 1.2)
      A.text("Brain Test", 0, 24, 1280, "display", 60, C.snow, "center")
      K.panel(90, 110, 480, 480, C.ink, 0.95, 20)
      A.climber(T.who, 215, 560, 2.7, "happy", t)
      local gr = grade(T.total)
      local z = T.t < 1.2 and 0 or 1 + 0.5 * math.max(0, 1 - (T.t - 1.2) * 4)
      if z > 0 then g.push(); g.translate(430, 350); g.scale(z); g.rotate(-0.08); A.text(gr, -150, -100, 300, "display", 170, C.sun, "center"); g.pop() end
      A.text(tostring(math.floor(T.total * k + 0.5)), 90, 122, 480, "display", 92, col, "center"); A.fit(WORDS[gr], 110, 226, 440, 40, "body", 27, C.snow, "center", 16)
      K.panel(600, 110, 590, 480, C.ink, 0.95, 20)
      local best, worst = 1, 1; for i = 1, 5 do if T.kinds[i] > T.kinds[best] then best = i end if T.kinds[i] < T.kinds[worst] then worst = i end end
      for i = 1, 5 do
        local y = 134 + (i - 1) * 78
        A.text(Z.KINDS[i], 630, y, 300, "display", 28, KCOL[i]); A.text(tostring(T.kinds[i]), 1000, y, 160, "display", 28, C.snow, "right")
        A.col(C.slate); g.rectangle("fill", 630, y + 38, 530, 18, 6); A.col(KCOL[i]); g.rectangle("fill", 630, y + 38, 530 * math.min(1, T.kinds[i] / 560) * k, 18, 6)
      end
      A.fit("Strongest: " .. Z.KINDS[best]:lower() .. ".   Work on: " .. Z.KINDS[worst]:lower() .. ".", 630, 530, 530, 40, "body", 23, C.mist, "center", 14)
      A.text(T.record and (T.old and "New best! It was " .. T.old or "Your first score. Now beat it.") or "Your best is " .. T.old .. ", grade " .. grade(T.old), 0, 600, 1280, "body", 26, C.sun, "center")
      if T.record then A.confetti(T.t) end
      if T.t > 1 then K.hint(K.hint(462, 651, "right", "Try again"), 651, "bottom", "Main menu") end
      return
    end
    if T.phase == "intro" then
      A.text("Game " .. T.n .. " of 5", 0, 88, 1280, "display", 38, C.sun, "center"); card(T.game, 300, 150, 680, 210, true); A.climber(T.who, 640, 600, 2.4, nil, t); return
    end
    local s = seats()[T.who]
    local left = math.max(0, T.left)
    K.panel(330, 66, 620, 630, C.ink, 0.93, 18); A.col(KCOL[T.n]); g.rectangle("fill", 330, 66, 620, 6)
    A.col(C.ink, 0.9); g.rectangle("fill", 330, 14, 620, 42, 6)
    A.fit(Z.list[T.game].name, 346, 14, 210, 42, "display", 28, KCOL[T.n], "left", 14)
    A.col(C.slate); g.rectangle("fill", 570, 29, 310, 12, 5); A.col(left < 5 and C.hot or C.aurora); g.rectangle("fill", 570, 29, 310 * left / SECS, 12, 5); A.text(tostring(math.ceil(left)), 884, 12, 60, "display", 32, left < 5 and C.hot or C.snow, "center")
    draw(s, 340, 80, 600, 606, col)
    A.climber(T.who, 175, 560, 2.5, s.res and (s.res.ok and "happy" or "sad") or nil, t); A.fit(A.names[T.who], 50, 576, 250, 50, "display", 40, col, "center", 16)
    A.text("Score", 990, 200, 240, "body", 24, C.mist, "center"); A.text(tostring(T.total), 990, 226, 240, "display", 76, C.snow, "center")
    if s.popT and t - s.popT < 0.7 then A.text("+" .. s.pop, 990, 320 - (t - s.popT) * 30, 240, "display", 36, C.good, "center", 1 - (t - s.popT) / 0.7) end
    A.text("Level", 990, 390, 240, "body", 24, C.mist, "center"); for q = 1, 6 do A.col(q <= T.level and C.sun or C.slate); g.rectangle("fill", 1012 + (q - 1) * 34, 428, 26, 26, 4) end
    if bests[key()] then A.text("Best: " .. bests[key()], 990, 490, 240, "body", 24, C.sun, "center") end
    for k = 1, 4 do                                        -- tap an answer
      local q = s.puz and (s.puz.big and Z.BIG[k] or { Z.SPOT[k][1], 200 + Z.SPOT[k][2] })
      if q then local z = 606 / 350; local ox = 340 + (600 - 300 * z) / 2; K.hit(ox + q[1] * z - 80, 80 + q[2] * z - 40, 160, 80, function() T.press("touch", "face", K.POSN[k]) end) end
    end
  end
end
