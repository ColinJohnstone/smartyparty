-- The hosts, Max and Holly, on screen. They turn up when they've something to say, with their
-- mouths moving to the recording and the words beside them, and react to how it's going.
return function(K)
  local A, S, C, g = K.A, K.S, K.C, K.g
  local SP = A.sprite
  local kit = SP.kit
  local Z, T = SP.S, kit.T
  local P, F, L, D, R, B, at = Z.P, Z.F, Z.L, Z.D, Z.R, Z.B, Z.at
  local leg, body, arm, head, eye, mouth = kit.leg, kit.body, kit.arm, kit.head, kit.eye, kit.mouth
  local hex, INK, W = A.hex, Z.K, Z.WHITE
  local RED, GOLD, STEEL = hex "E84038", hex "F8D058", hex "B8C0D8"
  local floor, sin, max, min = math.floor, math.sin, math.max, math.min
  local H = {}

  ------------------------------------------------------------- what they look like
  local function lips(x, y, w, c)                          -- closed, then three sizes of open
    local n = T.talk or 0
    if T.mood then return mouth(x, y, w) end
    if n == 0 then R(c or INK, x + 1, y + 1, w - 2, 1); D(c or INK, x, y, x + w - 1, y)
    elseif n == 1 then R(INK, x + 1, y, w - 2, 2)
    else R(INK, x, y - 1, w, n + 1); R(W, x + 1, y - 1, w - 2, 1); R(RED, x + 1, y + n - 1, w - 2, 1) end
  end
  local function sparkle(c, ...) local q = { ... }; for i = 1, #q, 2 do if (floor(T.f / 3) + i) % 4 > 0 then D(c, q[i], q[i + 1]) end end end
  local PURPLE, DEEP, SKIN, SHADE, SILVER, IRON, NAVY = hex "8848C8", hex "603090", hex "F0B890", hex "C08870", hex "E0E4F0", hex "A0A8C0", hex "283050"
  local function max_(M)
    leg(-1) P(NAVY, 13, 33, 19, 33, 19, 40, 10, 40, 10, 37, 13, 37); leg(1) P(NAVY, 22, 33, 28, 33, 28, 37, 31, 37, 31, 40, 22, 40)
    body() P(PURPLE, 11, 23, 30, 23, 32, 35, 9, 35); F(DEEP, 27, 24, 29, 24, 31, 34, 27, 34); F(W, 17, 24, 24, 24, 21, 33, 20, 33); L(GOLD, 16, 24, 19, 34); L(GOLD, 25, 24, 22, 34); sparkle(GOLD, 12, 26, 14, 30, 11, 33, 27, 27, 29, 31, 26, 33)
    arm(-1) P(PURPLE, 11, 24, 5, 26, 4, 31, 10, 32); B(SKIN, 4, 31, 4, 4)
    head() P(SKIN, 10, 8, 31, 8, 31, 20, 27, 25, 14, 25, 10, 20); F(SHADE, 29, 10, 30, 10, 30, 19, 26, 24, 24, 24, 28, 17); B(SKIN, 8, 13, 2, 4); B(SHADE, 32, 13, 2, 4)
    P(SILVER, 9, 12, 8, 3, 12, -2, 23, -6, 33, -3, 35, 3, 32, 12, 30, 6, 20, 7, 12, 5, 11, 12); F(IRON, 28, -3, 32, -2, 34, 3, 32, 8, 30, 4, 25, 4); L(IRON, 12, 1, 22, -3); L(IRON, 13, 4, 23, 0)
    local up = T.mood == "happy" and 1 or T.talk and T.talk > 2 and 1 or 0; if T.mood ~= "sad" then R(IRON, 12, 9 - up, 5, 2); R(IRON, 24, 9 - up, 5, 2) end
    eye(14, 12) eye(25, 12); R(SHADE, 20, 15, 2, 2); lips(17, 20, 7)
    body() P(RED, 16, 25, 20, 27, 24, 25, 24, 30, 20, 28, 16, 30)
    if not T.mood or T.mood == "happy" and T.act ~= "cheer" then at(T.bx, T.by); P(PURPLE, 30, 24, 37, 28, 37, 33, 31, 32); B(SKIN, 32, 26, 4, 4); L(INK, 32, 25, 30, 22); L(INK, 33, 25, 31, 22); B(STEEL, 28, 18, 3, 4)
    else arm(1) P(DEEP, 30, 24, 36, 26, 37, 31, 31, 32); B(SKIN, 33, 31, 4, 4) end
  end
  local CORAL, BRICK, EMER, FOREST, FAIR, BLUSH = hex "E86848", hex "A83838", hex "28A878", hex "187058", hex "F8D0B0", hex "D89888"
  local function holly(M)
    head() P(CORAL, 4, 9, 8, 0, 14, -4, 26, -4, 33, 0, 37, 9, 38, 19, 34, 27, 28, 29, 13, 29, 7, 27, 3, 19); F(BRICK, 32, 2, 36, 10, 37, 19, 33, 26, 28, 28, 31, 18)
    body() P(EMER, 14, 24, 27, 24, 28, 31, 35, 41, 6, 41, 13, 31); F(FOREST, 25, 25, 27, 32, 33, 40, 26, 40, 24, 32); R(GOLD, 13, 31, 15, 1); sparkle(hex "A0F8D0", 12, 36, 17, 34, 21, 37, 10, 39, 24, 34, 18, 39, 29, 38)
    arm(-1) P(FAIR, 13, 25, 6, 27, 4, 32, 8, 33, 13, 30); at(T.bx, T.by); if T.act == "cheer" or T.mood == "shock" then arm(1) P(FAIR, 28, 25, 35, 27, 37, 32, 33, 33, 28, 30) else P(FAIR, 28, 25, 34, 28, 34, 32, 28, 31); B(W, 29, 26, 8, 6); R(STEEL, 31, 28, 5, 1); R(STEEL, 31, 30, 4, 1) end
    head() P(FAIR, 10, 8, 31, 8, 31, 19, 26, 25, 15, 25, 10, 19); F(BLUSH, 29, 10, 30, 10, 30, 18, 26, 24, 24, 24, 28, 17); B(GOLD, 8, 20, 2, 2); B(GOLD, 32, 20, 2, 2)
    P(CORAL, 9, 14, 8, 4, 13, 0, 27, 0, 33, 4, 32, 14, 29, 8, 24, 5, 17, 10, 11, 10); F(BRICK, 28, 1, 32, 5, 31, 11, 29, 7, 26, 3)
    eye(14, 12) eye(25, 12); if not T.mood and not T.blink then D(INK, 13, 11, 12, 10, 27, 11, 28, 10) end R(BLUSH, 20, 16, 2, 1); R(hex "F09890", 12, 18, 3, 1); R(hex "F09890", 27, 18, 3, 1); lips(18, 20, 6, hex "C02848")
  end
  SP.cast[101] = { name = "Max", c = PURPLE, yay = "cheer", top = { 20, 3, 9 }, neck = { 20, 25 }, draw = max_ }
  SP.cast[102] = { name = "Holly", c = EMER, yay = "cheer", top = { 20, 3, 9 }, neck = { 20, 25 }, draw = holly }

  ------------------------------------------------------------- where they stand
  -- How they take each line. Anything else is just talking.
  local GLAD = { right = true, all = true, square = true, wins = true, winshow = true, champ = true, teamwin = true, record = true, bosswin = true, teamhit = true, blocked = true, up = true, tie = true, onemore = true, awards = true, inorder = true, streakup = true }
  local OUCH = { none = true, boom = true, out = true, down = true, dark = true, strike = true, bigone = true, rage = true, bosslose = true, bomb = true, lockout = true }
  local on, side, words, mood, still = 0, nil, "", nil, 0
  local q = {}                                             -- where the last question was drawn
  function H.asked(x) q.t, q.held, q.side = K.time(), x.wait and x.wait > (x.read or 0), x.kind ~= nil or x.boss end
  local function host() return S.host > 0 and S.on and S.fx > 0 and S.host or nil end
  H.who = host
  -- The figure itself: feet at (x, y).
  local function figure(who, x, y, s, m, t)
    local n = 0
    local ids, i, at = S.saying()
    if ids then local c = S.line(ids[i]); if c and c[4] then local k = floor(at * 12 + 1.5); n = tonumber(c[4]:sub(k, k)) or 0 end end
    A.climber({ a = 100 + who, coat = 1, hat = 1, scarf = 1, eyes = 1, beard = 1, fx = 1, move = 1, col = who == 1 and A.pc[4] or A.pc[7] }, x, y, s, m or ids and "talk" .. n or nil, t)
  end
  H.figure = figure
  -- A box with the words in it. (x, y, w, h) is the room there is, and px, py what it points at.
  local function bubble(x, y, w, h, px, py, a, right)
    if words == "" then return end
    local size = 24
    local f, wrap, lines
    repeat f = A.font("body", size); wrap, lines = f:getWrap(words, w - 28); size = size - 2 until #lines * f:getHeight() <= h - 14 or size < 14
    local bw, bh = min(w, wrap + 28), #lines * f:getHeight() + 14
    local bx, by = right and x + w - bw or x + (w - bw) / 2, y + (h - bh) / 2
    A.col(C.snow, a); g.rectangle("fill", bx, by, bw, bh, 3)
    local cx, cy = max(bx + 14, min(bx + bw - 14, px)), max(by + 12, min(by + bh - 12, py))
    if py > by + bh then g.polygon("fill", cx - 10, by + bh - 1, cx + 10, by + bh - 1, px, py) elseif px > bx + bw then g.polygon("fill", bx + bw - 1, cy - 9, bx + bw - 1, cy + 9, px, py) else g.polygon("fill", bx + 1, cy - 9, bx + 1, cy + 9, px, py) end
    g.setFont(f); A.col(C.ink, a); g.printf(words, bx + 14, by + 7, bw - 28, "center")
  end
  -- Every screen has its own spot: standing on the set, or in a little window by the question.
  local function spot(state)
    local sh = K.show
    if q.t == K.time() then if q.held then return "side" end return q.side and "corner" or "window" end
    if state == sh.intro then return "left", true elseif state == sh.card then return "top", true elseif state == sh.live then return "none"
    elseif state == sh.board or state == sh.final or state == sh.rules or state == K.results then return "low", true
    elseif state == K.party then local p = K.party.phase; if p == "intro" then return "big", true elseif p ~= "setup" and p ~= "pick" then return "low", true end return "low"
    elseif state == K.wager then return "bet" elseif state == K.potato and K.potato.phase == "pass" then return "side"
    elseif state.hostAt then return state.hostAt() end
    return "none"
  end
  function H.update(dt)
    local ids = S.saying()
    if ids then
      local o = {}
      for i, id in ipairs(ids) do local c = S.line(id); o[i] = c and c[5] or "" end
      words = table.concat(o, " "):gsub(", (%l)", " %1"); still = 0; mood = nil
      for _, id in ipairs(ids) do local k = id:match("^%a+"); if GLAD[k] then mood = "glad" elseif OUCH[k] then mood = "ouch" end end
    else still = still + dt end
    H.up = host() and still < 0.7
    on = max(0, min(1, on + (H.up and dt * 5 or -dt * 5)))
  end
  function H.draw(state)
    local who = host()
    if not who then return end
    local where, stays = spot(state)
    if where == "none" then return end
    local t = K.time()
    if stays then H.at = H.at == state and H.at or state end
    local k = 1 - (1 - (stays and 1 or on)) ^ 3
    if k <= 0.01 then return end
    local talking = S.saying() ~= nil
    -- Between lines they hold the look that goes with the last one.
    local m = not talking and still < 1.6 and (mood == "glad" and "cheer" or mood == "ouch" and "scared") or nil
    local say = on > 0.05 and words ~= ""
    if where == "window" or where == "corner" or where == "bet" then
      local w, h = 98, 100
      local x, y = 1072, where == "bet" and 424 or 218
      local v = K.view
      g.push(); g.translate(x + w / 2, y + h / 2); g.scale(k); g.translate(-x - w / 2, -y - h / 2)
      K.panel(x, y, w, h, C.deep, 0.98, 12); A.col(who == 1 and A.pc[4] or A.pc[7], 0.35); g.rectangle("fill", x + 3, y + 3, w - 6, h - 6)
      if k > 0.98 then g.setScissor(v.x + (x + 2) * v.s, v.y + (y + 2) * v.s, (w - 4) * v.s, (h - 4) * v.s); figure(who, x + w / 2, y + h + 26, 1.75, m, t); g.setScissor() end
      A.col(C.sun); g.setLineWidth(3); g.rectangle("line", x, y, w, h, 12); g.pop()
      if say and where ~= "corner" then bubble(884, y, 172, h, 1070, y + 54, on, true) end
      return
    end
    local x, y, z = 1206, 706, 1.35
    if where == "side" then x, y, z = 1166, 512, 2.7 elseif where == "left" then x, y, z = 190, 316, 2.7 elseif where == "top" then x, y, z = 1206, 172, 1.9 elseif where == "big" then x, y, z = 1130, 592, 3.4 end
    local off = stays and 0 or (1 - k) * 220
    if where ~= "low" and where ~= "top" then A.spot(x + off, y, 210, 230, who == 1 and A.pc[4] or A.pc[7], 0.3) end
    figure(who, x + off, y, z, m, t)
    if not say then return end
    if where == "low" then bubble(870, 632, 288, 76, 1172, 668, on, true)
    elseif where == "top" then bubble(930, 30, 226, 96, 1168, 92, on, true)
    elseif where == "left" then bubble(40, 24, 300, 84, x, 118, on)
    elseif where == "big" then bubble(960, 214, 300, 120, x, 356, on)
    else bubble(1044, 252, 230, 92, x + off, 344, on) end
  end
  return H
end
