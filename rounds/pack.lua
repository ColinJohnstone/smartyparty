-- Round: Find the Seven. Twelve items, seven belong. Two versions:
-- Everyone at once: the lowest score gets a head start, then everybody grabs.
-- Taking turns: one pick each, lowest score to highest, until all seven are found.
return function(sh, K)
  local A, S, C, g = K.A, K.S, K.C, K.g
  local R = { title = "Find the Seven", noBar = true }     -- its own hints sit where the reaction bar would
  local ALLTIME, TURN, READ, HEAD = 25, 12, 2, 3
  function R.prepare() R.all = sh.together(true) end
  function R.start() R.board = 0; R.next() end
  local function lowest()                                  -- everyone tied for last, unless that's everyone
    local o = sh.lowFirst()
    local t, n = {}, 0
    for _, sd in ipairs(o) do if sd.score == o[1].score then t[sd] = true; n = n + 1 end end
    return n < #o and t or nil
  end
  function R.next()
    R.board = R.board + 1
    if R.board > 2 then return sh.finishRound() end
    local src = sh.special("list")
    local r, w = {}, {}
    for i, x in ipairs(src.right) do r[i] = x end
    for i, x in ipairs(src.wrong) do w[i] = x end
    K.shuffle(r); K.shuffle(w)
    S.talk(2, 0.3, "c_" .. src.cat)
    R.tiles = {}
    for i = 1, 7 do R.tiles[i] = { s = r[i], ok = true } end
    for i = 1, 5 do R.tiles[7 + i] = { s = w[i] } end
    K.shuffle(R.tiles)
    R.q, R.cat, R.real, R.found, R.t, R.msg = src.q, src.cat, src.real, 0, 0, nil
    for _, sd in ipairs(sh.sides) do sd.cur, sd.haul, sd.stun, sd.out = 1, 0, 0, false end
    R.phase, R.wait = "read", 0.8 + K.beat(READ)                          -- a moment to read before anyone can grab
    if R.all then
      R.left = ALLTIME * K.relax()
      R.early = lowest()
      for i, sd in ipairs(sh.sides) do sd.cur = ({ 1, 4, 9, 12, 2, 11, 3, 10 })[i] end
    else
      R.order, R.k, R.sd = sh.lowFirst(), 0, nil
      R.left = TURN * K.relax()
    end
  end
  local function over()
    R.phase, R.t = "over", 0
    if R.found == 7 then S.talk(3, 0.6, "seven") end
    for _, sd in ipairs(sh.sides) do sh.rotate(sd) end
  end
  local function nextTurn()
    if R.found == 7 then return over() end
    for _ = 1, #R.order do
      R.k = R.k % #R.order + 1
      local sd = R.order[R.k]
      if not sd.out then
        R.sd, R.left, R.phase, R.msg = sd, TURN * K.relax(), "play", nil
        if R.tiles[sd.cur].by then for i, t in ipairs(R.tiles) do if not t.by then sd.cur = i; break end end end
        return
      end
    end
    over()                                                 -- everybody's out
  end
  local function pause(msg) R.msg, R.phase, R.t = msg, "pause", 0 end
  -- Who can grab right now?
  local function may(sd)
    if R.all then return R.phase == "play" or R.phase == "head" and R.early[sd] end
    return R.phase == "play" and R.sd == sd
  end
  local function grab(sd)
    local t = R.tiles[sd.cur]
    if t.by or sd.stun > 0 or not may(sd) then return end
    t.by, t.at = sd, K.time()
    sh.tally(sd, t.ok, R.real)
    if t.ok then
      R.found = R.found + 1; sd.haul = sd.haul + 1
      sh.award(sd, R.all and 100 or 150, R.cat); S.play("right")
      if R.all then if R.found == 7 then over() end else pause("Right! " .. (7 - R.found) .. " left") end
    else
      S.play("wrong")
      if R.all then sd.stun = 3 else sd.out = true; pause(sh.name(sd) .. " is out until the next board") end
    end
  end
  function R.update(dt)
    R.t = R.t + dt
    if R.phase == "read" then
      R.wait = R.wait - dt
      if R.wait <= 0 then
        if not R.all then nextTurn()
        elseif R.early then R.phase, R.wait = "head", HEAD; S.play("go")
        else R.phase = "play"; S.play("go") end
      end
    elseif R.phase == "head" then
      local b = R.wait; R.wait = b - dt; sh.tick(b, R.wait)
      for _, sd in ipairs(sh.sides) do sd.stun = math.max(0, sd.stun - dt) end
      if R.wait <= 0 then R.phase = "play"; S.play("go") end
    elseif R.phase == "play" then
      local b = R.left; R.left = b - dt; sh.tick(b, R.left)
      for _, sd in ipairs(sh.sides) do sd.stun = math.max(0, sd.stun - dt) end
      if R.left <= 0 then if R.all then over() else R.sd.out = true; S.play("wrong"); pause("Out of time. " .. sh.name(R.sd) .. " is out") end end
    elseif R.phase == "pause" and R.t > 1.3 then nextTurn()
    elseif R.phase == "over" and R.t > 5 then sh.checkpoint(R.next) end
  end
  function R.press(dev, kind, v)
    if R.phase == "over" then if R.t > 1 and kind == "face" and v == "right" then sh.checkpoint(R.next) end return end
    for _, sd in ipairs(R.all and sh.sides or { R.sd }) do
      if sh.dev(sd) == dev or (dev == "touch" and not R.all) then
        if kind == "nav" then
          local c, r = (sd.cur - 1) % 4, math.floor((sd.cur - 1) / 4)
          if v == "left" then c = (c - 1) % 4 elseif v == "right" then c = (c + 1) % 4 elseif v == "up" then r = (r - 1) % 3 else r = (r + 1) % 3 end
          sd.cur = r * 4 + c + 1; S.play("move")
        elseif v == "right" then grab(sd) end
        return
      end
    end
  end
  function R.free(seat) return not R.all and R.phase == "play" and R.sd ~= nil and sh.active(R.sd) ~= seat end
  function R.progress() return ((R.board or 1) - 1) / 2 + (R.found or 0) / 14 end
  local function names(set) local o = {}; for _, sd in ipairs(sh.sides) do if set[sd] then o[#o + 1] = sh.name(sd) end end return table.concat(o, " and ") end
  function R.draw()
    local cc = K.catColor(R.cat)
    sh.header(R.q, R.phase == "over" and "These were the seven" or (7 - R.found) .. " left to find", 30, 104)
    A.col(cc); g.rectangle("fill", 110, 18, 250, 32); A.fit(R.cat, 118, 18, 234, 32, "body", 19, C.ink, "center", 11)
    if R.phase ~= "over" then sh.bar(R.left, (R.all and ALLTIME or TURN) * K.relax(), 142, cc) end
    for i, t in ipairs(R.tiles) do
      local x, y = 90 + ((i - 1) % 4) * 278, 164 + math.floor((i - 1) / 4) * 114
      local c, tc, al = C.snow, C.ink, 1
      if t.by and t.ok then c = sh.color(t.by) elseif t.by then c, tc, al = C.slate, C.mist, 0.6
      elseif R.phase == "over" then if t.ok then c = C.good else c, tc, al = C.slate, C.mist, 0.6 end end
      K.panel(x, y, 266, 100, c, al, 16)
      A.fit(t.s, x + 14, y + 6, 238, 88, "body", 28, tc, "center", 15)
      if t.by and not t.ok then A.cross(x + 240, y + 24, 18, C.bad) elseif t.by then A.tick(x + 240, y + 24, 18, C.ink) end
      K.hit(x, y, 266, 100, function()
        for _, sd in ipairs(R.all and sh.sides or { R.sd }) do if K.touch.mine(sh.active(sd)) then sd.cur = i; grab(sd); return end end
      end)
    end
    if R.phase ~= "over" then
      for k, sd in ipairs(R.all and sh.sides or { R.sd }) do
        local x, y = 90 + ((sd.cur - 1) % 4) * 278, 164 + math.floor((sd.cur - 1) / 4) * 114
        local o = not R.all and 4 or sh.crowd() and k * 2 or k * 4
        g.setLineWidth(sh.crowd() and 4 or 6); A.col(sh.color(sd), (sd.stun > 0 or R.all and not may(sd)) and 0.35 or 1); g.rectangle("line", x - o, y - o, 266 + 2 * o, 100 + 2 * o, 18)
      end
    end
    local note, mood = {}, {}
    for i, sd in ipairs(sh.sides) do
      if R.phase == "over" then note[i] = sd.haul > 0 and sd.haul .. " found" or nil
      elseif R.all then
        note[i] = sd.stun > 0 and "Frozen!" or R.phase == "head" and (R.early[sd] and "Go!" or "Wait") or sd.haul > 0 and sd.haul .. " found" or nil
        mood[i] = sd.stun > 0 and "sad" or nil
      elseif sd.out then note[i], mood[i] = "Out", "sad" end
    end
    local crowd = sh.crowd()
    sh.podiums { active = not R.all and R.sd and R.phase ~= "over" and R.sd.i or nil, note = (not crowd or R.phase ~= "read") and note or nil, mood = mood }
    local text
    if R.phase == "read" then text = R.all and R.early and names(R.early) .. " will get a head start" or "Get ready..."
    elseif R.phase == "head" then text = names(R.early) .. " first! Everyone else in " .. math.ceil(R.wait)
    elseif R.phase == "pause" then text = R.msg
    elseif R.phase == "play" and not R.all then text = sh.name(R.sd) .. ", pick one" end
    if text then
      A.col(C.ink, 0.92); g.rectangle("fill", 340, 506, 600, 44, 14); A.fit(text, 356, 506, 568, 44, "display", 28, C.sun, "center", 15)
    end
  end
  return R
end
