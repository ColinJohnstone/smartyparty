-- Computer players. They sit in ordinary seats with devices called cpu1, cpu2 and so on, and
-- press buttons through the same code as everyone else, so no round treats them specially.
return function(K)
  local M = { LEVELS = { "Easy", "Medium", "Hard" }, level = 2 }
  local F, A, P, POSN = K.F, K.A, K.P, K.POSN
  local R = love.math.random
  local NAMES = { "Pixel", "Gizmo", "Turbo", "Widget", "Sprocket", "Nova", "Bolt", "Echo" }
  local KNOWS = { { 0.62, 0.42, 0.28 }, { 0.82, 0.62, 0.43 }, { 0.95, 0.82, 0.64 } }   -- chance of being right, by difficulty
  local QUIZ  = { { 4, 11 }, { 2.6, 7.5 }, { 1.6, 5 } }                                -- seconds to answer
  local RACE  = { { 0.60, 1.8, 5 }, { 0.72, 1.3, 3.6 }, { 0.85, 0.9, 2.5 } }           -- The Square Race: right, seconds
  local GRAB  = { { 0.72, 3, 5.5 }, { 0.84, 2.2, 4 }, { 0.93, 1.5, 2.8 } }             -- Find the Seven
  local MISS  = { 0.24, 0.13, 0.055 }                                                  -- how far off a flag lands, as a share of the line

  ----------------------------------------------------------------- seats
  function M.count() local n = 0; for _, s in ipairs(K.seats()) do if s.cpu then n = n + 1 end end return n end
  function M.humans() return #K.seats() - M.count() end
  -- People first, computers after them, and never more than eight altogether.
  function M.tidy(list)
    local o = {}
    for _, s in ipairs(list) do if not s.cpu then o[#o + 1] = s end end
    for _, s in ipairs(list) do if s.cpu and #o < K.MAX then o[#o + 1] = s end end
    return o
  end
  local function newLook(list)
    local used, names = {}, {}
    for i, s in ipairs(list) do local L = s.prof or s.look; used[L and L.a or i] = true; if s.look then names[s.look.name] = true end end
    local L = F.new()
    for _ = 1, 60 do if used[L.a] then L.a = R(#A.animals) end end
    if L.a == A.PERSON then A.person.random(L) end
    L.hat, L.eyes, L.move = R(3) == 1 and ({ 2, 3, 4, 5, 6, 8, 9, 15 })[R(8)] or 1, 1, R(#A.moves)
    for _ = 1, 60 do L.name = NAMES[R(#NAMES)]; if not names[L.name] then break end end
    return L
  end
  function M.set(n)
    local list, id = K.seats(), 0
    n = math.max(0, math.min(K.MAX - M.humans(), n))
    while M.count() > n do table.remove(list) end
    while M.count() < n do
      repeat id = id + 1; local free = true; for _, s in ipairs(list) do if s.dev == "cpu" .. id then free = false end end until free
      list[#list + 1] = { dev = "cpu" .. id, cpu = true, ready = true, look = newLook(list) }
    end
    K.dress()
  end

  ----------------------------------------------------------------- playing
  -- Waits a natural amount of time, once for each key, then acts.
  local function after(s, key, lo, hi, dt, act)
    if s.key ~= key then s.key, s.wait, s.acted = key, lo + R() * (hi - lo), false end
    s.wait = s.wait - dt
    if s.wait <= 0 and not s.acted then s.acted = true; act() end
  end
  local function guess(q) return R() < KNOWS[M.level][q.d or 2] and q.correct or (q.correct - 1 + R(3)) % 4 + 1 end
  local function chirp(i) if R() < 0.06 then K.react(i, R(8)) end end
  -- Now and then a computer reacts to how it did.
  function M.feel(i, ok) if R() < 0.16 then K.FX.after(0.5 + R() * 0.8, function() local s = K.seats()[i]; if s and s.cpu then K.react(i, ok and ({ 6, 8, 2 })[R(3)] or ({ 3, 5, 4 })[R(3)]) end end) end end
  local rounds = {}
  function rounds.quiz(sh, dt)
    local Q = sh.quiz
    if Q.phase ~= "ask" or not Q.q or Q.q.wait > 0 then return end
    for _, sd in ipairs(Q.sides) do
      local i = sh.active(sd)
      local s = K.seats()[i]
      if s.cpu and Q.phase == "ask" and not Q.picks[i] then
        after(s, Q.q, QUIZ[M.level][1], QUIZ[M.level][2], dt, function() sh.cur.press(s.dev, "face", POSN[guess(Q.q)]); chirp(i) end)
      end
    end
  end
  rounds.warmup = rounds.quiz
  function rounds.trail(sh, dt)
    local c = sh.cur
    if c.phase ~= "pick" then return rounds.quiz(sh, dt) end
    local s = K.seats()[sh.active(c.lead)]
    if not s.cpu then return end
    after(s, "pick" .. c.k, 1.6, 3.2, dt, function()
      local want, any = {}, {}
      for i = 1, #sh.cats do if not c.used[i] then any[#any + 1] = i; if not c.lead.sq[i] then want[#want + 1] = i end end end
      if #want == 0 then want = any end
      c.i = want[R(#want)]
      c.press(s.dev, "face", "right")
    end)
  end
  function rounds.pack(sh, dt)
    local c = sh.cur
    if c.phase ~= "play" and c.phase ~= "head" then return end
    for _, sd in ipairs(c.all and sh.sides or { c.sd }) do
      local s = K.seats()[sh.active(sd)]
      if s.cpu and (c.phase == "play" or c.phase == "head" and c.early[sd]) and sd.stun <= 0 and not sd.out then
        local g = GRAB[M.level]
        after(s, "grab" .. c.board .. "/" .. (s.grabs or 0), g[2], g[3], dt, function()
          s.grabs = (s.grabs or 0) + 1
          local good = R() < g[1]
          local pick
          for _ = 1, 60 do local i = R(12); if not c.tiles[i].by and (c.tiles[i].ok or false) == good then pick = i; break end end
          if not pick then for i, t in ipairs(c.tiles) do if not t.by then pick = i end end end
          if pick then sd.cur = pick; c.press(s.dev, "face", "right") end
        end)
      end
    end
  end
  function rounds.nearest(sh, dt)
    local c = sh.cur
    if c.phase ~= "place" or c.wait > 0 then return end
    for _, sd in ipairs(sh.sides) do
      local s = K.seats()[sh.active(sd)]
      if s.cpu and c.phase == "place" and not sd.set and (c.all or c.order[c.turn] == sd) then
        if s.aimFor ~= c.q then
          local off = (R() + R() + R() - 1.5) / 1.5 * MISS[M.level] * 2
          s.aimFor, s.aim = c.q, math.max(0, math.min(c.max, (c.q.a - c.q.lo) / c.step + off * c.max))
        end
        sd.k = sd.k + (s.aim - sd.k) * math.min(1, dt * 1.6)
        after(s, c.q, 2.6, 6, dt, function() sd.k = s.aim; c.press(s.dev, "face", "right") end)
        if s.acted and not sd.set then s.aim = math.max(0, math.min(c.max, s.aim + (R(2) * 2 - 3) * c.max * 0.03)); s.acted, s.wait = false, 0.4 end      -- that spot was taken
      end
    end
  end
  function rounds.dash(sh, dt)
    local c = sh.cur
    if c.phase ~= "ask" or c.wait > 0 then return end
    for _, sd in ipairs(c.all and sh.sides or { c.sd }) do
      local s = K.seats()[sh.active(sd)]
      if s.cpu and c.phase == "ask" and not c.picks[sd.i] then
        local r = RACE[M.level]
        after(s, c.q, r[2], r[3], dt, function() c.press(s.dev, "face", (R() < r[1]) == (c.q.correct == 1) and "left" or "right") end)
      end
    end
  end
  M.guess = guess
  function M.update(state, dt)
    if M.count() == 0 then return end
    local sh, list = K.show, K.seats()
    if state == sh.live then return rounds[sh.order[sh.n]](sh, dt) end
    if state == K.climb then
      local c = K.climb
      local s = list[c.turn]
      if c.phase == "ask" and c.q.wait <= 0 and not c.lock then      -- they guess along on other people's goes too
        for i, o in ipairs(list) do
          if o.cpu and i ~= c.turn and not c.guess[i] then after(o, c.q, QUIZ[M.level][1], QUIZ[M.level][2], dt, function() if c.phase == "ask" then c.press(o.dev, "face", POSN[guess(c.q)]) end end) end
        end
      end
      if not s.cpu then return end
      if c.phase == "choose" then after(s, "c" .. c.round, 1.4, 2.6, dt, function() c.i = math.max(1, math.min(3, M.level + R(3) - 2)); c.press(s.dev, "face", "right") end)
      elseif c.phase == "ask" and c.q.wait <= 0 then after(s, c.q, QUIZ[M.level][1], QUIZ[M.level][2], dt, function() c.press(s.dev, "face", POSN[guess(c.q)]) end)
      elseif c.phase == "reveal" then after(s, "r" .. c.round, 2.6, 2.6, dt, function() c.press(s.dev, "face", "right") end) end
    elseif state == K.potato then
      local b = K.potato
      if b.phase ~= "ask" then return end
      local s = list[b.at]
      if s.cpu then after(s, b.q, QUIZ[M.level][1] * 0.5, QUIZ[M.level][2] * 0.6, dt, function() b.press(s.dev, "face", POSN[guess(b.q)]) end) end
    elseif state == K.wager then
      local w = K.wager
      if w.phase ~= "bet" and (w.phase ~= "ask" or w.q.wait > 0) then return end
      for i, s in ipairs(list) do
        if s.cpu and (not w.who or w.who == i) then
          if w.phase == "bet" and not s.bet then
            after(s, "w" .. w.n, 1.4, 4, dt, function()    -- braver on the easy ones, and on the last
              local r = R() + (w.q.d == 1 and 0.15 or w.q.d == 3 and -0.15 or 0) + (w.last and 0.15 or 0)
              w.press(s.dev, "face", POSN[r > 1.02 and 1 or r > 0.62 and 2 or r > 0.25 and 3 or 4])
            end)
          elseif w.phase == "ask" and not w.pick[i] then
            after(s, w.q, QUIZ[M.level][1] * 0.85, QUIZ[M.level][2] * 0.85, dt, function() w.press(s.dev, "face", POSN[guess(w.q)]); chirp(i) end)
          end
        end
      end
    elseif state == K.buzzer then
      local b = K.buzzer
      if b.phase == "read" then                            -- make up their minds once, then buzz when it comes to them
        for i, s in ipairs(list) do
          if s.cpu and b.phase == "read" and not b.out[i] then
            if s.plan ~= b.q then
              s.plan, s.sure = b.q, R() < KNOWS[M.level][b.q.d or 2]
              local long = #b.ends * b.per()
              s.at = s.sure and long * ({ 1.0, 0.75, 0.5 })[M.level] + R() * long * 0.45 + 0.4 or R() < 0.22 and long + 0.5 + R() * 4 or nil
              s.since = 0
            end
            s.since = s.since + dt
            if s.at and s.since >= s.at then b.press(s.dev, "face", POSN[R(4)]) end
          end
        end
      elseif b.phase == "buzz" and list[b.by].cpu then
        local s = list[b.by]
        after(s, b.q, 0.9, 1.9, dt, function()
          local a = b.q.correct
          if not s.sure and R() > 0.35 then for _ = 1, 20 do local w = R(4); if w ~= a and not b.struck[w] then a = w; break end end end
          b.press(s.dev, "face", POSN[a])
        end)
      end
    elseif state == K.timeline then
      local c = K.timeline
      if c.phase ~= "ask" or c.t < 0.3 then return end
      for i, s in ipairs(list) do
        if s.cpu and c.phase == "ask" and (not c.who or c.who == i) and not c.at[i] then
          local k = #c.pick[i] + 1
          if s.plan ~= c.tile then                         -- the right order, with a swap or two if they're unsure
            s.plan, s.order = c.tile, {}
            for b = 1, 4 do s.order[c.tile[b]] = b end
            for _ = 1, 2 do if R() > ({ 0.45, 0.65, 0.85 })[M.level] then local j = R(3); s.order[j], s.order[j + 1] = s.order[j + 1], s.order[j] end end
          end
          after(s, "tl" .. c.n .. "/" .. k, QUIZ[M.level][1] * 0.45, QUIZ[M.level][2] * 0.5, dt, function() c.press(s.dev, "face", POSN[s.order[k]]) end)
        end
      end
    elseif state == K.higher then
      local c = K.higher
      if c.phase ~= "ask" or c.t < 0.2 then return end
      for i, s in ipairs(list) do
        if s.cpu and c.phase == "ask" and (not c.who or c.who == i) and not c.pick[i] then
          after(s, "hl" .. c.n, 1.2, ({ 6, 4.5, 3 })[M.level], dt, function()
            c.press(s.dev, "face", (R() < ({ 0.62, 0.75, 0.88 })[M.level]) == c.up and "top" or "bottom"); chirp(i)
          end)
        end
      end
    elseif state == K.boss then
      local b = K.boss
      if b.phase ~= "ask" or b.q.wait > 0 then return end
      for i, s in ipairs(list) do
        if s.cpu and b.phase == "ask" and (not b.who or b.who == i) and not b.picks[i] then after(s, b.q, QUIZ[M.level][1] * 0.85, QUIZ[M.level][2] * 0.85, dt, function() b.press(s.dev, "face", POSN[guess(b.q)]); chirp(i) end) end
      end
    elseif state == K.picture or state == K.onecat then
      local c = state
      if c.phase ~= "ask" or c.q.wait > 0 then return end
      for i, s in ipairs(list) do
        if s.cpu and c.phase == "ask" and (not c.who or c.who == i) and not c.pick[i] then
          after(s, c.q, QUIZ[M.level][1] * 0.85, QUIZ[M.level][2] * 0.85, dt, function() c.press(s.dev, "face", POSN[guess(c.q)]); chirp(i) end)
        end
      end
    elseif state == K.brain then
      local b = K.brain
      if b.phase ~= "play" then return end
      for _, s in ipairs(list) do
        if s.cpu and s.puz and not s.res and s.pt > (s.puz.hold or 0) + 0.15 then
          local q = ({ { 2.4, 5, 0.72 }, { 1.6, 3.6, 0.84 }, { 0.9, 2.3, 0.93 } })[M.level]
          after(s, s.puz, q[1], q[2], dt, function()
            local a = s.puz.correct
            if R() > q[3] then for _ = 1, 20 do local w = R(4); if s.puz.opts[w] and w ~= a then a = w; break end end end
            b.press(s.dev, "face", POSN[a])
          end)
        end
      end
    elseif state == K.avalanche then
      local a = K.avalanche
      if a.phase ~= "ask" or a.q.wait > 0 then return end
      for i, s in ipairs(list) do
        if s.cpu and a.phase == "ask" and not s.out and not a.pick[i] then
          after(s, a.q, QUIZ[M.level][1] * 0.8, QUIZ[M.level][2] * 0.8, dt, function() a.press(s.dev, "face", POSN[guess(a.q)]); chirp(i) end)
        end
      end
    end
  end
  return M
end
