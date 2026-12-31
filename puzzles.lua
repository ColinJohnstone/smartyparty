-- The brain games. Every puzzle has up to four answers, one for each button, and is drawn in a
-- space 300 wide: the picture is 300 by 190, with the answers below it (or the picture is the
-- answers). L is how hard, 1 to 6. A puzzle is a table:
--   opts[1..4]  top, right, bottom, left: { text = } or { draw = function(x, y, size) }
--   correct     1 to 4
--   draw(t)     the picture, t seconds in
--   big         the four answers are the picture
--   hold        seconds of looking before the answers appear
return function(A)
  local g, C, pi, sin, cos = love.graphics, A.c, math.pi, math.sin, math.cos
  local R = love.math.random
  local Z = {}
  local function shuffle(t) for i = #t, 2, -1 do local j = R(i); t[i], t[j] = t[j], t[i] end return t end
  local function pick(n, k) local t = {}; for i = 1, n do t[i] = i end shuffle(t); local o = {}; for i = 1, k do o[i] = t[i] end return o end
  -- Puts a right answer and up to three wrong ones on random buttons.
  local function deal(p, right, wrong)
    local at = shuffle { 1, 2, 3, 4 }
    p.opts, p.correct = {}, at[1]
    p.opts[at[1]] = right
    for i = 1, math.min(3, #wrong) do p.opts[at[i + 1]] = wrong[i] end
    return p
  end
  local function numbers(right, spread)                    -- three wrong numbers near the right one
    local o, seen = {}, { [right] = true }
    local near = spread or { 1, -1, 2, -2, 3, -3, 10, -10 }
    for _ = 1, 200 do
      if #o == 3 then break end
      local v = right + near[R(#near)]
      if v >= 0 and not seen[v] then seen[v] = true; o[#o + 1] = { text = tostring(v) } end
    end
    local v = right; while #o < 3 do v = v + 1; if not seen[v] then seen[v] = true; o[#o + 1] = { text = tostring(v) } end end
    return o
  end

  -- things: the 40 little pictures
  Z.THINGS = 40
  local sheet, quads
  function Z.thing(i, x, y, size, turn, dark, a)
    if sheet == nil then
      local ok, im = pcall(g.newImage, "art/things.png"); sheet, quads = ok and im or false, {}
      if ok and im then for k = 0, 39 do quads[k + 1] = g.newQuad(k % 8 * 96, math.floor(k / 8) * 96, 96, 96, im:getDimensions()) end end
    end
    if not sheet then return end
    if dark then g.setColor(0.03, 0.07, 0.11, a or 1) else g.setColor(1, 1, 1, a or 1) end
    g.draw(sheet, quads[i], x, y, turn or 0, size / 96, size / 96, 48, 48)
  end
  local function thing(i) return { draw = function(x, y, s) Z.thing(i, x, y, s) end } end
  -- shapes and colours, chosen to stay apart for colour-blind players
  local COL = { A.hex "FFC23D", A.hex "3FA7F5", A.hex "F0503C", A.hex "2FC48D", A.hex "A06BF0", A.hex "F4F7FA" }
  local function shape(k, x, y, s, c, turn)
    A.col(c); g.push(); g.translate(x, y); g.rotate(turn or 0)
    if k == 1 then g.circle("fill", 0, 0, s * 0.46) elseif k == 2 then g.rectangle("fill", -s * 0.42, -s * 0.42, s * 0.84, s * 0.84, s * 0.08)
    elseif k == 3 then g.polygon("fill", 0, -s * 0.48, s * 0.5, s * 0.4, -s * 0.5, s * 0.4)
    elseif k == 4 then for i = 0, 4 do local a, b = i * 2 * pi / 5, 0.2 * s; g.polygon("fill", sin(a) * s * 0.52, -cos(a) * s * 0.52, sin(a + pi / 5) * b, -cos(a + pi / 5) * b, 0, 0, sin(a - pi / 5) * b, -cos(a - pi / 5) * b) end
    elseif k == 5 then g.polygon("fill", 0, -s * 0.52, s * 0.4, 0, 0, s * 0.52, -s * 0.4, 0)
    elseif k == 6 then g.rectangle("fill", -s * 0.16, -s * 0.46, s * 0.32, s * 0.92); g.rectangle("fill", -s * 0.46, -s * 0.16, s * 0.92, s * 0.32)
    elseif k == 7 then local p = {}; for i = 0, 5 do p[#p + 1] = cos(i * pi / 3) * s * 0.5; p[#p + 1] = sin(i * pi / 3) * s * 0.5 end g.polygon("fill", p)
    else g.polygon("fill", 0, -s * 0.5, s * 0.42, 0, s * 0.16, 0, s * 0.16, s * 0.46, -s * 0.16, s * 0.46, -s * 0.16, 0, -s * 0.42, 0) end      -- 8 is an arrow
    g.pop()
  end
  Z.shape, Z.COL = shape, COL

  Z.KINDS = { "Spot it", "Remember it", "Work it out", "Count it", "Picture it" }
  local list = {}
  Z.list = list
  local function game(name, kind, how, make) list[#list + 1] = { name = name, kind = kind, how = how, make = make } end

  game("Odd One Out", 1, "Three match. Which one doesn't?", function(L)
    local p = { big = true }
    local same, odd
    if L == 1 then local s = pick(7, 2); local c = COL[R(5)]; same, odd = function(x, y, z) shape(s[1], x, y, z, c) end, function(x, y, z) shape(s[2], x, y, z, c) end
    elseif L == 2 then
      local s, turn = 8, R(0, 3) * pi / 2; local c = COL[R(5)]; local off = (R(2) == 1 and 1 or -1) * pi / 2
      same, odd = function(x, y, z) shape(s, x, y, z, c, turn) end, function(x, y, z) shape(s, x, y, z, c, turn + off) end
    elseif L == 3 then
      local s, c = pick(7, 3), pick(5, 3)
      local function pile(o) return function(x, y, z) for i = 1, 3 do shape(s[i], x, y, z * (1.12 - i * 0.28), COL[c[o[i]]]) end end end
      same, odd = pile { 1, 2, 3 }, pile { 1, 3, 2 }
    else                                                   -- a grid with one square different
      local n = L == 4 and 3 or 4
      local on, flip = {}, nil
      for i = 1, n * n do on[i] = R(2) == 1 end
      flip = R(n * n); local other = L == 6 and R(n * n) or nil
      if other then on[flip], on[(flip % (n * n)) + 1] = true, false; other = (flip % (n * n)) + 1 end      -- hardest: one square moves over
      local c = COL[R(5)]
      local function grid(swap) return function(x, y, z)
        local u = z / n
        for i = 1, n * n do
          local v = on[i]
          if swap and (i == flip or i == other) then v = not v end
          A.col(v and c or C.slate, v and 1 or 0.55); g.rectangle("fill", x - z / 2 + (i - 1) % n * u + 1.5, y - z / 2 + math.floor((i - 1) / n) * u + 1.5, u - 3, u - 3, 2)
        end
      end end
      same, odd = grid(false), grid(true)
    end
    return deal(p, { draw = odd }, { { draw = same }, { draw = same }, { draw = same } })
  end)

  game("Shadow Match", 1, "Whose shadow is it?", function(L)
    local t = pick(40, 4)
    local turn = L < 3 and 0 or L < 5 and (R() - 0.5) * 2.4 or (R(2) == 1 and 1 or -1) * (1.6 + R() * 1.5)
    local slide = L % 2 == 0
    return deal({ draw = function(k)
      A.col(C.mist, 0.95); g.circle("fill", 150, 95, 88)
      Z.thing(t[1], 150 + (slide and sin(k * 2.4) * 26 or 0), 95, L >= 4 and 104 + sin(k * 1.7) * 22 or 124, turn, true)
    end }, thing(t[1]), { thing(t[2]), thing(t[3]), thing(t[4]) })
  end)

  game("Snapshot", 2, "Look hard. Which one did you see?", function(L)
    local n = math.min(6, L + 1)
    local t = pick(40, n + 3)
    local hold = 0.9 + n * 0.28
    local want = R(n)
    return deal({ hold = hold, draw = function(k)
      if k < hold then
        local cols = n <= 3 and n or math.ceil(n / 2)
        for i = 1, n do
          local r = math.floor((i - 1) / cols); local inrow = r == 0 and cols or n - cols
          Z.thing(t[i], 150 + ((i - 1) % cols - (inrow - 1) / 2) * 84, n <= 3 and 95 or 52 + r * 88, 74)
        end
        A.col(C.sun); g.rectangle("fill", 20, 184, 260 * (1 - k / hold), 5)
      else A.text("Which one was there?", 0, 74, 300, "display", 28, C.snow, "center") end
    end }, thing(t[want]), { thing(t[n + 1]), thing(t[n + 2]), thing(t[n + 3]) })
  end)

  game("Number Memory", 2, "Remember the number.", function(L)
    local n = L + 2
    local d = { R(9) }; for i = 2, n do repeat d[i] = R(0, 9) until d[i] ~= d[i - 1] end
    local function str(x) return table.concat(x) end
    local right = str(d)
    local seen, wrong = { [right] = true }, {}
    for _ = 1, 200 do
      if #wrong == 3 then break end
      local e = {}; for i = 1, n do e[i] = d[i] end
      if R(2) == 1 then local i = R(2, n - 1); e[i], e[i + 1] = e[i + 1], e[i] else local i = R(2, n); e[i] = (e[i] + R(1, 8)) % 10 end
      local s = str(e); if not seen[s] then seen[s] = true; wrong[#wrong + 1] = { text = s } end
    end
    local hold = 0.8 + n * 0.24
    return deal({ hold = hold, draw = function(k)
      if k < hold then A.fit(right, 10, 40, 280, 100, "display", 84, C.sun, "center", 30); A.col(C.sun); g.rectangle("fill", 20, 184, 260 * (1 - k / hold), 5)
      else A.text("Which number was it?", 0, 74, 300, "display", 28, C.snow, "center") end
    end }, { text = right }, wrong)
  end)

  -- Balance scales. Things are listed heaviest first; each scale compares two of them.
  game("Heavyweight", 3, "Read the scales. Which is heaviest?", function(L)
    local n = L <= 2 and 3 or 4
    local t = pick(40, n)
    local light = L >= 5 and R(2) == 1
    local s = {}; for i = 1, n - 1 do s[i] = { i, i + 1, R(2) == 1 } end
    if L >= 3 then shuffle(s) elseif R(2) == 1 then s[1], s[2] = s[2], s[1] end
    local w = 300 / #s
    local wrong = {}
    for i = 1, n do if i ~= (light and n or 1) then wrong[#wrong + 1] = thing(t[i]) end end
    return deal({ draw = function(k)
      for i, q in ipairs(s) do
        local x, tip = (i - 0.5) * w, 0.24 * math.min(1, k * 5)
        local a, b = q[1], q[2]; if q[3] then a, b, tip = b, a, -tip end      -- a is on the left
        local arm = w * 0.27
        A.col(C.mist); g.polygon("fill", x - 9, 158, x + 9, 158, x, 84); g.rectangle("fill", x - 18, 156, 36, 6, 2)
        g.setLineWidth(5); g.line(x - cos(tip) * arm, 84 + sin(tip) * arm, x + cos(tip) * arm, 84 - sin(tip) * arm)
        for m = -1, 1, 2 do
          local ex, ey = x + m * cos(tip) * arm, 84 - m * sin(tip) * arm
          local z = math.min(48, w * 0.42)
          A.col(C.sun); g.rectangle("fill", ex - z / 2, ey - 3, z, 5, 2); Z.thing(t[m == -1 and a or b], ex, ey - z * 0.55, z)
        end
      end
      A.text(light and "Which is lightest?" or "Which is heaviest?", 0, 163, 300, "display", 22, light and C.hot or C.sun, "center")
    end }, thing(t[light and n or 1]), wrong)
  end)

  game("What's Next?", 3, "Find the pattern. What comes next?", function(L)
    if L >= 4 and R(2) == 1 then                           -- numbers
      local a, seq = R(2, 9), {}
      local k = R(L == 4 and 2 or 4)
      if k == 1 then local d = R(3, 12); for i = 0, 5 do seq[i + 1] = a + d * i end
      elseif k == 2 then local d = R(3, 9); for i = 0, 5 do seq[i + 1] = a + 60 - d * i end
      elseif k == 3 then local b = R(1, 4); local v = b; for i = 1, 6 do seq[i] = v; v = v * 2 end
      else local v = a; for i = 1, 6 do seq[i] = v; v = v + i * (R(1) + 0) end end
      return deal({ draw = function() for i = 1, 5 do A.fit(tostring(seq[i]), (i - 1) * 50 + 2, 60, 46, 70, "display", 34, C.snow, "center", 14) end A.text("?", 252, 66, 46, "display", 48, C.sun, "center") end },
        { text = tostring(seq[6]) }, numbers(seq[6], { 1, -1, 2, -2, 3, 5, -4 }))
    end
    local len = L <= 1 and 2 or L <= 3 and 3 or 4
    local s, c = pick(7, 4), pick(5, 4)
    local unit = {}
    for i = 1, len do unit[i] = { s[L == 1 and i or R(math.min(len, 3))], c[i] } end
    if L >= 2 then unit[1], unit[2] = { s[1], c[1] }, { s[2], c[L >= 3 and 1 or 2] }; if len > 3 then unit[4] = { s[R(3)], c[4] } end end
    local n = len == 4 and 7 or len * 2 + R(0, len - 1)
    if n < 4 then n = 4 end
    local function at(i) return unit[(i - 1) % len + 1] end
    local right = at(n + 1)
    local function opt(u) return { draw = function(x, y, z) shape(u[1], x, y, z, COL[u[2]]) end } end
    local seen, wrong = { [right[1] .. "/" .. right[2]] = true }, {}
    local function try(u) local k = u[1] .. "/" .. u[2]; if not seen[k] and #wrong < 3 then seen[k] = true; wrong[#wrong + 1] = opt(u) end end
    for _, i in ipairs(shuffle(pick(len, len))) do try(unit[i]) end
    for _ = 1, 60 do try { s[R(4)], c[R(4)] } end
    local w = 300 / (n + 1)
    return deal({ draw = function() for i = 1, n do shape(at(i)[1], (i - 0.5) * w, 95, math.min(46, w * 0.84), COL[at(i)[2]]) end A.text("?", n * w, 70, w, "display", 44, C.sun, "center") end }, opt(right), wrong)
  end)

  game("Quick Sums", 4, "Work it out in your head.", function(L)
    local a, b, v, s
    if L == 1 then a, b = R(1, 6), R(1, 5); v, s = a + b, a .. " + " .. b
    elseif L == 2 then a, b = R(6, 14), R(2, 9); if R(2) == 1 then v, s = a + b, a .. " + " .. b else v, s = a, (a + b) .. " - " .. b end
    elseif L == 3 then if R(2) == 1 then a, b = R(2, 6), R(2, 9); v, s = a * b, a .. " x " .. b else a, b = R(13, 49), R(3, 9); v, s = a + b, a .. " + " .. b end
    elseif L == 4 then if R(2) == 1 then a, b = R(4, 9), R(4, 9); v, s = a * b, a .. " x " .. b else a, b = R(21, 60), R(12, 38); v, s = a, (a + b) .. " - " .. b end
    elseif L == 5 then if R(2) == 1 then a, b = R(6, 12), R(6, 12); v, s = a, (a * b) .. " / " .. b else a, b = R(27, 79), R(26, 69); v, s = a + b, a .. " + " .. b end
    else a, b = R(6, 12), R(6, 9); local c = R(3, 19); if R(2) == 1 then v, s = a * b + c, a .. " x " .. b .. " + " .. c else v, s = a * b - c, a .. " x " .. b .. " - " .. c end end
    return deal({ draw = function() A.fit(s, 6, 40, 288, 100, "display", 76, C.snow, "center", 30) end }, { text = tostring(v) }, numbers(v, L <= 2 and { 1, -1, 2, -2 } or { 1, -1, 2, -2, 10, -10 }))
  end)

  game("How Many?", 4, "Count them, fast.", function(L)
    local n = ({ R(3, 6), R(5, 8), R(5, 9), R(7, 11), R(8, 13), R(10, 16) })[L]
    local extra = L < 3 and 0 or R(2, 2 + L)
    local t = pick(40, 3)
    local total = n + extra
    local cols = total <= 8 and 4 or total <= 15 and 5 or 7
    local rows = math.ceil(total / cols)
    local spots, pts = pick(cols * rows, total), {}
    local w, h = 300 / cols, 186 / rows
    for i = 1, total do local k = spots[i] - 1; pts[i] = { (k % cols + 0.5) * w + (R() - 0.5) * w * 0.24, (math.floor(k / cols) + 0.5) * h + (R() - 0.5) * h * 0.2, i <= n and t[1] or t[2 + i % 2], R() * 6 } end
    local z = math.min(w, h) * 0.92
    return deal({ ask = extra > 0 and t[1] or nil, draw = function(k)
      for _, p in ipairs(pts) do Z.thing(p[3], p[1] + (L >= 5 and sin(k * 2 + p[4]) * 4 or 0), p[2], z, sin(k * 1.5 + p[4]) * 0.14) end
    end }, { text = tostring(n) }, numbers(n, { 1, -1, 2, -2 }))
  end)

  game("Biggest Number", 4, "Which is worth the most?", function(L)
    local v, o = {}, {}
    local function make()
      if L == 1 then local n = R(1, 20); return n, tostring(n) elseif L == 2 then local n = R(11, 99); return n, tostring(n)
      elseif L == 3 then local a, b = R(2, 12), R(2, 12); return a + b, a .. " + " .. b
      elseif L == 4 then local a, b = R(2, 9), R(2, 9); if R(2) == 1 then return a * b, a .. " x " .. b end local c, d = R(8, 30), R(5, 20); return c + d, c .. " + " .. d
      else local a, b = R(3, L == 5 and 9 or 12), R(3, L == 5 and 9 or 12); if R(3) > 1 then return a * b, a .. " x " .. b end local c, d = R(20, 70), R(3, 19); return c - d, c .. " - " .. d end
    end
    local base
    for _ = 1, 400 do                                      -- all different, and close together when it's hard
      if #o == 4 then break end
      local n, s = make()
      local ok = not base or L < 4 or math.abs(n - base) <= 14
      for _, x in ipairs(v) do if x == n then ok = false end end
      if ok then v[#v + 1], o[#o + 1] = n, s; base = base or n end
    end
    while #o < 4 do local n = (v[1] or 9) + #o + 40; v[#v + 1], o[#o + 1] = n, tostring(n) end
    local best = 1; for i = 2, 4 do if v[i] > v[best] then best = i end end
    local wrong = {}; for i = 1, 4 do if i ~= best then wrong[#wrong + 1] = { text = o[i] } end end
    local p = deal({ big = true, words = true }, { text = o[best] }, wrong); p.values = v; return p
  end)

  -- Shapes made of squares that can't be turned into their own reflection.
  local BITS = { { { 0, 0 }, { 0, 1 }, { 0, 2 }, { 1, 2 } }, { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 2, 1 } }, { { 0, 0 }, { 0, 1 }, { 0, 2 }, { 1, 0 }, { 1, 1 } }, { { 0, 0 }, { 0, 1 }, { 0, 2 }, { 0, 3 }, { 1, 1 } },
    { { 0, 0 }, { 0, 1 }, { 1, 1 }, { 1, 2 }, { 1, 3 } }, { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, 2 }, { 2, 2 } }, { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 1, 2 }, { 2, 2 }, { 2, 3 } }, { { 0, 0 }, { 0, 1 }, { 0, 2 }, { 0, 3 }, { 1, 3 }, { 1, 1 } } }
  local function bits(cells, flip, turn, c)
    local mx, my = 0, 0
    for _, q in ipairs(cells) do mx, my = mx + q[1], my + q[2] end
    mx, my = mx / #cells, my / #cells
    return function(x, y, z)
      local u = z / 4.4
      g.push(); g.translate(x, y); g.rotate(turn)
      A.col(c); for _, q in ipairs(cells) do g.rectangle("fill", ((q[1] - mx) * (flip and -1 or 1) - 0.5) * u, (q[2] - my - 0.5) * u, u + 0.4, u + 0.4) end
      A.col(C.ink, 0.45); g.setLineWidth(1.4); for _, q in ipairs(cells) do g.rectangle("line", ((q[1] - mx) * (flip and -1 or 1) - 0.5) * u, (q[2] - my - 0.5) * u, u, u) end
      g.pop()
    end
  end
  Z.BITS = BITS
  game("Spin It", 5, "Which one is the same, just turned?", function(L)
    local s, c = pick(#BITS, 4), COL[R(5)]
    local q = shuffle { 1, 2, 3 }
    local free = L >= 5 and (R() - 0.5) * 1.1 or 0
    local t0 = L == 1 and 0 or R(0, 3) * pi / 2
    local right = bits(BITS[s[1]], false, t0 + (L == 1 and 0 or q[1] * pi / 2 + free), c)
    local wrong = {}
    local mirrors = L <= 2 and 0 or L <= 4 and 2 or 3
    for i = 1, 3 do
      if i <= mirrors then wrong[i] = { draw = bits(BITS[s[1]], true, t0 + (q[i] + (i == 3 and 0 or 0)) * pi / 2 - free, c) } else wrong[i] = { draw = bits(BITS[s[i + 1]], false, R(0, 3) * pi / 2, c) } end
    end
    local show = bits(BITS[s[1]], false, t0, c)
    return deal({ draw = function() A.col(C.slate, 0.4); g.rectangle("fill", 75, 5, 150, 180, 8); show(150, 95, 150) end }, { draw = right }, wrong)
  end)

  game("Block Stack", 5, "How many blocks, counting the hidden ones?", function(L)
    local n = L <= 2 and 2 or 3
    local top = L <= 1 and 2 or L <= 4 and 3 or 4
    local h, total = {}, 0
    for i = 1, n do h[i] = {} for j = 1, n do                -- never taller in front, so nothing's a guess
      local most = math.min(i > 1 and h[i - 1][j] or top, j > 1 and h[i][j - 1] or top)
      h[i][j] = (i == 1 and j == 1) and R(math.max(1, top - 1), top) or math.max(0, most - R(0, L <= 3 and 1 or 2) + (R(3) == 1 and 0 or 0))
      total = total + h[i][j]
    end end
    local u = n == 2 and 30 or 24
    local c = COL[R(5)]
    local function tint(k) return { c[1] * k, c[2] * k, c[3] * k, 1 } end
    local up, left, right = tint(1), tint(0.76), tint(0.55)
    return deal({ total = total, draw = function()
      local oy = 100 + (top - n) * u * 0.42
      for i = 1, n do for j = 1, n do for k = 1, h[i][j] do
        local x, y = 150 + (j - i) * u, oy + (i + j - n - 1) * u * 0.5 - (k - 1) * u * 1.05
        A.col(up); g.polygon("fill", x, y - u * 0.5, x + u, y, x, y + u * 0.5, x - u, y)
        A.col(left); g.polygon("fill", x - u, y, x, y + u * 0.5, x, y + u * 1.55, x - u, y + u * 1.05); A.col(right); g.polygon("fill", x + u, y, x, y + u * 0.5, x, y + u * 1.55, x + u, y + u * 1.05)
        A.col(C.ink, 0.7); g.setLineWidth(1.6); g.polygon("line", x, y - u * 0.5, x + u, y, x, y + u * 0.5, x - u, y); g.line(x - u, y, x - u, y + u * 1.05, x, y + u * 1.55, x + u, y + u * 1.05, x + u, y); g.line(x, y + u * 0.5, x, y + u * 1.55)
      end end end
    end }, { text = tostring(total) }, numbers(total, { 1, -1, 2, -2 }))
  end)

  -- Four strings that cross. Which end does the marked one reach?
  game("Tangled", 5, "Follow the string from the dot. Where does it end?", function(L)
    local rows = L + 2
    local at, path = { 1, 2, 3, 4 }, { { 1, 2, 3, 4 } }    -- at[string] is its column
    local last
    for r = 1, rows do
      local k; repeat k = R(3) until k ~= last; last = k
      local swap = { [k] = true }; if L >= 3 and k ~= 2 and R(2) == 1 then swap[4 - k] = true end
      for s = 1, 4 do if swap[at[s]] then at[s] = at[s] + 1 elseif swap[at[s] - 1] then at[s] = at[s] - 1 end end
      path[r + 1] = { unpack(at) }
    end
    local start = R(4)
    local lane = function(c) return 45 + (c - 1) * 70 end
    local lines = {}
    for s = 1, 4 do
      local p = {}
      for r = 1, rows do for i = 0, 9 do local k = i / 10; local e = k * k * (3 - 2 * k); p[#p + 1] = lane(path[r][s]) + (lane(path[r + 1][s]) - lane(path[r][s])) * e; p[#p + 1] = 14 + (r - 1 + k) * 136 / rows end end
      p[#p + 1] = lane(path[rows + 1][s]); p[#p + 1] = 150; lines[s] = p
    end
    -- the ends, left to right, are answered with left, top, bottom, right
    local BUTTON = { 4, 1, 3, 2 }
    local function glyph(c) return { text = "End " .. c } end
    local p = { path = path, start = start, ends = true, draw = function(k)
      for s = 1, 4 do
        A.col(C.ink); g.setLineWidth(9); g.setLineJoin("none"); g.line(lines[s]); A.col(L <= 2 and COL[s] or C.mist); g.setLineWidth(5); g.line(lines[s])
      end
      A.col(C.sun); g.circle("fill", lane(start), 12, 9 + sin(k * 6) * 2); A.col(C.ink); g.circle("fill", lane(start), 12, 4)
      for c = 1, 4 do A.col(C.snow); g.circle("fill", lane(c), 164, 17); A.text(tostring(c), lane(c) - 17, 150, 34, "display", 25, C.ink, "center") end
    end }
    p.opts = {}; for c = 1, 4 do p.opts[BUTTON[c]] = { text = tostring(c) } end
    p.correct = BUTTON[path[rows + 1][start]]
    return p
  end)

  -- Look, then one goes. The hard ones shuffle what's left.
  game("Vanished", 2, "Take a good look. Which one's gone?", function(L)
    local n = math.min(6, L + 2)
    local t = pick(40, n + 3)
    local gone, hold = R(n), 1.1 + n * 0.28
    local cols = n <= 3 and n or math.ceil(n / 2)
    local function at(k) local r = math.floor((k - 1) / cols); local inrow = r == 0 and cols or n - cols; return 150 + ((k - 1) % cols - (inrow - 1) / 2) * 84, n <= 3 and 80 or 42 + r * 78 end
    local place = {}
    if L >= 3 then place = pick(n, n) else for i = 1, n do place[i] = i end end
    return deal({ hold = hold, gone = t[gone], left = t, n = n, draw = function(k)
      for i = 1, n do
        local x, y = at(k < hold and i or place[i])
        if k < hold or i ~= gone then Z.thing(t[i], x, y, 68) elseif L < 3 then A.text("?", x - 30, y - 28, 60, "display", 46, C.sun, "center") end
      end
      if k < hold then A.col(C.sun); g.rectangle("fill", 20, 184, 260 * (1 - k / hold), 5) else A.text("Which one's gone?", 0, 160, 300, "display", 24, C.sun, "center") end
    end }, thing(t[gone]), { thing(t[n + 1]), thing(t[n + 2]), thing(t[n + 3]) })
  end)

  -- Four cups and a ball. The cups swap in pairs; the end you want is where the ball finished.
  game("Cup Shuffle", 2, "Watch the ball. Which cup is it under?", function(L)
    local swaps, each, show = L + 2, 0.66 - L * 0.055, 0.85
    local at, path, last = { 1, 2, 3, 4 }, {}, 0           -- at[cup] is its place
    path[1] = { 1, 2, 3, 4 }
    for r = 1, swaps do
      local a, b
      repeat a = R(4); b = R(4) until a ~= b and a * 5 + b ~= last and b * 5 + a ~= last and (L >= 3 or math.abs(a - b) == 1)
      last = a * 5 + b
      for c = 1, 4 do if at[c] == a then at[c] = b elseif at[c] == b then at[c] = a end end
      path[r + 1] = { unpack(at) }
    end
    local ball = R(4)
    local BUTTON = { 4, 1, 3, 2 }                          -- places left to right are left, top, bottom, right
    local hold = show + swaps * each + 0.1
    local lane = function(c) return 45 + (c - 1) * 70 end
    local p = { hold = hold, path = path, ball = ball, draw = function(k)
      local r = math.max(0, math.min(swaps - 0.0001, (k - show) / each))
      local i = math.floor(r); local e = r - i; if k >= hold - 0.1 then e = 1 end
      e = e * e * (3 - 2 * e)
      local lift = k < show and sin(math.min(1, k / show) * pi) ^ 0.6 * 46 or 0
      for pass = 1, 2 do for c = 1, 4 do
        local from, to = path[i + 1][c], path[i + 2][c]
        local x = lane(from) + (lane(to) - lane(from)) * e
        local arc = from ~= to and sin(e * pi) * (from < to and 16 or -16) or 0
        if (arc >= 0) == (pass == 2) then
          local y = 96 + arc
          local up = c == ball and lift or 0
          if c == ball and k < show then A.col(C.hot); g.circle("fill", x, y + 22, 13); A.col(C.snow, 0.5); g.circle("fill", x - 4, y + 17, 4) end
          A.col(C.ink, 0.5); g.ellipse("fill", x, y + 36, 32, 6)
          A.col(COL[2]); g.polygon("fill", x - 20, y - 34 - up, x + 20, y - 34 - up, x + 29, y + 36 - up, x - 29, y + 36 - up)
          A.col(C.snow, 0.85); g.polygon("fill", x - 23.5, y - 6 - up, x + 23.5, y - 6 - up, x + 25.5, y + 9 - up, x - 25.5, y + 9 - up)
          A.col(C.ink, 0.25); g.polygon("fill", x + 8, y - 34 - up, x + 20, y - 34 - up, x + 29, y + 36 - up, x + 12, y + 36 - up)
        end
      end end
      if k >= hold then for c = 1, 4 do A.col(C.snow); g.circle("fill", lane(c), 164, 17); A.text(tostring(c), lane(c) - 17, 150, 34, "display", 25, C.ink, "center") end end
    end }
    p.opts = {}; for c = 1, 4 do p.opts[BUTTON[c]] = { text = tostring(c) } end
    p.correct = BUTTON[path[swaps + 1][ball]]
    return p
  end)

  game("Time Check", 3, "Read the clock. What's the time?", function(L)
    local step = ({ 60, 30, 15, 5, 5, 5 })[L]
    local now = R(0, 720 / step - 1) * step
    local add = L <= 2 and 0 or L == 3 and R(1, 2) * 30 or L == 4 and R(1, 5) * 10 or R(3, 19) * 5
    if L >= 5 and R(2) == 1 then add = -add end
    local v = (now + add) % 720
    local function str(m) m = m % 720; return (m < 60 and 12 or math.floor(m / 60)) .. ":" .. string.format("%02d", m % 60) end
    local seen, wrong = { [str(v)] = true }, {}
    local near = L == 1 and { 60, -60, 120, -120, 180 } or L == 2 and { 60, -60, 30, -30, 90 } or { 60, -60, 10, -10, 15, -15, 30, -30, 5, -5 }
    if L >= 3 then wrong[1] = { text = str(v + 60 * (R(2) * 2 - 3)) }; seen[wrong[1].text] = true end
    while #wrong < 3 do local s = str(v + near[R(#near)]); if not seen[s] then seen[s] = true; wrong[#wrong + 1] = { text = s } end end
    return deal({ now = now, add = add, draw = function()
      local cy, r = add == 0 and 95 or 78, add == 0 and 88 or 74
      A.col(C.snow); g.circle("fill", 150, cy, r); A.col(COL[2]); g.setLineWidth(6); g.circle("line", 150, cy, r)
      for h = 1, 12 do local a = h * pi / 6; A.col(C.ink); if h % 3 == 0 then A.text(tostring(h), 150 + sin(a) * (r - 19) - 20, cy - cos(a) * (r - 19) - 15, 40, "display", 22, C.ink, "center") else g.circle("fill", 150 + sin(a) * (r - 14), cy - cos(a) * (r - 14), 3) end end
      local function hand(a, len, w, c) A.col(c); g.setLineWidth(w); g.line(150, cy, 150 + sin(a) * len, cy - cos(a) * len) end
      hand(now / 720 * 2 * pi, r * 0.46, 9, C.ink); hand(now % 60 / 60 * 2 * pi, r * 0.72, 5, COL[3]); A.col(C.ink); g.circle("fill", 150, cy, 7)
      if add ~= 0 then A.text(math.abs(add) .. (add > 0 and " minutes later?" or " minutes earlier?"), 0, 158, 300, "display", 26, C.sun, "center") end
    end }, { text = str(v) }, wrong)
  end)

  game("Size Up", 1, "Same shape, four sizes. Which is biggest?", function(L)
    local gap = ({ 0.74, 0.80, 0.84, 0.87, 0.89, 0.905 })[L]
    local s = ({ 1, 2, 3, 5, 6, 7 })[R(6)]
    local c = pick(5, 4)
    local sizes = { 1, gap, gap - 0.02 - R() * 0.08, gap - 0.02 - R() * 0.16 }
    local function one(i)
      local turn, col = L >= 3 and s ~= 1 and R() * 2 * pi or 0, COL[L >= 4 and c[i] or c[1]]
      return { size = sizes[i], draw = function(x, y, z) shape(s, x, y, z * sizes[i], col, turn) end }
    end
    return deal({ big = true }, one(1), { one(2), one(3), one(4) })
  end)

  -- The answer is the pattern flipped left to right. The others are the pattern itself, upside
  -- down, or with a square out of place, and never the same as the answer.
  game("Mirror Image", 5, "Which one is its reflection?", function(L)
    local n = L <= 4 and 3 or 4
    local c = COL[R(5)]
    local cells, right, wrong
    local function key(t) local o = {}; for i = 1, n * n do o[i] = t[i] and "1" or "0" end return table.concat(o) end
    local function map(t, f) local o = {}; for y = 1, n do for x = 1, n do local u, v = f(x, y); o[(y - 1) * n + x] = t[(v - 1) * n + u] end end return o end
    for _ = 1, 500 do
      cells = {}; local on = 0
      for i = 1, n * n do cells[i] = R(2) == 1; if cells[i] then on = on + 1 end end
      right = map(cells, function(x, y) return n + 1 - x, y end)
      local seen = { [key(right)] = true }; wrong = {}
      local function try(t) if #wrong < 3 and not seen[key(t)] then seen[key(t)] = true; wrong[#wrong + 1] = t end end
      local function bump() local t = {}; for i = 1, n * n do t[i] = right[i] end local i, j = R(n * n), R(n * n); t[i], t[j] = t[j], t[i]; return t end
      if L >= 2 then try(cells) end
      if L >= 3 then try(map(right, function(x, y) return x, n + 1 - y end)) end
      if L >= 4 then for _ = 1, 8 do if #wrong < 3 then try(bump()) end end end
      for _ = 1, 30 do if #wrong < 3 then local t = {}; for i = 1, n * n do t[i] = R(2) == 1 end try(t) end end
      if #wrong == 3 and on >= n and on <= n * n - n + 1 and key(right) ~= key(cells) then break end
    end
    local function grid(t, seam) return function(x, y, z)
      local u = z / n
      for i = 1, n * n do A.col(t[i] and c or C.slate, t[i] and 1 or 0.55); g.rectangle("fill", x - z / 2 + (i - 1) % n * u + 1, y - z / 2 + math.floor((i - 1) / n) * u + 1, u - 2, u - 2, 2) end
    end end
    local show = grid(cells)
    local function opt(t) return { cells = key(t), draw = grid(t) } end
    return deal({ cells = key(cells), n = n, draw = function()
      show(88, 95, 138)
      A.col(C.mist); for i = 0, 8 do g.rectangle("fill", 169, 8 + i * 20, 4, 12) end
      A.col(C.slate, 0.35); g.rectangle("fill", 185, 26, 108, 138, 4); A.text("?", 185, 58, 108, "display", 60, C.sun, "center")
    end }, opt(right), { opt(wrong[1]), opt(wrong[2]), opt(wrong[3]) })
  end)

  -- A colour's name in another colour's ink. Red and green are never both on offer, as some
  -- people can't tell them apart.
  local INK = { "Yellow", "Blue", "Red", "Green", "Purple" }
  game("Colour Clash", 3, "Read the question twice: the ink, or the word?", function(L)
    local skip = R(2) == 1 and 3 or 4
    local l = {}; for i = 1, 5 do if i ~= skip then l[#l + 1] = i end end
    shuffle(l)
    local word, ink, word2, ink2 = l[1], l[2], l[2], l[1]
    if L == 1 and R(3) == 1 then ink = word end
    if L >= 5 then word2, ink2 = l[3], l[4] end
    local two = L >= 4
    local askWord = L >= 3 and R(2) == 1
    local low = two and R(2) == 1
    local v = askWord and (low and word2 or word) or not askWord and (low and ink2 or ink)
    local wrong = {}
    for _, i in ipairs(l) do if i ~= v then wrong[#wrong + 1] = { text = INK[i] } end end
    local ask = (two and (low and "Bottom: " or "Top: ") or "") .. (askWord and "what does it say?" or "what colour is it?")
    return deal({ v = INK[v], draw = function()
      A.fit(INK[word], 10, two and 4 or 34, 280, two and 70 or 90, "display", two and 62 or 84, COL[ink], "center", 30)
      if two then A.fit(INK[word2], 10, 76, 280, 70, "display", 62, COL[ink2], "center", 30) end
      A.fit(ask, 0, 152, 300, 34, "display", 25, C.snow, "center", 14)
    end }, { text = INK[v] }, wrong)
  end)

  function Z.new(i, L) local p = list[i].make(math.max(1, math.min(6, L))); p.game, p.level = i, L; return p end
  -- The four answers of a normal puzzle sit in a diamond, 300 by 150, below the picture.
  Z.SPOT = { { 150, 26 }, { 246, 75 }, { 150, 124 }, { 54, 75 } }
  Z.BIG = { { 150, 60 }, { 240, 172 }, { 150, 284 }, { 60, 172 } }
  return Z
end
