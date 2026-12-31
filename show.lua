-- The Big Show: a five-round quiz show for 2-8 players or two teams.
-- This file runs the show (setup, scoring, squares, standings, winners).
-- Each round's rules live in their own file in rounds/.
return function(K)
  local A, S, P, C, g = K.A, K.S, K.P, K.C, K.g
  local sh = { K = K, opt = { teams = false, quick = false, style = 1, pick = false }, chosen = {}, src = {}, spots = {}, sides = {}, cats = {}, ci = {} }
  local setup, catpick, intro, rules,  card, live, board, final = {}, {}, {}, {}, {}, {}, {}, {}
  sh.intro = intro
  sh.setup, sh.live, sh.final, sh.board, sh.pick, sh.rules, sh.card = setup, live, final, board, catpick, rules, card
  for _, s in ipairs { intro, rules, card, live, board } do K.inGame[s] = true; s.ownTurn = true end
  final.ownTurn = true
  local FX = K.FX

  local FULL = { "warmup", "trail", "pack", "nearest", "dash" }
  local rounds = {}
  for _, n in ipairs(FULL) do rounds[n] = require("rounds." .. n)(sh, K); K.touch.wrap(rounds[n]) end
  sh.rounds = rounds
  local demos = require("demos")(sh, K)

  ---------------------------------------------------------------- helpers for rounds
  local function seats() return K.seats() end
  function sh.name(sd)
    local n = {}
    for i, m in ipairs(sd.members) do n[i] = A.names[m] end
    if #n > 2 then return n[1] .. "'s team" end
    return table.concat(n, " & ")
  end
  function sh.active(sd) return sd.members[(sd.turn - 1) % #sd.members + 1] end      -- teammates alternate
  function sh.dev(sd) return seats()[sh.active(sd)].dev end
  function sh.rotate(sd) sd.turn = sd.turn + 1 end
  function sh.crowd() return #sh.sides > 4 end                -- rounds shorten their turns for a crowd
  function sh.color(sd) return A.pc[sd.members[1]] end
  function sh.ownPads()
    local seen = {}
    for _, s in ipairs(seats()) do if seen[s.dev] then return false end seen[s.dev] = true end
    return true
  end
  -- Can everyone play at once? "blitz" rounds also follow the host's choice.
  function sh.together(blitz)
    if not sh.ownPads() then return false end
    if not blitz then return true end
    if sh.opt.style == 1 then return love.math.random() < 0.5 end
    return sh.opt.style == 3
  end
  -- Points come first. Every sh.step points earns a square, in the colour of the question
  -- that got you there. If you already have that colour, the square waits for your next
  -- right answer in a new one. Nobody can hold more than sh.cap before the final round.
  function sh.award(sd, pts, cat)
    sd.score = sd.score + pts
    sd.delta, sd.deltaT = pts, K.time()
    if pts <= 0 or sh.last then return end
    if sd.count >= sh.cap then return end
    if sd.score < sd.next then return end
    local c = cat and sh.ci[cat]
    if cat and not c then for i = 1, #sh.cats do if not sd.sq[i] then c = i; break end end end   -- a wild card
    if c and not sd.sq[c] then sh.give(sd, c); sd.next = sd.next + sh.step; sd.ready = sd.score >= sd.next else sd.ready = true end
  end
  function sh.give(sd, c)
    sd.sq[c] = true; sd.count = sd.count + 1
    sd.newSq, sd.sqT = c, K.time(); S.play("stamp")
    if sd.count < #sh.cats then
      S.talk(4, sh.last and 0.3 or 1, K.called(sh.active(sd)), sd.count == #sh.cats - 1 and "onemore" or sh.last and "square1" or "square2")
    end
  end
  -- Questions from one of the six squares' categories (by name), wherever those come from.
  -- pics is how often to use a picture or tune, compared with the setting.
  function sh.draw(label, d, pics)
    local q = P.draw(sh.src[label], d, pics) or P.draw(nil, d, 0)
    q.real, q.cat = q.cat, label                           -- the category it's really from, for player stats
    return q
  end
  function sh.special(kind)
    local o = {}
    for i, c in ipairs(sh.cats) do o[i] = c end
    K.shuffle(o)
    if sh.lastSpecial and #o > 1 and o[1] == sh.lastSpecial then o[1], o[#o] = o[#o], o[1] end
    for try = 1, 2 * #o do                                -- anything new, in any of our categories, before a repeat
      local c = o[(try - 1) % #o + 1]
      local q = P.specialFrom(kind, sh.src[c], try <= #o)
      if q then
        sh.lastSpecial = c
        local n = {}; for k, v in pairs(q) do n[k] = v end
        n.real, n.cat = q.cat, c
        return n
      end
    end
    local n = {}; for k, v in pairs(P.special(kind, {})) do n[k] = v end
    n.cat = "Wild card"
    return n
  end
  -- Faster answers are worth more: full marks at once, half on the buzzer.
  function sh.speed(max, left, total)
    return math.floor(max * (0.5 + 0.5 * math.max(0, math.min(1, left / total))) / 10 + 0.5) * 10
  end
  function sh.tally(sd, ok, cat, secs) K.tally(sh.active(sd), ok, cat, secs) end
  function sh.full()
    local w = {}
    for _, sd in ipairs(sh.sides) do if sd.count == #sh.cats then w[#w + 1] = sd end end
    return w
  end
  -- Most squares, then most points.
  local function ahead(a, b)
    if a.count ~= b.count then return a.count > b.count end
    if a.score ~= b.score then return a.score > b.score end
    return a.i < b.i
  end
  local function best(list)
    local o, w = {}, {}
    for i, sd in ipairs(list) do o[i] = sd end
    table.sort(o, ahead)
    for _, sd in ipairs(o) do if sd.count == o[1].count and sd.score == o[1].score then w[#w + 1] = sd end end
    return w, o
  end
  -- Rounds call this between questions. A full box ends the show on the spot.
  function sh.checkpoint(continue)
    local w = sh.full()
    if #w > 0 then return K.go(final, best(w), "All six squares!") end
    continue()
  end
  function sh.finishRound()
    local w = sh.full()
    if #w > 0 then return K.go(final, best(w), "All six squares!") end
    K.go(board)
  end
  -- Sides in order of score, lowest first, so whoever is behind picks first.
  function sh.lowFirst()
    local o = {}
    for i, sd in ipairs(sh.sides) do o[i] = sd end
    table.sort(o, function(a, b) if a.score ~= b.score then return a.score < b.score end return a.i < b.i end)
    return o
  end
  function sh.catSet() local t = {}; for _, c in ipairs(sh.cats) do t[c] = true end return t end

  ---------------------------------------------------------------- shared drawing
  local wipe = -9
  local function drawWipe()
    local k = (K.time() - wipe) / 0.5
    if k >= 1 then return end
    local x = -200 + k * 1700
    A.col(C.snow); g.rectangle("fill", x, 0, 1700, 720)
    for i = 0, 5 do g.polygon("fill", x, i * 120, x - 90, i * 120 + 60, x, i * 120 + 120) end
  end
  local function enterWipe() wipe = K.time(); S.play("whoosh") end
  -- A box of six squares, three across. s is the size of one square; x, y is the top left.
  function sh.boxSize(s) local gap = math.max(2, s * 0.16); local cols = math.min(3, #sh.cats); return cols * s + (cols + 1) * gap, math.ceil(#sh.cats / 3) * (s + gap) + gap, gap end
  function sh.cell(x, y, s, c) local gap = math.max(2, s * 0.16); return x + gap + (c - 1) % 3 * (s + gap), y + gap + math.floor((c - 1) / 3) * (s + gap) end
  function sh.square(x, y, s, col, on, a)
    a = a or 1
    if on then
      A.col(col, a); g.rectangle("fill", x, y, s, s, 3)
      g.setColor(1, 1, 1, 0.28 * a); g.rectangle("fill", x, y, s, s * 0.42, 3)
    else
      A.col(col, 0.14 * a); g.rectangle("fill", x, y, s, s, 3)
      A.col(col, 0.55 * a); g.setLineWidth(math.max(1.5, s * 0.06)); g.rectangle("line", x + 1, y + 1, s - 2, s - 2, 3)
    end
  end
  function sh.box(sd, x, y, s)
    local w, h = sh.boxSize(s)
    A.col(C.ink); g.rectangle("fill", x, y, w, h, 5)
    A.col(C.snow, 0.5); g.setLineWidth(math.max(1.5, s * 0.07)); g.rectangle("line", x, y, w, h, 5)
    for c = 1, #sh.cats do
      local cx, cy = sh.cell(x, y, s, c)
      local flying = sd.newSq == c and K.time() - sd.sqT < 0.95
      sh.square(cx, cy, s, K.catColor(sh.cats[c]), sd.sq[c] and not flying)
    end
  end
  -- A new square drops into the box from above.
  function sh.fly(sd, x, y, s)
    local k = sd.newSq and (K.time() - sd.sqT) / 0.95
    if not k then return end
    local cx, cy = sh.cell(x, y, s, sd.newSq)
    if k >= 1 then
      if sd.landing == sd.sqT then
        sd.landing = nil
        local col = K.catColor(sh.cats[sd.newSq])
        FX.burst(cx + s / 2, cy + s / 2, col, { n = 26, speed = 360, life = 0.8, size = 8, colors = { col, C.snow } })
        FX.ring(cx + s / 2, cy + s / 2, col, 110, 0.5, 9); FX.shake(5); A.cheer = 1
      end
      return
    end
    local e = k < 0.45 and 0 or ((k - 0.45) / 0.55) ^ 2
    local big = math.min(1, k * 6) * 84
    local size = big + (s - big) * e
    local fx, fy = x + sh.boxSize(s) / 2, y - 90 - s
    local px, py = fx + (cx + s / 2 - fx) * e, fy + (cy + s / 2 - fy) * e
    A.col(C.ink, 0.6); g.rectangle("fill", px - size / 2 - 5, py - size / 2 - 5, size + 10, size + 10, 6)
    local col = K.catColor(sh.cats[sd.newSq])
    sh.square(px - size / 2, py - size / 2, size, col, true)
    if sd.i then                                           -- a trail on the way down, and a burst when it lands
      if k > 0.45 then sd.landing = sd.sqT; FX.dot(px + (love.math.random() - 0.5) * size, py, 0, -30, 0.45, 4 + size * 0.1, col, "square", 0)
      elseif k > 0.05 and k < 0.35 and love.math.random() < 0.4 then FX.dot(px, py, (love.math.random() - 0.5) * 260, (love.math.random() - 0.5) * 260, 0.5, 7, C.snow, "star", 0) end
    end
  end
  -- How far to the next square: a fraction, and words for it.
  function sh.toNext(sd)
    if sd.count >= #sh.cats then return 1, "Full!" end
    if sh.last then return sd.count / #sh.cats, (#sh.cats - sd.count) .. (#sh.cats - sd.count == 1 and " square" or " squares") .. " to win" end
    if sd.count >= sh.cap then return 1, "Max for now" end
    if sd.ready then return 1, "New colour!" end
    return math.max(0, 1 - (sd.next - sd.score) / sh.step), sd.next - sd.score .. " to next square"
  end
  -- Contestants along the bottom. o.lock / o.mood / o.active / o.note are keyed by side number.
  -- Each side's box always sits above their name, and nothing is drawn over it.
  function sh.podiums(o)
    o = o or {}
    local n = #sh.sides
    local crowd = n > 4
    local w = math.min(300, 1220 / n - 12)
    local s = crowd and 19 or 25                           -- size of one square
    local bw, bh = sh.boxSize(s)
    local spot = {}
    for i, sd in ipairs(sh.sides) do
      local x = 640 + (i - (n + 1) / 2) * (w + 12)
      local l, c = x - w / 2, sh.color(sd)
      local bx, by = l + w - bw - 6, 622 - bh
      local room = w - bw - 14                             -- the contestants stand beside the box
      local mid = l + 4 + room / 2
      spot[i] = { bx, by, x }
      if o.active == i then A.col(c, 0.22); g.polygon("fill", x - 30, 520, x + 30, 520, x + w / 2, 626, l, 626) end
      local gap = math.min(62, room / #sd.members)
      for k, m in ipairs(sd.members) do
        local on = #sd.members == 1 or sh.active(sd) == m
        local size = math.min(on and 1.12 or 0.85, (gap + (on and 14 or 4)) / 62)
        A.climber(m, mid + (k - (#sd.members + 1) / 2) * gap, 630, size, o.mood and o.mood[i], K.time() + i)
        sh.spots[m] = mid + (k - (#sd.members + 1) / 2) * gap
      end
      sh.box(sd, bx, by, s)
      K.panel(l, 624, w, 88, C.deep, 0.97, 14)
      A.col(c); g.rectangle("fill", l, 624, w, 6, 4)
      local frac, words = sh.toNext(sd)
      local note = o.note and o.note[i]
      local tone = note and C.sun or sd.ready and C.good or C.mist
      local points = tostring(math.floor(sd.shown + 0.5))
      if crowd then                                        -- narrow: everything stacked
        A.fit(sh.name(sd), l + 6, 631, w - 12, 26, "display", 22, c, "center", 12)
        A.text(points, l, 655, w, "display", 25, C.snow, "center")
        if note then A.fit(note, l + 6, 684, w - 12, 24, "body", 17, tone, "center", 10) end
      else
        A.fit(sh.name(sd), l + 14, 632, w - 128, 32, "display", 26, c, "left", 14)
        A.text(points, l + w - 112, 631, 98, "display", 29, C.snow, "right")
        A.fit(note or words, l + 14, 663, w - 28, 24, "body", 18, tone, "left", 11)
      end
      if not (crowd and note) then
        A.col(C.slate); g.rectangle("fill", l + 14, 694, w - 28, 8); A.col(sd.ready and C.good or C.sun); g.rectangle("fill", l + 14, 694, (w - 28) * frac, 8)
      end
      local dt = sd.delta and K.time() - sd.deltaT or 9
      if dt < 1.5 and sd.delta ~= 0 then A.text("+" .. sd.delta, mid - 60, 540 - dt * 14, 120, "display", 28, C.good, "center", 1 - dt / 1.5) end
      if o.lock and o.lock[i] then A.col(C.sun); g.circle("fill", l + 14, 570, 14); A.tick(l + 14, 570, 12, C.ink) end
      if o.pips then                                       -- right answers so far in a race
        local t, d = o.pips.of, math.min(24, (w - 16) / o.pips.of)
        A.col(C.ink, 0.85); g.rectangle("fill", x - t * d / 2 - 8, 512, t * d + 16, 28)
        for k = 1, t do A.col((o.pips[i] or 0) >= k and c or C.slate); g.circle("fill", x + (k - (t + 1) / 2) * d, 526, d * 0.36) end
      end
    end
    for i, sd in ipairs(sh.sides) do                       -- squares just won, on top of everyone
      sh.fly(sd, spot[i][1], spot[i][2], s)
      if sd.newSq and K.time() - sd.sqT < 2.8 then
        A.col(K.catColor(sh.cats[sd.newSq])); g.rectangle("fill", spot[i][3] - w / 2, 524, w, 28)
        A.fit(sh.cats[sd.newSq], spot[i][3] - w / 2 + 6, 524, w - 12, 28, "display", 21, C.ink, "center", 10)
      end
    end
  end
  function sh.header(text, sub, y, h)
    K.panel(90, y or 34, 1100, h or 100, C.ink, 0.94, 20)
    A.fit(text, 120, (y or 34) + 8, 1040, (h or 100) - (sub and 44 or 16), "body", 36, C.snow, "center", 20)
    if sub then A.text(sub, 120, (y or 34) + (h or 100) - 36, 1040, "body", 20, C.sun, "center") end
  end
  function sh.bar(left, total, y, c)
    A.col(C.slate); g.rectangle("fill", 110, y, 1060, 10, 5)
    A.col(left < 5 and C.hot or c or C.sun); g.rectangle("fill", 110, y, 1060 * math.max(0, math.min(1, left / total)), 10, 5)
  end
  function sh.tick(before, after) if after < 3 and after > 0 and math.ceil(before) ~= math.ceil(after) then S.play("tick") end end
  local function ease(dt) for _, sd in ipairs(sh.sides) do sd.shown = sd.shown + (sd.score - sd.shown) * math.min(1, dt * 6) end end

  ---------------------------------------------------------------- setup
  local STYLE = { "Surprise us", "Taking turns, lowest first", "Everyone at once" }
  function setup.enter() sh.recheck(); setup.i = 1; setup.msg = nil; if #seats() < 4 then sh.opt.teams = false end end
  -- name, choices, the one that's on, and what it means
  local function rows()
    local o = sh.opt
    return {
      { "Players", { "Solo", "Two teams" }, o.teams and 2 or 1, o.teams and "Each team fills one box together." or "Everyone fills a box of their own." },
      { "Length", { "Full, 5 rounds", "Quick, 3 rounds" }, o.quick and 2 or 1, o.quick and "The Warm-Up, one round in the middle, then the race." or "The whole show. Four rounds for points, then the race." },
      { "Rounds 3 and 4", { "Surprise us", "Take turns", "All at once" }, o.style, ({ "Some of each.", "One player at a time, lowest score first.", "Everybody plays together." })[o.style] },
      { "Categories", { "Random six", "We'll choose" }, o.pick and 2 or 1, o.pick and (#sh.chosen > 0 and #sh.chosen .. " chosen" .. (#sh.chosen < 6 and ", the rest random. " or ". ") or "") .. "You'll pick them next." or "Six at random from the ones you've switched on." },
      { "Challenge", P.LEVELS, P.level, ({ "Mostly easy, with a few to think about.", "Easy, medium and hard, building as you go.", "Nothing but the hard ones." })[P.level] },
      { "Pictures and tunes", P.PICS, P.pics, ({ "Words only.", "A picture or a tune now and then.", "Nearly half the questions have a picture or a tune." })[P.pics] },
    }
  end
  local function set(i, k)                                 -- k counts from 1
    local o = sh.opt
    setup.msg = nil
    if i == 1 then
      if #seats() < 4 then if k == 2 then setup.msg = "Teams need at least four players."; S.play("no") end return end
      o.teams = k == 2
    elseif i == 2 then o.quick = k == 2
    elseif i == 3 then o.style = k
    elseif i == 4 then o.pick = k == 2; sh.saveChoice()
    elseif i == 5 then K.setLevel(k)
    else K.setPics(k - P.pics) end
    S.play("move")
  end
  function setup.change(d) local r = rows()[setup.i]; set(setup.i, (r[3] - 1 + d) % #r[2] + 1) end
  function setup.press(_, kind, v)
    if kind == "nav" then
      if v == "up" then setup.i = (setup.i - 2) % 6 + 1; S.play("move") elseif v == "down" then setup.i = setup.i % 6 + 1; S.play("move")
      else setup.change(v == "left" and -1 or 1) end
    elseif v == "right" then
      S.play("ok")
      if sh.opt.pick then K.go(catpick) else sh.begin() end
    elseif v == "bottom" then S.play("move"); K.go(K.modes) end
  end
  function setup.draw()
    A.stage(K.time()); K.header("Set up the show")
    local list = rows()
    for i, r in ipairs(list) do
      K.choice(50, 112 + (i - 1) * 74, 790, 64, r[1], r[2], r[3], setup.i == i, function(k) setup.i = i; set(i, k) end)
    end
    local r = list[setup.i]
    K.explain(r[1], r[4], 112, 434)
    local t = K.time()
    if setup.i ~= 4 or not sh.opt.pick or #sh.chosen == 0 then
      local lit = math.floor(t / 0.6) % 9
      for c = 1, 6 do sh.square(952 + (c - 1) % 3 * 68, 340 + math.floor((c - 1) / 3) * 68, 60, A.hex(({ "FFC83D", "FF6060", "2ED3B7", "4FA8FF", "B77BFF", "FF9340" })[c]), c <= lit) end
    else for c = 1, math.min(6, #sh.chosen) do A.fit(sh.chosen[c], 896, 312 + (c - 1) * 36, 310, 32, "display", 25, K.catColor(sh.chosen[c]), "left", 14) end end
    if setup.msg then A.text(setup.msg, 54, 562, 1100, "body", 24, C.sun)
    elseif not sh.ownPads() then A.text("You're sharing a controller, so every round will be played one at a time.", 54, 562, 1100, "body", 22, C.sun) end
    A.col(C.ink, 0.8); g.rectangle("fill", 36, 608, 500, 60, 10)
    K.hint(K.hint(50, 618, "right", sh.opt.pick and "Choose categories" or "Start the show"), 618, "bottom", "Back")
  end

  ---------------------------------------------------------------- choosing categories
  -- Each square can be a category, a whole question pack, or one category from one pack.
  local ROWS = 5
  local function key(s) return (s.cat or "") .. "\t" .. (s.pack or "") end
  function sh.saveChoice()
    local o = { sh.opt.pick and "pick" or "random" }
    for _, s in ipairs(sh.chosen) do o[#o + 1] = key(s) end
    require("store").write("categories.txt", table.concat(o, "\n"))
  end
  -- Keeps only choices that are still in a pack that's switched on.
  local function refresh(keys)
    local by, ok = {}, {}
    for _, t in ipairs(P.sources()) do for _, s in ipairs(t.list) do by[key(s)] = by[key(s)] or s end end
    for _, k in ipairs(keys) do if by[k] and #ok < 6 then ok[#ok + 1] = by[k]; by[k] = nil end end
    sh.chosen = ok
  end
  function sh.loadChoice()
    local t, keys = P.readSave("categories.txt"), {}
    if not t then return end
    for l in (t .. "\n"):gmatch("(.-)\n") do keys[#keys + 1] = l end
    sh.opt.pick = table.remove(keys, 1) == "pick"
    refresh(keys)
  end
  local function recheck()
    local keys = {}
    for i, s in ipairs(sh.chosen) do keys[i] = key(s) end
    refresh(keys)
  end
  sh.recheck = recheck
  local function indexOf(s) for i, x in ipairs(sh.chosen) do if key(x) == key(s) then return i end end end
  function catpick.enter()
    K.setColors({})
    recheck()
    catpick.tabs, catpick.tab, catpick.i = P.sources(), 1, 1
  end
  function catpick.press(_, kind, v)
    local list = catpick.tabs[catpick.tab].list
    if kind == "nav" then
      local to = catpick.i + ({ left = -1, right = 1, up = -2, down = 2 })[v]
      if v == "down" and to > #list and math.ceil(catpick.i / 2) < math.ceil(#list / 2) then to = #list end
      if to >= 1 and to <= #list then catpick.i = to; S.play("move") end
    elseif v == "right" then
      local s = list[catpick.i]
      if not s then return end
      local at = indexOf(s)
      if at then table.remove(sh.chosen, at); S.play("move")
      elseif #sh.chosen < 6 then sh.chosen[#sh.chosen + 1] = s; S.play("ok") else S.play("no") end
      sh.saveChoice()
    elseif v == "left" then catpick.tab = catpick.tab % #catpick.tabs + 1; catpick.i = 1; S.play("move")
    elseif v == "top" then S.play("ok"); sh.begin()
    elseif v == "bottom" then S.play("move"); K.go(setup) end
  end
  function catpick.scroll(d)
    local n = math.ceil(#catpick.tabs[catpick.tab].list / 2)
    if n <= ROWS then return end
    local first = math.max(0, math.min(n - ROWS, math.max(0, math.min(math.ceil(catpick.i / 2) - 3, n - ROWS)) + d))
    catpick.i = (first + 2) * 2 + 1
  end
  function catpick.draw()
    A.stage(K.time())
    A.text("Choose your squares", 60, 30, 760, "display", 54, C.snow)
    -- One tab per question pack, five at a time.
    local tabs, SHOW = #catpick.tabs, 5
    local from = math.max(0, math.min(catpick.tab - 3, tabs - SHOW))
    local tx = tabs > SHOW and 84 or 60
    if tabs > SHOW then
      A.col(from > 0 and C.sun or C.slate); g.polygon("fill", 74, 112, 74, 136, 60, 124)
      A.col(from + SHOW < tabs and C.sun or C.slate); g.polygon("fill", 834, 112, 834, 136, 848, 124)
    end
    for i = from + 1, math.min(tabs, from + SHOW) do
      local t = catpick.tabs[i]
      local on = i == catpick.tab
      local w = tabs > SHOW and 141 or math.min(190, 800 / tabs - 8)
      A.col(on and C.sun or C.deep, on and 1 or 0.9); g.rectangle("fill", tx, 104, w, 40)
      A.fit(t.name, tx + 8, 104, w - 16, 40, "body", 19, on and C.ink or C.snow, "center", 11)
      K.hit(tx, 100, w, 48, function() catpick.tab, catpick.i = i, 1; S.play("move") end)
      tx = tx + w + 8
    end
    local list = catpick.tabs[catpick.tab].list
    local row = math.ceil(catpick.i / 2)
    local first = math.max(0, math.min(row - 3, math.ceil(#list / 2) - ROWS))
    for k = 1, ROWS * 2 do
      local i = first * 2 + k
      local s = list[i]
      if s then
        local x, y = 60 + (i - 1) % 2 * 400, 162 + math.floor((k - 1) / 2) * 86
        local at, on = indexOf(s), catpick.i == i
        K.panel(x, y, 388, 74, on and C.sel or C.deep, 0.97)
        local name = catpick.tab > 1 and not s.whole and s.cat or s.whole and "Everything in this pack" or s.label
        A.fit(name, x + 18, y + 6, 290, 38, "display", 27, on and C.ink or C.snow, "left", 14)
        A.text(s.n .. " questions", x + 18, y + 44, 280, "body", 17, on and C.ink or C.mist)
        if not at then sh.square(x + 330, y + 17, 40, K.catColor(s.label), false) end
        if at then sh.square(x + 330, y + 17, 40, K.catColor(s.label), true); A.tick(x + 350, y + 37, 16, C.ink) end
        K.hit(x, y, 388, 74, function() catpick.i = i; catpick.press("touch", "face", "right") end)
      end
    end
    K.panel(880, 104, 340, 488, C.ink, 0.94)
    A.text("Your box", 880, 116, 340, "display", 32, C.snow, "center")
    for i = 1, 6 do
      local s, y = sh.chosen[i], 168 + (i - 1) * 68
      sh.square(904, y, 52, s and K.catColor(s.label) or C.mist, s ~= nil)
      A.fit(s and s.label or "Random", 972, y, 232, 52, "body", 23, s and C.snow or C.mist, "left", 13)
    end
    A.col(C.ink, 0.8); g.rectangle("fill", 40, 612, 1200, 60, 16)
    local x = K.hint(60, 622, "right", "Pick or remove")
    if #catpick.tabs > 1 then x = K.hint(x, 622, "left", "Next pack") end
    x = K.hint(x, 622, "top", #sh.chosen < 6 and "Start (rest at random)" or "Start")
    K.hint(x, 622, "bottom", "Back")
  end

  ---------------------------------------------------------------- running the show
  local STEP = { full = { 1500, 1000 }, quick = { 800, 500 } }
  function sh.begin()
    sh.sides = {}
    if sh.recheck then sh.recheck() end
    local list = seats()
    for _, s in ipairs(list) do K.newLog(s) end
    if sh.opt.teams then 
      sh.sides = { { members = {} }, { members = {} } }
      for i = 1, #list do local t = sh.sides[i <= math.ceil(#list / 2) and 1 or 2].members; t[#t + 1] = i end
   
    else for i = 1, #list do sh.sides[i] = { members = { i } } end end
    sh.cats, sh.ci, sh.src, sh.lastSpecial = {}, {}, {}, nil
    local function add(label, src)
      if #sh.cats < 6 and not sh.ci[label] then sh.cats[#sh.cats + 1] = label; sh.ci[label] = #sh.cats; sh.src[label] = src end
    end
    if sh.opt.pick then for _, s in ipairs(sh.chosen) do add(s.label, { cat = s.cat, pack = s.pack }) end end
    local all = K.shuffle(P.categories())
    for _, c in ipairs(all) do
      local used = false                                   -- don't double up on a category already chosen from one pack
      for _, s in pairs(sh.src) do if type(s) == "table" and s.cat == c then used = true end end
      if not used then add(c, c) end
    end
    for _, c in ipairs(all) do add(c, c) end
    K.setColors(sh.cats)
    sh.cap = math.max(1, #sh.cats - 2)                     -- squares anyone can hold before the final round
    sh.last = false
    -- Points for each square. Turn-by-turn shows have fewer questions each, so squares cost less.
    sh.step = STEP[sh.opt.quick and "quick" or "full"][sh.ownPads() and 1 or 2]
    for i, sd in ipairs(sh.sides) do
      sd.i, sd.score, sd.shown, sd.sq, sd.count, sd.next, sd.turn = i, 0, 0, {}, 0, sh.step, 1
      sd.ready, sd.delta, sd.newSq, sd.sqT, sd.low = false, nil, nil, nil, nil
    end
    sh.order = sh.opt.quick and { "warmup", ({ "trail", "pack", "nearest" })[love.math.random(3)], "dash" } or FULL
    sh.n = 0
    K.go(intro)
  end

  function intro.enter() intro.t = 0; S.play("pipes"); S.talk(3, 4.6, "welcome", "meet") end
  function intro.update(dt) intro.t = intro.t + dt; if intro.t > 7.5 then intro.done() end end
  -- Shown once, before the first round: how the box works.
  function rules.enter() rules.t = 0; enterWipe(); S.play("sting"); S.hush(); S.talk(3, 1, "box") end
  function rules.update(dt) rules.t = rules.t + dt end
  function rules.press(_, kind, v) if kind == "face" and v == "right" and rules.t > 0.6 then sh.taught = true; S.play("ok"); sh.nextRound() end end
  function rules.draw()
    A.stage(K.time())
    A.text("Fill your box", 0, 44, 1280, "display", 72, C.snow, "center")
    K.panel(80, 150, 440, 440, C.ink, 0.94)
    local t = rules.t % 7
    local demo = { sq = {}, count = 0 }
    for c = 1, #sh.cats do if t > c * 0.8 then demo.sq[c] = true; demo.newSq, demo.sqT = c, K.time() - (t - c * 0.8) end end
    local s = 104
    local bw, bh = sh.boxSize(s)
    sh.box(demo, 300 - bw / 2, 380 - bh / 2, s); sh.fly(demo, 300 - bw / 2, 380 - bh / 2, s)
    A.text("Six squares, one for each category", 80, 530, 440, "body", 22, C.mist, "center")
    local list = {
      { "Score points", "Every " .. tostring(sh.step):gsub("^(%d)(%d%d%d)$", "%1,%2") .. " points wins you a square." },
      { "The question picks the colour", "You get the colour of the category that took you over the line. Already have it? Your square waits for a new colour." },
      { "Up to " .. sh.cap .. " before the final", "Then it's one race per category. First to " .. ((sh.ownPads() or #sh.sides < 3) and 5 or 3) .. " right takes that square." },
      { "Fill the box to win", "If nobody does, the most squares wins. Points settle a tie." },
    }
    for i, r in ipairs(list) do
      local y = 150 + (i - 1) * 112
      K.panel(550, y, 650, 102, C.deep, 0.96)
      A.fit(r[1], 576, y + 6, 600, 38, "display", 30, C.sun, "left")
      A.fit(r[2], 576, y + 44, 604, 52, "body", 21, C.snow, "left", 15)
    end
    K.hint(560, 630, "right", "Got it")
    drawWipe()
  end

  function intro.press(_, kind, v) if kind == "face" and v == "right" and intro.t > 0.5 then S.stop("pipes"); intro.done() end end
  function intro.done() if sh.taught then sh.nextRound() else K.go(rules) end end
  function intro.draw()
    local t = intro.t
    A.stage(K.time(), 0.2)
    local k = math.min(1, t / 0.6); k = 1 - (1 - k) ^ 3
    A.text(require("name").full, 0, -120 + 190 * k, 1280, "display", 92, C.snow, "center")
    A.text("The Big Show", 0, 178, 1280, "display", 46, C.sun, "center", math.max(0, math.min(1, t * 2 - 1)))
    local n = #sh.sides
    for i, sd in ipairs(sh.sides) do
      local a = math.max(0, math.min(1, (t - 1 - i * math.min(0.5, 3 / n)) * 2.5))
      local gap = n == 2 and #seats() > 4 and 600 or math.min(320, 1200 / n)
      local x, half = 640 + (i - (n + 1) / 2) * gap, math.min(120, gap / 2)
      A.col(sh.color(sd), 0.25 * a); g.polygon("fill", x - 20, 240, x + 20, 240, x + half, 590, x - half, 590)
      for m, seat in ipairs(sd.members) do
        A.climber(seat, x + (m - (#sd.members + 1) / 2) * 110, 580 + (1 - a) * 400, math.min(2.2, gap / 76), a == 1 and "cheer", K.time() + i)
      end
      A.fit(sh.name(sd), x - math.min(150, gap / 2 - 5), 606 + (1 - a) * 400, math.min(300, gap - 10), 50, "display", 44, C.snow, "center", 18)
    end
    A.col(C.ink, 0.85); g.rectangle("fill", 1096, 652, 140, 54, 14)
    K.hint(1112, 659, "right", "Skip")
    drawWipe()
  end

  -- Each round has its own track, faster than the one before, and speeds up a little as the
  -- round goes on. The final's gets quicker with every race, and again when someone's one
  -- square from winning.
  local TRACK = { warmup = "r1", trail = "r2", pack = "r3", nearest = "r4", dash = "final" }
  function sh.music(state)
    if state == final then return "win", 1 end
    if state ~= card and state ~= live and state ~= board then return "menu", 1 end
    local within = state == live and sh.cur.progress and math.min(1, sh.cur.progress()) or state == board and 1 or 0
    local rush = 1 + (sh.last and 0.1 or 0.05) * within
    if sh.last then for _, sd in ipairs(sh.sides) do if sd.count == #sh.cats - 1 then rush = rush + 0.03; break end end end
    return TRACK[sh.order[sh.n]], rush
  end

  function sh.nextRound()
    sh.n = sh.n + 1
    if sh.n > #sh.order then return K.go(final, best(sh.sides), "Most squares after the final race") end
    sh.cur = rounds[sh.order[sh.n]]
    sh.last = sh.n == #sh.order
    sh.cur.prepare()
    K.go(card)
  end
  function card.enter()
    card.t = 0; enterWipe(); S.play("sting"); S.hush()
    S.talk(3, 0.9, sh.last and "roundf" or "round" .. sh.n, "t_" .. sh.order[sh.n])
  end
  function card.update(dt) card.t = card.t + dt; ease(dt) end
  function card.press(_, kind, v)
    if kind == "face" and v == "right" and card.t > 0.6 then S.play("go"); S.hush(); enterWipe(); sh.cur.start(); K.go(live) end
  end
  function card.draw()
    A.stage(K.time(), sh.last and 1 or 0)
    local k = 1 - (1 - math.min(1, card.t / 0.5)) ^ 3
    A.text(sh.last and "Final round" or "Round " .. sh.n .. " of " .. #sh.order, 0, 18, 1280, "body", 28, C.sun, "center")
    A.text(sh.cur.title, 0, 50 - 40 * (1 - k), 1280, "display", 92, C.snow, "center", k)
    local name = sh.order[sh.n]
    K.panel(90, 176, 632, 338, C.ink, 0.93, 20)             -- a looping example of the round
    g.push(); g.translate(106, 186); demos[name].draw(card.t); g.pop()
    for i, line in ipairs(demos[name].steps(sh.cur)) do
      local a = math.max(0, math.min(1, (card.t - 0.25 - i * 0.18) / 0.3))
      local y = 176 + (i - 1) * 92
      K.panel(740 + (1 - a) * 40, y, 450, 82, C.deep, 0.96 * a, 14)
      if a > 0.5 then
        A.text(tostring(i), 754, y + 14, 40, "display", 44, C.sun, "center")
        A.fit(line, 804, y + 4, 374, 74, "body", 23, C.snow, "left", 14)
      end
    end
    sh.podiums()
    A.col(C.ink, 0.85); g.rectangle("fill", 740, 456, 450, 52); K.hint(890, 462, "right", "Let's go")
    drawWipe()
  end

  function live.update(dt) ease(dt); sh.cur.update(dt) end
  function live.press(dev, kind, v, p)
    sh.cur.press(dev, kind, v, p)
  end
  function live.draw()
    A.stage(K.time(), sh.last and 1 or 0); sh.cur.draw()
    if sh.cur.free and not sh.cur.noBar and sh.ownPads() then
      for i in ipairs(seats()) do if sh.cur.free(i) and not seats()[i].cpu then K.wheel.hint(640, 522, 560); break end end
    end
    drawWipe()
  end

  ---------------------------------------------------------------- standings between rounds
  function board.enter()
    local _, o = best(sh.sides)
    if sh.n < #sh.order then for i, sd in ipairs(o) do sd.low = math.max(sd.low or 1, i) end end
    board.t = 0; P.saveSeen(); enterWipe(); S.play("ok"); sh.full()
    if sh.n < #sh.order then
      local w = best(sh.sides)
      if #w == 1 and #w[1].members == 1 then S.talk(3, 0.9, "scores", K.called(w[1].members[1]), "lead") else S.talk(3, 0.9, "scores") end
    end
  end
  function board.update(dt) board.t = board.t + dt; ease(dt) end
  function board.press(_, kind, v) if kind == "face" and v == "right" and board.t > 0.8 then sh.nextRound() end end
  function board.draw()
    A.stage(K.time())
    A.text(sh.n >= #sh.order and "That's the show!" or "After round " .. sh.n, 0, 48, 1280, "display", 60, C.snow, "center")
    local _, o = best(sh.sides)
    local top = 1
    for _, sd in ipairs(o) do top = math.max(top, sd.score) end
    for i, sd in ipairs(o) do
      local k = 1 - (1 - math.max(0, math.min(1, (board.t - i * 0.12) / 0.5))) ^ 3
      local step = math.min(116, 478 / #o)
      local h = step > 100 and 100 or step - 8
      local z = h / 100
      local y = 150 + (i - 1) * step + (1 - k) * 60
      K.panel(100, y, 1080, h, C.deep, 0.97 * k, 18)
      A.col(sh.color(sd), 0.35 * k); g.rectangle("fill", 100, y, 1080 * k * math.max(0.02, sd.score / top), h, 18)
      for m, seat in ipairs(sd.members) do A.climber(seat, 150 + (m - 1) * math.min(52, 90 / math.max(1, #sd.members - 1)), y + h * 0.9, math.max(0.6, 1.05 * z), i == 1 and "happy", K.time()) end
      A.fit(sh.name(sd), 280, y, 280, h, "display", 36, C.snow, "left", 18)
      local s = (h - 14) / 2.5
      sh.box(sd, 600, y + (h - select(2, sh.boxSize(s))) / 2, s)
      local _, words = sh.toNext(sd)
      A.fit(sh.last and sd.count .. " of " .. #sh.cats or words, 770, y, 180, h, "body", 23, sd.ready and C.good or C.mist, "center", 14)
      A.fit(tostring(math.floor(sd.score * k)), 940, y, 220, h, "display", math.floor(math.max(30, 46 * z)), C.snow, "right")
    end
    A.col(C.ink, 0.8); g.rectangle("fill", 500, 636, 280, 60, 16)
    K.hint(530, 646, "right", sh.n >= #sh.order and "See the winner" or "Next round")
    drawWipe()
  end

  ---------------------------------------------------------------- winner
  function final.enter(w, why)
    final.w, final.why, final.t, final.boom = w, why, 0, 0.7
    enterWipe(); S.play("win")
    local won = {}
    for _, sd in ipairs(w) do for _, m in ipairs(sd.members) do won[m] = true end end
    K.record(won)
    final.page = 1
    -- The biggest climb from someone's lowest place after a round to where they finished.
    local _, o = best(sh.sides)
    local up, back = 0, nil
    for i, sd in ipairs(o) do
      if sd.low and sd.low - i > up then
        up = sd.low - i
        local th = { "1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th" }
        back = { sd.members[1], "From " .. th[sd.low] .. " place to " .. th[i] }
      end
    end
    final.awards = K.awards(back)
    S.hush()
    if #w > 1 then S.talk(4, 1.2, "tie") elseif #w[1].members > 1 then S.talk(4, 1.2, "teamwin") else S.talk(4, 1.2, K.called(w[1].members[1]), "winshow") end
  end
  function final.update(dt)
    final.t = final.t + dt; ease(dt); A.cheer = 1
    final.boom = final.boom - dt
    if final.boom <= 0 and final.t < 14 then
      final.boom = 0.35 + love.math.random() * 0.5
      local sd = final.w[love.math.random(#final.w)]
      FX.firework(90 + love.math.random() * 1100, 90 + love.math.random() * 210, sh.color(sd), K.catColor(sh.cats[love.math.random(#sh.cats)]))
    end
  end
  function final.press(_, kind, v)
    if kind ~= "face" or final.t < 1.2 then return end
    if v == "right" and final.page == 1 and #final.awards > 0 then final.page, final.t2 = 2, final.t; enterWipe(); S.play("sting"); S.hush(); K.sayAwards(final.awards)
    elseif v == "right" then S.stop("pipes"); S.play("ok"); sh.begin() elseif v == "bottom" then S.stop("pipes"); S.play("move"); K.go(K.modes) end
  end
  function final.draw()
    A.stage(K.time(), 0.5)
    if final.page == 2 then
      A.text("Awards", 0, 36, 1280, "display", 92, C.snow, "center")
      K.drawAwards(final.awards, 180, 420, final.t - final.t2 - 0.3)
      A.col(C.ink, 0.85); g.rectangle("fill", 450, 634, 390, 58, 16)
      K.hint(K.hint(474, 643, "right", "Rematch"), 643, "bottom", "Main menu")
      return drawWipe()
    end
    local names, won = {}, {}
    for i, sd in ipairs(final.w) do names[i] = sh.name(sd); won[sd.i] = true end
    A.confetti(final.t)
    local k = 1 - (1 - math.min(1, final.t / 0.6)) ^ 3
    A.fit(#names > 1 and "It's a tie!" or names[1] .. (#final.w[1].members > 1 and " win!" or " wins!"), 100, 44 - 120 * (1 - k), 1080, 110, "display", 92, C.snow, "center", 30)
    A.text(#names > 1 and table.concat(names, " and ") or final.why, 0, 156, 1280, "body", 30, C.sun, "center")
    local n = #sh.sides
    for i, sd in ipairs(sh.sides) do
      local w = math.min(290, 1200 / n - 12)
      local x = 640 + (i - (n + 1) / 2) * (w + 12)
      local h = won[i] and 190 or 140
      if won[i] then A.col(C.sun, 0.18); g.polygon("fill", x - 24, 0, x + 24, 0, x + math.min(150, w * 0.6), 640, x - math.min(150, w * 0.6), 640) end
      K.panel(x - w / 2, 630 - h, w, h, C.ink, 0.93, 16)
      for m, seat in ipairs(sd.members) do A.climber(seat, x + (m - (#sd.members + 1) / 2) * math.min(100, (w - 10) / #sd.members), 632 - h, math.min(won[i] and 2.3 or 1.6, w / #sd.members / 62), won[i] and "happy", K.time() + m) end
      A.fit(sh.name(sd), x - w / 2 + 10, 636 - h, w - 20, 40, "display", 30, sh.color(sd), "center", 16)
      A.text(math.floor(sd.shown + 0.5) .. " points", x - w / 2, 674 - h, w, "body", 24, C.snow, "center")
      local s = n > 4 and 14 or 18
      if won[i] then s = s * 1.5 end
      sh.box(sd, x - sh.boxSize(s) / 2, 706 - h, s)
    end
    A.col(C.ink, 0.85); g.rectangle("fill", 450, 650, 390, 58, 16)
    K.hint(K.hint(474, 659, "right", #final.awards > 0 and "Awards" or "Rematch"), 659, "bottom", "Main menu")
    drawWipe()
  end

  ---------------------------------------------------------------- multiple-choice engine used by rounds 1 and 2
  local Q = {}
  sh.quiz = Q
  function Q.start(q, sides, secs, onDone, label)
    K.arm(q, label)
    Q.q, Q.sides, Q.left, Q.total, Q.done = q, sides, secs, secs, onDone
    Q.picks, Q.n, Q.phase, Q.t, Q.lock, Q.mood = {}, 0, "ask", 0, {}, {}
  end
  function Q.reveal()
    Q.phase, Q.t, Q.q.show, Q.lock = "reveal", 0, true, {}
    local right, fast, wrong = {}, nil, {}
    for _, sd in ipairs(Q.sides) do
      local p = Q.picks[sh.active(sd)]
      local ok = p and p.i == Q.q.correct
      sh.tally(sd, ok, Q.q.real, p and Q.total - p.left)
      Q.mood[sd.i] = ok and "happy" or "sad"
      if ok then right[#right + 1] = sd; if not fast or p.o < Q.picks[sh.active(fast)].o then fast = sd end else wrong[#wrong + 1] = sd end
    end
    if Q.n == 0 then S.talk(2, 0.5, "time") end
    S.verdict(#right > 0, #wrong > 0, #Q.sides)
    Q.done(right, fast, wrong)
  end
  function Q.update(dt)
    if Q.phase == "ask" and K.waiting(Q.q, dt) then return end
    Q.t = Q.t + dt
    if Q.phase == "ask" then
      local b = Q.left; Q.left = b - dt; sh.tick(b, Q.left)
      if Q.left <= 0 then Q.reveal() end
    end
  end
  -- Points for a side's answer, scaled by how quickly it came.
  function Q.points(sd, max) return sh.speed(max, Q.picks[sh.active(sd)].left, Q.total) end
  -- Seats that have answered, or aren't playing this question.
  function Q.free(seat)
    if Q.phase ~= "ask" or Q.q.wait > 0 then return false end
    for _, sd in ipairs(Q.sides) do if sh.active(sd) == seat then return Q.picks[seat] ~= nil end end
    return true
  end
  function Q.over() return Q.phase == "reveal" and Q.t > 1.6 + K.beat(2.6) end
  function Q.press(dev, kind, v, p)
    if Q.phase ~= "ask" or Q.q.wait > 0 or Q.t < 0.05 then return end
    local a = K.answerFrom(kind, v, p)
    if not a then return end
    for _, sd in ipairs(Q.sides) do
      local seat = sh.active(sd)
      if (sh.dev(sd) == dev or (dev == "touch" and #Q.sides == 1)) and not Q.picks[seat] then
        Q.n = Q.n + 1; Q.picks[seat] = { i = a, o = Q.n, left = Q.left }; Q.lock[sd.i] = true; K.buzz(seat)
        if Q.n == #Q.sides then Q.reveal() end
        return
      end
    end
  end
  function Q.draw(value)
    K.drawQuestion(Q.q, Q.left, Q.total, Q.picks)
    if value and Q.q.wait <= Q.q.read then local x = Q.q.kind and 604 or 524; A.col(C.sun); g.rectangle("fill", x, 18, 120, 34, 8); A.fit("Up to " .. value, x + 6, 18, 108, 34, "body", 20, C.ink, "center", 12) end
    sh.podiums { lock = Q.lock, mood = Q.mood, active = #Q.sides == 1 and Q.sides[1].i or nil }
  end
  -- Lets a player hurry past a reveal.
  function Q.skip(kind, v) return Q.phase == "reveal" and Q.t > 0.6 + K.beat(1.6) and kind == "face" and v == "right" end

  return sh
end
