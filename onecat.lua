-- One Category: pick a category and play nothing else, for one to eight players. Everybody
-- answers at once with a controller each; otherwise you take turns. Alone, there's a best score
-- for every category and length.
return function(K)
  local A, S, P, C, g, FX = K.A, K.S, K.P, K.C, K.g, K.FX
  local R = K.onecat
  local SECS, LAST, LENGTHS, ROWS = 15, 3, { 10, 20, 30 }, 6      -- the last three questions are worth double
  R.LENGTH, R.n, R.len, R.i, R.best = 10, 0, 1, 1, {}
  -- What the built-in categories are about, since their names don't all say.
  local ABOUT = {
    ["Wide World"] = "Geography", ["Lab Notes"] = "Science", ["Way Back When"] = "History", ["Wild Things"] = "Animals and nature",
    ["Stage and Page"] = "Books, art and theatre", ["Game On"] = "Sport", ["Level Up"] = "Video games", ["Pipes and Drums"] = "Bagpipes and Scotland",
    ["Turn It Up"] = "Music", ["Reel Talk"] = "Film and TV", ["Second Helpings"] = "Food and drink", ["True North"] = "Canada",
    ["On the Move"] = "Cars, trains and planes", ["Out There"] = "Space", ["Word Nerds"] = "Words and language", ["Myths and Monsters"] = "Myths and legends",
    ["Logged In"] = "Computers and tech", ["Harry Potter"] = "Books and films",
    ["Colombian Food"] = "Dishes, snacks and drinks", ["Cocktails"] = "Mixed drinks and bars", ["Brand Slogans"] = "Adverts and taglines",
    ["League of Legends"] = "The game and Arcane",
  }
  local function seats() return K.seats() end
  local function total() return SECS * K.relax() end
  -- The first line says what was picked last. Each line after it is a category, a length and a best score.
  function R.load(t)
    R.best = {}
    for l in ((t or "") .. "\n"):gmatch("(.-)\n") do
      local c, n, b = l:match("^(.-)\t(%d+)\t(%d+)$")
      if c == "" then R.len = math.max(1, math.min(#LENGTHS, tonumber(n)))
      elseif c then R.best[c .. "\t" .. n] = tonumber(b)
      elseif l:match("^>") then R.cat = l:sub(2) end
    end
  end
  local function save()
    local o = { ">" .. (R.cat or ""), "\t" .. R.len .. "\t0" }
    for k, b in pairs(R.best) do o[#o + 1] = k .. "\t" .. b end
    require("store").write("category.txt", table.concat(o, "\n"))
  end
  local function best(c) return R.best[c .. "\t" .. LENGTHS[R.len]] end
  -- Every category with enough to ask, even the ones switched off: picking it is reason enough.
  local function list()
    local o, at = {}, {}
    for _, p in ipairs(P.list) do if p.on then
      for _, l in ipairs { p.qs, p.extra.media } do for _, q in ipairs(l) do
        if not at[q.cat] then at[q.cat] = { q.cat, n = 0, words = 0 }; o[#o + 1] = at[q.cat] end
        at[q.cat].n = at[q.cat].n + 1
        if l == p.qs then at[q.cat].words = at[q.cat].words + 1 end
      end end
    end end
    for i = #o, 1, -1 do if o[i].words < LENGTHS[1] then table.remove(o, i) end end
    return o
  end
  R.playable = list                                        -- Phone Party offers the same ones
  function R.enter()
    R.phase, R.t, R.list, R.scroll = "setup", 0, list(), R.slide
    R.i = math.min(R.i, math.max(1, #R.list))
    for i, c in ipairs(R.list) do if c[1] == R.cat then R.i = i end end
  end
  local function start()
    local c = R.list[R.i]
    if not c then S.play("no"); return end
    S.play("ok")
    R.cat, R.scroll = c[1], nil
    save()
    K.newPoints(R)
    local n = math.min(LENGTHS[R.len], c.words)
    R.LENGTH = R.all and n or math.ceil(n / #seats()) * #seats()
    R.n, R.used = 0, {}; S.hush(); R.ask(); S.talk(4, 0.2, "onecat", "c_" .. R.cat)
  end
  local function double() return R.n > R.LENGTH - LAST end
  function R.heat01() return R.phase == "setup" and 0 or R.n / R.LENGTH * 0.95 end
  function R.ask()
    R.n = R.n + 1
    P.only = R.cat                                         -- lets it through even if it's switched off
    local ok, q, key
    for _ = 1, 12 do                                       -- never the same one twice in a game
      ok, q = pcall(P.draw, R.cat, math.min(3, math.ceil(R.n / R.LENGTH * 3)), 1, nil, nil, function(q) return not R.used[q.q] end)
      if not ok then break end
      key = q.q .. "\t" .. q.opts[q.correct]
      if not R.used[key] then break end
    end
    P.only = nil
    if not ok then error(q, 0) end
    R.used[key] = true; if q.kind == nil then R.used[q.q] = true end
    R.who = nil                                            -- nil means everybody
    if not R.all then R.who = (R.n - 1) % #seats() + 1 end
    R.q = K.arm(q, (R.who and A.names[R.who] .. ": question " or "Question ") .. R.n .. " of " .. R.LENGTH .. (double() and ", double points" or ""))
    R.phase, R.left, R.t, R.pick, R.count = "ask", total(), 0, {}, 0
    for _, s in ipairs(seats()) do s.gain, s.ok = nil, nil end
  end
  local function playing(i) return R.who == nil or R.who == i end
  local function due() return R.who and 1 or #seats() end
  local function reveal()
    R.phase, R.t, R.q.show = "reveal", 0, true
    local right, wrong = false, false
    for i, s in ipairs(seats()) do if playing(i) then
      local p = R.pick[i]
      s.ok = p ~= nil and p.i == R.q.correct
      K.tally(i, s.ok, R.q.cat, p and p.at)
      if s.ok then
        right = true
        s.gain = math.floor((R.q.d + 1) * 100 * (double() and 2 or 1) * (0.5 + 0.5 * math.max(0, 1 - p.at / total())) / 10 + 0.5) * 10
        s.pts = s.pts + s.gain
      else wrong = true end
    end end
    S.verdict(right, wrong, due())
  end
  local function finish()
    local top, win = K.leaders()
    if #seats() == 1 then
      local old = best(R.cat) or 0
      local record = top > old
      if record then R.best[R.cat .. "\t" .. LENGTHS[R.len]] = top; save() end
      local how = seats()[1].right .. " of " .. R.LENGTH .. " right in " .. R.cat
      return K.go(K.results, win, R, nil, nil, how .. (record and ". A new record!" or ". Score to beat: " .. old), top .. " points")
    end
    K.go(K.results, win, R, nil, nil, #win == 1 and top .. " points in " .. R.cat or nil)
  end
  local function on() if R.n >= R.LENGTH then finish() else R.ask() end end
  function R.update(dt)
    R.t = R.t + (R.phase == "setup" and dt or 0)
    if R.phase == "setup" then return end
    K.countUp(dt)
    if R.phase == "ask" and K.waiting(R.q, dt) then return end
    R.t = R.t + dt
    if R.phase == "ask" then
      local before = math.ceil(R.left); R.left = R.left - dt
      if R.left < 3 and math.ceil(R.left) ~= before and R.left > 0 then S.play("tick") end
      if R.left <= 0 then reveal() end
    elseif R.t > 2 + K.beat(3) then on() end
  end
  local function setup(kind, v)
    if R.t < 0.15 then return end
    local n = #R.list
    if kind == "nav" then
      local to = R.i + ({ left = -1, right = 1, up = -3, down = 3 })[v]
      if v == "down" and to > n and math.ceil(R.i / 3) < math.ceil(n / 3) then to = n end
      if to >= 1 and to <= n then R.i = to; S.play("move") end
    elseif kind ~= "face" then return
    elseif v == "right" then start()
    elseif v == "left" then R.len = R.len % #LENGTHS + 1; S.play("move")
    elseif v == "top" and n > 0 then R.i = love.math.random(n); start()
    elseif v == "bottom" then S.play("move"); K.go(K.modes) end
  end
  function R.press(dev, kind, v, p)
    if R.phase == "setup" then return setup(kind, v) end
    if R.phase == "reveal" then if kind == "face" and v == "right" and R.t > K.beat(1.4) then S.play("move"); on() end return end
    if R.q.wait > 0 or R.t < 0.05 then return end
    local a = K.answerFrom(kind, v, p)
    if not a then return end
    for i, s in ipairs(seats()) do
      if (s.dev == dev or dev == "touch" and due() == 1) and playing(i) and not R.pick[i] then
        R.count = R.count + 1; R.pick[i] = { i = a, at = total() - R.left }; K.buzz(i)
        if R.count == due() then reveal() end
        return
      end
    end
  end
  ------------------------------------------------------------- drawing
  local function first(rows) return math.max(0, math.min(math.ceil(R.i / 3) - 4, rows - ROWS)) end
  function R.slide(d)                                      -- dragging the list, by touch
    local rows = math.ceil(#R.list / 3)
    if rows > ROWS then R.i = math.max(1, math.min(#R.list, (math.max(0, math.min(rows - ROWS, first(rows) + d)) + 3) * 3 + 1)) end
  end
  local function drawSetup()
    A.scene(K.time(), 0.2); A.front(); K.header("One Category", "Pick a category and play nothing else.")
    local l, solo = R.list, #seats() == 1
    local rows = math.ceil(#l / 3)
    local from = first(rows)
    for k = 1, ROWS * 3 do
      local i = from * 3 + k
      local c = l[i]
      if c then
        local x, y, sel = 40 + (i - 1) % 3 * 404, 116 + math.floor((k - 1) / 3) * 78, R.i == i
        K.panel(x, y, 392, 68, sel and C.sel or C.deep, 0.97, 14)
        A.col(C.ink); g.rectangle("fill", x + 14, y + 12, 44, 44, 3); K.show.square(x + 17, y + 15, 38, K.catColor(c[1]), true)
        A.fit(c[1], x + 72, y + 4, 306, 38, "display", 29, sel and C.ink or C.snow, "left", 14)
        A.fit(ABOUT[c[1]] or c.n .. " questions", x + 72, y + 37, 205, 26, "body", 20, sel and C.ink or C.mist, "left", 13)
        local b = solo and best(c[1])
        if b then A.text("Best " .. b, x + 278, y + 40, 100, "body", 17, sel and C.ink or C.sun, "right") end
        K.hit(x, y, 392, 68, function() R.i = i; R.press("touch", "face", "right") end)
      end
    end
    if rows > ROWS then A.col(C.slate, 0.7); g.rectangle("fill", 1256, 116, 8, 458); A.col(C.sun); g.rectangle("fill", 1256, 116 + 458 * from / rows, 8, 458 * ROWS / rows) end
    A.text(LENGTHS[R.len] .. " questions. Faster answers score more, and the last three count double.", 0, 594, 1280, "body", 24, C.snow, "center")
    K.hint(K.hint(K.hint(K.hint(50, 646, "right", "Play"), 646, "left", "Length: " .. LENGTHS[R.len]), 646, "top", "Surprise me"), 646, "bottom", "Back")
  end
  function R.draw()
    if R.phase == "setup" then return drawSetup() end
    A.stage(K.time(), double() and 0.6 or 0.15)
    K.drawQuestion(R.q, R.left, total(), R.pick)
    if double() and R.q.wait <= R.q.read then K.flag(604, 18, 170, "Double points", C.sun) end
    K.strip {
      who = R.who, t = R.phase == "reveal" and R.t or nil,
      mood = function(i) if R.phase == "reveal" and playing(i) then return seats()[i].ok and "happy" or "sad" end end,
      done = function(i) return R.phase == "ask" and R.pick[i] ~= nil end,
      note = function(i, s) return s.right .. " right", C.mist end,
    }
    if R.phase == "reveal" and R.t > K.beat(1.4) then K.nextHint() elseif R.phase == "ask" then K.wheel.hint(875, 522, 560) end
  end
end
