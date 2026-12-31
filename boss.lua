-- Boss Battle: everyone on one team against a giant monster. Right answers hit it, wrong ones let
-- it hit back. If you're knocked out, your next right answer gets you up again. The team loses if
-- everyone's down at once, or three quarters of a team of five or more.
return function(K)
  local A, S, P, C, g, FX = K.A, K.S, K.P, K.C, K.g, K.FX
  local B = K.boss
  local Z = require("monsters")(A)
  B.Z = Z
  local SECS = 15
  -- hearts by how many are playing (1, 2, 3 or more), how long the fight is, and how hard the questions get
  local SET = {
    { "Gentle", hearts = { 6, 5, 4 }, long = 9, ask = { 1, 1, 2 } },
    { "Normal", hearts = { 6, 5, 3 }, long = 12, ask = { 1, 2, 2 } },
    { "Brutal", hearts = { 6, 5, 3 }, long = 14, ask = { 2, 2, 3 } },
  }
  B.pick, B.level, B.beaten = 1, 2, { 0, 0, 0, 0, 0 }      -- pick 1 is a surprise; beaten holds the hardest level each has been beaten at
  local function seats() return K.seats() end
  local function R(a, b) return love.math.random(a, b) end
  local function total() return SECS * K.relax() end
  local function ease(k) k = math.max(0, math.min(1, k)); return 1 - (1 - k) ^ 3 end
  function B.load(t)
    local a, b, c = (t or ""):match("^(%d) (%d) (%d%d%d%d%d)")
    B.pick, B.level = math.max(1, math.min(6, tonumber(a) or 1)), math.max(1, math.min(3, tonumber(b) or 2))
    for i = 1, 5 do B.beaten[i] = c and math.min(3, tonumber(c:sub(i, i))) or 0 end
  end
  local function save() require("store").write("boss.txt", B.pick .. " " .. B.level .. " " .. table.concat(B.beaten)) end
  local function playing(i) return B.who == nil or B.who == i end
  local function due() return B.who and 1 or #seats() end
  local function set() return SET[K.party.on and 2 or B.level] end
  -- Taking turns on one controller, you're only hit on your own go, so there are fewer hearts.
  function B.full()
    local seen, h = {}, set().hearts[math.min(3, #seats())]
    for _, s in ipairs(seats()) do if seen[s.dev] then return math.max(B.level == 1 and 3 or 2, h - 2) end seen[s.dev] = true end
    return h
  end
  function B.heat01() return B.phase == "setup" and 0 or 1 - math.max(0, B.hp) / B.max end
  function B.rage() return B.hp <= B.max / 3 end
  local function who() return Z.list[B.k].name end
  local function start()
    local n, seen = #seats(), {}
    B.all = true
    for _, s in ipairs(seats()) do
      K.newLog(s); s.pts, s.hearts, s.run, s.act, s.gain, s.ok, s.kos = 0, B.full(), 0, nil, nil, nil, 0
      if seen[s.dev] then B.all = false end seen[s.dev] = true
    end
    local k = B.pick - 1
    if k == 0 or K.party.on then repeat k = R(1, 5) until k ~= B.k end
    Z.clear(); B.k = k
    local hitters = B.all and n or 1
    B.max = math.floor(hitters * 48 * (K.party.on and 6 or set().long) * (hitters > 1 and 1.08 or 1) / 10 + 0.5) * 10
    B.hp, B.shown, B.trail = B.max, 0, B.max
    B.n, B.kos, B.shots, B.floats, B.who, B.q, B.was = 0, 0, {}, {}, nil, nil, false
    B.phase, B.t, B.x, B.act, B.actT = "intro", 0, 640, "idle", 0
    S.hush(); S.play("whoosh"); S.talk(4, 0.9, "b_" .. k)
  end
  function B.enter()
    if K.party.on then return start() end
    B.phase, B.t, B.row, B.act, B.actT = "setup", 0, 3, "idle", 0
  end
  local function act(a) B.act, B.actT = a, 0 end
  local function float(x, y, text, c, big) B.floats[#B.floats + 1] = { x = x, y = y, text = text, c = c, t = 0, big = big } end
  local function spotFor(i) local n = #seats(); local w = math.min(160, 1180 / n); return 640 + (i - (n + 1) / 2) * w, w end
  -- How many down at once loses it: everybody, or most of a big team.
  local function limit() local n = #seats(); return n < 5 and n or math.ceil(n * 0.75) end
  local function down() local n = 0; for _, s in ipairs(seats()) do if s.hearts <= 0 then n = n + 1 end end return n end

  ------------------------------------------------------------- a question
  local function ask()
    B.n = B.n + 1
    B.who = nil
    if not B.all then B.who = (B.n - 1) % #seats() + 1 end
    local a = set().ask
    local d = a[B.rage() and 3 or B.hp <= B.max * 0.66 and 2 or 1]
    if d == 2 and R(4) == 1 then d = 1 elseif d == 3 and R(3) == 1 then d = 2 end
    B.big = B.n % 4 == 0
    local q = P.draw(nil, d, 0, nil, 90)                   -- short ones, words only
    q.boss, q.intro, q.read = true, 0.01, K.beat(1.8); q.wait = q.read
    B.q, B.phase, B.t, B.left, B.picks, B.count = q, "ask", 0, total(), {}, 0
    for _, s in ipairs(seats()) do s.act, s.gain, s.ok = nil, nil, nil end
    act(B.big and "charge" or "idle"); S.play("say")
    if B.big then S.play("roar"); S.talk(3, 0.3, "bigone") else S.talk(2, 0.2, "c_" .. q.cat) end
  end
  -- Works out what happens next, then it's all played out by update.
  local function reveal()
    local q = B.q
    q.show = true; B.phase, B.t = "reveal", 0
    local hits, misses, up = {}, {}, 0
    for i, s in ipairs(seats()) do if playing(i) then
      local p = B.picks[i]
      s.ok = p ~= nil and p.i == q.correct
      K.tally(i, s.ok, q.cat, p and p.at)
      if s.hearts > 0 then up = up + 1 end
      if s.ok then hits[#hits + 1] = i else misses[#misses + 1] = i end
    end end
    S.verdict(#hits > 0, #misses > 0, due(), 0.2)
    B.team = not B.who and up > 1 and #misses == 0 and up == #seats()
    B.plan, B.done = {}, 0
    local at = 0.45
    for _, i in ipairs(hits) do
      local s = seats()[i]
      s.run = s.run + 1
      if s.hearts <= 0 then B.plan[#B.plan + 1] = { at = at, up = i }
      else
        local p = B.picks[i]
        local dmg = (50 + 12 * q.d) * (0.7 + 0.5 * math.max(0, 1 - p.at / total())) * (B.team and 1.5 or 1)
        B.plan[#B.plan + 1] = { at = at, hit = i, dmg = math.floor(dmg / 5 + 0.5) * 5 }
      end
      at = at + (#hits > 4 and 0.14 or 0.22)
      if s.run % 3 == 0 then                               -- three in a row: a heart for whoever needs it most
        local low; for k, o in ipairs(seats()) do if o.hearts < B.full() and (not low or o.hearts < seats()[low].hearts) then low = k end end
        if low then B.plan[#B.plan + 1] = { at = at + 0.55, heal = low, from = i } end
      end
    end
    for _, i in ipairs(misses) do seats()[i].run = 0 end
    B.after = at + (#hits > 0 and 0.75 or 0)               -- when it's the monster's turn
    B.struck, B.misses = false, misses
  end
  local GLOWS = { bat = A.hex "B050E0", page = A.hex "F0E8D0", ink = A.hex "3090B0", ice = A.hex "C0F0FF", blot = A.hex "5060C0" }
  local function hurtPlayer(i)
    local s = seats()[i]
    local x = spotFor(i)
    FX.burst(x, 610, GLOWS[Z.list[B.k].throws], { n = 16, speed = 320, life = 0.6, size = 8, shape = "square" }); FX.shake(B.big and 12 or 7); S.play("snow", 1); K.rumble(i, B.big and 1 or 0.7, 0.35)
    if s.hearts <= 0 then return end
    local lose = math.min(s.hearts, B.big and 2 or 1)
    s.hearts = s.hearts - lose; s.act, s.actT = "hit", B.t; s.lost = K.time()
    float(x, 560, "-" .. lose, C.bad)
    if s.hearts <= 0 then s.kos = s.kos + 1; B.kos = B.kos + 1; s.act = "fall"; S.talk(3, 0.5, K.called(i), "down") end
  end
  local function harm(h)
    local s = seats()[h.hit]
    B.hp = math.max(0, B.hp - h.dmg); s.pts = s.pts + h.dmg
    if B.act ~= "beat" then act("hurt") end
    S.play("hit"); FX.shake(B.team and 9 or 5)
    local x, y = B.x + R(-90, 90), 330 + R(-70, 70)
    FX.burst(x, y, A.pc[h.hit], { n = 18, speed = 380, life = 0.6, size = 9, shape = "star", colors = { A.pc[h.hit], C.snow, C.sun } }); FX.ring(x, y, A.pc[h.hit], 90, 0.35, 8)
    float(x, y - 40, tostring(h.dmg), A.pc[h.hit], true)
    if B.rage() and not B.was and B.hp > 0 then B.was = "due" end
  end
  local function finish()
    local win, best = {}, -1
    for i, s in ipairs(seats()) do if s.pts > best then best, win = s.pts, { i } elseif s.pts == best then win[#win + 1] = i end end
    B.top = win
    if K.party.on then return K.go(K.results, win, B) end
    local all = {}; for i in ipairs(seats()) do all[i] = i end
    local most = {}; for k, i in ipairs(win) do most[k] = A.names[i] end
    local why = B.n .. (B.n == 1 and " question" or " questions") .. (#seats() > 1 and ". Most damage: " .. table.concat(most, " and ") or "")
    K.go(K.results, B.won and all or {}, B, nil, nil, why, B.won and who() .. " is beaten!" or who() .. " wins this time")
  end
  local function over(won)
    B.won, B.phase, B.t, B.boom = won, "over", 0, 0
    if won then
      act("beat"); S.play("boom"); S.talk(4, 1.1, "bosswin"); FX.flash(C.snow, 0.5)
      if not K.party.on then B.beaten[B.k] = math.max(B.beaten[B.k], B.level); save() end
    else act("laugh"); S.play("roar"); S.talk(4, 0.7, "bosslose") end
    for _, s in ipairs(seats()) do s.act = won and "happy" or "down"; s.actT = 0 end
  end
  local function fight()                                   -- everything that's due by now
    for _, h in ipairs(B.plan) do
      if not h.on and B.t >= h.at then
        h.on = true
        local i = h.hit or h.up or h.heal
        local s = seats()[i]
        if h.hit then
          s.act, s.actT = "jump", B.t
          B.shots[#B.shots + 1] = { i = i, t = 0, h = h, dx = R(-70, 70), dy = R(-60, 60) }; S.play("whoosh", 0.7)
        elseif h.up then s.hearts = 1; s.act, s.actT = "happy", B.t; S.play("heal"); float((spotFor(i)), 560, "Back up!", C.good); K.cheer(i, true); if R(2) == 1 then S.talk(2, 0.3, K.called(i), "up") end
        else
          local was = s.hearts; s.hearts = math.min(B.full(), s.hearts + 1)
          if was == 0 then s.act, s.actT = "happy", B.t end
          S.play("heal"); float((spotFor(i)), 560, "+1", C.good); K.cheer(i, true)
        end
      end
    end
  end
  function B.update(dt)
    B.t, B.actT = B.t + dt, B.actT + dt
    if B.phase == "setup" then return end
    local to = (B.phase == "ask" or B.phase == "reveal") and 300 or 640
    B.x = B.x + (to - B.x) * math.min(1, dt * 7)
    B.shown = B.phase == "intro" and B.max * ease((B.t - 0.9) / 1.2) or B.shown + (B.hp - B.shown) * math.min(1, dt * 14)
    if B.trail > B.hp then B.trail = math.max(B.hp, B.trail - dt * B.max * 0.16) end
    for k = #B.floats, 1, -1 do B.floats[k].t = B.floats[k].t + dt; if B.floats[k].t > 1.1 then table.remove(B.floats, k) end end
    for k = #B.shots, 1, -1 do
      local q = B.shots[k]; q.t = q.t + dt
      if q.t >= 0.36 then table.remove(B.shots, k); if q.h then harm(q.h) else hurtPlayer(q.i) end end
    end
    if B.act == "hurt" and B.actT > 0.35 or B.act == "roar" and B.actT > 1.1 or B.act == "strike" and B.actT > 0.95 then act("idle") end
    if B.phase == "intro" then
      if B.t > 0.45 and B.act == "idle" and not B.said then B.said = true; act("roar"); S.play("roar"); FX.shake(10) end
      if B.t > 3 + K.beat(0.6) then B.said = nil; ask() end
    elseif B.phase == "ask" then
      if B.q.wait > 0 then local w = B.q.wait; B.q.wait = w - dt; B.t = 0; if B.q.wait <= 0 then S.play("go"); B.q.goAt = K.time() end return end
      local before = math.ceil(B.left); B.left = B.left - dt
      if B.left < 3 and math.ceil(B.left) ~= before and B.left > 0 then S.play("tick") end
      if B.left <= 0 then reveal() end
    elseif B.phase == "reveal" then if B.t > K.beat(1.7) + 0.3 then B.phase, B.t = "fight", 0; if B.act == "charge" and #B.misses == 0 then act("idle") end end
    elseif B.phase == "fight" then
      fight()
      if B.team and not B.called and B.t > 0.3 then B.called = true; S.talk(3, 0, "teamhit"); FX.flash(C.sun, 0.25) end
      if B.hp <= 0 and #B.shots == 0 then B.called = nil; return over(true) end
      if B.t < B.after then return end
      if B.was == "due" then B.was = true; act("roar"); S.play("roar"); FX.shake(9); S.talk(3, 0.2, "rage"); B.after = B.t + 1.3; return end
      if not B.struck then
        B.struck = true
        if #B.misses == 0 then B.rest = B.t + (B.big and 1.0 or 0.35); if B.big then S.talk(3, 0, "blocked"); float(B.x, 250, "Blocked!", C.good, true); act("hurt") end
        else act("strike"); S.play("whoosh"); B.rest = B.t + 2.1; for k, i in ipairs(B.misses) do local n = B.misses; FX.after(0.3 + k * 0.08, function() if K.boss.phase == "fight" then B.shots[#B.shots + 1] = { i = i, t = 0 } end end) end end
      elseif B.t > B.rest then
        B.called = nil
        if down() >= limit() then return over(false) end
        if B.act == "idle" and #B.misses == due() and due() > 1 and not B.mock then B.mock = true; act("laugh"); B.rest = B.t + 0.9; return end
        B.mock = nil; ask()
      end
    elseif B.phase == "over" then
      if B.won then
        A.cheer = 1; B.boom = B.boom - dt
        if B.boom <= 0 and B.t < 2.2 then B.boom = 0.16; local x, y = 640 + R(-170, 170), 180 + R(0, 300); FX.burst(x, y, C.sun, { n = 20, speed = 360, life = 0.7, size = 10, shape = "spark", colors = { C.sun, C.hot, C.snow, Z.list[B.k].c } }); FX.ring(x, y, C.sun, 100, 0.35, 8); FX.shake(6); S.play("hit", 0.8) end
      end
      if B.t > 4 + K.beat(0.6) then finish() end
    end
    for _, s in ipairs(seats()) do                         -- back to standing about
      if s.act == "jump" and B.t - s.actT > 1.1 then s.act, s.actT = "happy", B.t
      elseif s.act == "hit" and B.t - s.actT > 0.5 then s.act = "sad" elseif s.act == "fall" and B.t - s.actT > 0.6 then s.act = "down" end
    end
  end

  ------------------------------------------------------------- the buttons
  local function rows()
    return {
      { "Monster", { "Surprise", "Clock", "Books", "Kraken", "Ice", "Blank" }, B.pick, function(k) B.pick = k end },
      { "Strength", { "Gentle", "Normal", "Brutal" }, B.level, function(k) B.level = k end },
    }
  end
  local function begin() save(); start() end
  function B.press(dev, kind, v, p)
    if B.phase == "setup" then return K.setupPress(B, rows(), begin, kind, v) end
    if B.phase == "intro" and kind == "face" and v == "right" and B.t > 1.2 then B.said = nil; return ask() end
    if B.phase == "over" and kind == "face" and v == "right" and B.t > 2.4 then return finish() end
    if B.phase ~= "ask" or B.q.wait > 0 or B.t < 0.05 then return end
    local a = K.answerFrom(kind, v, p)
    if not a then return end
    for i, s in ipairs(seats()) do
      if (s.dev == dev or dev == "touch" and due() == 1) and playing(i) and not B.picks[i] then
        B.count = B.count + 1; B.picks[i] = { i = a, at = total() - B.left }; K.buzz(i)
        if B.count == due() then reveal() end
        return
      end
    end
  end
  function B.hostAt() if B.phase == "setup" then return "none" end return "side" end

  ------------------------------------------------------------- drawing
  local HEART = { 1, 0, 2, 1, 4, 0, 2, 1, 0, 1, 7, 2, 1, 3, 5, 1, 2, 4, 3, 1, 3, 5, 1, 1 }
  local STAR = { 3, 0, 1, 7, 0, 3, 7, 1, 2, 2, 3, 3, 1, 1, 1, 1, 5, 1, 1, 1, 1, 5, 1, 1, 5, 5, 1, 1 }
  local SHAPE = {                                          -- what each monster throws, in little blocks
    bat = { 3, 2, 3, 3, 0, 0, 1, 2, 1, 1, 2, 2, 8, 0, 1, 2, 6, 1, 2, 2 }, page = { 1, 0, 6, 8, 0, 1, 8, 6 }, ink = { 2, 0, 4, 8, 0, 2, 8, 4, 1, 1, 6, 6 },
    ice = { 2, 0, 4, 3, 3, 3, 2, 4, 3, 7, 1, 2 }, blot = { 1, 0, 5, 7, 0, 1, 8, 4, 6, 6, 2, 2 },
  }
  local function glyph(p, x, y, s, c, a) A.col(c, a); for i = 1, #p, 4 do A.rect("fill", x + p[i] * s, y + p[i + 1] * s, p[i + 2] * s, p[i + 3] * s) end end
  local function chunky(p, x, y, s, c) for dx = -1, 1 do for dy = -1, 1 do glyph(p, x + dx * s, y + dy * s, s, C.ink) end end glyph(p, x, y, s, c) end
  local function bar(x, y, w)
    local rage = B.rage()
    A.fit(who(), x + (K.touch.on and 32 or 0), y - 46, w - (K.touch.on and 122 or 90), 44, "display", 38, rage and C.hot or Z.list[B.k].c, "left", 18)
    A.text(math.max(0, math.ceil(B.shown)) .. "", x + w - 120, y - 38, 120, "display", 28, C.snow, "right")
    A.col(C.ink); A.rect("fill", x - 4, y - 4, w + 8, 30); A.col(C.slate); A.rect("fill", x, y, w, 22)
    A.col(C.snow, 0.9); A.rect("fill", x, y, w * B.trail / B.max, 22)
    local c = rage and C.hot or B.shown < B.max * 0.66 and C.sun or C.good
    A.col(c); A.rect("fill", x, y, w * math.max(0, B.shown) / B.max, 22); A.col(C.snow, 0.35); A.rect("fill", x, y, w * math.max(0, B.shown) / B.max, 6)
    A.col(C.ink, 0.8); for k = 1, 2 do A.rect("fill", x + w * k / 3 - 1, y, 3, 22) end
  end
  -- A dark strip behind big words, soft at both ends.
  local function band(y, h, k)
    local c, o = { 0.01, 0.025, 0.045, 0.88 * k }, { 0.01, 0.025, 0.045, 0 }
    A.gradient(0, y, 260, y, 260, y + h, 0, y + h, o, c, c, o); A.gradient(260, y, 1020, y, 1020, y + h, 260, y + h, c, c, c, c); A.gradient(1020, y, 1280, y, 1280, y + h, 1020, y + h, c, o, o, c)
  end
  function B.draw()
    local t = K.time()
    if B.phase == "setup" then
      local s = SET[B.level]
      local h = B.full()
      K.setupDraw(B, rows(), begin, "Boss Battle", "One team, one monster. Right answers hit it. Wrong ones let it hit you.",
        ({ "Easier questions and " .. h .. " hearts each.", h .. " hearts each. Questions get harder as it gets angrier.", h .. " hearts each, hard questions and a tougher monster." })[B.level] .. " Knocked out? Answer right to get back up. " .. (#seats() == 1 and "Three right in a row heals a heart." or "Don't let " .. (#seats() < 5 and (#seats() == 2 and "both" or "all " .. #seats()) or limit()) .. " of you be down at once!"))
      local k = B.pick > 1 and B.pick - 1 or math.floor(t / 1.6) % 5 + 1
      A.spot(1050, 590, 380, 420, Z.list[k].c, 0.3); Z.draw(k, "idle", 1050, 586, 3, t)
      A.fit(Z.list[k].name, 860, 596, 380, 44, "display", 36, Z.list[k].c, "center", 18)
      A.text(B.beaten[k] > 0 and "Beaten on " .. SET[B.beaten[k]][1] or "Not beaten yet", 860, 642, 380, "body", 20, B.beaten[k] > 0 and C.good or C.mist, "center")
      return
    end
    A.stage(t, B.rage() and 0.75 or 0.15 + 0.4 * B.heat01())
    local list = seats()
    local x, feet = B.x, 532
    local rise = B.phase == "intro" and (1 - ease(B.t / 0.8)) * 420 or 0
    A.spot(x, feet, 430, 440, Z.list[B.k].c, 0.22)
    local sx = B.act == "hurt" and math.sin(t * 60) * 5 or 0
    if B.phase == "ask" and B.big then A.col(C.hot, 0.14 + 0.1 * math.sin(t * 12)); g.circle("fill", x, 340, 210 + 8 * math.sin(t * 9)) end
    Z.draw(B.k, B.act, x + sx, feet + rise, 4, B.act == "idle" and t or B.actT, B.rage(), B.act == "beat")
    local asking = B.phase == "ask" or B.phase == "reveal"
    if B.phase ~= "over" or not B.won then bar(math.max(44, x - 256), 74, 512) end
    if asking then
      if B.big and B.phase == "ask" then K.flag(170, 104, 260, "Big attack: lose 2 hearts", C.hot) end
      K.drawQuestion(B.q, B.left, total(), B.picks)
    end
    -- the team
    A.col(C.ink, 0.72); g.rectangle("fill", 30, 536, 1220, 178, 12)
    for i, s in ipairs(list) do
      local px, w = spotFor(i)
      local now = asking and B.who == i
      if now then A.spot(px, 662, math.min(150, w), 150, A.pc[i], 0.5) end
      local z = #list <= 4 and 1.25 or 1.05
      local mood = s.act
      if not mood then mood = s.hearts <= 0 and "down" or B.phase == "reveal" and playing(i) and (s.ok and "cheer" or "scared") or B.big and asking and not B.picks[i] and "scared" or B.phase == "intro" and B.t > 0.45 and B.t < 1.8 and "scared" or nil end
      if B.phase == "reveal" and s.hearts <= 0 then mood = s.ok and "cheer" or "down" end
      A.climber(i, px, 664, z, mood, t + i)
      A.fit(A.names[i], px - w / 2 + 4, 666, w - 8, 24, "display", 21, s.hearts <= 0 and C.mist or A.pc[i], "center", 10)
      local full = B.full()
      local hs = math.min(2.6, (w - 14) / full / 8)
      for h = 1, full do
        local hx = px + (h - (full + 1) / 2) * hs * 8 - 3.5 * hs
        local pop = h > s.hearts and s.lost and math.max(0, 1 - (t - s.lost) * 1.8) or 0
        glyph(HEART, hx, 692 - pop * 16, hs, h <= s.hearts and C.hot or pop > 0 and C.snow or C.slate, h <= s.hearts and 1 or math.max(0.8, pop))
      end
      if B.phase == "ask" and B.picks[i] then A.col(C.sun); g.circle("fill", px + math.min(46, w / 2 - 14), 590, 14); A.tick(px + math.min(46, w / 2 - 14), 590, 12, C.ink) end
      if s.run >= 1 and B.phase ~= "over" then for r = 1, s.run % 3 == 0 and 3 or s.run % 3 do A.col(C.good); A.rect("fill", px - math.min(62, w / 2 - 6), 650 - (r - 1) * 12, 9, 9) end end
    end
    for _, q in ipairs(B.shots) do                         -- things in the air
      local k = math.max(0, math.min(1, q.t / 0.36))
      local px = spotFor(q.i)
      if q.h then
        local ex, ey = B.x + q.dx, 330 + q.dy
        local cx, cy = px + (ex - px) * k, 600 + (ey - 600) * k - math.sin(k * math.pi) * 90
        local s = B.team and 7 or 5
        g.push(); g.translate(cx, cy); g.rotate(math.floor(t * 16) * math.pi / 4); chunky(STAR, -3.5 * s, -3.5 * s, s, A.pc[q.i]); g.pop()
        if math.random() < 0.7 then FX.dot(cx, cy, 0, 30, 0.35, 7, A.pc[q.i], "square", 60) end
      else
        local sxx, sy = B.x + (px - B.x) * 0.2, 330
        local cx, cy = sxx + (px - sxx) * k, sy + (610 - sy) * k * k
        local s = B.big and 7 or 5; chunky(SHAPE[Z.list[B.k].throws], cx - 4 * s, cy - 4 * s, s, GLOWS[Z.list[B.k].throws])
      end
    end
    for _, f in ipairs(B.floats) do
      local k = f.t / 1.1
      local z = 1 + 0.5 * math.max(0, 1 - f.t * 7)
      g.push(); g.translate(f.x, f.y - ease(k) * 46); g.scale(z)
      for _, o in ipairs { { -3, 0 }, { 3, 0 }, { 0, -3 }, { 0, 3 } } do A.text(f.text, -200 + o[1], -30 + o[2], 400, "display", f.big and 54 or 36, C.ink, "center", math.min(1, (1 - k) * 3)) end
      A.text(f.text, -200, -30, 400, "display", f.big and 54 or 36, f.c, "center", math.min(1, (1 - k) * 3)); g.pop()
    end
    if B.phase == "intro" then
      local k = ease((B.t - 0.5) / 0.4)
      band(442, 92, k)
      A.fit(who(), 60 - (1 - k) * 700, 440, 1160, 92, "display", 92, C.snow, "center", 40)
    elseif B.phase == "fight" and B.team and B.t < 1.2 then
      local k = ease(B.t / 0.2); g.push(); g.translate(640, 470); g.scale(0.6 + 0.4 * k); A.text("Team attack!", -600, -46, 1200, "display", 84, C.sun, "center", math.min(1, (1.2 - B.t) * 4)); g.pop()
    elseif B.phase == "over" then
      local k = ease((B.t - 0.8) / 0.4)
      band(112, 118, k)
      A.fit(B.won and "Monster beaten!" or "The team's down!", 60 + (1 - k) * 900, 116, 1160, 110, "display", 100, B.won and C.sun or C.hot, "center", 40)
      if B.won then A.confetti(B.t) end
    end
    if asking and B.who then A.fit(A.names[B.who] .. "'s turn", 44, 498, 300, 34, "display", 28, A.pc[B.who], "left", 14) end
  end
end
