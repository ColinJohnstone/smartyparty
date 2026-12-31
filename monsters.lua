-- The monsters in Boss Battle: five originals, drawn as pixel art on a bigger board than the
-- players. Their feet are at y = 88 and their middle at x = 48.
return function(A)
  local g = love.graphics
  local floor, sin, cos, pi, max, min = math.floor, math.sin, math.cos, math.pi, math.max, math.min
  local S = require("sprite")(A, 124, 108, 14, 16)
  local P, F, L, D, R, B, over, at = S.P, S.F, S.L, S.D, S.R, S.B, S.over, S.at
  local hex, K, W = A.hex, S.K, S.WHITE
  local RED, GOLD, ORANGE, STEEL, PINK, BONE = hex "E84038", hex "F8D058", hex "F8A030", hex "B8C0D8", hex "F890B0", hex "F0E8D0"
  local function near(v) return floor(v + 0.5) end
  -- idle stands, roar is how it arrives, charge winds up for a big attack, strike lets go.
  local LOOPS = { idle = 24, hurt = 6, charge = 8, strike = 12, laugh = 12, roar = 12, beat = 24 }
  local T = {}
  local function pose(act, f, rage)
    T.act, T.f, T.rage = act, f, rage
    T.x, T.y, T.arm, T.open, T.fade, T.w = 0, 0, 0, 0, 0, floor(f / 3) % 4      -- body, arms up, mouth open, dissolving, a slow count for wobbles
    if act == "idle" then T.y = f % 12 < 6 and 0 or 1; T.arm = ({ 0, -1, -2, -1 })[floor(f / 3) % 4 + 1]; T.blink = f == 14 or f == 15; T.open = rage and 1 or 0
    elseif act == "hurt" then T.x = f % 2 * 4 - 2; T.y = 1; T.arm = 3; T.open = 2; T.blink = false
    elseif act == "charge" then T.x = f % 2; T.y = 2; T.arm = -10; T.open = 1; T.blink = false
    elseif act == "strike" then T.y = f < 4 and -4 or f < 8 and 4 or 1; T.arm = f < 4 and -14 or f < 8 and 9 or 3; T.open = f < 9 and 3 or 1; T.blink = false
    elseif act == "laugh" then T.y = f % 4 < 2 and 0 or 2; T.arm = f % 4 < 2 and -5 or -3; T.open = f % 4 < 2 and 3 or 2; T.blink = false
    elseif act == "roar" then T.y = f < 6 and -2 or 0; T.x = f % 2 * 2 - 1; T.arm = -12; T.open = 3; T.blink = false
    else T.x = f < 14 and f % 2 * 4 - 2 or 0; T.y = near(f * 0.5); T.arm = 5; T.open = 1; T.fade = max(0, (f - 6) / 17); T.blink = false end
  end
  local function body(dx, dy) at(T.x + (dx or 0), T.y + (dy or 0)) end
  -- One eye, w by h, with a coloured iris. m is -1 for the left one, 1 for the right.
  local function eye(m, x, y, w, h, c, back)
    back = back or W
    if T.act == "hurt" then local s = m < 0 and 1 or -1; local a = s > 0 and x or x + w; L(K, a, y, a + s * w, y + near(h / 2)); L(K, a + s * w, y + near(h / 2), a, y + h); L(K, a, y + 1, a + s * w, y + near(h / 2) + 1); return end
    if T.act == "beat" then L(K, x, y, x + w, y + h); L(K, x + w, y, x, y + h); L(K, x + 1, y, x + w + 1, y + h); L(K, x + w + 1, y, x + 1, y + h); return end
    if T.act == "laugh" then for i = 0, w do local q = near(math.abs(i - w / 2)); R(K, x + i, y + near(h / 2) - 2 + q, 1, 2) end return end
    if T.blink then R(K, x, y + near(h / 2), w + 1, 2); return end
    local lift = m < 0 and 0 or 0
    P(back, x, y + (m < 0 and 0 or 3) + lift, x + w, y + (m < 0 and 3 or 0) + lift, x + w, y + h, x, y + h)      -- the lid slopes in: cross
    local px = x + near(w / 2) - 1 + (T.w == 1 and 1 or T.w == 3 and -1 or 0)
    R(T.rage and RED or c, px - 1, y + 3, 4, h - 4); R(K, px, y + 4, 2, max(2, h - 6)); D(W, px, y + 4)
    if T.rage or T.act == "charge" then for q = 0, 2 do L(K, x - 2 + q % 2, y - 3 + q + (m < 0 and 0 or 4), x + w + 2, y - 3 + q + (m < 0 and 4 or 0)) end end
  end
  -- A mouth, w wide, that opens down from y. teeth is how many along the top.
  local function mouth(x, y, w, teeth, low)
    local h = ({ [0] = 3, 6, 10, 14 })[T.open]
    P(K, x, y, x + w, y, x + w - 3, y + h, x + 3, y + h)
    if h > 5 then F(RED, x + 5, y + h - 3, x + w - 5, y + h - 3, x + w - 7, y + h - 1, x + 7, y + h - 1) end
    local s = w / teeth
    for i = 0, teeth - 1 do local a = x + 1 + i * s; F(W, near(a), y + 1, near(a + s - 2), y + 1, near(a + s / 2 - 1), y + 1 + min(h - 1, 4)) end
    if low and h > 6 then for i = 0, teeth - 2 do local a = x + 1 + (i + 0.5) * s; F(W, near(a), y + h - 1, near(a + s - 2), y + h - 1, near(a + s / 2 - 1), y + h - 4) end end
  end

  local M = {}
  -- 1 Count Downe: an alarm clock that thinks it's a vampire
  M[1] = { name = "Count Downe", c = hex "C85AE0", throws = "bat", draw = function()
    local CAPE, LINE, BRASS, DULL, FACE = hex "382858", hex "B02848", hex "E0A840", hex "A87028", hex "F8F0D8"
    local a = T.arm
    body() P(CAPE, 24, 24, 10, 34, -6 , 44 + a, -11, 58 + a, -4, 54 + a, 0, 68 + a * 0.5, 7, 62, 12, 82, 22, 74, 30, 84, 66, 84, 74, 74, 84, 82, 89, 62, 96, 68 + a * 0.5, 100, 54 + a, 107, 58 + a, 102, 44 + a, 86, 34, 72, 24)
    F(LINE, 14, 40, 0, 48 + a, 3, 56 + a, 10, 54, 14, 70, 20, 60); F(LINE, 82, 40, 96, 48 + a, 93, 56 + a, 86, 54, 82, 70, 76, 60)
    at(T.x * 0.5) P(DULL, 26, 76, 36, 76, 36, 88, 18, 88, 20, 83); P(DULL, 60, 76, 70, 76, 76, 83, 78, 88, 60, 88)
    body() L(K, 48, 14, 48, 4); L(K, 49, 14, 49, 4); local r = T.act ~= "idle" and T.f % 2 * 6 - 3 or 0; B(STEEL, 44 + r, 0, 10, 5)
    P(BRASS, 16, 20, 18, 9, 28, 4, 38, 8, 40, 16, 22, 26); P(DULL, 80, 20, 78, 9, 68, 4, 58, 8, 56, 16, 74, 26); R(W, 24, 9, 5, 2)
    P(BRASS, 36, 14, 60, 14, 76, 24, 84, 40, 84, 58, 74, 74, 60, 82, 36, 82, 22, 74, 12, 58, 12, 40, 20, 24); F(DULL, 74, 26, 82, 40, 82, 58, 73, 72, 60, 80, 48, 80, 66, 70, 74, 56, 75, 40)
    P(FACE, 38, 21, 58, 21, 71, 30, 77, 42, 77, 56, 69, 68, 58, 75, 38, 75, 27, 68, 19, 56, 19, 42, 25, 30)
    for i = 0, 11 do local q = i / 12 * 2 * pi; local x, y = 48 + sin(q) * 25, 48 - cos(q) * 24; R(K, near(x) - 1, near(y) - 1, i % 3 == 0 and 3 or 2, i % 3 == 0 and 3 or 2) end
    local q = (T.act == "idle" and T.f / 24 or T.f / 8) * 2 * pi; for o = 0, 1 do L(LINE, 48 + o, 47, near(48 + sin(q) * 19) + o, near(47 - cos(q) * 18)); L(K, 48, 47 + o, near(48 + sin(q / 6 + 4.2) * 12), near(47 - cos(q / 6 + 4.2) * 12) + o) end B(GOLD, 47, 46, 3, 3)
    eye(-1, 29, 33, 13, 12, hex "D03060") eye(1, 55, 33, 13, 12, hex "D03060") mouth(33, 55, 31, 6)
    P(W, 35, 56, 40, 56, 38, 65); P(W, 57, 56, 62, 56, 59, 65)
    P(LINE, 14, 66, 22, 58, 34, 80, 26, 84); P(LINE, 82, 66, 74, 58, 62, 80, 70, 84); P(RED, 40, 79, 48, 82, 56, 79, 56, 87, 48, 84, 40, 87)
  end }
  -- 2 Bookwyrm: a dragon made of library books
  M[2] = { name = "Bookwyrm", c = hex "60C870", throws = "page", draw = function()
    local COVERS = { hex "C04848", hex "4878C8", hex "E0A040", hex "8858B8", hex "38A088" }
    local SCALE, DIM, PAGE, FOLD = hex "60B868", hex "38805A", BONE, hex "C8B890"
    local a = T.arm
    body(0, 0)
    for m = -1, 1, 2 do                                    -- open books for wings
      local function x(v) return 48 + m * v end
      P(COVERS[m < 0 and 1 or 2], x(16), 40, x(30), 16 + a, x(58), 14 + a, x(59), 46 + a, x(34), 52 + a * 0.5, x(18), 58); P(PAGE, x(18), 42, x(31), 20 + a, x(55), 18 + a, x(55), 42 + a, x(34), 48 + a * 0.5, x(20), 54)
      for i = 0, 3 do L(FOLD, x(34), 26 + i * 6 + a, x(50), 24 + i * 5 + a) end L(FOLD, x(31), 21 + a, x(33), 47 + a * 0.5)
    end
    for i = 5, 1, -1 do                                    -- the body: a leaning stack
      local w = 30 + i * 4; local x, y = 48 - w / 2 + near(3 * sin(T.f / 24 * 2 * pi + i * 1.1)) + (i % 2 * 4 - 2), 88 - (6 - i) * 8 - 0
      at(T.x * (6 - i) / 5, 0) local c = COVERS[i]; P(c, x, y, x + w, y, x + w, y + 8, x, y + 8); R(PAGE, near(x) + 4, near(y) + 2, near(w) - 4, 4); R(FOLD, near(x) + 4, near(y) + 4, near(w) - 4, 1); R(c, near(x) + 1, near(y) + 1, 3, 6)
    end
    at(0, 0) P(DIM, 76, 84, 92, 78, 100, 66, 107, 70, 102, 84, 88, 88, 74, 88); P(GOLD, 98, 62, 104, 52, 110, 66, 104, 72)
    body() P(SCALE, 36, 38, 60, 38, 64, 52, 32, 52); F(DIM, 54, 39, 59, 39, 62, 51, 54, 51)
    P(GOLD, 30, 16, 20, 0, 24, -6, 38, 10); P(GOLD, 66, 16, 76, 0, 72, -6, 58, 10); P(SCALE, 32, 10, 48, 5, 64, 10, 72, 22, 70, 36, 60, 46, 36, 46, 26, 36, 24, 22); F(DIM, 64, 12, 70, 22, 68, 35, 59, 44, 50, 44, 62, 34, 65, 22)
    for i = 0, 2 do P(COVERS[i + 1], 42 + i * 4 + 0, 7 - (i == 1 and 2 or 0), 44 + i * 4, -3 - (i == 1 and 4 or 0), 48 + i * 4, 6) end
    P(SCALE, 28, 30, 68, 30, 72, 40, 64, 48, 32, 48, 24, 40); F(DIM, 62, 32, 70, 40, 63, 46, 52, 46, 62, 40); R(K, 40, 33, 3, 2); R(K, 53, 33, 3, 2)
    eye(-1, 31, 17, 12, 10, hex "D08020") eye(1, 53, 17, 12, 10, hex "D08020")
    if T.act ~= "beat" then for m = -1, 1, 2 do local x = m < 0 and 28 or 51; L(K, x, 14, x + 17, 14); L(K, x, 14, x, 29); L(K, x + 17, 14, x + 17, 29); L(K, x, 29, x + 17, 29); L(GOLD, x - 1, 13, x + 18, 13); L(GOLD, x - 1, 13, x - 1, 30); L(GOLD, x + 18, 13, x + 18, 30); L(GOLD, x - 1, 30, x + 18, 30) end R(GOLD, 46, 19, 5, 2) end
    mouth(32, 38, 33, 7, true)
  end }
  -- 3 Kraken Up: finds everything hilarious
  M[3] = { name = "Kraken Up", c = hex "40C8D8", throws = "ink", draw = function()
    local C1, C2, SUCK, SHELL = hex "28A0B8", hex "186888", hex "F8C0A0", hex "F88868"
    local function arm(x0, y0, x1, y1, x2, y2, c)          -- a tentacle in two bends
      local w = 7
      P(c, x0 - w, y0, x0 + w, y0, x1 + w - 1, y1, x2 + 4, y2, x2 - 1, y2 + 5, x2 - 4, y2 + 1, x1 - w + 1, y1 + 3)
      for i = 1, 4 do local k = i / 5; local x, y = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k; R(SUCK, near(x) - 1, near(y), 3, 2) end
      for i = 1, 2 do local k = i / 3; R(SUCK, near(x1 + (x2 - x1) * k) - 1, near(y1 + (y2 - y1) * k) + 1, 2, 2) end
    end
    local s = function(i) return near(3 * sin(T.f / LOOPS[T.act] * 2 * pi + i * 1.3)) end
    at(T.x, 0)
    arm(26, 58, 6 + s(1), 50 + T.arm, -7 + s(2), 30 + T.arm * 1.6, C2); arm(70, 58, 90 + s(3), 50 + T.arm, 103 + s(4), 30 + T.arm * 1.6, C2)
    arm(30, 64, 8 + s(2), 76, -8 + s(1), 82, C1); arm(66, 64, 88 + s(4), 76, 103 + s(3), 82, C2)
    arm(38, 66, 26 + s(3), 82, 14 + s(2), 84, C2); arm(58, 66, 70 + s(1), 82, 82 + s(4), 84, C2); arm(48, 66, 46 + s(2), 82, 52 + s(1), 84, C1)
    body() P(C1, 48, -9, 60, -5, 72, 8, 80, 26, 80, 46, 72, 62, 58, 70, 38, 70, 24, 62, 16, 46, 16, 26, 24, 8, 36, -6); F(C2, 60, -4, 71, 9, 78, 26, 78, 46, 71, 61, 58, 68, 46, 68, 62, 58, 69, 44, 69, 26, 63, 8)
    P(C1, 24, 6, 8, 0, 4, 12, 18, 22); P(C2, 72, 6, 88, 0, 92, 12, 78, 22)
    for _, q in ipairs { { 34, 4, 5 }, { 42, -4, 3 }, { 30, 14, 3 } } do R(hex "50D0E0", q[1], q[2], q[3], 2); R(hex "50D0E0", q[1] + 1, q[2] - 1, max(1, q[3] - 2), 4) end
    P(SHELL, 58, 2, 56, -7, 63, -4, 68, -8, 70, 0, 77, 2, 71, 7, 70, 14, 64, 9, 57, 11); R(W, 63, 1, 3, 3)
    eye(-1, 27, 20, 15, 14, hex "F0A020") eye(1, 54, 20, 15, 14, hex "F0A020")
    if T.open == 0 then T.open = T.w % 2 end mouth(26, 40, 44, 7, true)
    if T.act == "laugh" then local k = T.f % 6; R(hex "98E8F8", 22 - k, 30 + k, 2, 4); R(hex "98E8F8", 73 + k, 30 + k, 2, 4) end
  end }
  -- 4 Brain Freeze: an ice giant with a very cold brain
  M[4] = { name = "Brain Freeze", c = hex "88D8F8", throws = "ice", draw = function()
    local ICE, SHADE, GLOW, BRAIN, RIB = hex "A8E0F8", hex "6098D0", hex "E0F8FF", hex "F090B8", hex "B85088"
    local a = T.arm
    at(T.x * 0.5, 0) P(SHADE, 28, 68, 42, 68, 42, 88, 22, 88, 24, 80); P(SHADE, 54, 68, 68, 68, 72, 80, 74, 88, 54, 88)
    body()
    for m = -1, 1, 2 do local function x(v) return 48 + m * v end local c = m < 0 and ICE or SHADE
      P(c, x(28), 36, x(44), 32 + a * 0.4, x(54), 44 + a, x(50), 56 + a, x(38), 54 + a * 0.6, x(28), 50); P(c, x(38), 52 + a, x(60), 50 + a, x(61), 66 + a, x(54), 74 + a, x(42), 72 + a, x(36), 64 + a); L(K, x(46), 66 + a, x(46), 72 + a); L(K, x(53), 66 + a, x(53), 73 + a); R(GLOW, x(56) - (m < 0 and 0 or 4), 54 + a, 5, 2)
      P(GLOW, x(28), 36, x(32), 20, x(38), 34, x(44), 24 + a * 0.4, x(46), 40 + a * 0.4) end
    P(ICE, 22, 34, 74, 34, 78, 48, 70, 72, 26, 72, 18, 48); F(SHADE, 62, 36, 73, 36, 76, 48, 69, 70, 52, 70, 62, 54); P(GLOW, 38, 52, 48, 46, 58, 52, 54, 64, 42, 64); L(SHADE, 42, 56, 52, 60); L(SHADE, 48, 49, 46, 62); L(GLOW, 26, 40, 32, 50); L(GLOW, 27, 40, 33, 50)
    P(hex "D0F0FF", 26, 14, 30, -2, 40, -11, 56, -11, 66, -2, 70, 14); P(BRAIN, 31, 12, 32, 2, 40, -6, 48, -7, 56, -6, 64, 2, 65, 12); local z = T.act == "charge" and T.f % 2 == 0 and W or RIB
    L(z, 48, -6, 48, 11); L(z, 49, -6, 49, 11); L(z, 37, 1, 42, 3); L(z, 42, 3, 39, 8); L(z, 34, 7, 38, 9); L(z, 43, -4, 45, 1); L(z, 60, 1, 55, 3); L(z, 55, 3, 58, 8); L(z, 63, 7, 59, 9); L(z, 54, -4, 52, 1); R(W, 34, 0, 2, 5); R(W, 36, -3, 3, 2)
    P(ICE, 22, 12, 74, 12, 76, 26, 70, 42, 26, 42, 20, 26); F(SHADE, 66, 14, 73, 14, 74, 26, 69, 40, 54, 40, 65, 32); for i = 0, 5 do local h = ({ 5, 8, 4, 9, 6, 8 })[i + 1]; P(GLOW, 26 + i * 8, 42, 32 + i * 8, 42, 29 + i * 8, 42 + h) end
    eye(-1, 30, 17, 13, 10, hex "2878D8") eye(1, 53, 17, 13, 10, hex "2878D8") mouth(33, 30, 30, 5)
  end }
  -- 5 The Big Blank: a blot that eats answers
  M[5] = { name = "The Big Blank", c = hex "8890F8", throws = "blot", draw = function()
    local INK, SHEEN, MASK, MSH = hex "283068", hex "4858A8", hex "F0F0F8", hex "A8B0D0"
    local s = function(i, k) return near((k or 2) * sin(T.f / LOOPS[T.act] * 2 * pi + i)) end
    local a = T.arm
    at(T.x, 0) P(INK, -4, 88, 2, 80 + s(1, 1), 14, 82, 18, 66, 78, 66, 84, 82, 94, 80 + s(2, 1), 101, 88)
    body() for m = -1, 1, 2 do local function x(v) return 48 + m * v end
      P(INK, x(30), 48, x(44), 42 + a + s(m), x(54), 30 + a + s(m), x(60), 34 + a + s(m), x(57), 42 + a, x(62), 46 + a + s(m), x(54), 52 + a, x(55), 60 + a, x(46), 57 + a, x(32), 68) end
    P(INK, 48, -10 + s(0), 58, -3, 66, -8 + s(2), 72, 6, 82, 10 + s(3), 80, 26, 88, 40 + s(4), 80, 54, 82, 70, 68, 76, 58, 86, 48, 78, 38, 86, 28, 76, 14, 70, 16, 54, 8, 40 + s(1), 16, 26, 14, 10 + s(5), 24, 6, 30, -8 + s(6), 38, -3)
    F(SHEEN, 22, 14, 30, 6, 32, 8, 25, 18, 21, 30, 19, 26); R(SHEEN, 24, 38, 3, 5); R(SHEEN, 70, 60, 5, 3)
    P(MASK, 23, 10, 62, 6, 74, 17, 77, 60, 26, 66); P(MSH, 62, 6, 74, 17, 63, 18); L(hex "F08080", 29, 12, 32, 64)      -- a blank page for a face
    for i = 0, 3 do local y = 21 + i * 13; if i ~= 1 then L(hex "98B8F0", 25, y + 1, 74, y - 3) end end
    if T.act == "idle" or T.act == "charge" or T.act == "strike" or T.act == "roar" then
      for m = -1, 1, 2 do local x = m < 0 and 30 or 53; if T.blink then R(K, x, 31, 13, 2) else P(K, x, 24 + (m < 0 and 0 or 5), x + 13, 24 + (m < 0 and 5 or 0), x + 12, 37, x + 1, 37); local q = T.w == 1 and 1 or T.w == 3 and -1 or 0; R(T.rage and RED or hex "80F8F8", x + 5 + q, 30, 4, 4) end end
    else eye(-1, 30, 24, 13, 12, K) eye(1, 53, 24, 13, 12, K) end
    mouth(37, 44, 27, 5)
    for i = 0, 2 do local k = (T.f + i * 8) % 24; local x, y = near(({ 2, 94, 84 })[i + 1] + 2 * sin(k * 0.5)), near(({ 22, 20, 2 })[i + 1] - k * 0.6); R(SHEEN, x, y, 5, 2); R(SHEEN, x + 4, y + 1, 2, 4); R(SHEEN, x + 2, y + 4, 2, 3); R(SHEEN, x + 2, y + 9, 2, 2) end
  end }

  local Z = { list = M, loops = LOOPS }
  local frames, stamp, made, still = {}, -1, 0, nil
  function Z.paint(k, act, f, rage)
    pose(act, f, rage); S.clear(); M[k].draw(); at()
    if T.fade > 0 then S.move { fade = min(1, T.fade) } end
    return S.finish()
  end
  function Z.clear() for _, im in pairs(frames) do im:release() end frames, still = {}, nil end
  -- Draws monster k with its feet at (x, y), z screen units to a pixel. once stops at the last frame.
  function Z.draw(k, act, x, y, z, t, rage, once)
    local n = LOOPS[act]
    local f = floor(t * 12); f = once and min(n - 1, f) or f % n
    local key = k .. act .. f .. (rage and "r" or "")
    local im = frames[key]
    if not im then
      if stamp ~= A.shown then stamp, made = A.shown, 0 end
      if still and made > 0 then im = still else local from = love.timer.getTime(); im = Z.paint(k, act, f, rage); frames[key] = im; made = made + 1; A.spentAt, A.spent = A.shown, love.timer.getTime() - from end      -- one new picture at a time
    end
    still = im
    g.setColor(1, 1, 1); g.draw(im, x, y, 0, z, z, S.OX + 48.5, S.OY + 89)
  end
  return Z
end
