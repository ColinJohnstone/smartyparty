-- Round: Plant Your Flag. Every answer is a number. Closest flag wins the most.
return function(sh, K)
  local A, S, C, g = K.A, K.S, K.C, K.g
  local R = { title = "Plant Your Flag" }
  local X0, X1, Y = 150, 1130, 420
  local PTS = { { 400, 150 }, { 400, 250, 100 }, { 400, 250, 100, 0 }, { 400, 300, 200, 100 } }
  function R.prepare() R.all = sh.together(true) end
  function R.start() R.k = 0; R.next() end
  function R.next()
    R.k = R.k + 1
    if R.k > 4 then return sh.finishRound() end
    R.q = sh.special("number")
    -- Shift the line about so the answer is never in a predictable place.
    local wide, tidy = R.q.hi - R.q.lo, 1
    while wide / tidy > 60 do tidy = tidy * (tostring(tidy):sub(1, 1) == "2" and 2.5 or 2) end
    local lo = math.floor((R.q.a - wide * (0.14 + 0.72 * love.math.random())) / tidy) * tidy
    if R.q.lo >= 0 then lo = math.max(R.q.lo > 0 and 1 or 0, lo) end
    local hi = lo + wide
    if R.q.unit == "percent" and hi > 100 then hi, lo = 100, 100 - wide end
    if lo < R.q.a and hi > R.q.a and lo == math.floor(lo) and hi == math.floor(hi) then R.q.lo, R.q.hi = lo, hi end
    local range = R.q.hi - R.q.lo
    R.step = math.max(1, math.floor(range / 200))
    R.max = math.floor(range / R.step)
    R.phase, R.t, R.left, R.total = "place", 0, 20 * K.relax(), 20 * K.relax()
    R.order = sh.lowFirst(); R.turn = 1
    R.wait = K.beat(2.4)                                   -- read first, then slide
    S.play("whoosh"); S.talk(2, 0.3, "c_" .. R.q.cat)
    for _, sd in ipairs(sh.sides) do sd.k, sd.set, sd.hold = math.floor(R.max * (0.1 + 0.8 * love.math.random())), false, 0 end
  end
  local function val(sd) return R.q.lo + math.floor(sd.k + 0.5) * R.step end
  local function px(v) return X0 + (X1 - X0) * (v - R.q.lo) / (R.q.hi - R.q.lo) end
  local function current(sd) return R.all or R.order[R.turn] == sd end
  local function blocked(sd)
    for _, o in ipairs(sh.sides) do if o ~= sd and o.set and math.abs(math.floor(o.k + 0.5) - math.floor(sd.k + 0.5)) < math.max(1, R.max * 0.012) then return true end end
  end
  local function reveal()
    R.phase, R.t, R.shown = "reveal", 0, false
    for _, sd in ipairs(sh.sides) do sd.off = math.abs(val(sd) - R.q.a) end
  end
  local function plant(sd, forced)
    if sd.set then return end
    if blocked(sd) then
      if not forced then sd.nope = K.time(); S.play("no"); return end
      local free = sd.k                                  -- time's up: take the nearest free spot
      for d = 1, R.max do
        sd.k = math.min(R.max, free + d); if not blocked(sd) then break end
        sd.k = math.max(0, free - d); if not blocked(sd) then break end
      end
    end
    sd.set = true; K.buzz(sh.active(sd))
    if R.all then
      for _, o in ipairs(sh.sides) do if not o.set then return end end
      reveal()
    else
      R.turn, R.left = R.turn + 1, R.total
      if R.turn > #R.order then reveal() end
    end
  end
  local function score()
    R.shown = true
    local o = {}
    for i, sd in ipairs(sh.sides) do o[i] = sd end
    table.sort(o, function(a, b) if a.off ~= b.off then return a.off < b.off end return a.i < b.i end)
    local bull = math.max(0.5, (R.q.hi - R.q.lo) * 0.01)
    local rank = 1
    for i, sd in ipairs(o) do
      if i > 1 and sd.off > o[i - 1].off then rank = i end
      local p = (PTS[math.min(#o - 1, 4)] or PTS[1])[rank] or 0
      sd.bull = sd.off <= bull
      if sd.bull then p = p + 200; local l = K.seats()[sh.active(sd)].log; l.bull = l.bull + 1; S.talk(3, 0.5, "bull") end
      sd.rank = rank
      sh.tally(sd, rank == 1)
      sh.award(sd, p, R.q.cat)
      sh.rotate(sd)
    end
    S.play("right")
  end
  function R.update(dt)
    if R.phase == "place" and R.wait > 0 then
      R.wait = R.wait - dt
      if R.wait <= 0 then S.play("go") end
      return
    end
    R.t = R.t + dt
    if R.phase == "place" then
      local b = R.left; R.left = b - dt; sh.tick(b, R.left)
      for _, sd in ipairs(sh.sides) do
        if not sd.set and current(sd) then
          local h = K.I.held(sh.dev(sd))
          if h == 0 then sd.hold = 0 else
            sd.hold = sd.hold + dt
            if sd.hold > 0.22 then sd.k = math.max(0, math.min(R.max, sd.k + h * dt * R.max * math.min(0.55, 0.06 + sd.hold * 0.28))) end
          end
        end
      end
      if R.left <= 0 then
        if R.all then for _, sd in ipairs(sh.sides) do if R.phase == "place" then plant(sd, true) end end else plant(R.order[R.turn], true) end
      end
    else
      if not R.shown and R.t > 1.5 then score() end
      if R.t > 6.5 then sh.checkpoint(R.next) end
    end
  end
  function R.press(dev, kind, v)
    if R.phase == "reveal" then if R.shown and R.t > 1.8 + K.beat(1.6) and kind == "face" and v == "right" then sh.checkpoint(R.next) end return end
    if R.wait > 0 then return end
    for _, sd in ipairs(sh.sides) do
      if not sd.set and current(sd) and (sh.dev(sd) == dev or (dev == "touch" and not R.all)) then
        if kind == "nav" then
          if v == "left" then sd.k = math.max(0, math.floor(sd.k + 0.5) - 1) elseif v == "right" then sd.k = math.min(R.max, math.floor(sd.k + 0.5) + 1) end
        elseif v == "right" then plant(sd) end
        return
      end
    end
  end
  local function fmt(v) return tostring(math.floor(v + 0.5)) .. (R.q.unit ~= "" and " " .. R.q.unit or "") end
  function R.free(seat)
    if R.phase ~= "place" or R.wait > 0 then return false end
    for _, sd in ipairs(sh.sides) do if sh.active(sd) == seat then return sd.set or not current(sd) end end
    return true
  end
  function R.progress() return ((R.k or 1) - 1) / 4 end
  function R.draw()
    sh.header(R.q.q, R.q.cat, 34, 130)
    if R.phase == "place" then sh.bar(R.left, R.total, 172, K.catColor(R.q.cat)) end
    A.col(C.ink, 0.8); g.rectangle("fill", X0 - 60, 200, X1 - X0 + 120, 306, 24)
    A.col(C.snow); g.setLineWidth(10); g.line(X0, Y, X1, Y)
    for i = 0, 10 do A.col(C.snow); g.setLineWidth(3); local x = X0 + (X1 - X0) * i / 10; g.line(x, Y, x, Y + (i % 5 == 0 and 24 or 14)) end
    A.text(fmt(R.q.lo), X0 - 80, Y + 32, 160, "body", 24, C.snow, "center"); A.text(fmt(R.q.hi), X1 - 80, Y + 32, 160, "body", 24, C.snow, "center")
    for i, sd in ipairs(sh.sides) do
      if sd.set or current(sd) or R.phase == "reveal" then
        local x = px(val(sd))
        local many = sh.crowd()                             -- one height each when there are lots of flags
        local top = many and Y - 34 - (i - 1) * 25 or Y - 78 - (i - 1) % 4 * 34
        local fh = many and 24 or 34
        local shake = sd.nope and K.time() - sd.nope < 0.3 and math.sin(K.time() * 60) * 6 or 0
        A.col(sh.color(sd), sd.set and 1 or 0.7); g.setLineWidth(5); g.line(x + shake, Y, x + shake, top)
        local label = fmt(val(sd))
        local w = math.max(74, A.font("display", many and 19 or 24):getWidth(label) + 22)
        local lx = math.max(X0 - 50, math.min(X1 + 50 - w, x + shake))
        g.rectangle("fill", lx, top - 6, w, fh, 6)
        A.fit(label, lx + 4, top - 6, w - 8, fh, "display", many and 19 or 24, C.ink, "center", 12)
      end
    end
    local mood, lock, note = {}, {}, {}
    for i, sd in ipairs(sh.sides) do
      lock[i] = R.phase == "place" and sd.set
      if R.shown and R.phase == "reveal" then mood[i] = sd.rank == 1 and "happy" or sd.rank == #sh.sides and "sad" or nil; note[i] = sd.bull and "Bullseye!" or nil end
    end
    if R.phase == "reveal" then
      local x = px(R.q.a)
      local k = math.min(1, R.t / 1.2); k = 1 - (1 - k) ^ 3
      local at = X0 + (x - X0) * k
      A.col(C.sun); g.polygon("fill", at, Y + 4, at - 16, Y + 34, at + 16, Y + 34)
      if R.t > 1.2 then
        K.panel(math.max(110, math.min(870, at - 150)), Y + 36, 300, 48, C.sun, 1, 12)
        A.fit(fmt(R.q.a), math.max(110, math.min(870, at - 150)) + 8, Y + 36, 284, 48, "display", 34, C.ink)
      end
    else
      local who = R.wait > 0 and "Read it first..." or K.touch.on and "Slide the flag with your finger" or R.all and "Hold left or right to slide" or sh.name(R.order[R.turn]) .. ", where's your flag going?"
      A.text(who, 100, Y + 50, 760, "body", 24, C.sun, "center")
      K.hint(880, Y + 48, "right", "Plant flag")
      K.hit(X0 - 40, 210, X1 - X0 + 80, Y - 190, function(mx)
        for _, sd in ipairs(sh.sides) do
          if R.phase == "place" and R.wait <= 0 and not sd.set and current(sd) and K.touch.mine(sh.active(sd)) then sd.k = math.max(0, math.min(R.max, (mx - X0) / (X1 - X0) * R.max)); return end
        end
      end, true)
    end
    sh.podiums { mood = mood, lock = lock, note = note, active = R.phase == "place" and not R.all and R.order[R.turn].i or nil }
  end
  return R
end
