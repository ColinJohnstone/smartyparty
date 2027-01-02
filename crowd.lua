-- Phone Party: a quiz for a room full of people, each answering on their own phone. The question
-- is on the TV, the four answers are on every phone. Right answers score up to 1,000, quicker is
-- better, and a run of them adds a bonus. Anyone with a controller can play too.
return function(K)
  local A, I, S, P, C, g, FX = K.A, K.I, K.S, K.P, K.C, K.g, K.FX
  local N, R = K.phones, K.crowd
  local SECS, LENGTHS, SHOWN = 20, { 10, 15, 20 }, 7
  local COL = { A.hex "A995FF", A.hex "2FD8B4", A.hex "FF9340", A.hex "FF7EB6" }      -- the same four as on the phones
  local LETTER, POSN = { "A", "B", "C", "D" }, K.POSN
  local TAIL = { "st", "nd", "rd" }
  R.len, R.pads, R.row, R.ps, R.phase, R.t, R.n, R.LENGTH, R.emo = 1, false, 4, {}, "setup", 0, 0, 10, {}
  local function nth(n) return n .. ((n % 100 < 11 or n % 100 > 13) and TAIL[n % 10] or "th") end
  local function total() return SECS * K.relax() end
  local function ease(k) k = math.max(0, math.min(1, k)); return 1 - (1 - k) ^ 3 end
  local function commas(n) return (tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) end

  function R.load(t)
    local l, p, c = (t or ""):match("^(%d)\n(%d)\n(.*)$")
    if l then R.len, R.pads, R.cat = math.max(1, math.min(#LENGTHS, tonumber(l))), p == "1", c ~= "" and c or nil end
  end
  local function save() require("store").write("phone_party.txt", R.len .. "\n" .. (R.pads and 1 or 0) .. "\n" .. (R.cat or "")) end

  ------------------------------------------------------------- who's in
  local function seated()                                  -- people holding a controller
    local o = {}
    for i, s in ipairs(K.seats()) do if not s.cpu and not s.dev:match("^phone") then o[#o + 1] = i end end
    return o
  end
  local function fresh(t) t.pts, t.right, t.streak, t.best, t.gain, t.ok, t.fast, t.rank = 0, 0, 0, 0, 0, nil, nil, 1; return t end
  -- Adds anyone new, and lets go of anyone who's left. People can join at any time.
  local function gather()
    local at = {}
    for _, q in ipairs(R.ps) do at[q.phone or q.seat] = q end
    for _, p in ipairs(N.list) do if not at[p] then R.ps[#R.ps + 1] = fresh { phone = p, name = p.name, L = p.L, rank = #R.ps + 1, joined = K.time() }; at[p] = R.ps[#R.ps] end end
    local live = {}
    for _, p in ipairs(N.list) do live[p] = true end
    if R.pads then for _, i in ipairs(seated()) do
      live[i] = true
      if not at[i] then
        local L = {}
        for k, v in pairs(A.looks[i] or A.defaults[i]) do L[k] = v end
        L.col = A.pc[i]
        R.ps[#R.ps + 1] = fresh { seat = i, name = A.names[i], L = L, joined = K.time() }
      end
    end end
    for i = #R.ps, 1, -1 do
      local q = R.ps[i]
      if not live[q.phone or q.seat] then table.remove(R.ps, i) elseif q.phone then q.name, q.L = q.phone.name, q.phone.L end
    end
  end
  local function here(q) return q.seat ~= nil or q.phone.conn ~= nil end
  local function active() local n = 0; for _, q in ipairs(R.ps) do if here(q) then n = n + 1 end end return n end
  local function inNow() local n = 0; for _, q in ipairs(R.ps) do if here(q) and q.pick then n = n + 1 end end return n end
  local function ofPhone(p) for _, q in ipairs(R.ps) do if q.phone == p then return q end end end
  local function rank()
    local o = {}
    for i, q in ipairs(R.ps) do o[i] = q; q.was = q.place or i end
    table.sort(o, function(a, b) if a.pts ~= b.pts then return a.pts > b.pts end if a.was ~= b.was then return a.was < b.was end return (a.phone and a.phone.id or -9 + a.seat) < (b.phone and b.phone.id or -9 + b.seat) end)
    for i, q in ipairs(o) do q.place = i; q.rank = i > 1 and o[i - 1].pts == q.pts and o[i - 1].rank or i end
    R.order = o
  end
  function R.keepPhones() return R.phase ~= "setup" end    -- nobody loses their score for losing signal

  ------------------------------------------------------------- the running of it
  function R.enter()
    R.phase, R.t, R.ps, R.emo, R.drop = "setup", 0, {}, {}, nil
    R.row = 4
    R.cats = { false }
    for _, c in ipairs(K.onecat.playable()) do R.cats[#R.cats + 1] = c[1] end
    local ok = false
    for _, c in ipairs(R.cats) do if c == R.cat then ok = true end end
    if not ok then R.cat = nil end
    N.start(); gather()
    S.talk(3, 0.4, "phones")
  end
  local function double() return R.n == R.LENGTH end
  function R.heat01() return R.phase == "setup" and 0 or R.n / math.max(1, R.LENGTH) * 0.95 end
  local function begin()
    gather()
    if #R.ps == 0 then S.play("no"); R.msg = K.time(); return end
    S.play("ok"); save()
    R.LENGTH, R.n, R.used, R.drop = LENGTHS[R.len], 0, {}, nil
    for i, q in ipairs(R.ps) do fresh(q); q.place = i end
    if R.pads then K.newPoints(R) end
    S.hush(); R.ask()
  end
  function R.ask()
    gather()
    R.n = R.n + 1
    P.only = R.cat
    local ok, q, key
    for _ = 1, 12 do
      ok, q = pcall(P.draw, R.cat, math.min(3, math.ceil(R.n / R.LENGTH * 3)), 1, nil, nil, function(x) return not R.used[x.q] end)
      if not ok or not q then break end
      key = q.q .. "\t" .. q.opts[q.correct]
      if not R.used[key] then break end
    end
    P.only = nil
    if not ok then error(q, 0) end
    R.used[key] = true; if q.kind == nil then R.used[q.q] = true end
    R.q = K.arm(q, "Question " .. R.n .. " of " .. R.LENGTH .. (double() and ", double points" or ""))
    R.phase, R.left, R.t = "ask", total(), 0
    for _, p in ipairs(R.ps) do p.pick, p.at, p.gain, p.ok = nil, nil, 0, nil end
  end
  local function open() return R.phase == "ask" and R.q.wait <= 0 end
  local function answer(p, a)
    if not p or p.pick or not open() or a < 1 or a > 4 then return end
    p.pick, p.at, p.hop = a, total() - R.left, K.time()
    S.play("lock", 0.6)
    if p.x then FX.ring(p.x, p.y - 20 * p.z, p.L.col, 34 * p.z + 10, 0.3, 4) end
  end
  local function reveal()
    R.phase, R.t, R.q.show, R.q.shownAt = "reveal", 0, true, K.time()
    local right, wrong = 0, 0
    R.fast = nil
    for _, p in ipairs(R.ps) do
      p.ok = p.pick ~= nil and p.pick == R.q.correct
      if p.seat then K.tally(p.seat, p.ok, R.q.cat, p.at) end
      if p.ok then
        right = right + 1
        p.right, p.streak = p.right + 1, p.streak + 1
        p.best = math.max(p.best, p.streak)
        p.gain = math.floor(1000 * (1 - 0.5 * math.min(1, p.at / total())) / 10 + 0.5) * 10 + math.min(5, p.streak - 1) * 100
        if double() then p.gain = p.gain * 2 end
        if not R.fast or p.at < R.fast.at then R.fast = p end
        if not p.quick or p.at < p.quick then p.quick = p.at end
      else
        if here(p) then wrong = wrong + 1 end
        p.streak, p.gain = 0, 0
      end
      p.from = p.pts; p.pts = p.pts + p.gain
    end
    R.nright = right
    rank()
    S.verdict(right > 0, right == 0 and wrong > 0, #R.ps)
  end
  local function final()
    R.phase, R.t, R.step = "final", 0, 0
    if #R.ps > 2 then S.talk(3, 0.1, "podium") end
    if R.pads then
      local won = {}
      for _, p in ipairs(R.order) do if p.seat and p.rank == 1 then won[p.seat] = true end end
      K.record(won)
    else P.saveSeen() end
  end
  local function board() R.phase, R.t = "board", 0; S.play("whoosh") end
  local function on()
    if R.phase == "reveal" then if R.n >= R.LENGTH then final() else board() end
    elseif R.phase == "board" then R.ask() end
  end
  local DONE = 6.2                                         -- when the winner's been shown and the buttons come up
  local function podium()                                  -- third, second, then first
    local o = R.order
    local at = { 3.9, 2.2, 0.8 }
    for k = 3, 1, -1 do
      if R.step < 4 - k and R.t > at[k] then
        R.step = 4 - k
        local p = o[k]
        if p then
          S.play(k == 1 and "win" or "square")
          local x = ({ 440, 230, 650 })[k]
          FX.burst(x, 420, p.L.col, { n = 30, speed = 420, life = 1.2, size = 9, colors = { p.L.col, C.sun, C.snow } })
          if k == 1 then
            for i = 1, 5 do FX.after(i * 0.35, function() FX.firework(120 + love.math.random() * 680, 160 + love.math.random() * 160, A.pc[i], C.sun) end) end
            local id = "n_" .. p.name:lower()
            S.talk(4, 0.3, S.has(id) and id or "k_" .. (A.animals[p.L.a] or ""), "winshow")
          end
        end
      end
    end
  end
  function R.update(dt)
    R.t = R.t + dt
    for i = #R.emo, 1, -1 do if K.time() - R.emo[i].t > 2 then table.remove(R.emo, i) end end
    if R.phase == "setup" then gather(); if R.drop then R.drop = #R.ps > 0 and math.min(R.drop, #R.ps) or nil end return end
    if R.phase == "ask" then
      if K.waiting(R.q, dt) then R.t = 0; return end
      if R.t < 1 then gather() end
      local before = math.ceil(R.left); R.left = R.left - dt
      if R.left < 5 and math.ceil(R.left) ~= before and R.left > 0 then S.play("tick") end
      local n = active()
      if R.left <= 0 or n > 0 and inNow() == n and R.t > 0.6 then reveal() end
    elseif R.phase == "reveal" then if R.t > 2.4 + K.beat(3) then on() end
    elseif R.phase == "board" then if R.t > 1.8 + K.beat(3) then on() end
    else podium() end
  end

  ------------------------------------------------------------- the settings screen
  local function setCat(d)
    local at = 1
    for i, c in ipairs(R.cats) do if c and c == R.cat then at = i end end
    R.cat = R.cats[(at - 1 + d) % #R.cats + 1] or nil
    S.play("move")
  end
  local function turn(row, d)
    if row == 1 then setCat(d)
    elseif row == 2 then R.len = (R.len - 1 + d) % #LENGTHS + 1; S.play("move")
    elseif row == 3 then R.pads = not R.pads; gather(); S.play("move") end
  end
  local function remove(k)
    local q = R.ps[k]
    if not q then return end
    S.play("move")
    if q.phone then N.remove(q.phone, true) else R.pads = false end
    gather()
    if #R.ps == 0 then R.drop = nil end
  end
  local function setup(kind, v)
    if R.t < 0.15 then return end
    if R.drop then                                         -- choosing somebody to take out
      if kind == "nav" then
        local to = R.drop + ({ left = -1, right = 1, up = -10, down = 10 })[v]
        if to >= 1 and to <= #R.ps then R.drop = to; S.play("move") end
      elseif v == "right" then remove(R.drop)
      elseif v == "bottom" or v == "left" then R.drop = nil; S.play("ok") end
      return
    end
    if kind == "nav" then
      if v == "up" or v == "down" then R.row = (R.row - 1 + (v == "up" and -1 or 1)) % 4 + 1; S.play("move")
      elseif R.row < 4 then turn(R.row, v == "left" and -1 or 1) end
    elseif kind ~= "face" then return
    elseif v == "right" then if R.row == 4 then begin() else turn(R.row, 1) end
    elseif v == "left" and #R.ps > 0 then R.drop = 1; S.play("ok")
    elseif v == "bottom" then S.play("move"); save(); K.go(K.modes) end
  end
  function R.press(dev, kind, v, p)
    if R.phase == "setup" then return setup(kind, v) end
    if R.phase == "ask" then
      if not R.pads then return end
      local a = K.answerFrom(kind, v, p)
      if a then for _, q in ipairs(R.ps) do if q.seat and K.seats()[q.seat].dev == dev and not q.pick then return answer(q, a) end end end
    elseif kind ~= "face" then return
    elseif R.phase == "final" then
      if R.t < DONE then return end
      if v == "right" then S.play("ok"); K.go(R) elseif v == "bottom" then S.play("move"); K.go(K.modes) end
    elseif v == "right" and R.t > K.beat(1.4) then S.play("move"); on() end
  end

  ------------------------------------------------------------- what the phones see and send
  function R.phone(p, k, a, b)
    local q = ofPhone(p)
    if k == "a" then if N.whole(a) == R.n then answer(q, N.whole(b)) end
    elseif k == "e" then
      local i = N.whole(a)
      if q and i >= 1 and i <= 8 and q.x and K.time() - (q.sent or -9) > 0.6 and R.phase ~= "ask" then
        q.sent = K.time()
        if #R.emo < 40 then R.emo[#R.emo + 1] = { q = q, i = i, t = K.time(), dx = love.math.random(-8, 8) } end
      end
    elseif k == "go" and p == N.lead() and not K.isPaused() then
      if R.phase == "setup" then if R.t > 0.5 then begin() end
      elseif R.phase == "final" then if R.t > DONE then S.play("ok"); K.go(R) end
      elseif R.phase ~= "ask" and R.t > K.beat(1.4) then S.play("move"); on() end
    end
  end
  function R.phoneView(p)
    local q, lead = ofPhone(p), N.lead()
    if K.isPaused() then return { s = "look", h = "Paused", m = "Back in a moment." } end
    if not q then return { s = "look", h = "You're in!", m = "You'll join on the next question." } end
    if R.phase == "setup" then
      return { s = "look", h = "You're in!", m = p == lead and "Press start when everyone's here." or "Look for yourself on the TV. " .. (lead and lead.name or "Somebody") .. " can start the game.", go = p == lead and "Start" or nil }
    elseif R.phase == "ask" then
      if R.q.wait > 0 then return { s = "look", h = R.n == R.LENGTH and "Last question" or "Question " .. R.n, m = R.q.cat .. (double() and ". Double points!" or "") } end
      return { s = "ask", i = R.n, q = R.q.q, o = R.q.opts, k = q.pick }
    elseif R.phase == "final" then
      if R.t < DONE - 1 then return { s = "look", h = "That's the lot!", m = "Who's won? Watch the TV." } end
      return { s = "res", ok = q.rank <= 3 or nil, h = q.rank == 1 and "You won!" or "You came " .. nth(q.rank), big = commas(q.pts), m = q.right .. " of " .. R.LENGTH .. " right" .. (q.best > 1 and ", and " .. q.best .. " in a row at your best" or "") .. ".", go = p == lead and R.t > DONE and "Play again" or nil }
    end
    local o = { s = "res", ok = q.ok == true, big = q.gain > 0 and "+" .. commas(q.gain) or nil }
    o.h = q.ok and (q.streak > 2 and q.streak .. " in a row!" or "Right!") or q.pick and "Not this time" or "No answer"
    o.m = (q.ok and "" or "It was " .. R.q.opts[R.q.correct] .. ". ") .. "You're " .. nth(q.rank) .. " of " .. #R.ps .. "."
    o.go = p == lead and R.t > K.beat(1.4) and "Next" or nil
    return o
  end

  ------------------------------------------------------------- drawing
  local function person(q, x, y, z, mood)
    q.x, q.y, q.z = x, y, z
    A.climber(q.L, x, y, z, mood, K.time() + (q.place or 1) * 0.37)
  end
  local function emojis()
    for _, e in ipairs(R.emo) do
      local k = (K.time() - e.t) / 2
      local z = math.max(34, 62 * (e.q.z or 1)) * math.min(1, k * 8)
      if e.q.x then K.wheel.emoji(1, e.i, math.max(30, math.min(1250, e.q.x + e.dx)), e.q.y - 74 * (e.q.z or 1) - k * 70, z, math.min(1, (1 - k) * 4)) end
    end
  end
  -- Everybody along the bottom. They hop when they've answered.
  local function line()
    local n = #R.ps
    if n == 0 then return end
    local w = math.min(110, 1200 / n)
    local z = math.min(0.95, w / 62)
    for i, q in ipairs(R.ps) do
      local x = 640 + (i - (n + 1) / 2) * w
      local hop = q.hop and math.max(0, 1 - (K.time() - q.hop) / 0.4) or 0
      local mood
      if R.phase == "reveal" then mood = q.ok and "happy" or "sad" end
      if here(q) then person(q, x, 690 - math.sin(hop * math.pi) * 16, z, mood) else q.x = nil; A.col(C.slate); g.rectangle("fill", x - 9 * z, 686, 18 * z, 4) end
      if R.phase == "ask" and q.pick then
        A.col(C.ink); g.circle("fill", x, 690 - 70 * z - 8, 12); A.tick(x, 690 - 70 * z - 8, 11, C.good)
      end
      if n <= 20 then A.fit(q.name, x - w / 2 + 2, 694, w - 4, 20, "body", 16, here(q) and q.L.col or C.mist, "center", 8) end
    end
  end
  local function drawSetup()
    A.scene(K.time(), 0.25); A.front()
    K.header("Phone Party", "Everyone plays on their own phone, up to " .. N.MAX .. " people. No app needed.", true)
    K.panel(40, 108, 384, 522, C.deep, 0.95, 18)
    N.drawJoin(82, 132, 300)
    A.text(N.address() and "They can join at any time" or "", 50, 580, 364, "body", 20, C.snow, "center")
    K.panel(440, 108, 800, 300, C.deep, 0.95, 18)
    local n, t = #R.ps, K.time()
    local m = active()
    A.text(n == 0 and "Waiting for the first player..." or m .. (m == 1 and " player" or " players"), 464, 116, 560, "display", 32, n == 0 and C.mist or C.snow)
    local rows = math.max(2, math.ceil(n / 10))
    local h = 244 / rows
    local z = math.min(0.95, (h - 22) / 68)
    for i, q in ipairs(R.ps) do
      local x, y = 484 + (i - 1) % 10 * 79, 156 + math.floor((i - 1) / 10) * h + h - 20
      if R.drop == i then K.panel(x - 38, y - h + 22, 76, h - 2, C.sel, 0.97, 8) end
      local new = ease((t - (q.joined or 0)) / 0.3)
      if here(q) then person(q, x, y - (1 - new) * 60, z, t - (q.joined or 0) < 1.6 and "cheer" or nil) else q.x = nil end
      A.fit(q.name, x - 38, y + 1, 76, 18, "body", 15, R.drop == i and C.ink or here(q) and q.L.col or C.mist, "center", 8)
      K.hit(x - 39, y - h + 20, 78, h, function() if R.drop == i then remove(i) else R.drop = i; S.play("move") end end)
    end
    if n == 0 then for i = 0, 2 do A.col(C.aurora, 0.25 + 0.6 * math.max(0, math.sin(t * 4 - i))); g.circle("fill", 810 + i * 30, 280, 8) end end
    local function row(i, label, text, cc)
      local y, on = 422 + (i - 1) * 70, R.row == i and not R.drop
      K.panel(440, y, 560, 60, on and C.sel or C.deep, 0.97, 12)
      A.fit(label, 464, y, 170, 60, "display", 28, on and C.ink or C.snow, "left")
      A.fit(text, 672, y, 276, 60, "body", 25, on and C.ink or cc or C.sun, "center", 14)
      A.col(on and C.ink or C.mist); g.polygon("fill", 660, y + 21, 660, y + 39, 648, y + 30); g.polygon("fill", 960, y + 21, 960, y + 39, 972, y + 30)
      K.hit(440, y, 560, 60, function(mx) R.row, R.drop = i, nil; turn(i, mx < 700 and -1 or 1) end)
    end
    row(1, "Category", R.cat or "A mix of everything", R.cat and K.catColor(R.cat))
    row(2, "Questions", tostring(LENGTHS[R.len]))
    row(3, "Controllers", R.pads and "Playing too" or "Not playing")
    local on = R.row == 4 and not R.drop
    K.panel(1016, 422, 224, 200, n == 0 and C.deep or on and C.sel or C.deep, 0.97, 18)
    A.text("Start", 1016, 482, 224, "display", 54, n == 0 and C.slate or on and C.ink or C.snow, "center")
    K.hit(1016, 422, 224, 200, function() R.row, R.drop = 4, nil; begin() end)
    if R.drop then K.hint(K.hint(50, 646, "right", "Remove " .. R.ps[R.drop].name), 646, "bottom", "Done")
    else
      local x = K.hint(50, 646, "right", R.row == 4 and "Start" or "Change")
      if n > 0 then x = K.hint(x, 646, "left", "Remove a player") end
      K.hint(x, 646, "bottom", "Back")
    end
    if R.msg and t - R.msg < 3 then A.text("Nobody's joined yet. Scan the code with a phone first.", 640, 655, 600, "body", 22, C.hot, "right") end
  end
  local function drawAsk()
    local q = R.q
    local show = R.phase == "reveal"
    A.stage(K.time(), 0.1 + 0.6 * R.heat01())
    if q.wait > q.read then K.interlude(q); line(); return end
    local held = q.wait > 0
    local k = held and ease((q.read - q.wait) / 0.35) or 1
    local cc = K.catColor(q.cat)
    local qy = 30 - (1 - k) * 200
    K.panel(50, qy, 1180, 158, C.ink, 0.94, 20)
    K.flag(74, qy - 14, 260, q.cat, cc); K.flag(344, qy - 14, 170, R.n .. " of " .. R.LENGTH, C.snow)
    if double() then K.flag(524, qy - 14, 180, "Double points", C.sun) end
    A.fit(q.q, 90, qy + 20, 1010, 118, "body", 44, C.snow, "center", 22)
    local tot = total()
    if not show then
      local l = held and tot or math.max(0, R.left)
      local rush = not held and l < 5
      A.text(tostring(math.ceil(l)), 1110, qy + 42, 110, "display", 62, rush and C.hot or C.snow, "center")
      A.col(C.slate); g.rectangle("fill", 74, qy + 144, 1132, 7, 3); A.col(rush and C.hot or cc); g.rectangle("fill", 74, qy + 144, 1132 * l / tot, 7, 3)
    end
    local media = q.kind ~= nil
    if media then K.media.draw(q, 50 - (1 - k) * 560, 204, 430, 356, held, held and 1 or math.max(0, R.left) / tot, cc) end
    local count = { 0, 0, 0, 0 }
    for _, p in ipairs(R.ps) do if p.pick then count[p.pick] = count[p.pick] + 1 end end
    local most = math.max(1, count[1], count[2], count[3], count[4])
    for i = 1, 4 do
      local w, h = media and 365 or 582, media and 170 or 150
      local x = (media and 496 or 50) + (i - 1) % 2 * (w + (media and 4 or 16))
      local y = (media and 204 or 212) + math.floor((i - 1) / 2) * (h + 16)
      local e = held and ease((q.read - q.wait - 0.2 - i * 0.07) / 0.3) or 1
      if e > 0.02 then
        local good = i == q.correct
        g.push(); g.translate(x + w / 2, y + h / 2); g.scale(e); g.translate(-x - w / 2, -y - h / 2)
        local c, tc = COL[i], C.ink
        if show then c, tc = good and C.good or C.slate, good and C.ink or C.snow end
        K.panel(x, y, w, h, c, show and not good and 0.72 or 1, 18)
        local ly = R.pads and not show and y + 14 or y + (show and 30 or h / 2 - 26)
        A.col(C.ink); g.rectangle("fill", x + 16, ly, 52, 52, 4)
        if show and good then A.tick(x + 42, ly + 26, 26, C.good) else A.text(LETTER[i], x + 16, ly + 1, 52, "display", 42, show and C.mist or COL[i], "center") end
        if R.pads and not show then A.col(C.ink); g.circle("fill", x + 42, y + h - 34, 21); A.diamond(x + 42, y + h - 34, 9, POSN[i]) end
        if not held then A.fit(q.opts[i], x + 82, y + 10, w - 98 - (show and 66 or 0), h - (show and 42 or 20), "body", media and 30 or 38, tc, "left", 16) end
        if show then                                       -- how many went for it
          local b = ease((R.t - 0.15) / 0.6)
          A.text(tostring(count[i]), x + w - 84, y + h / 2 - 40, 68, "display", 52, tc, "right")
          A.col(C.ink, 0.35); g.rectangle("fill", x + 16, y + h - 26, w - 32, 12, 3); if count[i] > 0 then A.col(good and C.ink or COL[i]); g.rectangle("fill", x + 16, y + h - 26, (w - 32) * count[i] / most * b, 12, 3) end
        end
        g.pop()
        if show and good and not q.sparked then q.sparked = true; FX.edge(x, y, w, h, C.good, 34) end
      end
    end
    local words
    if show then words = R.nright == 0 and "Nobody got it" or R.nright == #R.ps and #R.ps > 1 and "Everybody got it!" or R.nright .. " of " .. #R.ps .. " got it" .. (R.fast and #R.ps > 1 and ". " .. R.fast.name .. " was quickest, in " .. ("%.1f"):format(R.fast.at) .. " seconds" or "")
    elseif not held then words = active() == 0 and "Waiting for the phones to come back..." or inNow() .. " of " .. active() .. " answered" end
    if words then
      local w = math.min(900, A.font("body", 24):getWidth(words) + 50)
      A.col(C.ink, 0.88); g.rectangle("fill", 640 - w / 2, 568, w, 36, 4); A.fit(words, 640 - w / 2 + 10, 568, w - 20, 36, "body", 24, C.snow, "center", 14)
    end
    line()
    if show and R.t > K.beat(1.4) and not R.emo[1] then K.hit(0, 200, 1280, 400, function() R.press("touch", "face", "right") end) end
  end
  local function drawBoard()
    A.stage(K.time(), 0.25)
    K.header("Scores", R.n + 1 == R.LENGTH and "Next is the last question, for double points." or "After question " .. R.n .. " of " .. R.LENGTH .. ".", true)
    for _, q in ipairs(R.ps) do q.x = nil end
    local o = R.order
    local m = ease((R.t - 0.7) / 0.7)
    local top = math.max(1, o[1] and o[1].pts or 1)
    for i = #o, 1, -1 do
      local q = o[i]
      local at = q.was + (q.place - q.was) * m
      if at < SHOWN + 0.9 then
        local y = 112 + (at - 1) * 74
        local a = math.min(1, (SHOWN + 0.9 - at) * 2)
        local first = q.rank == 1 and m > 0.9
        K.panel(50, y, 800, 66, first and C.sun or C.deep, 0.97 * a, 12)
        local tc = first and C.ink or C.snow
        local pts = q.from + (q.pts - q.from) * m
        A.col(q.L.col, first and 0.5 or 0.28); g.rectangle("fill", 172, y + 50, 660 * pts / top, 8, 3)
        A.text(tostring(m > 0.5 and q.rank or q.was), 58, y + 10, 56, "display", 38, tc, "center")
        person(q, 142, y + 60, 0.78, nil)
        A.fit(q.name, 180, y, 330, 52, "display", 34, tc, "left", 16)
        if q.streak > 1 then A.text(q.streak .. " in a row", 520, y + 14, 120, "body", 20, first and C.ink or C.sun, "center") end
        A.text(commas(math.floor(pts + 0.5)), 640, y + 7, 190, "display", 38, tc, "right")
      end
    end
    K.panel(880, 112, 350, 290, C.deep, 0.95, 16)
    local y = 126
    local function fact(title, text, c) A.text(title, 904, y, 302, "body", 19, C.mist); A.fit(text, 904, y + 24, 302, 40, "display", 30, c or C.snow, "left", 15); y = y + 88 end
    if R.fast then fact("Quickest right answer", R.fast.name .. ", " .. ("%.1f"):format(R.fast.at) .. "s", R.fast.L.col) end
    local hot, up
    for _, q in ipairs(o) do
      if q.streak > 1 and (not hot or q.streak > hot.streak) then hot = q end
      if R.n > 2 and q.was - q.place > 0 and (not up or q.was - q.place > up.was - up.place) then up = q end
    end
    if hot then fact("On a roll", hot.name .. ", " .. hot.streak .. " in a row", hot.L.col) end
    if up then fact("Biggest climb", up.name .. ", up " .. up.was - up.place, up.L.col) end
    if y == 126 then fact("That was a tough one", "Anyone could win it") end
    if #o > SHOWN then A.text("And " .. #o - SHOWN .. " more. Your place is on your phone.", 880, 412, 350, "body", 20, C.mist, "center") end
    if R.t > K.beat(1.4) then K.hint(50, 646, "right", "Next"); K.hit(0, 100, 1280, 520, function() R.press("touch", "face", "right") end) end
  end
  local function drawFinal()
    A.stage(K.time(), 0.35)
    local o, t = R.order, R.t
    for _, q in ipairs(R.ps) do q.x = nil end
    A.text(t > 3.9 and "The winner!" or "And the winner is...", 40, 20, 820, "display", 62, C.sun, "center")
    for k, s in ipairs { { 440, 250, 3.9 }, { 230, 180, 2.2 }, { 650, 130, 0.8 } } do
      local q = o[k]
      if q then
        local e = ease((t - s[3] + 0.5) / 0.5)
        local h = s[2] * e
        local x, y = s[1], 612 - h
        K.panel(x - 100, y, 200, h, k == 1 and C.sun or C.deep, 0.98, 12)
        if h > 90 then A.text(nth(q.rank), x - 100, y + 12, 200, "display", 52, k == 1 and C.ink or C.snow, "center") end
        if t > s[3] then
          if k == 1 then A.spot(x, y, 260, 300, C.sun, 0.4) end
          person(q, x, y - 2, k == 1 and 2.1 or 1.6, "happy")
          local ny = y - (k == 1 and 190 or 150)
          A.col(C.ink, 0.8); g.rectangle("fill", x - 96, ny, 192, 34, 4); A.fit(q.name, x - 92, ny, 184, 34, "display", 28, q.L.col, "center", 13)
          if h > 110 then A.text(commas(q.pts), x - 100, y + 74, 200, "body", 26, k == 1 and C.ink or C.sun, "center") end
        end
      end
    end
    if #o > 3 then
      K.panel(880, 40, 350, 580, C.deep, 0.95, 16)
      local two = #o > 17
      local per = two and math.ceil((#o - 3) / 2) or 14
      local rh = math.min(40, 552 / math.max(1, math.min(per, #o - 3)))
      for i = 4, #o do
        local q = o[i]
        local cx, cy = 894 + (two and math.floor((i - 4) / per) * 166 or 0), 54 + (i - 4) % per * rh
        local w = two and 158 or 322
        if t > DONE - 1.4 or i > 6 then
          A.text(tostring(q.rank), cx, cy + rh * 0.1, 30, "body", math.min(20, rh * 0.6), C.mist, "right")
          A.fit(q.name, cx + 38, cy, two and 118 or 180, rh, "body", math.min(24, rh * 0.68), q.L.col, "left", 9)
          if not two then A.text(commas(q.pts), cx + w - 100, cy + rh * 0.12, 98, "body", math.min(22, rh * 0.6), C.snow, "right") end
        end
      end
    end
    if t > DONE then K.hint(K.hint(50, 646, "right", "Play again"), 646, "bottom", "Menu") end
  end
  function R.hostAt()
    if R.phase == "ask" and R.q.wait > R.q.read then return "side" elseif R.phase == "board" then return "low", true end
    return "none"
  end
  function R.draw()
    if R.phase == "setup" then drawSetup() elseif R.phase == "board" then drawBoard() elseif R.phase == "final" then drawFinal() else drawAsk() end
    emojis()
  end
end
