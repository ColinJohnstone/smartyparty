-- The final round: The Square Race. One race for each category. Every question has two
-- answers, and the first to five right takes that category's square.
return function(sh, K)
  local A, S, C, g = K.A, K.S, K.C, K.g
  local R = { title = "The Square Race" }
  local SECS, LONGEST, BONUS = 7, 15, 300
  function R.prepare()
    R.all = sh.together()
    R.goal = not R.all and #sh.sides > 2 and 3 or 5         -- shorter when three or more share controllers
  end
  function R.start()
    R.cats = {}
    for i = 1, #sh.cats do R.cats[i] = i end
    K.shuffle(R.cats)
    R.k = 0; R.nextRace()
  end
  function R.nextRace()
    R.k = R.k + 1
    R.c = R.cats[R.k]
    if not R.c then return sh.finishRound() end
    R.cat, R.n, R.winner = sh.cats[R.c], 0, nil
    for _, sd in ipairs(sh.sides) do sd.hits, sd.pace = 0, 0 end
    R.order, R.turn = sh.lowFirst(), 0
    R.phase, R.t = "ready", 0
    S.play("sting"); S.talk(3, 0.5, R.k == #R.cats and "lastrace" or "c_" .. R.cat, R.k == #R.cats and "c_" .. R.cat or nil)
  end
  function R.ask()
    if not R.all then
      R.turn = R.turn % #R.order + 1
      R.sd = R.order[R.turn]
      if R.turn == 1 then R.n = R.n + 1 end
    else R.n = R.n + 1 end
    local q = K.P.duel(sh.src[R.cat])
    local flip = love.math.random(2)
    R.q = { q = q.q, real = q.cat, correct = flip, opts = flip == 1 and { q.right, q.wrong } or { q.wrong, q.right } }
    R.phase, R.t, R.picks, R.at, R.got = "ask", 0, {}, {}, 0
    R.total = SECS * K.relax(); R.left = R.total
    R.wait = K.beat(1.3)                                   -- time to read before the answers show
  end
  local function playing() return R.all and sh.sides or { R.sd } end
  local function reveal()
    R.phase, R.t = "reveal", 0
    local any, bad = false, false
    for _, sd in ipairs(playing()) do
      local ok = R.picks[sd.i] == R.q.correct
      sh.tally(sd, ok, R.q.real, R.at[sd.i])
      if not ok then bad = true end
      if ok then sd.hits = sd.hits + 1; any = true; sh.award(sd, sh.speed(100, R.total - R.at[sd.i], R.total)) end
      sd.pace = sd.pace + (R.at[sd.i] or R.total)
      sd.lastAt = ok and R.at[sd.i] or 99
    end
    S.verdict(any, bad, #playing(), 0.15)
  end
  -- Has somebody won the race? If two get there on the same question, the faster one takes it.
  local function winner()
    local done = R.n >= LONGEST
    if not R.all and R.turn < #R.order then return end      -- let everyone finish the lap
    local o = {}
    for i, sd in ipairs(sh.sides) do o[i] = sd; if sd.hits >= R.goal then done = true end end
    if not done then return end
    table.sort(o, function(a, b)
      if a.hits ~= b.hits then return a.hits > b.hits end
      if R.all and a.lastAt ~= b.lastAt then return a.lastAt < b.lastAt end
      if a.pace ~= b.pace then return a.pace < b.pace end
      return a.i < b.i
    end)
    return o[1].hits > 0 and o[1] or nil, true
  end
  local function after()
    for _, sd in ipairs(playing()) do sh.rotate(sd) end
    local w, done = winner()
    if not done then return R.ask() end
    R.phase, R.t, R.winner = "won", 0, w
    if not w then return end
    R.had = w.sq[R.c]
    if R.had then sh.award(w, BONUS); S.talk(4, 0.3, K.called(sh.active(w)), "race") else sh.give(w, R.c) end
    S.play("right")
  end
  function R.update(dt)
    if R.phase == "ask" and R.wait > 0 then
      R.wait = R.wait - dt
      if R.wait <= 0 then S.play("go") end
      return
    end
    R.t = R.t + dt
    if R.phase == "ready" then if R.t > 3 then S.play("go"); R.ask() end
    elseif R.phase == "ask" then
      local b = R.left; R.left = b - dt; sh.tick(b, R.left)
      if R.left <= 0 then reveal() end
    elseif R.phase == "reveal" then if R.t > 0.7 + K.beat(1.3) then after() end
    elseif R.t > 3.6 then sh.checkpoint(R.nextRace) end
  end
  function R.press(dev, kind, v)
    if R.phase == "ready" or R.phase == "won" then
      if R.t > 1 and kind == "face" and v == "right" then if R.phase == "ready" then S.play("go"); R.ask() else sh.checkpoint(R.nextRace) end end
      return
    end
    if R.phase ~= "ask" or R.wait > 0 then return end
    local a = v == "left" and 1 or v == "right" and 2
    if not a then return end
    for _, sd in ipairs(playing()) do
      if (sh.dev(sd) == dev or (dev == "touch" and not R.all)) and not R.picks[sd.i] then
        R.picks[sd.i], R.at[sd.i] = a, R.t; R.got = R.got + 1; K.buzz(sh.active(sd))
        if R.got == #playing() then reveal() end
        return
      end
    end
  end
  function R.free(seat)
    if R.phase ~= "ask" or R.wait > 0 then return false end
    for _, sd in ipairs(sh.sides) do
      if sh.active(sd) == seat then return not R.all and sd ~= R.sd or R.picks[sd.i] ~= nil end
    end
    return true
  end
  function R.progress() return ((R.k or 1) - 1) / math.max(1, #sh.cats) end
  function R.draw()
    local cc = K.catColor(R.cat)
    local pips = { of = R.goal }
    for i, sd in ipairs(sh.sides) do pips[i] = math.min(R.goal, sd.hits) end
    if R.phase == "ready" or R.phase == "won" then
      local k = math.min(1, R.t * 4)
      local s = 150 * k
      A.text("Race " .. R.k .. " of " .. #sh.cats, 0, 44, 1280, "body", 30, C.sun, "center")
      A.col(C.ink, 0.6); g.rectangle("fill", 640 - s / 2 - 8, 180 - s / 2 - 8, s + 16, s + 16, 8)
      sh.square(640 - s / 2, 180 - s / 2, s, cc, true)
      local a, b
      if R.phase == "ready" then a, b = R.cat, "First to " .. R.goal .. " right takes this square"
      elseif not R.winner then a, b = "Nobody got it", "On to the next race"
      else
        a = sh.name(R.winner) .. " takes it!"
        b = R.had and "They already have " .. R.cat .. ", so it's " .. BONUS .. " points instead" or R.cat .. " goes in the box"
      end
      A.fit(a, 100, 270, 1080, 100, "display", 80, R.phase == "won" and R.winner and sh.color(R.winner) or C.snow, "center", 30)
      A.fit(b, 140, 374, 1000, 44, "body", 28, C.snow, "center", 16)
      if R.phase == "ready" then
        local need = {}
        for _, sd in ipairs(sh.sides) do if not sd.sq[R.c] then need[#need + 1] = sh.name(sd) end end
        A.fit(#need == #sh.sides and "Everyone needs this one" or #need == 0 and "Everyone has this one, so it's for points" or "Still needed by " .. table.concat(need, ", "), 140, 424, 1000, 40, "body", 23, C.mist, "center", 13)
      end
      A.col(C.ink, 0.85); g.rectangle("fill", 548, 470, 190, 50, 14); K.hint(566, 475, "right", R.phase == "ready" and "Go!" or "Next")
      local mood = {}
      if R.winner then for i, sd in ipairs(sh.sides) do mood[i] = sd == R.winner and "happy" or nil end end
      return sh.podiums { mood = mood }
    end
    sh.header(R.q.q, not R.all and sh.name(R.sd) .. "'s question" or nil, 50, 150)
    A.col(cc); g.rectangle("fill", 110, 34, 280, 34); A.fit(R.cat, 118, 34, 264, 34, "body", 20, C.ink, "center", 11)
    A.col(C.snow); g.rectangle("fill", 398, 34, 130, 34); A.text("Race " .. R.k .. " of " .. #sh.cats, 398, 38, 130, "body", 19, C.ink, "center")
    sh.bar(R.left, R.total, 214, cc)
    for i = 1, 2 do
      local x = i == 1 and 90 or 650
      local c, tc, al = C.snow, C.ink, 1
      local held = R.phase == "ask" and R.wait > 0
      if R.phase == "reveal" then if i == R.q.correct then c = C.good else c, tc, al = C.slate, C.mist, 0.6 end end
      if held then K.panel(x, 246, 540, 246, C.deep, 0.6, 28) else
      K.panel(x, 246, 540, 246, c, al, 28)
      A.col(C.deep); g.circle("fill", x + (i == 1 and 62 or 478), 369, 42)
      if R.phase == "reveal" and i == R.q.correct then A.tick(x + (i == 1 and 62 or 478), 369, 34, C.good) else A.diamond(x + (i == 1 and 62 or 478), 369, 19, i == 1 and "left" or "right") end
      A.fit(R.q.opts[i], x + (i == 1 and 120 or 24), 256, 396, 226, "display", 52, tc, "center", 20)
      K.hit(x, 246, 540, 246, function() R.press("touch", "face", i == 1 and "left" or "right") end)
      end
      if R.phase == "reveal" then
        local n = 0
        for _, sd in ipairs(sh.sides) do if R.picks[sd.i] == i then A.col(C.ink); g.circle("fill", x + 60 + n * 44, 250, 21); A.col(sh.color(sd)); g.circle("fill", x + 60 + n * 44, 250, 17); n = n + 1 end end
      end
    end
    local lock, mood = {}, {}
    for i, sd in ipairs(sh.sides) do
      lock[i] = R.phase == "ask" and R.all and R.picks[i]
      if R.phase == "reveal" and (R.all or sd == R.sd) then mood[i] = R.picks[i] == R.q.correct and "happy" or "sad" end
    end
    sh.podiums { lock = lock, mood = mood, pips = pips, active = not R.all and R.sd.i or nil }
  end
  R.noBar = true
  return R
end
