-- The round intros: a short looping example of each round, and up to three lines of rules.
-- Each entry has draw(t), which paints a 600 by 320 scene, and steps(R), a list of lines.
return function(sh, K)
  local A, C, g = K.A, K.C, K.g
  local D = {}
  local function seat(k) local sd = sh.sides[(k - 1) % #sh.sides + 1]; return sh.color(sd), sd.members[1] end
  local function tile(x, y, w, h, text, c, tc, size) K.panel(x, y, w, h, c, 0.98, 10); A.fit(text, x + 6, y, w - 12, h, "body", size or 20, tc or C.ink, "center", 11) end
  -- The four buttons on a controller, big, with one being pressed.
  local function pad(x, y, lit, down)
    A.col(C.deep); g.circle("fill", x, y, 58); A.col(C.snow, 0.3); g.setLineWidth(2); g.circle("line", x, y, 58)
    for name, o in pairs { top = { 0, -1 }, right = { 1, 0 }, bottom = { 0, 1 }, left = { -1, 0 } } do
      local on = name == lit
      if on and down then A.col(C.sun, 0.35); g.circle("fill", x + o[1] * 32, y + o[2] * 32, 26) end
      A.col(on and C.sun or C.slate); g.circle("fill", x + o[1] * 32, y + o[2] * 32, on and (down and 14 or 17) or 14)
    end
  end
  -- A stick being pushed: dx and dy from -1 to 1.
  local function stick(x, y, dx, dy)
    A.col(C.deep); g.circle("fill", x, y, 40); A.col(C.snow, 0.3); g.setLineWidth(2); g.circle("line", x, y, 40)
    A.col(C.sun); g.circle("fill", x + dx * 16, y + dy * 16, 24)
  end
  local function bubble(x, y, text, c, k) if k > 0 and k < 1 then A.text(text, x - 100, y - k * 26, 200, "display", 40, c, "center", math.min(1, (1 - k) * 3)) end end

  D.warmup = {
    steps = function(R)
      return { R.all and "Everyone answers every question" or "Take turns answering", "Press the button that matches your answer", "Faster answers score more, and the points go up as you go" }
    end,
    draw = function(t)
      local c = t % 5
      local down, show = c > 2 and c < 2.4, c > 2.4
      K.panel(16, 14, 568, 66, C.ink, 0.95, 12); A.fit("How many legs does a spider have?", 30, 14, 540, 52, "body", 27, C.snow)
      A.col(C.slate); g.rectangle("fill", 30, 68, 540, 6); A.col(C.sun); g.rectangle("fill", 30, 68, 540 * (1 - math.min(c, 2.2) / 7), 6)
      local at = { { 125, 96, "Six" }, { 230, 164, "Ten" }, { 125, 232, "Twelve" }, { 20, 164, "Eight" } }
      for i, b in ipairs(at) do
        local ok = i == 4
        tile(b[1], b[2], 190, 56, b[3], show and (ok and C.good or C.slate) or (ok and down and C.sun or C.snow), show and not ok and C.mist or C.ink, 25)
        if show and ok then A.tick(b[1] + 24, b[2] + 28, 18, C.ink) end
      end
      pad(512, 192, "left", down)
      if show then bubble(512, 100, "+180", C.good, (c - 2.4) / 1.8) end
    end,
  }
  D.trail = {
    steps = function(R)
      return { "Last place picks the category first", R.all and "Everyone answers. Up to 600 points for whoever picked" or "Get it right for up to 600 points", R.all and "If they miss, everyone else's points are doubled" or "Speed counts, so pick one you know" }
    end,
    draw = function(t)
      local c = t % 5
      local path = { 1, 2, 3, 6 }
      local on = path[math.min(4, math.floor(c / 0.6) + 1)]
      local down = c > 2.7
      local n = #sh.cats
      for i, cat in ipairs(sh.cats) do
        local x, y = 14 + (i - 1) % 3 * 146, 40 + math.floor((i - 1) / 3) * 126
        local sel = i == math.min(on, n)
        K.panel(x, y, 136, 114, K.catColor(cat), (down and not sel) and 0.3 or 0.98, 10)
        A.fit(cat, x + 8, y + 8, 120, 98, "display", 24, C.ink, "center", 12)
        if sel then A.col(C.snow); g.setLineWidth(6); g.rectangle("line", x - 2, y - 2, 140, 118, 4) end
      end
      if not down then stick(522, 170, c < 1.8 and (c % 0.6 < 0.3 and 1 or 0) or 0, c >= 1.8 and c < 2.1 and 1 or 0)
      else pad(522, 170, "right", c < 3.1) end
      if down then bubble(522, 84, "Up to 600", C.sun, (c - 2.7) / 2.3) end
    end,
  }
  D.pack = {
    steps = function(R)
      return R.all and { "Seven of the twelve are right. Grab them before anyone else", "The lowest score gets a 3-second head start", "100 points each. A wrong grab freezes you for 3 seconds" }
        or { "Seven of the twelve are right. Take turns picking one", "Lowest score goes first. 150 points each", "Pick a wrong one and you're out until the next board" }
    end,
    draw = function(t)
      local c = t % 6
      A.text("Which of these are fruits?", 0, 8, 600, "body", 25, C.snow, "center")
      local w = { "Mango", "Carrot", "Fig", "Kiwi", "Plum", "Leek", "Pear", "Onion", "Lime", "Turnip", "Celery", "Guava" }
      local bad = { [2] = true, [6] = true, [8] = true, [10] = true, [11] = true }
      -- who moves where, and when they press
      local plan = { { 1, { 5, 1 }, 1.2 }, { 2, { 8, 7 }, 2.2 }, { 1, { 5, 6 }, 3.4 }, { 2, { 3, 4 }, 4.4 } }
      local taken, cur = {}, {}
      for _, p in ipairs(plan) do
        if c > p[3] then taken[p[2][2]] = p[1]; cur[p[1]] = p[2][2] elseif c > p[3] - 1 and c <= p[3] then cur[p[1]] = c > p[3] - 0.45 and p[2][2] or p[2][1] end
      end
      for i, s in ipairs(w) do
        local x, y = 14 + (i - 1) % 4 * 145, 46 + math.floor((i - 1) / 4) * 88
        local by = taken[i]
        tile(x, y, 136, 78, s, by and (bad[i] and C.slate or seat(by)) or C.snow, by and bad[i] and C.mist or C.ink, 24)
        if by and bad[i] then A.cross(x + 118, y + 18, 15, C.bad) elseif by then A.tick(x + 118, y + 18, 15, C.ink) end
      end
      for who, i in pairs(cur) do
        local x, y = 14 + (i - 1) % 4 * 145, 46 + math.floor((i - 1) / 4) * 88
        A.col((seat(who))); g.setLineWidth(6); g.rectangle("line", x - 4, y - 4, 144, 86, 4)
      end
      if c > 3.4 and c < 4.9 then A.text(sh.name(sh.sides[1]) .. (#sh.sides > 0 and " is out!" or ""), 0, 296, 600, "display", 22, C.bad, "center") end
    end,
  }
  D.nearest = {
    steps = function(R)
      return { R.all and "Everyone at once: slide your flag to your best guess" or "Taking turns, lowest score first: slide to your best guess", "Press the button to plant it. No sharing a spot", "Closest gets 400 points, plus 200 for a bullseye" }
    end,
    draw = function(t)
      local c = t % 6
      A.text("How many keys are on a piano?", 0, 12, 600, "body", 26, C.snow, "center")
      local function X(v) return 40 + (v - 40) / 80 * 400 end
      local Y = 236
      A.col(C.snow); g.setLineWidth(8); g.line(40, Y, 440, Y)
      for i = 0, 8 do g.setLineWidth(3); g.line(40 + i * 50, Y, 40 + i * 50, Y + (i % 4 == 0 and 20 or 11)) end
      A.text("40", 10, Y + 24, 60, "body", 20, C.snow, "center"); A.text("120", 410, Y + 24, 60, "body", 20, C.snow, "center")
      local a = c < 2 and 60 + 26 * math.min(1, c / 1.8) or 86
      local b = c < 2.6 and 104 - 6 * math.min(1, c / 2.4) or 98
      for k, v in ipairs { a, b } do
        local col = seat(k)
        local top = k == 1 and Y - 120 or Y - 76
        A.col(col, (k == 1 and c > 2 or k == 2 and c > 2.6) and 1 or 0.65); g.setLineWidth(5); g.line(X(v), Y, X(v), top); g.rectangle("fill", X(v), top - 4, 62, 34)
        A.text(tostring(math.floor(v + 0.5)), X(v), top, 62, "display", 24, C.ink, "center")
      end
      if c < 2 then stick(520, 150, 1, 0) else pad(520, 150, "right", c < 2.4) end
      if c > 3.2 then
        A.col(C.sun); g.polygon("fill", X(88), Y + 4, X(88) - 13, Y + 28, X(88) + 13, Y + 28)
        A.text("88", X(88) - 50, Y + 32, 100, "display", 32, C.sun, "center")
        bubble(X(86) + 10, 96, "+400", C.good, (c - 3.2) / 2.4)
      end
    end,
  }
  D.dash = {
    steps = function(R)
      return { "One race for each category. Two answers, left or right", "First to " .. R.goal .. " right takes that colour's square", "Fill your box and you win on the spot" }
    end,
    draw = function(t)
      local c = t % 6.5
      local n = math.min(5, math.floor(c / 0.9))
      local side = n % 2 == 0 and "left" or "right"
      local down = c % 0.9 > 0.55
      local words = { { "Paris", "Rome" }, { "Two", "Three" }, { "Moon", "Sun" }, { "Oxygen", "Iron" }, { "Whale", "Shark" }, { "Whale", "Shark" } }
      local col = seat(1)
      if n < 5 then
        for k = 1, 2 do
          local on = (k == 1) == (side == "left")
          K.panel(14 + (k - 1) * 220, 30, 208, 130, on and down and C.good or C.snow, 0.98, 12)
          A.fit(words[n + 1][k], 22 + (k - 1) * 220, 30, 192, 130, "display", 38, C.ink)
        end
        pad(522, 95, side, down)
      else
        A.text((sh.name(sh.sides[1])) .. " takes it!", 0, 60, 600, "display", 46, col, "center")
      end
      for k = 1, 5 do A.col(n >= k and col or C.slate); g.circle("fill", 60 + (k - 1) * 46, 232, 16); if n >= k then A.tick(60 + (k - 1) * 46, 232, 13, C.ink) end end
      -- the square drops into the box
      local s, bx, by = 38, 400, 184
      local bw, bh = sh.boxSize(s)
      A.col(C.ink); g.rectangle("fill", bx, by, bw, bh, 4); A.col(C.snow, 0.5); g.setLineWidth(2); g.rectangle("line", bx, by, bw, bh, 4)
      for i, cat in ipairs(sh.cats) do local x, y = sh.cell(bx, by, s, i); sh.square(x, y, s, K.catColor(cat), i < #sh.cats) end
      if n >= 5 then
        local x, y = sh.cell(bx, by, s, #sh.cats)
        local k = math.min(1, (c - 4.5) / 0.7); k = k * k
        local z = 90 + (s - 90) * k
        local cx, cy = 300 + (x + s / 2 - 300) * k, 170 + (y + s / 2 - 170) * k
        sh.square(cx - z / 2, cy - z / 2, z, K.catColor(sh.cats[#sh.cats]), true)
      end
    end,
  }
  return D
end
