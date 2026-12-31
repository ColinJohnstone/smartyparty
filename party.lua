-- Party Night: a run of different games with one scoreboard. Each game gives party points by
-- where you finish, the last one gives double, and whoever has the most at the end is champion.
return function(K)
  local A, S, C, g, FX = K.A, K.S, K.C, K.g, K.FX
  local Y = K.party
  local COUNTS, POINTS = { 3, 5, 7 }, { 10, 7, 5, 4, 3, 2, 1, 1 }
  Y.len, Y.who = 2, 1
  -- item is the game's place in the main menu's list, for its colour, sign and name
  local GAMES = {
    { K.potato, 12, "hot", "Answer right to pass the bomb. Don't be holding it when it blows." },
    { K.wager, 13, "wager", "See the category, bet your points, then answer." },
    { K.picture, 2, "pic", "Name the picture or the tune. Faster is worth more." },
    { K.climb, 5, "climb", "Climb as many steps as you dare. Get it wrong and you fall. Guess along when it isn't your turn." },
    { K.boss, 15, "boss", "One team, one monster. Right answers hit it, wrong ones hit you. The more damage you do, the more points you get." },
    { K.avalanche, 6, "dark", "Everyone answers at once. Keep ahead of the dark.", own = true },
    { K.timeline, 17, "time", "Four things to put in order, earliest first." },
    { K.higher, 18, "high", "Is the next one higher or lower? Streaks score more." },
    { K.buzzer, 16, "buzz", "The question appears a word at a time. Buzz early for more points.", own = true },
    { K.brain, 3, "race", "Quick puzzles on your own panel. First to 60 points.", own = true },
  }
  Y.GAMES = GAMES
  local function seats() return K.seats() end
  local function R(n) return love.math.random(n) end
  function Y.load(t) local a, b = (t or ""):match("^(%d) (%d)"); Y.len, Y.who = math.max(1, math.min(3, tonumber(a) or 2)), math.max(1, math.min(2, tonumber(b) or 1)) end
  local function ease(k) k = math.max(0, math.min(1, k)); return 1 - (1 - k) ^ 3 end
  local function count() return COUNTS[Y.len] end
  local function last() return Y.n >= count() end
  function Y.name(q) return K.modes.item(q[2]) end
  -- Games that can be played now, the ones played least often first, never the same twice running.
  local function pool()
    local o, own = {}, K.brain.canPlay()
    for _, q in ipairs(GAMES) do if (own or not q.own) and q ~= Y.game then o[#o + 1] = q end end
    K.shuffle(o); table.sort(o, function(a, b) return (Y.used[a] or 0) * 100 + Y.order[a] < (Y.used[b] or 0) * 100 + Y.order[b] end)
    return o
  end
  local function intro(q)
    Y.game = q; Y.used[q] = (Y.used[q] or 0) + 1
    Y.phase, Y.t = "intro", 0; S.play("stamp")
    S.talk(3, 0.25, last() and "lastgame" or "nextup", "m_" .. q[3])
  end
  local function nextGame()
    Y.n = Y.n + 1
    Y.order = {}; for _, q in ipairs(GAMES) do Y.order[q] = R(99) end
    local o = pool()
    if Y.who == 2 and Y.n > 1 and #o > 1 then              -- whoever's last chooses from three
      local low = {}
      for i, s in ipairs(seats()) do if not low[1] or s.pp < seats()[low[1]].pp then low = { i } elseif s.pp == seats()[low[1]].pp then low[#low + 1] = i end end
      Y.chooser = low[R(#low)]
      Y.cards = {}; for k = 1, math.min(3, #o) do Y.cards[k] = o[k] end
      Y.phase, Y.t, Y.at, Y.left = "pick", 0, 1, 15 * K.relax(); S.play("whoosh"); S.talk(3, 0.4, K.called(Y.chooser), "youpick")
    else intro(o[1]) end
  end
  local function begin()
    require("store").write("party.txt", Y.len .. " " .. Y.who)
    Y.on, Y.n, Y.used, Y.history, Y.game = true, 0, {}, {}, nil
    for _, s in ipairs(seats()) do s.pp, s.ppShown, s.gold, s.pg, s.place = 0, 0, 0, 0, 1 end
    S.hush(); nextGame()
  end
  local function launch() S.play("go"); S.hush(); K.go(Y.game[1]) end
  function Y.enter(resume)
    if resume then return end
    Y.on, Y.phase, Y.t, Y.row = nil, "setup", 0, 3
  end
  -- What each game counts, so that everyone can be put in order and not only the winner.
  local function value(s, game)
    if game == K.climb then return s.pos + (s.won and 100 or 0) end
    if game == K.avalanche then return (s.out or 999) * 1000 + s.pos end
    if game == K.potato then return s.out or 999 end
    return s.pts
  end
  -- A game's over. Called instead of the usual results screen.
  function Y.finished(win, game)
    local won, v, list = {}, {}, seats()
    for _, w in ipairs(win) do won[w] = true end
    K.record(won)
    for i, s in ipairs(list) do v[i] = value(s, game) + (won[i] and 1e7 or 0) end
    for i, s in ipairs(list) do
      local better = 0
      for k in ipairs(list) do if v[k] > v[i] then better = better + 1 end end
      s.place = better + 1
      s.pg = POINTS[s.place] * (last() and 2 or 1)
      s.was, s.ppShown = s.pp, s.pp; s.pp = s.pp + s.pg
      if won[i] then s.gold = s.gold + 1 end
    end
    local names = {}; for k, w in ipairs(win) do names[k] = w end
    Y.history[Y.n] = { Y.game, names }
    -- the order before and after, for the board: most points first, then most games won
    local function sorted(key) local o = {}; for i in ipairs(list) do o[i] = i end table.sort(o, function(a, b) local x, y = list[a], list[b]; if x[key] ~= y[key] then return x[key] > y[key] end if x.gold ~= y.gold and key == "pp" then return x.gold > y.gold end return a < b end) local at = {}; for k, i in ipairs(o) do at[i] = k end return at end
    Y.before, Y.after = sorted("was"), sorted("pp")
    Y.phase, Y.t = "board", 0
    K.go(Y, true)
    S.hush(); S.play("win", 0.7); S.talk(4, 0.9, #win == 1 and K.called(win[1]) or "tie", #win == 1 and "wins" or nil)
  end
  local function champions()
    local o, list = {}, seats()
    for i, s in ipairs(list) do
      local b = list[o[1] or i]
      if #o == 0 or s.pp > b.pp or s.pp == b.pp and s.gold > b.gold then o = { i } elseif s.pp == b.pp and s.gold == b.gold then o[#o + 1] = i end
    end
    return o
  end
  local function final()
    Y.champs = champions(); Y.on, Y.phase, Y.t, Y.boom = nil, "final", 0, 0.5
    S.hush(); S.play("win")
    if #Y.champs == 1 then S.talk(4, 1.2, K.called(Y.champs[1]), "champ") else S.talk(4, 1.2, "tie") end
  end
  local function onward() if last() then final() else S.play("move"); nextGame() end end
  function Y.heat01() return Y.phase == "setup" and 0 or (Y.n or 0) / count() end
  function Y.update(dt)
    Y.t = Y.t + dt
    if Y.phase == "pick" then
      local before = math.ceil(Y.left); Y.left = Y.left - dt
      if Y.left < 3 and math.ceil(Y.left) ~= before and Y.left > 0 then S.play("tick") end
      if Y.left <= 0 or seats()[Y.chooser].cpu and Y.t > 2.4 then if seats()[Y.chooser].cpu then Y.at = R(#Y.cards) end intro(Y.cards[Y.at]) end
    elseif Y.phase == "intro" and Y.t > 4.5 + K.beat(3) then launch()
    elseif Y.phase == "board" then
      for _, s in ipairs(seats()) do if Y.t > 1.3 then s.ppShown = s.ppShown + (s.pp - s.ppShown) * math.min(1, dt * 5) end end
    elseif Y.phase == "final" then
      A.cheer = 1; Y.boom = Y.boom - dt
      if Y.boom <= 0 and Y.t < 14 then Y.boom = 0.35 + love.math.random() * 0.5; FX.firework(90 + love.math.random() * 1100, 90 + love.math.random() * 180, A.pc[Y.champs[R(#Y.champs)]], R(2) == 1 and C.sun or C.aurora) end
    end
  end
  local function rows()
    return {
      { "Games", { "3", "5", "7" }, Y.len, function(k) Y.len = k end },
      { "Next game", { "Surprise us", "Last place picks" }, Y.who, function(k) Y.who = k end },
    }
  end
  function Y.press(dev, kind, v)
    if Y.phase == "setup" then return K.setupPress(Y, rows(), begin, kind, v) end
    if Y.phase == "pick" then
      if dev ~= seats()[Y.chooser].dev and dev ~= "touch" or Y.t < 0.3 then return end
      if kind == "nav" then Y.at = (Y.at - 1 + ((v == "left" or v == "up") and -1 or 1)) % #Y.cards + 1; S.play("move") elseif v == "right" then intro(Y.cards[Y.at]) end
      return
    end
    if kind ~= "face" then return end
    if Y.phase == "intro" then if v == "right" and Y.t > 0.8 then launch() end
    elseif Y.phase == "board" then if v == "right" and Y.t > 2 then onward() end
    elseif Y.phase == "final" and Y.t > 1.5 then if v == "right" then S.play("ok"); K.go(Y) elseif v == "bottom" then S.play("move"); K.go(K.modes) end end
  end
  ---------------------------------------------------------------- drawing
  local function gameCard(q, x, y, w, h, on)
    local name, tint = K.modes.item(q[2])
    K.panel(x, y, w, h, on and C.sel or C.deep, 0.97, 18)
    A.col(on and C.ink or tint); g.rectangle("fill", x, y, w - 18, 7)
    K.modes.sign(q[2], x + w / 2, y + h * 0.33, math.min(120, h * 0.4), on and C.ink or tint, on and C.sel or C.deep)
    A.fit(name, x + 12, y + h * 0.56, w - 24, 50, "display", 42, on and C.ink or C.snow, "center", 18)
    A.fit(q[4], x + 18, y + h * 0.56 + 52, w - 36, h * 0.44 - 66, "body", 21, on and C.ink or C.mist, "center", 13)
  end
  local function track(y)                                  -- the games so far, and how many are left
    local n = count()
    local w = math.min(150, 1080 / n)
    for k = 1, n do
      local x, h = 640 + (k - (n + 1) / 2) * w, Y.history[k]
      local now = k == Y.n and Y.phase ~= "board"
      if k < n then A.col(k < Y.n and C.aurora or C.slate); g.rectangle("fill", x + 26, y - 2, w - 52, 4) end
      A.col(now and C.sun or h and C.deep or C.ink); g.circle("fill", x, y, 25); A.col(h and C.aurora or now and C.sun or C.slate); g.setLineWidth(3); g.circle("line", x, y, 25)
      if h then local _, tint = K.modes.item(h[1][2]); K.modes.sign(h[1][2], x, y, 30, tint, C.deep)
      else A.text(k == n and "x2" or tostring(k), x - 25, y - 16, 50, "display", 25, now and C.ink or C.mist, "center") end
      if h then for q, i in ipairs(h[2]) do if q <= 4 then A.col(A.pc[i]); g.circle("fill", x + (q - (math.min(4, #h[2]) + 1) / 2) * 13, y + 35, 5) end end end
    end
  end
  local function board(t)
    local list = seats()
    local n = #list
    local h = math.min(66, 430 / n)
    local top = 1; for _, s in ipairs(list) do top = math.max(top, s.pp) end
    local e = ease((Y.t - 1.9) / 0.6)
    for i, s in ipairs(list) do
      local row = Y.before[i] + (Y.after[i] - Y.before[i]) * e
      local y = 178 + (row - 1) * h
      local on = ease((Y.t - 0.1 * Y.before[i]) / 0.35)
      local x = 170 - (1 - on) * 200
      K.panel(x, y, 940, h - 8, C.deep, 0.96 * on, 12)
      A.col(A.pc[i], 0.30); g.rectangle("fill", x, y, 940 * math.max(0.02, s.ppShown / top) * 0.98, h - 8, 4); A.col(A.pc[i]); g.rectangle("fill", x, y, 7, h - 8)
      A.text(tostring(e < 0.5 and Y.before[i] or Y.after[i]), x + 16, y + (h - 8) / 2 - 19, 40, "display", 32, C.snow, "center")
      A.climber(i, x + 92, y + h - 12, h / 66 * 0.78, s.place == 1 and "happy" or nil, t + i)
      A.fit(A.names[i], x + 134, y, 300, h - 8, "display", 32, A.pc[i], "left", 14)
      for k = 1, math.min(7, s.gold) do A.col(C.sun); K.Z.shape(4, x + 460 + (k - 1) * 26, y + (h - 8) / 2, 22, C.sun) end
      local z = ease((Y.t - 0.8 - 0.06 * i) / 0.25)
      if z > 0 then A.text("+" .. s.pg, x + 640, y + (h - 8) / 2 - 18, 120, "display", 30, s.place == 1 and C.good or C.mist, "right", z) end
      A.text(tostring(math.floor(s.ppShown + 0.5)), x + 790, y + (h - 8) / 2 - 24, 126, "display", 40, C.snow, "right")
    end
  end
  function Y.draw()
    local t = K.time()
    if Y.phase == "setup" then
      local own = K.brain.canPlay()
      K.setupDraw(Y, rows(), begin, "Party Night", "One scoreboard across lots of games. The last one counts double.",
        "About " .. ({ "10", "18", "25" })[Y.len] .. " minutes. " .. (Y.who == 1 and "Every game's a surprise." or "Whoever's last chooses what's next.") .. (own and "" or " With a controller each, Blackout, Buzzer Battle and Brain Race join in too."))
      for k, q in ipairs(GAMES) do
        local x, y = 878 + (k - 1) % 2 * 178 + (k == #GAMES and #GAMES % 2 == 1 and 89 or 0), 124 + math.floor((k - 1) / 2) * 98
        local name, tint = K.modes.item(q[2])
        local ok = own or not q.own
        K.panel(x, y, 168, 90, C.deep, ok and 0.97 or 0.5, 14)
        K.modes.sign(q[2], x + 84, y + 33 - (ok and 3 * math.abs(math.sin(t * 2.4 + k)) or 0), 44, ok and tint or C.slate, C.deep)
        A.fit(name, x + 8, y + 57, 152, 30, "display", 25, ok and C.snow or C.mist, "center", 14)
      end
      return
    end
    A.stage(t, Y.phase == "final" and 0.35 or 0.1 + 0.5 * Y.heat01())
    if Y.phase == "pick" then
      local i = Y.chooser
      A.climber(i, 640 - 40, 128, 1.5, "cheer", t)
      A.fit(A.names[i] .. ", pick the next game", 60, 136, 1160, 60, "display", 52, A.pc[i], "center", 24)
      A.text("Last place chooses" .. (last() and ". It's worth double points!" or ""), 0, 198, 1280, "body", 24, last() and C.sun or C.snow, "center")
      local n = #Y.cards
      for k, q in ipairs(Y.cards) do
        local on = k == Y.at
        local x, y = 640 + (k - (n + 1) / 2) * 370 - 170, on and 244 or 256
        gameCard(q, x, y, 340, 300, on)
        K.hit(x, y, 340, 300, function() if K.touch.mine(Y.chooser) then Y.at = k; Y.press("touch", "face", "right") end end)
      end
      A.col(C.slate); g.rectangle("fill", 440, 576, 400, 8, 4); A.col(C.sun); g.rectangle("fill", 440, 576, 400 * math.max(0, Y.left / (15 * K.relax())), 8, 4)
      track(630)
    elseif Y.phase == "intro" then
      local e = ease(Y.t / 0.4)
      A.text(last() and "Last game" or "Game " .. Y.n .. " of " .. count(), 0, 40, 1280, "display", 60, last() and C.sun or C.snow, "center")
      A.text(last() and "Double party points" or "Party points for everyone", 0, 112, 1280, "body", 26, C.mist, "center")
      gameCard(Y.game, 400, 160 + (1 - e) * 60, 480, 360, false)
      track(580); A.col(C.ink, 0.8); g.rectangle("fill", 565, 640, 150, 52, 10); K.hint(580, 645, "right", "Start")
      K.hit(400, 160, 480, 360, function() Y.press("touch", "face", "right") end)
    elseif Y.phase == "board" then
      local h = Y.history[Y.n]
      local names = {}; for k, i in ipairs(h[2]) do names[k] = A.names[i] end
      A.fit(#names <= 3 and table.concat(names, " and ") .. (#names == 1 and " wins " or " tie in ") .. (Y.name(h[1])) or "It's a tie", 60, 14, 1160, 70, "display", 56, C.snow, "center", 26)
      track(118); board(t)
      if Y.t > 2 then A.col(C.ink, 0.85); g.rectangle("fill", 480, 646, 330, 54, 10); K.hint(500, 652, "right", last() and "See the champion" or "Next game") end
    elseif Y.phase == "final" then
      local list, names = seats(), {}
      A.confetti(Y.t)
      for k, i in ipairs(Y.champs) do names[k] = A.names[i] end
      A.fit(#names == 1 and names[1] .. " is the party champion!" or table.concat(names, " and ") .. " share the crown!", 60, 16, 1160, 84, "display", 74, C.sun, "center", 28)
      local o = {}; for i in ipairs(list) do o[Y.after[i]] = i end
      local n = #o
      local w = math.min(200, 1200 / n)
      local top = math.max(1, list[o[1]].pp)
      local champ = {}; for _, i in ipairs(Y.champs) do champ[i] = true end
      for k, i in ipairs(o) do
        local s = list[i]
        local x = 640 + ((k % 2 == 0 and -1 or 1) * math.floor(k / 2) + (n % 2 == 0 and 0.5 or 0)) * w      -- the champion in the middle
        local tall = (90 + 170 * s.pp / top) * ease((Y.t - 0.25 * (n - k) / n) / 0.7)
        A.gradient(x - w / 2 + 6, 600 - tall, x + w / 2 - 6, 600 - tall, x + w / 2 - 6, 600, x - w / 2 + 6, 600, A.pc[i], A.pc[i], { A.pc[i][1] * 0.25, A.pc[i][2] * 0.25, A.pc[i][3] * 0.3, 1 }, { A.pc[i][1] * 0.25, A.pc[i][2] * 0.25, A.pc[i][3] * 0.3, 1 })
        A.climber(i, x, 602 - tall, math.min(champ[i] and 2.2 or 1.5, w / 74), champ[i] and "happy" or nil, t + i)
        A.text(tostring(s.pp), x - w / 2, 610 - tall, w, "display", 40, C.ink, "center")
        for q = 1, math.min(7, s.gold) do K.Z.shape(4, x + (q - (math.min(7, s.gold) + 1) / 2) * math.min(22, (w - 20) / 7), 580, 18, C.sun) end
        A.fit(A.names[i], x - w / 2 + 6, 604, w - 12, 32, "display", 26, A.pc[i], "center", 12)
      end
      A.col(C.ink, 0.85); g.rectangle("fill", 440, 646, 400, 58, 10)
      K.hint(K.hint(462, 655, "right", "Play again"), 655, "bottom", "Main menu")
    end
  end
end
