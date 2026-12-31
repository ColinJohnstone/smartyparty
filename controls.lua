-- The controllers screen. On a Switch each player just presses a button to show up, and new
-- controllers are paired on the console's own screen (native.lua opens that directly when it
-- can, and then this screen isn't used). Elsewhere, up to eight controllers set themselves up side by side:
-- each card asks for the top, right, bottom and left button, then a push up on the stick.
return function(K)
  local A, I, S, C, g = K.A, K.I, K.S, K.C, K.g
  local M = { cards = {} }
  local ASK = { "top", "right", "bottom", "left" }
  local HOLD = 1

  local function find(j) for i, c in ipairs(M.cards) do if c.j == j then return c, i end end end
  local function restart(c) c.step, c.ids, c.dp, c.hold, c.calm, c.L, c.lit = 1, {}, false, nil, 0, nil, nil end
  local function add(j)
    if #M.cards >= 8 then return end
    local c = { j = j, name = j:getName() }
    restart(c); c.since = K.time()
    if I.nx then c.ids, c.step, c.L, c.name = { unpack(I.NXIDS) }, 6, I.auto(j), "Controller " .. (j:getID()) end
    M.cards[#M.cards + 1] = c
    S.play("join")
    return c
  end
  local function ready() local n = 0; for _, c in ipairs(M.cards) do if c.step == 6 then n = n + 1 end end return n end

  -- first: the controller that opened the screen, if any. done(devs) runs at the end.
  function M.enter(first, back, done)
    M.cards, M.back, M.done, M.t = {}, back, done, 0
    I.capture = M.capture
    if first then add(first) end
  end
  function M.finish(cancel)
    I.capture = nil
    if cancel then S.play("move"); return M.back() end
    local devs = {}
    for _, c in ipairs(M.cards) do if c.step == 6 then devs[#devs + 1] = I.dev(c.j) end end
    S.play("right"); M.done(devs)
  end

  function M.capture(j, id, menu, dpad)
    local c = find(j)
    if dpad then return end                                  -- the same press also arrives by number
    if not c then add(j); return end                         -- the first press only wakes the card
    if K.time() - c.since < 0.25 then return end
    if menu then                                             -- plus or minus starts this card again...
      if c.step == 1 and I.nx then                           -- ...or puts the normal buttons back
        c.ids, c.step, c.L = { unpack(I.NXIDS) }, 6, I.auto(j); S.play("move"); return
      end
      if c.step == 1 and I.known(I.dev(j)) then return M.finish(true) end   -- ...or leaves, if nothing's been changed
      restart(c); S.play("move"); return
    end
    if c.step <= 4 then
      for _, x in ipairs(c.ids) do if x == id then c.again = K.time(); S.play("no"); return end end
      c.ids[c.step] = id; c.step = c.step + 1; c.calm = 0; S.play("lock")
    elseif c.step == 5 then
      if c.calm > 0.3 then M.learn(c, 1, 0) end              -- no stick? any button skips it
    else
      for i, x in ipairs(c.ids) do if x == id then c.lit, c.litT = ASK[i], K.time(); S.play("move"); if i == 2 or i == 3 then c.hold, c.holdB = 0, i end end end
    end
  end
  function M.learn(c, pair, rot)
    -- Did the d-pad serve as the four buttons? (A left Joy-Con on its side does that.)
    local hits = c.dpCount or 0
    I.teach(c.j, c.ids, pair, rot, hits >= 3)
    c.L, c.step = I.layout[I.dev(c.j)], 6
    S.play("right")
  end

  local function held(c)
    local id = c.ids[c.holdB]
    if id:sub(1, 1) == "b" then return c.j:isDown(tonumber(id:sub(2))) end
    return c.j:getHat(tonumber(id:sub(2, -2))):find(id:sub(-1), 1, true) ~= nil
  end
  local DPRAW = { b13 = true, b14 = true, b15 = true, b16 = true }
  function M.update(dt)
    M.t = M.t + dt
    for i = #M.cards, 1, -1 do
      local c = M.cards[i]
      if not c.j:isConnected() then table.remove(M.cards, i)
      elseif c.step == 5 then
        c.dpCount = 0
        for _, id in ipairs(c.ids) do
          if id:sub(1, 1) == "h" or not c.j:isGamepad() and DPRAW[id] then c.dpCount = c.dpCount + 1 end
          if c.j:isGamepad() then for _, d in ipairs { "dpup", "dpdown", "dpleft", "dpright" } do
            local ok, kind, n = pcall(c.j.getGamepadMapping, c.j, d)
            if ok and kind == "button" and id == "b" .. n then c.dpCount = c.dpCount + 1 end
          end end
        end
        local most, pair, x, y = 0, 1, 0, 0
        for p = 1, math.min(2, math.floor(c.j:getAxisCount() / 2)) do
          local ax, ay = c.j:getAxis(p * 2 - 1), c.j:getAxis(p * 2)
          local m = math.max(math.abs(ax), math.abs(ay))
          if m > most then most, pair, x, y = m, p, ax, ay end
        end
        if most < 0.4 then c.calm = c.calm + dt
        elseif most > 0.7 and c.calm > 0.15 then             -- which way is "up" on this stick?
          if math.abs(y) >= math.abs(x) then M.learn(c, pair, y < 0 and 0 or 2) else M.learn(c, pair, x > 0 and -1 or 1) end
        end
        if c.j:getAxisCount() < 2 and c.calm > 0.5 then M.learn(c, 1, 0) end
      elseif c.step == 6 and c.hold then
        if not held(c) then c.hold = nil
        else c.hold = c.hold + dt; if c.hold >= HOLD then if c.holdB == 3 then return M.finish(true) elseif ready() == #M.cards then return M.finish() end end end
      end
    end
  end
  -- Keyboard and touch.
  function M.press(_, kind, v)
    if kind == "start" or kind == "face" and v == "bottom" then M.finish(true)
    elseif kind == "face" and v == "right" and ready() > 0 and ready() == #M.cards then M.finish() end
  end

  function M.draw()
    local t = K.time()
    A.scene(t, 0.5)
    A.text(I.nx and "Controllers" or "Set up controllers", 0, 26, 1280, "display", 56, C.snow, "center")
    A.text(I.nx and "Everyone who's playing: press any button." or "Hold your controller the way you'll play, then press what your card asks for.", 0, 94, 1280, "body", 23, C.mist, "center")
    local slim = #M.cards > 3
    for i = 1, slim and 8 or 4 do
      local x, y, w, h = 60 + (i - 1) * 295, 142, 275, I.nx and 372 or 420
      if slim then x, w = 60 + (i - 1) * 146, 138 end
      local c = M.cards[i]
      if not c then
        A.col(C.ink, 0.55); g.rectangle("fill", x, y, w, h)
        if i == #M.cards + 1 then
          A.fit("Press any button to add " .. (i == 1 and "a" or "another") .. " controller", x + 12, y + 110, w - 24, 160, "body", 26, C.snow)
        end
      else
        K.panel(x, y, w, h, C.deep, 0.97, 16)
        A.col(A.pc[i]); g.rectangle("fill", x, y, w - 16, 7)
        A.text("Player " .. i, x, y + 18, w, "display", 34, A.pc[i], "center")
        A.fit(c.name or "Controller", x + 20, y + 58, w - 40, 26, "body", 17, C.mist)
        local cx, cy = x + w / 2, y + 170
        if c.step <= 4 then
          local r = 34 + math.sin(t * 6) * 2
          A.diamond(cx, cy, r, ASK[c.step], A.pc[i])
          A.text("Press the", x, y + 262, w, "body", 22, C.snow, "center")
          A.fit(ASK[c.step] .. " button", x + 6, y + 288, w - 12, 50, "display", 42, A.pc[i], "center", 16)
          A.fit(c.again and t - c.again < 1.4 and "You've used that one already" or c.step .. " of 5", x + 6, y + 336, w - 12, 46, "body", 19, c.again and t - c.again < 1.4 and C.sun or C.mist, "center", 13)
        elseif c.step == 5 then
          A.col(C.snow, 0.25); g.setLineWidth(5); g.circle("line", cx, cy, 52)
          A.col(A.pc[i]); g.circle("fill", cx, cy - 18 - math.abs(math.sin(t * 3)) * 26, 22)
          A.text("Push the stick", x, y + 262, w, "body", 22, C.snow, "center")
          A.text("up", x, y + 288, w, "display", 42, A.pc[i], "center")
          A.text("No stick? Press any button", x, y + 344, w, "body", 18, C.mist, "center")
        else
          A.diamond(slim and cx or cx - 58, slim and cy - 40 or cy, 24, c.litT and t - c.litT < 0.4 and c.lit, A.pc[i])
          local sx, sy = I.stick(c.j, c.L)
          local ox, oy = slim and cx or cx + 64, slim and cy + 52 or cy
          A.col(C.snow, 0.25); g.setLineWidth(4); g.circle("line", ox, oy, 36); A.col(A.pc[i]); g.circle("fill", ox + sx * 26, oy + sy * 26, 14)
          A.tick(cx, y + 276, 30, C.good)
          A.text("Ready", x, y + 304, w, "display", 40, C.good, "center")
          A.fit(I.nx and "Buttons wrong? Press + or -" or "Try it: the lights should follow you", x + 6, y + 344, w - 12, I.nx and 26 or 40, "body", 16, C.mist, "center", 10)
        end
        if not I.nx then A.text(c.step == 1 and I.known(I.dev(c.j)) and slim and "+ or -: cancel" or "Plus or minus: cancel" or slim and "+ or -: redo" or "Plus or minus: start again", x, y + 388, w, "body", 16, C.mist, "center") end
        if c.hold and c.hold > 0.15 then A.col(A.pc[i]); g.rectangle("fill", x, y + h - 8, w * math.min(1, c.hold / HOLD), 8) end
      end
    end
    local n = ready()
    local msg = #M.cards == 0 and "" or n < #M.cards and "Waiting for " .. (#M.cards - n) .. (#M.cards - n == 1 and " controller" or " controllers") or "All set! Hold the right-hand button to finish."
    if I.nx then
      K.panel(60, 530, 1160, 112, C.deep, 0.95, 16)
      A.text("Open the Switch's pairing screen", 90, 540, 1100, "display", 30, C.sun)
      A.text("Slide the Joy-Cons off the console, or wake a paired controller that isn't connected yet.", 90, 577, 1100, "body", 20, C.snow)
      A.text("New controller? Open that screen first, then hold the controller's SYNC button.", 90, 606, 1100, "body", 20, C.mist)
    else
      A.text(msg, 0, 582, 1280, "body", 27, n > 0 and n == #M.cards and C.good or C.sun, "center")
      A.text("Hold the bottom button, press Backspace or tap Cancel to leave without changing anything.", 0, 622, 1280, "body", 18, C.mist, "center")
    end
    if n > 0 and n == #M.cards then K.hint(430, 656, "right", "Hold: done") end
    if n > 0 then K.hint(660, 656, "bottom", "Hold: cancel") else A.text("Tap here to go back", 660, 662, 300, "body", 22, C.snow) end
    K.hit(650, 650, 300, 50, function() M.finish(true) end)
  end
  return M
end
