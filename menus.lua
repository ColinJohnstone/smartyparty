-- The screens around the games: title, players, main menu, categories, question packs,
-- player stats and results. Also keeps score of the things the awards and stats need.
return function(K)
  local A, I, P, S, F, C, g = K.A, K.I, K.P, K.S, K.F, K.C, K.g
  local NAME = require "name"
  local title, lobby, modes, packs, results, cats, stats = K.title, K.lobby, K.modes, K.packs, K.results, K.cats, K.stats
  local go, hit, hint, panel, seatsOf, lastSeat, MAX = K.go, K.hit, K.hint, K.panel, K.seatsOf, K.lastSeat, K.MAX
  local function seats() return K.seats() end
  local function now() return K.time() end
  local function pct(r, n) return n > 0 and math.floor(100 * r / n + 0.5) or 0 end
  local function plural(n, w, more) return n .. " " .. (n == 1 and w or more or w .. "s") end
  local CPU = K.cpu
  local function ease(k) k = math.max(0, math.min(1, k)); return 1 - (1 - k) ^ 3 end
  local function backdrop(dim) A.scene(now(), dim); A.front() end

  ----------------------------------------------------------------- keeping score
  function K.newLog(s) s.right, s.asked, s.log = 0, 0, { run = 0, best = 0, time = 0, timed = 0, bull = 0, cats = {} } end
  -- One answer from a seat. cat and secs (time taken) can be left out where they don't apply.
  function K.tally(i, ok, cat, secs)
    local s = seats()[i]
    local l = s.log
    K.cheer(i, ok)
    if ok then K.rumble(i, 0.25, 0.1) else K.rumble(i, 0.55, 0.25) end
    if s.cpu then CPU.feel(i, ok) end
    s.asked = s.asked + 1
    if ok then
      s.right = s.right + 1; l.run = l.run + 1; l.best = math.max(l.best, l.run)
      if secs then l.time, l.timed = l.time + secs, l.timed + 1 end
    else l.run = 0 end
    if cat then
      local c = l.cats[cat] or { 0, 0 }
      l.cats[cat] = c; c[1], c[2] = c[1] + (ok and 1 or 0), c[2] + 1
    end
  end
  -- Adds a finished game to everyone's profile. won is a set of seat numbers. In solo games
  -- only counts that one seat.
  function K.record(won, only)
    P.saveSeen()
    for i, s in ipairs(seats()) do
      local p, l = s.prof, s.log
      if p and l and (i == only or not only) then
        p.games = p.games + 1
        if won[i] then p.wins = p.wins + 1 end
      end
      if p and l and not l.brain and (i == only or not only) then      -- puzzles don't count as quiz answers
        p.right, p.asked = p.right + s.right, p.asked + s.asked
        p.streak = math.max(p.streak or 0, l.best)
        p.ms, p.timed = (p.ms or 0) + math.floor(l.time * 1000), (p.timed or 0) + l.timed
        p.cats = p.cats or {}
        for c, x in pairs(l.cats) do local t = p.cats[c] or { 0, 0 }; p.cats[c] = t; t[1], t[2] = t[1] + x[1], t[2] + x[2] end
      end
    end
    F.save()
  end
  -- Up to five awards for the game just played: { title, seat, detail }.
  -- comeback is an optional { seat, words } from the show.
  function K.awards(comeback)
    local list, o, has = seats(), {}, {}
    if #list < 2 then return o end
    local function top(score)                              -- best seat; ties go to whoever has fewer awards
      local w, v
      for i, s in ipairs(list) do
        local x = s.log and score(s, s.log)
        if x and (not v or x > v or x == v and (has[i] or 0) < (has[w] or 0)) then w, v = i, x end
      end
      return w, v
    end
    local function give(name, seat, detail) if seat and #o < 5 then o[#o + 1] = { name, seat, detail }; has[seat] = (has[seat] or 0) + 1 end end
    if comeback then give("Biggest comeback", comeback[1], comeback[2]) end
    local w, v = top(function(_, l) return l.timed >= 3 and -l.time / l.timed end)
    if w then give("Fastest finger", w, string.format("%.1f seconds on average", -v)) end
    w, v = top(function(_, l) return l.best >= 3 and l.best end)
    if w then give("Hot streak", w, v .. " right in a row") end
    local cat = {}
    w, v = top(function(s, l) local m = 0; for c, x in pairs(l.cats) do if x[1] > m then m = x[1]; cat[s] = c end end return m >= 2 and m end)
    if w then give("Specialist", w, v .. " right in " .. cat[list[w]]) end
    w, v = top(function(_, l) return l.bull > 0 and l.bull end)
    if w then give("Bullseye", w, v == 1 and "One flag right on the spot" or v .. " flags right on the spot") end
    w, v = top(function(s) return s.asked >= 5 and s.right > 0 and s.right / s.asked end)
    if w then give("Sharpest mind", w, pct(v, 1) .. "% right") end
    return o
  end
  -- The host reads the awards out, and each card waits for its turn.
  local AWARD = { ["Biggest comeback"] = "aw_comeback", ["Fastest finger"] = "aw_fast", ["Hot streak"] = "aw_streak", Specialist = "aw_spec", Bullseye = "aw_bull", ["Sharpest mind"] = "aw_sharp" }
  function K.sayAwards(list)
    local ids = { "awards" }
    for _, a in ipairs(list) do ids[#ids + 1] = AWARD[a[1]]; ids[#ids + 1] = K.called(a[2]) end
    local at = S.talk(4, 0.5, (unpack or table.unpack)(ids))
    if at and #at == #ids then for i, a in ipairs(list) do a.at = at[i * 2] - 0.4 end end
  end
  -- A row of award cards that pop in one after another. t is seconds since they started.
  function K.drawAwards(list, y, h, t)
    local w = math.min(270, 1200 / math.max(1, #list) - 14)
    for i, a in ipairs(list) do
      local at = a.at or (i - 1) * 0.35
      local k = ease((t - at) / 0.4)
      if k > 0 then
        local x = 640 + (i - (#list + 1) / 2) * (w + 14) - w / 2
        local yy, col = y + (1 - k) * 50, A.pc[a[2]]
        local big = h > 250
        panel(x, yy, w, h, C.deep, 0.97 * k, 18)
        A.col(C.sun, k); g.rectangle("fill", x, yy, w, 6)
        A.fit(a[1], x + 10, yy + 12, w - 20, big and 46 or 34, "display", big and 34 or 27, C.sun, "center", 16)
        local feet = yy + h - (big and 122 or 74)
        A.spot(x + w / 2, feet + 4, w * 0.62, h * 0.42, col, 0.35 * k)
        A.climber(a[2], x + w / 2, feet, big and 2.2 or 0.88, t > at + 0.4 and "cheer", now() + i)
        A.fit(A.names[a[2]], x + 10, feet + 10, w - 20, big and 40 or 30, "display", big and 32 or 24, col, "center", 14)
        A.fit(a[3], x + 12, feet + (big and 52 or 38), w - 24, big and 60 or 34, "body", big and 21 or 17, C.snow, "center", 12)
      end
    end
  end

  ----------------------------------------------------------------- the six-square box, for decoration
  local LIT = { "FFC93C", "FF6464", "2ED3B7", "56B4FF", "C77DFF", "FF9140" }
  local function box(cx, y, s, n, when)                    -- when: seconds since the last one lit
    local gap = s * 0.16
    local w, h = 3 * s + 4 * gap, 2 * s + 3 * gap
    A.col(C.ink); g.rectangle("fill", cx - w / 2, y, w, h, 5)
    A.col(C.snow, 0.55); g.setLineWidth(math.max(2, s * 0.05)); g.rectangle("line", cx - w / 2, y, w, h, 5)
    for c = 1, 6 do
      local x, yy = cx - w / 2 + gap + (c - 1) % 3 * (s + gap), y + gap + math.floor((c - 1) / 3) * (s + gap)
      K.show.square(x, yy, s, A.hex(LIT[c]), c <= n)
      if c == n and when and when < 0.35 then g.setColor(1, 1, 1, 0.75 * (1 - when / 0.35)); g.rectangle("fill", x, yy, s, s, 3) end
    end
    return w, h
  end

  ----------------------------------------------------------------- title
  local function look(a, i)
    return { a = a, coat = 1, hat = 1, scarf = 1, eyes = 1, beard = 1, fx = 1, move = i % #A.moves + 1, col = A.pc[i] }
  end
  function title.enter() K.party.on = nil; K.setSeats({}); title.t0 = now() end
  function title.press(dev, kind, v)
    if dev == "touch" or dev == "nobody" then              -- a tap: one player on the screen, no controller needed
      K.setSeats({ { dev = K.touch.FINGER } }); S.play("join"); go(lobby)
      return
    end
    if kind == "face" or kind == "nav" and not dev:match("^pad") then
      K.setSeats({ { dev = dev } })
      if not K.pair() then S.play("join"); go(lobby) end
    end
  end
  function title.draw()
    local t = now()
    A.stage(t, 0.12)
    local beat = 0.7                                       -- a square lights every beat, then everyone cheers
    local step = t / beat
    local lap, n = math.floor(step / 13), math.floor(step) % 13
    local party = n >= 6
    if party and title.lap ~= lap then                     -- a full box: sparks all round
      title.lap = lap
      for c = 1, 6 do local px, py = 640 + ((c - 1) % 3 - 1) * 98, 360 + math.floor((c - 1) / 3) * 98; K.FX.burst(px, py, A.hex(LIT[c]), { n = 13, speed = 420, life = 1, size = 10, colors = { A.hex(LIT[c]), C.snow } }) end
      K.FX.ring(640, 408, C.sun, 330, 0.7, 10)
    end
    if NAME.lead ~= "" then A.text(NAME.lead, 0, 26, 1280, "display", 48, C.aurora, "center") end
    local alone = NAME.lead == ""
    A.fit(NAME.title, 60, alone and 34 or 74, 1160, alone and 190 or 150, "display", alone and 180 or 150, C.snow, "center", 40)
    A.text(NAME.tagline, 0, 232, 1280, "body", 27, C.mist, "center")
    local s = 84
    A.spot(640, 596, 560, 330, party and C.sun or C.aurora, party and 0.34 or 0.2)
    A.col(C.deep); g.polygon("fill", 470, 596, 500, 526, 780, 526, 810, 596)
    A.col(C.aurora, 0.8); g.rectangle("fill", 500, 524, 280, 4)
    box(640, 304, s, math.min(6, n + 1), n < 6 and (step % 1) * beat)
    for i = 1, 8 do                                        -- a different line-up every time round
      local x = i <= 4 and 74 + (i - 1) * 112 or 870 + (i - 5) * 112
      A.climber(look((lap * 8 + i * 5 + i - 1) % #A.animals + 1, i), x, 592 + (i % 2) * 6, 1.62, party and "happy" or nil, t + i * 0.4)
    end
    local p = 0.72 + 0.28 * math.sin(t * 3)
    panel(400, 616, 480, 88, C.deep, 0.97, 16)
    A.text(I.nx and "Press any button, or tap" or "Press any button", 400, 622, 480, "display", 40, { C.sun[1] * p + 0.2, C.sun[2] * p + 0.2, C.sun[3] * p + 0.1 }, "center")
    A.text(I.nx and "Next: connect controllers, up to 8" or "Plus or minus: set up controllers", 400, 672, 480, "body", 19, C.snow, "center")
    if NAME.version then A.text("Version " .. NAME.version, 960, 676, 290, "body", 20, C.mist, "right") end
    hit(0, 0, 1280, 660, function() title.press("touch", "face", "right") end)
    hit(400, 662, 480, 42, function() K.setupControllers() end)
  end

  ----------------------------------------------------------------- players
  local function cycleProfile(i, d)
    local list, s, n = seats(), seats()[i], #F.list
    if not s then return end                               -- they left just as the arrow was tapped
    local at = 0                                           -- 0 is the guest
    for k, p in ipairs(F.list) do if p == s.prof then at = k end end
    for _ = 1, n + 1 do
      at = (at + d) % (n + 1)
      local p, taken = F.list[at], false
      for k, o in ipairs(list) do if k ~= i and p and o.prof == p then taken = true end end
      if not taken then s.prof = p; break end
    end
    S.play("move"); K.dress()
  end
  local function setReady(dev, on) for _, s in ipairs(seats()) do if s.dev == dev then s.ready = on or nil end end end
  local function waiting()                                 -- names of everyone who isn't ready
    local o = {}
    for i, s in ipairs(seats()) do if not s.ready then o[#o + 1] = A.names[i] end end
    return o
  end
  local function join(dev)
    if CPU.humans() >= MAX then return S.play("no") end
    if #seats() >= MAX then CPU.set(CPU.count() - 1) end   -- a computer gives up its seat
    setReady(dev, false)
    table.insert(seats(), CPU.humans() + 1, { dev = dev, last = "right", lastT = now() }); S.play("join"); K.dress()
  end
  -- A phone takes a seat. It plays as the profile with its name, if there is one.
  function K.canSeat() return CPU.humans() < MAX end
  function K.seatPhone(p)
    if CPU.humans() >= MAX or seatsOf(p.dev) > 0 then return end
    if #seats() >= MAX then CPU.set(CPU.count() - 1) end
    local s = { dev = p.dev, last = "right", lastT = now(), look = K.phones.look(p.a, p.id) }
    s.look.name = p.name
    for _, f in ipairs(F.list) do if f.name:lower() == p.name:lower() then
      local taken = false
      for _, o in ipairs(seats()) do if o.prof == f then taken = true end end
      if not taken then s.prof = f end
    end end
    table.insert(seats(), CPU.humans() + 1, s); S.play("join"); K.dress()
  end
  -- The extra players box: computers, how good they are, and phones.
  local function cpuPress(kind, v)
    local b = lobby.box
    if not b then return end
    if kind == "nav" then
      if v == "up" or v == "down" then b.row = (b.row - 1 + (v == "up" and -1 or 1)) % 3 + 1; S.play("move")
      else
        local d = v == "left" and -1 or 1
        if b.row == 1 then local n = CPU.count(); CPU.set(n + d); S.play(CPU.count() ~= n and (d > 0 and "join" or "move") or "no")
        elseif b.row == 2 then CPU.level = (CPU.level - 1 + d) % 3 + 1; S.play("move")
        elseif K.phones.on then K.phones.stop(); S.play("move") else S.play(K.phones.start() and "ok" or "no") end
      end
    else lobby.box = nil; S.play("ok") end
  end
  local function openBox(dev) lobby.box = { dev = dev, row = 1 }; S.play("ok") end
  function lobby.enter() K.party.on = nil; K.dress(); lobby.box, lobby.ask = nil, nil end
  function lobby.press(dev, kind, v)
    local list = seats()
    if dev == "touch" or dev == "nobody" then dev = list[1].dev; for _, s in ipairs(list) do if not s.cpu and not s.ready then dev = s.dev; break end end end
    if lobby.box then if dev == lobby.box.dev or K.touch.on then cpuPress(kind, v) end return end
    if seatsOf(dev) == 0 then if kind == "face" then join(dev) end return end
    local i = lastSeat(dev)
    local me = list[i]
    if kind == "nav" then
      if me.ready then return end                          -- locked in: change your mind first
      if v == "left" or v == "right" then
        if #F.list == 0 then S.play("ok"); go(K.editor, i) else cycleProfile(i, v == "left" and -1 or 1) end
      elseif v == "up" then S.play("ok"); go(K.editor, i)
      elseif me.prof then S.play("ok"); go(K.editor, i, me.prof) end
      return
    elseif kind ~= "face" then return end
    for _, s in ipairs(list) do if s.dev == dev then s.last, s.lastT = v, now() end end
    if v == "right" then
      if #waiting() == 0 then S.play("ok"); go(modes)
      elseif me.ready then                                 -- ready, but someone else isn't: ask before leaving them
        if lobby.ask and now() - lobby.ask < 4 then S.play("ok"); go(modes) else lobby.ask = now(); S.play("move") end
      else
        setReady(dev, true); lobby.ask = nil
        if #waiting() == 0 then S.play("right"); S.talk(3, 0.6, "ready") else S.play("lock") end
      end
    elseif v == "left" then join(dev)
    elseif v == "top" then openBox(dev)
    elseif me.ready then setReady(dev, false); S.play("move")
    else
      table.remove(list, i); S.play("move"); K.dress()
      if CPU.humans() == 0 then go(title) end
    end
  end
  local function arrow(x, y, dir, c)
    A.col(c)
    if dir == "up" then g.polygon("fill", x, y - 7, x - 8, y + 6, x + 8, y + 6)
    elseif dir == "down" then g.polygon("fill", x, y + 7, x - 8, y - 6, x + 8, y - 6)
    elseif dir == "left" then g.polygon("fill", x - 7, y, x + 6, y - 9, x + 6, y + 9)
    else g.polygon("fill", x + 7, y, x - 6, y - 9, x - 6, y + 9) end
  end
  function lobby.draw()
    backdrop(0.35)
    K.header("Who's playing?", nil, true)
    local list, t = seats(), now()
    local small = #list > 3                                -- two rows of four once there's a crowd
    for i = 1, small and MAX or 4 do
      local w, h = 280, small and 232 or 440
      local x = 50 + (i - 1) % 4 * 300
      local y = 106 + (small and math.floor((i - 1) / 4) * 244 or 20)
      local s = list[i]
      if s then
        local p, col, cpu = s.prof, A.pc[i], s.cpu
        local feet, ny = y + (small and 118 or 220), y + (small and 122 or 232)
        panel(x, y, w, h, C.deep, 0.96, 18)
        A.col(col); g.rectangle("fill", x, y, w, 7)
        A.spot(x + w / 2, feet + 4, small and 150 or 220, small and 100 or 200, col, 0.4)
        A.climber(i, x + w / 2, feet, small and 1.2 or 2.2, (s.ready or s.lastT and t - s.lastT < 0.5) and "cheer", t)
        hit(x + 70, y + 20, w - 140, feet - y - 20, function() if not s.ready then S.play("ok"); go(K.editor, i, p) end end)
        -- the buttons that press lights up, so you can see which controller is yours
        if not cpu and K.touch.on and not s.ready then      -- on the touch screen, a cross to leave instead
          A.col(C.ink, 0.8); g.rectangle("fill", x + w - 52, y + 16, 40, 40, 8); A.cross(x + w - 32, y + 36, 15, C.snow)
          hit(x + w - 60, y + 8, 56, 56, function() table.remove(list, i); S.play("move"); K.dress(); if CPU.humans() == 0 then go(title) end end)
        elseif not cpu then A.diamond(x + w - 36, y + 42, 11, s.lastT and t - s.lastT < 0.6 and s.last) end
        if cpu then
          A.fit("Computer", x + 14, y + 16, 110, 24, "display", 21, C.mist, "left")
          hit(x, y, w, h, function() openBox(seats()[1].dev) end)
        elseif not s.ready then
          local function chip(cy, dir, label, fn)
            arrow(x + 24, cy + 13, dir, C.sun); A.text(label, x + 40, cy + 1, 90, "body", 18, C.snow)
            hit(x + 8, cy - 6, 100, 36, fn)
          end
          chip(y + 18, "up", "New", function() S.play("ok"); go(K.editor, i) end)
          if p then chip(y + 50, "down", "Edit", function() S.play("ok"); go(K.editor, i, p) end) end
          arrow(x + 20, ny + 19, "left", C.sun); arrow(x + w - 20, ny + 19, "right", C.sun)
          hit(x, ny - 6, 56, 54, function() cycleProfile(i, -1) end); hit(x + w - 56, ny - 6, 56, 54, function() cycleProfile(i, 1) end)
        end
        A.fit(A.names[i], x + 36, ny, w - 72, small and 36 or 48, "display", small and 30 or 40, col, "center", 18)
        local sub = cpu and CPU.LEVELS[CPU.level] or seatsOf(s.dev) > 1 and "Sharing a controller" or p and (p.games > 0 and plural(p.wins, "win") .. ", " .. pct(p.right, p.asked) .. "% right" or "New player") or "Guest"
        A.text(sub, x, ny + (small and 34 or 52), w, "body", small and 17 or 20, C.mist, "center")
        if not small then
          local tip = p and (#F.list > 1 and K.touch.say("Left or right to swap", "Tap the arrows to swap") or "Playing as " .. p.name) or #F.list > 0 and K.touch.say("Left or right to pick yours", "Tap the arrows to pick yours") or K.touch.say("Up to make a profile", "Tap New to make a profile")
          if not s.ready then A.fit(tip, x + 10, ny + 88, w - 20, 40, "body", 19, C.snow, "center", 13) end
        end
        local ry, rh = y + h - (small and 42 or 60), small and 42 or 60
        A.col(s.ready and C.good or C.ink, s.ready and 1 or 0.75); g.rectangle("fill", x, ry, w, rh)
        if s.ready then A.tick(x + w / 2 - 54, ry + rh / 2, small and 18 or 22, C.ink); A.text("Ready!", x + w / 2 - 30, ry + rh / 2 - (small and 17 or 20), 120, "display", small and 27 or 32, C.ink)
        else A.diamond(x + w / 2 - 58, ry + rh / 2, small and 9 or 11, "right"); A.text("Ready?", x + w / 2 - 30, ry + rh / 2 - (small and 17 or 20), 120, "display", small and 27 or 32, C.snow) end
        if not cpu then hit(x, ry, w, rh, function() setReady(s.dev, not s.ready); S.play(s.ready and "lock" or "move") end) end
      else
        A.col(C.ink, 0.5); g.rectangle("fill", x, y, w, h)
        if i == #list + 1 then
          A.diamond(x + w / 2, y + (small and 76 or 160), small and 17 or 22, "right")
          A.text(K.touch.say("Press any button\nto join", seatsOf(K.touch.FINGER) > 0 and "Press any button\nto join" or "Tap to join on\nthe touch screen"), x + 10, y + (small and 122 or 214), w - 20, "body", 23, C.snow, "center")
          hit(x, y, w, h, function() join(K.touch.FINGER) end)
        end
      end
    end
    local wait = waiting()
    if #wait == 0 then
      A.col(C.good, 0.75 + 0.25 * math.sin(t * 5)); g.rectangle("fill", 380, 590, 520, 40)
      A.text("Everyone's ready! Press once more to go", 380, 594, 520, "display", 25, C.ink, "center")
      hit(380, 584, 520, 50, function() S.play("ok"); go(modes) end)
    else
      local n = #wait
      A.fit(lobby.ask and t - lobby.ask < 4 and "Not everyone's ready. Press again to start anyway" or "Waiting for " .. (n > 3 and n .. " players" or table.concat(wait, ", ", 1, math.max(1, n - 1)) .. (n > 1 and " and " .. wait[n] or "")), 140, 590, 1000, 40, "body", 24, C.sun, "center")
    end
    local x = hint(50, 646, "right", #wait == 0 and "Go" or "Ready")
    if #list < MAX then x = hint(x, 646, "left", K.touch.say("Share this controller", "Share")) end
    if not K.touch.on or #wait == 0 then x = hint(x, 646, "bottom", #wait == 0 and "Not ready" or "Drop out") end
    hint(x, 646, "top", "Computers and phones")
    A.text(K.touch.say("Plus or minus: controllers", "Tap here: controllers"), 960, 655, 270, "body", 19, C.mist, "right")
    hit(960, 646, 270, 44, function() K.setupControllers() end)
    if lobby.box then
      A.col(C.ink, 0.72); g.rectangle("fill", 0, 0, 1280, 720)
      hit(0, 0, 1280, 720, function() cpuPress("face", "right") end)
      local ph = K.phones
      panel(150, 130, 980, 470, C.deep, 0.99, 20); hit(150, 130, 980, 470, function() end)
      A.text("Computers and phones", 190, 148, 560, "display", 44, C.snow)
      for i, r in ipairs { { "Computers", tostring(CPU.count()) }, { "How good", CPU.LEVELS[CPU.level] }, { "Phones", ph.on and "On" or "Off" } } do
        local y, on = 224 + (i - 1) * 78, lobby.box.row == i
        panel(190, y, 520, 66, on and C.sel or C.ink, 0.97, 12)
        A.fit(r[1], 214, y, 200, 66, "display", 30, on and C.ink or C.snow, "left")
        A.text(r[2], 450, y + 14, 220, "display", 31, on and C.ink or C.sun, "center")
        arrow(442, y + 33, "left", on and C.ink or C.mist); arrow(678, y + 33, "right", on and C.ink or C.mist)
        hit(190, y, 520, 66, function(mx) if lobby.box then lobby.box.row = i end cpuPress("nav", mx < 560 and "left" or "right") end)
      end
      A.fit(ph.on and "Scan the code, type a name, then press Join on the phone. It works like a controller." or "Short of controllers? Turn phones on and use them instead.", 194, 462, 512, 62, "body", 22, C.mist, "left", 14)
      hint(190, 536, "right", "Done")
      if ph.on then ph.drawJoin(794, 168, 272)
      else A.col(C.ink, 0.6); g.rectangle("fill", 794, 168, 272, 272); A.text("For a bigger group, up to " .. ph.MAX .. ", play Phone Party from the main menu.", 814, 250, 232, "body", 23, C.mist, "center") end
    end
  end

  ----------------------------------------------------------------- main menu
  local ITEMS = {
    { "The Big Show", "Five rounds, five kinds of question. Score points to win coloured squares, then race for the rest. First to fill all six wins.", "2 to 8 players, or two teams" },
    { "Picture This", "Name the animal, the flag, the shadow or the tune. Twelve questions, more points for quick answers, and double at the end.", "1 to 8 players" },
    { "Brain Race", "Quick puzzles on your own panel: counting, memory, shadows, mental math and more. Go at your own speed, at your own level. First to the target wins.", "2 to 8, a controller each" },
    { "Brain Test", "Five kinds of puzzle, 25 seconds each, and they get harder as you go. Get a score, a grade and something to beat.", "1 player" },
    { "Step Up", "Pick a category and a difficulty. Get it right and climb that many steps. Get it wrong and fall just as far. Play until someone reaches the top, or for a set number of rounds.", "1 to 8 players" },
    { "Blackout", "Everyone answers at once while the lights go out behind you. Don't get left in the dark.", "2 to 8, a controller each" },
    { "Three Strikes", "Endless questions. Three wrong and you're out. Set the score to beat.", "1 player" },
    { "Players", "Swap, add or change players and their characters." },
    { "Categories", "Turn categories and question packs on or off." },
    { "Player stats", "Best and worst categories, records, and what's left to unlock." },
    { "Options", "Difficulty, timer, pace, sound, resolution and controllers." },
    { "Hot Potato", "You've got the bomb! Answer right to pass it on. Nobody knows when it'll blow, and whoever's holding it loses a life. Last one standing wins.", "2 to 8 players" },
    { "Wager", "See the category, bet a tenth, a quarter, half or everything, then answer. Bets stay secret until they're all in.", "2 to 8 players" },
    { "Party Night", "Three, five or seven different games in a row on one scoreboard. The last counts double, and the best at the end is party champion.", "2 to 8 players" },
    { "Boss Battle", "Everyone on one team against a giant monster. Right answers hit it, wrong ones let it hit you back. Beat all five.", "1 to 8 players, all on the same side" },
    { "Buzzer Battle", "The question appears one word at a time, and it's worth less with every word. Buzz early if you dare: get it wrong and you're locked out.", "2 to 8, a controller each" },
    { "Timeline", "Inventions, films, battles, songs. Put four of them in the order they happened, earliest first.", "1 to 8 players" },
    { "Higher or Lower", "Taller or shorter? Faster or slower? Call it right and keep your streak going, because every one in a row is worth more.", "1 to 8 players" },
    { "One Category", "Know everything about history, music or Harry Potter? Pick one category and play nothing else, for 10, 20 or 30 questions.", "1 to 8 players" },
    { "Phone Party", "A quiz for the whole room. Everyone scans a code and answers on their own phone. Quick answers score more, and the top three get a podium.", "1 to " .. K.phones.MAX .. " players, on phones" },
  }
  -- How they're laid out: five groups, with only one group's games on show. Up and down changes
  -- the group, left and right goes along it, and each group remembers where you were.
  local GROUPS = {
    { "Main events", { 1, 20, 19, 14, 15 }, 1 },
    { "Quick quizzes", { 16, 12, 13, 5, 6, 2 }, 16 },
    { "Brain games", { 17, 18, 3 }, 17 },
    { "Just you", { 7, 4 }, 7 },
    { "Set up", { 8, 9, 10, 11 }, 8 },
  }
  modes.GROUPS = GROUPS
  local function isGame(i) return i <= 7 or i >= 12 end
  local function placeOf(i) for k, r in ipairs(GROUPS) do for n, q in ipairs(r[2]) do if q == i then return k, n end end end end
  function modes.item(i) return ITEMS[i][1], modes.tint[i] end
  function modes.enter() K.party.on = nil; modes.i = modes.i or 1; modes.msg = nil; modes.at = nil; K.dress(); K.setColors({}) end
  local function canPlay(i)
    local n = #seats()
    if i == 20 then if not K.phones.can then return false, "Phones can't connect to this version of the game." end return true end
    if i == 1 and n < 2 then return false, "The Big Show needs two players. You can add computer ones on the Players screen." end
    if i == 3 then
      if n < 2 then return false, "Brain Race needs two players. Add computer ones on the Players screen, or try Brain Test." end
      if not K.brain.canPlay() then return false, "Brain Race needs a controller for each player." end
    elseif i == 4 and CPU.humans() > 1 then return true, "One player. You'll choose who."
    elseif i == 6 then
      if n < 2 then return false, "Blackout needs two players. You can add computer ones on the Players screen." end
      for _, s in ipairs(seats()) do if seatsOf(s.dev) > 1 then return false, "Blackout needs a controller for each player." end end
    elseif i == 7 and CPU.humans() > 1 then return true, "One player. You'll choose who."
    elseif i == 16 then
      if n < 2 then return false, "Buzzer Battle needs two players. You can add computer ones on the Players screen." end
      if not K.brain.canPlay() then return false, "Buzzer Battle needs a controller for each player." end
    elseif i >= 12 and i < 15 and n < 2 then return false, ITEMS[i][1] .. " needs two players. You can add computer ones on the Players screen." end
    return true
  end
  local function toPlayers() for _, s in ipairs(seats()) do s.ready = s.cpu end go(lobby) end
  local function step(i, v)
    local k, n = placeOf(i)
    GROUPS[k][3] = i
    if v == "left" or v == "right" then local l = GROUPS[k][2]; return l[(n - 1 + (v == "left" and -1 or 1)) % #l + 1] end
    return GROUPS[(k - 1 + (v == "up" and -1 or 1)) % #GROUPS + 1][3]
  end
  function modes.press(_, kind, v)
    if kind == "nav" then
      local i = step(modes.i, v)
      if i ~= modes.i then modes.i = i; modes.t0 = now(); modes.msg = nil; S.play("move") end
    elseif v == "right" then
      local i = modes.i
      if not isGame(i) then S.play("ok"); if i == 8 then return toPlayers() end return go(({ [9] = cats, [10] = stats, [11] = K.options })[i]) end
      local ok, why = canPlay(i)
      if P.count() == 0 and i ~= 3 and i ~= 4 then ok, why = false, "No questions found. Check the packs folder." end
      if not ok then modes.msg = why; S.play("no"); return end
      S.play("ok"); go(({ K.show.setup, K.picture, K.brain, K.test, K.climb, K.avalanche, K.solo, [12] = K.potato, [13] = K.wager, [14] = K.party, [15] = K.boss, [16] = K.buzzer, [17] = K.timeline, [18] = K.higher, [19] = K.onecat, [20] = K.crowd })[i])
    elseif v == "bottom" then S.play("move"); toPlayers() end
  end
  local function preview(i, x, y, t)                       -- a little scene for each item, 580 by 262
    local n = #seats()
    local function who(k) return (k - 1) % math.max(1, n) + 1 end
    if i == 1 then
      local step = t / 0.6
      local lit = math.floor(step) % 11
      box(x + 290, y + 22, 58, math.min(6, lit + 1), lit < 6 and (step % 1) * 0.6)
      for k = 1, 4 do A.climber(who(k), x + ({ 62, 138, 442, 518 })[k], y + 248, 1.35, (lit >= 6 or lit % 4 + 1 == k) and "cheer", t + k) end
    elseif i == 2 then
      local list = { "elephant.png", "flag-canada.png", "castle.png", "shape-italy.png", "saxophone.png", "saturn.png" }
      local at = t / 2.6
      local q = { kind = "picture", media = list[math.floor(at) % #list + 1], style = math.floor(at) % 2 == 0 and "silhouette" or "pixels", opts = {} }
      local k = at % 1
      if k > 0.62 then q.show, q.shownAt = true, t - (k - 0.62) * 2.6 end
      K.media.draw(q, x + 18, y + 12, 270, 238, false, 1 - k, C.aurora)
      for r = 1, 4 do
        local ok = q.show and r == math.floor(at) % 4 + 1
        A.col(ok and C.good or C.snow, ok and 1 or q.show and 0.3 or 0.85); g.rectangle("fill", x + 306, y + 14 + (r - 1) * 32, 254, 25, 3)
        A.col(C.ink, 0.35); g.rectangle("fill", x + 338, y + 23 + (r - 1) * 32, 90 + (r * 47) % 80, 7, 3)
      end
      for j = 1, math.min(3, n) do A.climber(j, x + 350 + (j - 1) * 80, y + 250, 1.15, q.show and "happy" or nil, t + j) end
    elseif i == 3 or i == 4 then
      local Z = K.Z
      local at = math.floor(t / 2.8)
      if modes.seen ~= at or not modes.puz then
        modes.seen, modes.puz = at, {}
        for k = 1, i == 3 and 2 or 1 do modes.puz[k] = Z.new((at * 5 + k * 3) % #Z.list + 1, 2) end
      end
      local m = t % 2.8
      for k, p in ipairs(modes.puz) do
        if i == 3 or k == 1 then
          local px, pw = i == 3 and x + 14 + (k - 1) * 284 or x + 30, 268
          A.col(C.ink, 0.9); g.rectangle("fill", px, y + 8, pw, 248, 8); A.col(i == 3 and A.pc[k] or C.sun); g.rectangle("fill", px, y + 8, pw, 5)
          local z = 0.68
          g.push(); g.translate(px + pw / 2 - 150 * z, y + 17); g.scale(z)
          if not p.big then p.draw(p.hold and (m < 1 and 0.2 or p.hold + 1) or m) end
          for o = 1, 4 do
            local q = p.big and Z.BIG[o] or { Z.SPOT[o][1], 200 + Z.SPOT[o][2] }
            if p.opts[o] and (not p.hold or m > 1) then
              local ok = m > 1.9 and o == p.correct
              local ow, oh = p.big and 104 or 88, p.big and (p.words and 70 or 104) or 46
              A.col(ok and C.good or p.opts[o].text and C.snow or C.deep); g.rectangle("fill", q[1] - ow / 2, q[2] - oh / 2, ow, oh, 7)
              if p.opts[o].text then A.fit(p.opts[o].text, q[1] - ow / 2 + 4, q[2] - oh / 2, ow - 8, oh, "display", 30, C.ink, "center", 12) else p.opts[o].draw(q[1], q[2], p.big and 80 or 40) end
            end
          end
          g.pop()
        end
      end
      if i == 4 then A.climber(1, x + 440, y + 250, 2.5, m > 1.9 and "happy" or nil, t); local b = K.test.best(seats()[1] and seats()[1].prof and seats()[1].prof.name or "*"); if b then A.text("Best: " .. b, x + 320, y + 14, 240, "display", 30, C.sun, "center") end end
    elseif i == 5 then
      local up = (t * 0.8) % 9
      for k = 0, 8 do
        local sx, sy = x + 30 + k * 59, y + 236 - k * 22
        local c = k == 8 and C.sun or A.pc[3]
        A.gradient(sx, sy, sx + 56, sy, sx + 56, y + 262, sx, y + 262, { c[1] * 0.4, c[2] * 0.4, c[3] * 0.4, 1 }, { c[1] * 0.4, c[2] * 0.4, c[3] * 0.4, 1 }, { 0.01, 0.03, 0.05, 1 }, { 0.01, 0.03, 0.05, 1 })
        A.col(c); g.rectangle("fill", sx, sy, 56, 5)
      end
      local a = math.min(8, math.floor(up)); local f = math.min(1, (up - a) * 3); if a == 8 then f = 1 end
      local from = math.max(0, a - 1)
      local p = from + (a - from) * f
      A.climber(who(1), x + 58 + p * 59, y + 236 - p * 22 - math.sin(f * math.pi) * 26, 1.25, a == 8 and "happy" or "walk", t)
      A.climber(who(2), x + 58 + 2 * 59, y + 236 - 44, 1.05, nil, t)
    elseif i == 6 then
      local dark = (t * 0.9) % 7 - 1
      for k = 0, 7 do
        local lx, on = x + 44 + k * 70, k > dark
        if on then A.gradient(lx - 8, y + 34, lx + 8, y + 34, lx + 36, y + 236, lx - 36, y + 236, { 1, 0.85, 0.5, 0.5 }, { 1, 0.85, 0.5, 0.5 }, { 1, 0.8, 0.4, 0.06 }, { 1, 0.8, 0.4, 0.06 }) end
        A.col(on and (k - dark < 1 and C.hot or C.sun) or C.slate); g.circle("fill", lx, y + 30, 11)
      end
      A.col(C.slate); g.rectangle("fill", x, y + 236, 580, 4)
      for k = 1, 3 do local cx = x + 120 + k * 118; A.climber(who(k), cx + math.sin(t * 2 + k) * 6, y + 236, 1.25, (cx - x - 44) / 70 < dark and "sad" or nil, t + k) end
      g.setColor(0.004, 0.01, 0.018, 0.82); g.rectangle("fill", x, y, math.max(0, 44 + dark * 70 + 34), 262)
    elseif i == 7 then
      local lit = math.floor(t * 0.9) % 5
      for k = 1, 3 do
        local on = k <= lit
        A.col(on and C.bad or C.ink); g.rectangle("fill", x + 40 + (k - 1) * 104, y + 42, 90, 90, 5)
        A.cross(x + 85 + (k - 1) * 104, y + 87, 50, on and C.snow or C.slate)
      end
      A.text("Score to beat", x + 40, y + 154, 300, "body", 21, C.mist); A.text(tostring(K.best()), x + 40, y + 176, 320, "display", 66, C.sun)
      A.climber(1, x + 470, y + 248, 2.6, lit >= 3 and "sad" or nil, t)
    elseif i == 8 then
      for k = 1, n do
        local w = math.min(130, 560 / n)
        A.climber(k, x + 290 + (k - (n + 1) / 2) * w, y + 206, math.min(2.1, w / 66), k == math.floor(t) % n + 1 and "cheer", t + k)
        A.fit(A.names[k], x + 290 + (k - (n + 1) / 2) * w - w / 2 + 2, y + 216, w - 4, 32, "display", 24, A.pc[k], "center", 10)
      end
    elseif i == 9 then
      local all = P.every()
      local cols = 6
      for k = 1, math.min(18, #all) do
        local cx, cy = x + 34 + (k - 1) % cols * 88, y + 14 + math.floor((k - 1) / cols) * 80
        K.show.square(cx, cy, 66, K.catColor(all[k][1]), not P.off[all[k][1]])
        if not P.off[all[k][1]] then A.fit(all[k][1], cx + 3, cy + 3, 60, 60, "display", 17, C.ink, "center", 9) end
      end
    elseif i == 10 then
      local list = {}
      for _, p in ipairs(F.list) do if p.games > 0 then list[#list + 1] = p end end
      table.sort(list, function(a, b) if a.wins ~= b.wins then return a.wins > b.wins end return a.right > b.right end)
      if #list == 0 then
        for k = 1, 6 do A.col(A.pc[k], 0.75); local h = 60 + 100 * math.abs(math.sin(t * 0.7 + k)); g.rectangle("fill", x + 60 + (k - 1) * 80, y + 240 - h, 56, h, 3) end
      end
      for k = 1, math.min(4, #list) do
        local p, yy = list[k], y + 14 + (k - 1) * 60
        local col = A.pc[k]
        A.col(col, 0.22); g.rectangle("fill", x + 24, yy, 532 * math.max(0.08, p.wins / math.max(1, list[1].wins)), 50)
        local L = look(p.a, k); for _, f in ipairs(A.worn) do L[f] = p[f] end
        A.climber(L, x + 58, yy + 47, 0.72, nil, t)
        A.fit(p.name, x + 98, yy, 220, 50, "display", 29, col, "left"); A.text(plural(p.wins, "win"), x + 330, yy + 10, 208, "body", 23, C.snow, "right")
      end
    elseif i == 12 then                                    -- the bomb goes round, then goes off
      local at, k = math.floor(t / 1.1), (t / 1.1) % 1
      local lap = at % 6
      local function px(q) return x + 80 + (q % 4) * 140 end
      for q = 0, 3 do A.climber(who(q + 1), px(q), y + 246, 1.4, lap == 5 and (q == at % 4 and "sad" or "happy") or nil, t + q) end
      local e = math.min(1, k / 0.45); e = e * e * (3 - 2 * e)
      local a, b = px((at - 1) % 4), px(at % 4)
      if lap == 5 and k > 0.5 then
        local z = (k - 0.5) * 2
        A.col(C.sun, 1 - z); g.circle("fill", b, y + 112, 40 + 90 * z); A.col(C.hot, 1 - z); g.setLineWidth(10); g.circle("line", b, y + 112, 50 + 120 * z)
      else K.potato.bomb(a + (b - a) * e, y + 118 - math.sin(e * math.pi) * 46, 34, (lap + k) / 6, t, t * (1.5 + lap * 0.7)) end
    elseif i == 13 then                                    -- chips slide in, then double or vanish
      local k = (t / 3.4) % 1
      local win = math.floor(t / 3.4) % 3 ~= 2
      local cs = { C.hot, C.sun, C.aurora }
      for p = 1, 3 do
        local tall = ({ 5, 3, 7 })[p]
        if k > 0.62 then if win then tall = tall * 2 - 2 else tall = p == 1 and 1 or tall end end
        local e = ease((k - (p - 1) * 0.06) / 0.16)
        for c = 1, math.floor(tall) do
          local cy = y + 232 - (c - 1) * 13 + (1 - e) * 60
          A.col(C.ink, e); g.ellipse("fill", x + 96 + (p - 1) * 104, cy + 5, 45, 14); A.col(cs[p], e); g.ellipse("fill", x + 96 + (p - 1) * 104, cy, 45, 14); A.col(C.snow, 0.7 * e); g.setLineWidth(2.5); g.ellipse("line", x + 96 + (p - 1) * 104, cy, 29, 8.5)
        end
      end
      A.text(k < 0.62 and "All in?" or win and "Doubled!" or "Gone!", x + 350, y + 30, 220, "display", 46, k < 0.62 and C.snow or win and C.good or C.bad, "center")
      A.climber(1, x + 460, y + 246, 2.3, k > 0.62 and (win and "happy" or "sad") or nil, t)
    elseif i == 15 then                                    -- the monsters take turns to be hit
      local k = math.floor(t / 3) % 5 + 1
      local c = t % 3
      local hit = c > 1.2 and c < 1.55 or c > 2.1 and c < 2.45
      K.boss.Z.draw(k, hit and "hurt" or c < 0.7 and "roar" or "idle", x + 400, y + 262, 2, t, false)
      for j = 1, math.min(3, n) do
        A.climber(j, x + 50 + (j - 1) * 74, y + 246, 1.25, (j == 1 and c > 0.8 and c < 1.6 or j == 2 and c > 1.7 and c < 2.5) and "jump" or nil, t + j)
        local s = c - (j == 1 and 0.85 or 1.75)
        if j < 3 and s > 0 and s < 0.36 then local f = s / 0.36; A.col(A.pc[j]); K.Z.shape(4, x + 50 + (j - 1) * 74 + (350 - (j - 1) * 74) * f, y + 190 - 60 * f - 70 * math.sin(f * math.pi), 40, A.pc[j]) end
      end
      A.text(K.boss.Z.list[k].name, x + 20, y + 20, 300, "display", 34, K.boss.Z.list[k].c)
      if hit then A.text(c < 1.6 and "70" or "85", x + 440, y + 16 - (c % 0.5) * 20, 100, "display", 40, C.sun, "center") end
    elseif i == 14 then                                    -- a playlist, with the scores racing along under it
      local at = (t / 1.2) % #K.party.GAMES
      for k, q in ipairs(K.party.GAMES) do
        local gap = 520 / (#K.party.GAMES - 1)
        local cx, on, done = x + 30 + (k - 1) * gap, math.floor(at) + 1 == k, k <= at
        if k < #K.party.GAMES then A.col(done and C.aurora or C.slate); g.rectangle("fill", cx, y + 54, gap, 4) end
        A.col(on and C.sun or C.ink); g.circle("fill", cx, y + 56, 24); A.col(on and C.sun or done and C.aurora or C.slate); g.setLineWidth(3); g.circle("line", cx, y + 56, 24)
        modes.sign(q[2], cx, y + 56, 30, on and C.ink or modes.tint[q[2]], on and C.sun or C.ink)
      end
      for p = 1, math.min(4, n) do
        local yy = y + 112 + (p - 1) * 37
        local far = 90 + (320 + 90 * math.sin(p * 2.1)) * at / #K.party.GAMES
        A.col(A.pc[p], 0.8); g.rectangle("fill", x + 24, yy, far, 29, 3); A.climber(p, x + 24 + far, yy + 30, 0.55, "walk", t + p)
      end
    elseif i == 16 then                                    -- a question arriving, and somebody going for it
      local c = t % 5
      A.col(C.ink, 0.95); g.rectangle("fill", x + 14, y + 10, 552, 96, 8); A.col(modes.tint[16]); g.rectangle("fill", x + 14, y + 10, 552, 5)
      local buzz = 2.4
      local w = { 74, 46, 110, 62, 88, 40, 96, 58, 120, 70, 52 }
      local px, py = x + 34, y + 34
      for k, q in ipairs(w) do
        if px + q > x + 548 then px, py = x + 34, py + 32 end
        if k <= math.min(c, buzz) / 0.3 then A.col(C.snow, 0.85); g.rectangle("fill", px, py, q, 15, 4) end
        px = px + q + 14
      end
      local by = math.floor(t / 5) % math.min(4, n) + 1
      A.text(tostring(300 - math.floor(math.min(c, buzz) / 0.3) * 20), x + 14, y + 112, 552, "display", 58, C.sun, "center")
      for j = 1, math.min(4, n) do
        local me = j == by and c > buzz
        A.climber(j, x + 90 + (j - 1) * 134, y + 250, 1.25, me and (c > 3.4 and "happy" or "jump") or nil, t + j)
        if me and c < buzz + 0.6 then A.col(A.pc[j], 1 - (c - buzz) / 0.6); g.setLineWidth(6); g.circle("line", x + 90 + (j - 1) * 134, y + 214, 40 + (c - buzz) * 90) end
      end
    elseif i == 17 then                                    -- four cards finding their places on the line
      local sets = { { { "The wheel", "3500 BC" }, { "The telephone", "1876" }, { "The microwave", "1946" }, { "The smartphone", "1994" } }, { { "Beethoven", "1770" }, { "Elvis", "1935" }, { "Madonna", "1958" }, { "Adele", "1988" } } }
      local set, from = sets[math.floor(t / 6) % 2 + 1], { 3, 1, 4, 2 }
      local c = t % 6
      A.col(C.slate); g.rectangle("fill", x + 14, y + 152, 552, 6, 3); A.col(C.sun); g.rectangle("fill", x + 14, y + 152, 552 * math.min(1, c / 3.2), 6, 3)
      for k = 1, 4 do
        local e = ease((c - 0.6 - (k - 1) * 0.7) / 0.5)
        local bx, by = x + 14 + (from[k] - 1) * 140 + (k - from[k]) * 140 * e, y + 176 + (50 - 176) * e
        K.panel(bx, by, 132, 74, C.snow, 0.97, 10); A.fit(set[k][1], bx + 6, by + 6, 120, 62, "body", 21, C.ink, "center", 12)
        if e > 0.95 then A.col(C.sun); g.rectangle("fill", bx + 64, by + 70, 4, 34); g.circle("fill", bx + 66, y + 155, 9); A.text(set[k][2], bx - 4, y + 172, 140, "display", 34, C.sun, "center") end
      end
    elseif i == 20 then                                    -- a row of phones, all answering
      local cols = { A.hex "A995FF", A.hex "2FD8B4", A.hex "FF9340", A.hex "FF7EB6" }
      local c = t % 4
      for p = 0, 4 do
        local px, py = x + 18 + p * 112, y + 20 + math.sin(t * 2 + p) * 5
        local pick, at = (math.floor(t / 4) * 7 + p * 3) % 4, 0.5 + (p * 0.37) % 1.1
        K.panel(px, py, 98, 168, C.ink, 0.98, 10); A.col(C.slate); g.rectangle("line", px, py, 98, 168, 10)
        for q = 0, 3 do
          local done = c > at
          A.col(cols[q + 1], done and q ~= pick and 0.18 or 1); g.rectangle("fill", px + 9 + q % 2 * 41, py + 16 + math.floor(q / 2) * 68, 38, 64, 4)
          if done and q == pick then A.tick(px + 28 + q % 2 * 41, py + 48 + math.floor(q / 2) * 68, 22, C.ink) end
        end
        A.climber(look((p * 6 + 3) % 34 + 1, p + 1), px + 49, y + 254, 0.95, c > at and "cheer" or nil, t + p)
      end
    elseif i == 19 then                                    -- the light runs round the categories and lands on one
      local list, n9 = P.every(), 9
      local lap, c = math.floor(t / 4.2), t % 4.2
      local step = c < 2.4 and math.floor(12 * (1 - (1 - c / 2.4) ^ 2)) or 12
      local lit = (lap * 5 + step) % n9
      for k = 0, n9 - 1 do
        local q = list[(lap * n9 + k) % math.max(1, #list) + 1]
        if q then
          local bx, by, on = x + 14 + k % 3 * 186, y + 16 + math.floor(k / 3) * 80, k == lit
          local won = on and c > 2.4
          K.panel(bx, by, 178, 72, on and C.sun or C.deep, (won or c < 2.4) and 0.97 or 0.5, 10)
          K.show.square(bx + 10, by + 20, 32, K.catColor(q[1]), true)
          A.fit(q[1], bx + 50, by + 4, 122, 64, "display", won and 26 or 23, on and C.ink or C.snow, "left", 12)
        end
      end
    elseif i == 18 then                                    -- two bars, and which one's bigger
      local list = { { "The Eiffel Tower", 330 }, { "The CN Tower", 553 }, { "The Shard", 310 }, { "Burj Khalifa", 828 }, { "Big Ben's tower", 96 } }
      local k = math.floor(t / 3.2)
      local a, b, c = list[k % #list + 1], list[(k + 1) % #list + 1], t % 3.2
      local e = ease((c - 1.2) / 0.8)
      for j, q in ipairs { a, b } do
        local bx, h = x + 14 + (j - 1) * 296, 190 * q[2] / 828 * (j == 1 and 1 or e)
        A.col(C.ink, 0.95); g.rectangle("fill", bx, y + 8, 256, 246, 10)
        A.col(j == 1 and C.aurora or b[2] > a[2] and C.good or C.hot, 0.55); g.rectangle("fill", bx + 6, y + 248 - h, 244, h, 4)
        A.fit(q[1], bx + 10, y + 16, 236, 46, "display", 30, C.snow, "center", 16)
        A.text(j == 1 and q[2] .. " m" or c < 1.2 and "?" or math.floor(q[2] * e + 0.5) .. " m", bx, y + 88, 256, "display", 64, C.sun, "center")
      end
      A.col(C.deep); g.circle("fill", x + 290, y + 130, 30)
      if c > 2 then local d = b[2] > a[2] and -1 or 1; A.col(d < 0 and C.good or C.hot); g.polygon("fill", x + 275, y + 130 - 7 * d, x + 305, y + 130 - 7 * d, x + 290, y + 130 + 13 * d) else A.text("or", x + 260, y + 114, 60, "display", 26, C.snow, "center") end
    else
      local timer, pace, res = K.settings()
      for k, r in ipairs { { "Challenge", P.LEVELS[P.level] }, { "Timer", timer }, { "Pace", pace }, { "Host", S.HOSTS[S.host] }, { "Resolution", res } } do
        A.text(r[1], x + 40, y + 16 + (k - 1) * 46, 240, "display", 27, C.snow); A.text(r[2], x + 280, y + 18 + (k - 1) * 46, 260, "body", 24, C.sun, "right")
      end
    end
  end
  -- Every game has a colour and a sign of its own.
  local TINT = { "FFC83D", "2ED3B7", "FF6B5E", "B77BFF", "4FA8FF", "FF9340", "FF5F8F", "8FB0BE", "8FB0BE", "8FB0BE", "8FB0BE", "A6E04B", "5AD1FF", "FF7AE0", "F0503C", "FFE45C", "8FB4FF", "34C98E", "FFAE9E", "A995FF" }
  for i, h in ipairs(TINT) do TINT[i] = A.hex(h) end
  modes.tint = TINT
  local function sign(i, x, y, s, c, dark)                 -- drawn round x, y; dark is the colour of the gaps
    g.push(); g.translate(x, y); g.scale(s / 100); A.col(c); g.setLineWidth(9)
    if i == 1 then for k = 0, 5 do g.rectangle("fill", -48 + k % 3 * 34, -32 + math.floor(k / 3) * 34, 28, 28, 4) end
    elseif i == 2 then
      g.rectangle("fill", -46, -36, 92, 72, 8); A.col(dark); g.rectangle("fill", -37, -27, 74, 54, 4)
      A.col(c); g.circle("fill", 18, -11, 9); g.polygon("fill", -32, 22, -10, -12, 12, 22); g.polygon("fill", 2, 22, 17, 2, 32, 22)
    elseif i == 3 then                                     -- a flag
      g.rectangle("fill", -42, -44, 8, 90, 3)
      for q = 0, 11 do local cx, cy = q % 4, math.floor(q / 4); if (cx + cy) % 2 == 0 then g.rectangle("fill", -30 + cx * 19, -42 + cy * 19, 19, 19) end end
      g.rectangle("line", -28, -40, 73, 53)
    elseif i == 4 then                                     -- a light bulb
      g.circle("fill", 0, -14, 32); g.polygon("fill", -20, 6, 20, 6, 14, 26, -14, 26); A.col(dark); g.rectangle("fill", -16, 21, 32, 4); A.col(c); g.rectangle("fill", -13, 28, 26, 7, 3); g.rectangle("fill", -8, 38, 16, 7, 3)
      A.col(dark); g.setLineWidth(5); g.line(-12, -12, -5, -4, 0, -14, 5, -4, 12, -12)
    elseif i == 5 then for k = 0, 3 do g.rectangle("fill", -46 + k * 24, 22 - k * 20, 21, 22 + k * 20, 3) end
    elseif i == 6 then                                     -- half the lights are out
      g.circle("fill", 0, 0, 40); A.col(dark); g.arc("fill", 0, 0, 32, -math.pi / 2, math.pi / 2)
    elseif i == 7 then for k = -1, 1 do A.cross(k * 34, 0, 20, c) end
    elseif i == 8 then g.circle("fill", 0, -18, 20); g.arc("fill", 0, 42, 38, -math.pi, 0)
    elseif i == 9 then for k = 0, 3 do g.rectangle("fill", -36 + k % 2 * 40, -36 + math.floor(k / 2) * 40, 32, 32, 6) end
    elseif i == 10 then for k = 0, 2 do local h = ({ 38, 74, 54 })[k + 1]; g.rectangle("fill", -40 + k * 30, 38 - h, 22, h, 3) end
    elseif i == 12 then                                    -- a bomb
      g.circle("fill", -6, 10, 34); g.push(); g.translate(16, -20); g.rotate(0.75); g.rectangle("fill", -11, -12, 22, 16, 3); g.pop()
      g.setLineWidth(6); g.line(22, -27, 30, -38, 40, -38); g.circle("fill", 43, -39, 8); A.col(dark, 0.55); g.ellipse("fill", -18, -2, 8, 5)
    elseif i == 13 then                                    -- a stack of chips
      for k = 0, 2 do A.col(c); g.ellipse("fill", 0, 26 - k * 23, 42, 15); A.col(dark); g.setLineWidth(4); g.ellipse("line", 0, 26 - k * 23, 26, 8) end
    elseif i == 14 then                                    -- a cup
      g.arc("line", "open", -24, -16, 17, math.pi * 0.5, math.pi * 1.5); g.arc("line", "open", 24, -16, 17, -math.pi * 0.5, math.pi * 0.5)
      g.polygon("fill", -28, -42, 28, -42, 22, 0, 10, 12, -10, 12, -22, 0); g.rectangle("fill", -5, 10, 10, 18); g.rectangle("fill", -22, 28, 44, 11, 3)
      A.col(dark); g.circle("fill", 0, -20, 8)
    elseif i == 15 then                                    -- a monster's face
      g.polygon("fill", -40, -14, -46, -46, -20, -30, 20, -30, 46, -46, 40, -14, 40, 30, 26, 44, -26, 44, -40, 30)
      A.col(dark); g.polygon("fill", -28, -12, -6, -2, -8, 8, -24, 8); g.polygon("fill", 28, -12, 6, -2, 8, 8, 24, 8); g.polygon("fill", -24, 18, -16, 28, -8, 18, 0, 28, 8, 18, 16, 28, 24, 18, 20, 36, -20, 36)
    elseif i == 16 then                                    -- a buzzer, ringing
      g.arc("fill", 0, 12, 32, -math.pi, 0); g.rectangle("fill", -44, 18, 88, 18, 5)
      g.line(-30, -30, -40, -42); g.line(0, -32, 0, -47); g.line(30, -30, 40, -42)
    elseif i == 17 then                                    -- dots along a line
      g.rectangle("fill", -46, -4, 92, 8, 3); for k = 0, 2 do g.circle("fill", -34 + k * 34, 0, 13) end
      g.rectangle("fill", -37, -38, 6, 34); g.rectangle("fill", -3, 4, 6, 34); g.rectangle("fill", 31, -38, 6, 34)
    elseif i == 18 then                                    -- up or down
      g.polygon("fill", -44, 0, -24, -36, -4, 0); g.rectangle("fill", -32, -2, 16, 36); g.polygon("fill", 4, 0, 24, 36, 44, 0); g.rectangle("fill", 16, -34, 16, 36)
    elseif i == 19 then                                    -- four squares, and one of them picked
      g.setLineWidth(6); for k = 0, 3 do g.rectangle(k == 1 and "fill" or "line", -38 + k % 2 * 42, -38 + math.floor(k / 2) * 42, 34, 34, 5) end
    elseif i == 20 then                                    -- a phone with four answers on it
      g.rectangle("fill", -28, -48, 56, 96, 8); A.col(dark); g.rectangle("fill", -21, -38, 42, 72, 2); g.circle("fill", 0, 41, 4)
      A.col(c); for k = 0, 3 do g.rectangle("fill", -18 + k % 2 * 19, -34 + math.floor(k / 2) * 33, 17, 31, 2) end
    else for k = -1, 1 do g.rectangle("fill", -40, k * 28 - 4, 80, 8, 4); g.circle("fill", ({ 16, -18, 6 })[k + 2], k * 28, 12) end end
    g.pop()
  end
  modes.sign = sign
  function modes.draw()
    backdrop(0.3)
    local t, i, v = now(), modes.i, K.view
    local m, tint = ITEMS[i], TINT[i]
    local k = ease((t - (modes.t0 or 0)) / 0.3)            -- the big picture slides in when you move
    K.header("Main menu")
    panel(50, 108, 1180, 292, C.deep, 0.95, 18)
    g.setScissor(v.x + 50 * v.s, v.y + 108 * v.s, 1180 * v.s, 292 * v.s)
    A.gradient(52, 110, 652, 110, 652, 398, 52, 398, { tint[1] * 0.05, tint[2] * 0.06, tint[3] * 0.08, 1 }, { tint[1] * 0.05, tint[2] * 0.06, tint[3] * 0.08, 1 }, { tint[1] * 0.3, tint[2] * 0.3, tint[3] * 0.34, 1 }, { tint[1] * 0.3, tint[2] * 0.3, tint[3] * 0.34, 1 })
    g.setScissor(v.x + 52 * v.s, v.y + 110 * v.s, 600 * v.s, 288 * v.s)
    preview(i, 62 - (1 - k) * 60, 126, t)
    g.setScissor()
    A.col(tint); g.rectangle("fill", 652, 108, 5, 292)
    local x = 690 + (1 - k) * 40
    A.fit(m[1], x, 122, 510, 66, "display", 60, tint, "left", 30)
    if m[3] then A.text(m[3], x, 190, 510, "body", 20, C.sun) end
    A.fit(m[2], x, m[3] and 222 or 200, 510, 108, "body", 24, C.snow, "left", 16)
    local _, why
    if isGame(i) then _, why = canPlay(i) end
    A.fit(modes.msg or why or "", 690, 336, 510, 52, "body", 21, modes.msg and C.hot or C.sun, "left", 14)
    local function choose(q) if modes.i == q then modes.press("touch", "face", "right") else modes.i = q; modes.t0 = t; modes.msg = nil; S.play("move") end end
    local at = placeOf(i)
    GROUPS[at][3] = i
    if modes.at ~= at then modes.at, modes.t1 = at, t end
    for k, r in ipairs(GROUPS) do                          -- the groups, down the side
      local y, on = 412 + (k - 1) * 44, k == at
      panel(50, y, on and 268 or 244, 38, on and C.aurora or C.deep, 0.97, 10)
      A.fit(r[1], 70, y, 216, 38, "display", 25, on and C.ink or C.mist, "left")
      hit(50, y, 268, 40, function() if k ~= at then choose(r[3]) end end)
    end
    local l = GROUPS[at][2]
    local w = (902 - (#l - 1) * 12) / #l
    for k, q in ipairs(l) do                               -- and what's in this one
      local on, c = i == q, TINT[q]
      local e = ease((t - (modes.t1 or 0) - (k - 1) * 0.03) / 0.22)
      local x, y = 328 + (k - 1) * (w + 12), 412 + (1 - e) * 26
      panel(x, y, w, 214, on and C.sel or C.deep, 0.97 * e, 16)
      A.col(on and C.ink or c, e); g.rectangle("fill", x, y, w - 16, 7)
      if e > 0.4 then
        sign(q, x + w / 2, y + 74 - (on and 5 * math.abs(math.sin(t * 4)) or 0), 84, on and C.ink or c, on and C.sel or C.deep)
        A.fit(ITEMS[q][1], x + 8, y + 126, w - 16, 74, "display", 34, on and C.ink or C.snow, "center", 18)
      end
      hit(x, y, w, 214, function() choose(q) end)
    end
    hint(hint(50, 646, "right", isGame(i) and "Play" or "Open"), 646, "bottom", "Players")
    A.text(K.touch.say("Up and down change the group", "Tap a game twice to play it"), 830, 655, 400, "body", 21, C.mist, "right")
  end

  ----------------------------------------------------------------- categories
  local CROWS = 6
  function cats.enter() cats.list, cats.i, cats.msg = P.every(), math.min(cats.i or 1, math.max(1, #P.every())), nil end
  function cats.press(_, kind, v)
    local n = #cats.list
    if kind == "nav" then
      local to = cats.i + ({ left = -1, right = 1, up = -3, down = 3 })[v]
      if v == "down" and to > n and math.ceil(cats.i / 3) < math.ceil(n / 3) then to = n end
      if to >= 1 and to <= n then cats.i, cats.msg = to, nil; S.play("move") end
    elseif v == "right" and cats.list[cats.i] then
      local c = cats.list[cats.i][1]
      if P.toggleCat(c) then cats.msg = nil; S.play(P.off[c] and "move" or "ok")
      else cats.msg = "The Big Show needs six categories, so these have to stay on."; S.play("no") end
    elseif v == "top" then P.allCatsOn(); cats.msg = nil; S.play("ok")
    elseif v == "left" then S.play("ok"); go(packs)
    elseif v == "bottom" then S.play("move"); go(modes) end
  end
  local function switch(x, y, on, dark)                    -- an on/off switch, 58 by 28
    A.col(on and C.good or dark and C.ink or C.slate, on and 1 or 0.8); A.rect("fill", x, y, 58, 28, 14, 14)
    A.col(on and C.ink or C.mist); g.circle("fill", on and x + 44 or x + 14, y + 14, 10)
  end
  function cats.scroll(d)
    local rows = math.ceil(#cats.list / 3)
    local first = math.max(0, math.min(rows - CROWS, math.max(0, math.min(math.ceil(cats.i / 3) - 4, rows - CROWS)) + d))
    if rows > CROWS then cats.i = math.max(1, math.min(#cats.list, (first + 3) * 3 + 1)) end
  end
  function cats.draw()
    backdrop(0.55)
    K.header("Categories")
    local list, live = cats.list, #P.categories()
    local rows = math.ceil(#list / 3)
    local first = math.max(0, math.min(math.ceil(cats.i / 3) - 4, rows - CROWS))
    for k = 1, CROWS * 3 do
      local i = first * 3 + k
      local c = list[i]
      if c then
        local x, y = 40 + (i - 1) % 3 * 404, 104 + math.floor((k - 1) / 3) * 78
        local on, sel = not P.off[c[1]], cats.i == i
        panel(x, y, 392, 68, sel and C.sel or C.deep, 0.97, 14)
        A.col(C.ink); g.rectangle("fill", x + 14, y + 12, 44, 44, 3); K.show.square(x + 17, y + 15, 38, K.catColor(c[1]), on)
        A.fit(c[1], x + 72, y + 4, 240, 38, "display", 27, sel and C.ink or on and C.snow or C.mist, "left", 14)
        A.text(c.n .. " questions", x + 72, y + 40, 220, "body", 16, sel and C.ink or C.mist)
        switch(x + 320, y + 20, on, sel)
        hit(x, y, 392, 68, function() cats.i = i; cats.press("touch", "face", "right") end)
      end
    end
    if rows > CROWS then A.col(C.slate, 0.7); g.rectangle("fill", 1256, 104, 8, 458); A.col(C.sun); g.rectangle("fill", 1256, 104 + 458 * first / rows, 8, 458 * CROWS / rows) end
    A.fit(cats.msg or live .. " of " .. #list .. " on. The Big Show picks six of these, unless you choose your own.", 60, 584, 1160, 40, "body", 23, cats.msg and C.sun or C.snow, "center")
    local c = list[cats.i]
    hint(hint(hint(hint(50, 646, "right", c and not P.off[c[1]] and "Switch off" or "Switch on"), 646, "top", "All on"), 646, "left", "Question packs"), 646, "bottom", "Back")
  end

  ----------------------------------------------------------------- question packs
  local PROWS = 5
  local function inside(p)                                 -- what's in a pack, in a few words
    if not p.about then
      local o, seen = {}, {}
      for _, l in ipairs { p.qs, p.extra.list, p.extra.number, p.extra.dash, p.extra.media } do for _, q in ipairs(l) do if not seen[q.cat] then seen[q.cat] = true; o[#o + 1] = q.cat end end end
      p.about = table.concat(o, ", ")
    end
    return p.about
  end
  function packs.enter() packs.i = 1 end
  function packs.press(_, kind, v)
    local n = #P.list
    if kind == "nav" and n > 0 then
      if v == "up" then packs.i = (packs.i - 2) % n + 1; S.play("move") elseif v == "down" then packs.i = packs.i % n + 1; S.play("move") end
    elseif kind == "face" then
      if v == "right" and P.list[packs.i] then P.toggle(P.list[packs.i]); S.play("ok")
      elseif v == "bottom" then S.play("move"); go(cats) end
    end
  end
  function packs.scroll(d)
    local n = #P.list
    if n > PROWS then packs.i = math.max(3, math.min(n - 2, packs.i)) + d; packs.i = math.max(1, math.min(n, packs.i)) end
  end
  function packs.draw()
    backdrop(0.55)
    K.header("Question packs")
    local n = #P.list
    local first = math.max(1, math.min(packs.i - 2, n - PROWS + 1))
    for row = 0, PROWS - 1 do
      local i = first + row
      local p = P.list[i]
      if p then
        local y, on = 108 + row * 92, i == packs.i
        panel(50, y, 1150, 82, on and C.sel or C.deep, 0.97, 14)
        A.fit(p.name, 80, y + 4, 440, 42, "display", 30, on and C.ink or p.on and C.snow or C.mist, "left", 16)
        A.fit(p.enc and "" or inside(p), 80, y + 44, 780, 34, "body", 17, on and C.ink or C.mist, "left", 11)
        local info = P.size(p) .. " questions"
        if p.enc then info = "Save this file as UTF-8 text"
        elseif #p.bad > 0 then
          local l = {}; for k = 1, math.min(4, #p.bad) do l[k] = p.bad[k] end
          info = info .. "\nCheck line " .. table.concat(l, ", ") .. (#p.bad > 4 and "..." or "")
        end
        A.fit(info, 870, y + 6, 230, 70, "body", 20, on and C.ink or C.mist, "right", 13)
        switch(1122, y + 27, p.on, on)
        hit(50, y, 1150, 82, function() packs.i = i; packs.press("touch", "face", "right") end)
      end
    end
    if n > PROWS then
      local h = PROWS * 92 - 10
      A.col(C.slate, 0.7); g.rectangle("fill", 1216, 108, 8, h); A.col(C.sun); g.rectangle("fill", 1216, 108 + h * (first - 1) / n, 8, h * PROWS / n)
      A.text(packs.i .. " of " .. n, 0, 572, 1280, "body", 19, C.mist, "center")
    end
    A.text("Add your own: drop a .txt file in the game's packs folder.", 0, 600, 1280, "body", 22, C.snow, "center")
    hint(hint(50, 646, "right", "Switch on or off"), 646, "bottom", "Back")
  end

  ----------------------------------------------------------------- player stats
  function stats.enter()
    stats.i = 1
    for i, p in ipairs(F.list) do if seats()[1] and seats()[1].prof == p then stats.i = i end end
    stats.t0 = now()
  end
  function stats.press(_, kind, v)
    local n = #F.list
    if kind == "nav" and n > 1 then stats.i = (stats.i - 1 + ((v == "left" or v == "up") and -1 or 1)) % n + 1; stats.t0 = now(); S.play("move")
    elseif kind == "face" and v == "bottom" then S.play("move"); go(modes) end
  end
  local MINIMUM = 5                                        -- answers before a category counts as best or worst
  function stats.draw()
    backdrop(0.5)
    K.header("Player stats", nil, true)
    hint(50, 646, "bottom", "Back")
    local p = F.list[stats.i]
    if not p then
      A.text("No profiles yet", 0, 270, 1280, "display", 60, C.sun, "center")
      A.text("Make one on the Players screen, and your wins, streaks and best categories will show up here.", 240, 350, 800, "body", 26, C.snow, "center")
      return
    end
    local grow = ease((now() - stats.t0) / 0.5)
    local col = A.pc[(stats.i - 1) % 8 + 1]
    panel(40, 108, 330, 506, C.deep, 0.97, 18)
    A.col(col); g.rectangle("fill", 40, 108, 330, 7)
    local L = look(p.a, 1); for _, f in ipairs(A.worn) do L[f] = p[f] end
    L.col = col
    A.spot(205, 304, 230, 180, col, 0.42); A.climber(L, 205, 300, 2.5, nil, now())
    A.fit(p.name, 60, 312, 290, 54, "display", 46, col)
    if #F.list > 1 then
      arrow(64, 340, "left", C.sun); arrow(346, 340, "right", C.sun)
      hit(40, 312, 60, 60, function() stats.press("touch", "nav", "left") end); hit(310, 312, 60, 60, function() stats.press("touch", "nav", "right") end)
      hint(160, 646, "", "Left or right: next player")
    end
    local rows = {
      { "Games", p.games }, { "Wins", p.wins .. (p.games > 0 and " (" .. pct(p.wins, p.games) .. "%)" or "") },
      { "Right answers", p.right .. (p.asked > 0 and " (" .. pct(p.right, p.asked) .. "%)" or "") },
      { "Best streak", (p.streak or 0) > 0 and p.streak .. " in a row" or "None yet" },
      { "Average speed", (p.timed or 0) > 0 and string.format("%.1f seconds", p.ms / p.timed / 1000) or "None yet" },
    }
    for i, r in ipairs(rows) do
      local y = 380 + (i - 1) * 45
      A.text(r[1], 62, y + 6, 160, "body", 20, C.mist); A.fit(tostring(r[2]), 190, y, 160, 38, "display", 25, C.snow, "right", 14)
    end
    -- categories, best first
    local list = {}
    for c, x in pairs(p.cats or {}) do if x[2] > 0 then list[#list + 1] = { c, x[1], x[2], x[1] / x[2] } end end
    table.sort(list, function(a, b)
      local ea, eb = a[3] >= MINIMUM, b[3] >= MINIMUM
      if ea ~= eb then return ea end
      if a[4] ~= b[4] then return a[4] > b[4] end
      if a[3] ~= b[3] then if a[4] < 0.5 then return a[3] < b[3] end return a[3] > b[3] end
      return a[1] < b[1]
    end)
    while #list > 22 do table.remove(list, 12) end          -- no room: drop from the middle, keep best and worst
    local tall = math.max(9, math.ceil(#list / 2))
    local step = math.floor(272 / tall)
    local full = 0
    for _, x in ipairs(list) do if x[3] >= MINIMUM then full = full + 1 end end
    panel(386, 108, 854, 330, C.deep, 0.97, 18)
    A.text("Right answers by category", 410, 116, 500, "display", 28, C.snow)
    if #list == 0 then A.text("Play a game to fill this in.", 386, 250, 854, "body", 25, C.mist, "center") end
    for i = 1, #list do
      local x, y = 410 + math.floor((i - 1) / tall) * 416, 160 + (i - 1) % tall * step
      local it = list[i]
      local tag = full > 1 and (i == 1 and "Best" or i == full and "Worst")
      A.fit(it[1], x, y, 158, 26, "body", 18, it[3] < MINIMUM and C.mist or C.snow, "left", 11)
      A.col(C.ink); g.rectangle("fill", x + 164, y + 5, 130, 16)
      A.col(K.catColor(it[1]), it[3] < MINIMUM and 0.4 or 1); g.rectangle("fill", x + 164, y + 5, 130 * it[4] * grow, 16)
      A.text(it[2] .. "/" .. it[3], x + 298, y + 2, 54, "body", 16, C.snow, "right")
      if tag then A.text(tag, x + 356, y, 50, "display", 19, tag == "Best" and C.good or C.hot) end
    end
    -- unlocks
    panel(386, 452, 854, 162, C.deep, 0.97, 18)
    A.text("Unlocks", 410, 460, 400, "display", 28, C.snow)
    for i, u in ipairs { { "Crown", p.wins, F.CROWN_WINS, "wins" }, { "Gold colour", p.right, F.GOLD_RIGHT, "right answers" }, { "Rainbow colour", p.wins, F.RAINBOW_WINS, "wins" } } do
      local x, done = 410 + (i - 1) * 274, u[2] >= u[3]
      A.text(u[1], x, 500, 250, "display", 25, done and C.good or C.snow)
      A.col(C.ink); g.rectangle("fill", x, 538, 252, 18); A.col(done and C.good or C.sun); g.rectangle("fill", x, 538, 252 * math.min(1, u[2] / u[3]) * grow, 18)
      A.text(done and "Unlocked!" or u[2] .. " of " .. u[3] .. " " .. u[4], x, 564, 252, "body", 18, done and C.good or C.mist)
      if done then A.tick(x + 236, 516, 18, C.good) end
    end
  end

  ----------------------------------------------------------------- results, for every game but the show
  -- again is the game to replay. height is the score in Three Strikes.
  function results.enter(win, again, height, record, why, head)   -- head: a solo game with no winner, just a score, or a team game
    results.team = again == K.boss
    if K.party.on then return K.party.finished(win, again) end      -- one game of several
    results.why, results.again, results.head, results.boom = why, again, head, 0.6
    local won = {}
    for _, w in ipairs(win) do won[w] = true end
    if height then won = { [win[1]] = record } elseif head and not results.team then won = {} end
    K.record(won, height and win[1] or nil)
    results.win, results.height, results.record, results.t = win, height, record, 0
    results.awards = height and {} or K.awards()
    S.hush(); S.play("win")
    if height then if record then S.talk(4, 1.2, "record") end
    elseif results.team then if #win == 0 then S.stop("win"); S.play("sting") end
    elseif head then S.talk(4, 1.2, "played") elseif #win > 1 then S.talk(4, 1.2, "tie") else S.talk(4, 1.2, K.called(win[1]), "wins") end
  end
  function results.update(dt)
    results.t = results.t + dt; A.cheer = 1
    results.boom = results.boom - dt
    if results.boom <= 0 and results.t < 12 and #results.win > 0 and (not results.height or results.record) then
      results.boom = 0.4 + love.math.random() * 0.6
      K.FX.firework(90 + love.math.random() * 1100, 100 + love.math.random() * 160, A.pc[results.win[1]], love.math.random(2) == 1 and C.sun or C.aurora)
    end
  end
  function results.press(_, kind, v)
    if kind ~= "face" or results.t < 0.8 then return end
    if v == "right" then S.play("ok"); go(results.again) elseif v == "bottom" then S.play("move"); go(modes) end
  end
  local function score(s)                                  -- what to show under each name
    if results.again == K.climb then return s.won and "Reached the top" or "Step " .. s.pos end
    if results.again == K.avalanche then return s.out and "Out on question " .. s.out or "Still in the light" end
    if results.again == K.potato then return s.out and "Blown up at bomb " .. s.out or plural(s.hearts, "life", "lives") .. " left" end
    if results.again == K.picture or results.again == K.brain or results.again == K.wager or results.again == K.buzzer or results.again == K.timeline or results.again == K.higher or results.again == K.onecat then return s.pts .. " points" end
    if results.team then return s.pts .. " damage" end
    return s.right .. " of " .. s.asked .. " right"
  end
  function results.draw()
    A.stage(now(), 0.3)
    local names, won = {}, {}
    for i, w in ipairs(results.win) do names[i] = A.names[w]; won[w] = true end
    if #results.win > 0 and (not results.height or results.record) then A.confetti(results.t) end
    local head
    if results.head then head = results.head elseif results.height then head = results.height .. " points"
    elseif #names > 1 then head = "It's a tie!" else head = names[1] .. " wins!" end
    A.fit(head, 60, 16, 1160, 92, "display", 78, C.snow, "center", 30)
    A.text(results.height and (results.record and "A new record!" or "Score to beat: " .. K.best()) or results.why or #names > 1 and table.concat(names, " and ") or "",
      0, 108, 1280, "body", 26, C.sun, "center")
    local list = {}
    for i in ipairs(seats()) do if not results.height or i == results.win[1] then list[#list + 1] = i end end
    local w = math.min(250, 1220 / #list)
    local base = #results.awards > 0 and 424 or 600
    for k, i in ipairs(list) do
      local s = seats()[i]
      local x = 640 + (k - (#list + 1) / 2) * w
      local h = won[i] and 124 or 88
      panel(x - w / 2 + 6, base - h, w - 12, h, C.ink, 0.93, 14)
      A.climber(i, x, base + 2 - h, (results.height or results.head and not results.team) and 4 or math.min(won[i] and 2 or 1.5, w / 80), won[i] and "happy", now() + i)
      A.fit(A.names[i], x - w / 2 + 12, base + 4 - h, w - 24, 36, "display", 30, A.pc[i], "center", 14)
      A.fit(score(s), x - w / 2 + 12, base + 40 - h, w - 24, 26, "body", 20, C.snow, "center", 11)
      if not results.height then A.fit(pct(s.right, s.asked) .. "% right", x - w / 2 + 12, base + 63 - h, w - 24, 22, "body", 17, C.mist, "center", 11) end
    end
    K.drawAwards(results.awards, 436, 188, results.t - 0.8)
    A.col(C.ink, 0.85); g.rectangle("fill", 440, 642, 400, 58)
    hint(hint(462, 651, "right", "Play again"), 651, "bottom", "Main menu")
  end
end
