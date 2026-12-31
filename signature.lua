-- One victory move for each character, in the order they come in cast.lua, with the person last.
-- n is how many frames it lasts (twelve a second). pose(T, f) moves the body: T.up lifts it,
-- T.dx slides it, T.quarter turns it by quarters, T.fade dissolves it from 0 to 1 and T.dig cuts
-- off whatever is under the floor. back and front draw the props, which don't move with the body.
return function(A, h)
  local floor, sin, cos, pi, max, min, abs = math.floor, math.sin, math.cos, math.pi, math.max, math.min, math.abs
  local S, T = h.S, h.T
  local P, F, L, D, R, B, over, at = S.P, S.F, S.L, S.D, S.R, S.B, S.over, S.at
  local hex, K, W = A.hex, S.K, S.WHITE
  local RED, GOLD, ORANGE, PINK, SKY, STEEL, DARK, WOOD, GREEN = hex "E84038", hex "F8D058", hex "F8A030", hex "F890B0", hex "68B8F8", hex "B8C0D8", hex "505870", hex "A06838", hex "50A050"
  local LAVENDER, GREY, SNOW = hex "B090F0", hex "D0D8E8", hex "D8F0F8"
  local MIX = { RED, GOLD, SKY, PINK, GREEN, LAVENDER }
  local function near(v) return floor(v + 0.5) end
  local function arc(f, a, b, high) if f < a or f > b then return 0 end return near(high * sin((f - a) / (b - a) * pi)) end      -- up and down between two frames
  local function star(c, x, y, s) x, y = near(x), near(y); if (s or 1) > 1 then R(c, x - 2, y, 5, 1); R(c, x, y - 2, 1, 5); R(c, x - 1, y - 1, 3, 3) else R(c, x - 1, y, 3, 1); R(c, x, y - 1, 1, 3) end end
  local function puff(x, y, r, c) if r >= 1 then local q = r * 0.6; P(c or GREY, x - q, y - r, x + q, y - r, x + r, y - q, x + r, y + q, x + q, y + r, x - q, y + r, x - r, y + q, x - r, y - q); F(W, x - q, y - q, x, y - q, x - q, y) end end
  -- Something thrown from (x, y): where it is k seconds or so later.
  local function thrown(x, y, vx, vy, k) return x + vx * k, y - vy * k + 0.5 * 3 * k * k end
  local FONT = { B = "110101110101110", O = "111101101101111", H = "101101111101101", N = "111101101101101", K = "101101110101101" }
  local function say(word, x, y, ink) for z = 1, 2 do local c, o = z == 1 and K or ink, z == 1 and 1 or 0; for i = 1, #word do local q = FONT[word:sub(i, i)]; for k = 0, 14 do if q:sub(k + 1, k + 1) == "1" then R(c, x + ((i - 1) * 4 + k % 3) * 2, y + floor(k / 3) * 2, 2 + o, 2 + o) end end end end end
  local function noteAt(c, x, y) x, y = near(x), near(y); R(c, x, y + 4, 3, 2); R(c, x + 2, y, 1, 5); R(c, x + 3, y, 2, 1); D(c, x + 4, y + 1) end
  local function water(f, y) R(SKY, -4, y or 39, 48, 3); for x = -4 + f % 4, 42, 8 do R(W, x, y or 39, 4, 1) end end

  local M = {}
  -- 1 Haggis: takes off, tumbling
  M[1] = { n = 24, pose = function(q, f) q.up = arc(f, 3, 19, 16); if q.up > 0 then q.quarter = floor((f - 3) / 2) else q.by = f < 3 and 3 or 2; q.ly, q.ry = 0, 0 end end,
    front = function(f) if f < 5 or f > 18 then local r = f < 5 and f or f - 18; for m = -1, 1, 2 do puff(20 + m * (16 + r), 38, 3 - r * 0.5) end end end }
  -- 2 Piper: a tune
  M[2] = { n = 24, pose = function(q, f) q.mood, q.blink = nil, f % 12 < 6; q.ly, q.ry, q.lx, q.rx = 1, -1, 3, -2; q.by = f % 6 < 3 and 1 or 0; q.rf = f % 6 < 3 and 3 or 0; q.hx = f % 12 < 6 and -1 or 1 end,
    front = function(f)
      local o = f % 6 < 3 and 1 or 0; at(0, o); L(K, 20, 23, 15, 33); L(WOOD, 21, 23, 16, 33); L(K, 22, 23, 17, 33); L(K, 23, 23, 30, 25); if f % 6 < 3 then R(PINK, 11, 17, 3, 3); R(PINK, 28, 17, 3, 3) end at()
      for i = 0, 2 do local k = (f + i * 8) % 24; if k < 16 then noteAt(MIX[i + 1], 40 + 3 * sin(k * 0.8), 2 - k * 1.6); if i < 2 then noteAt(MIX[i + 4], 0 - 3 * sin(k * 0.8), 10 - k * 2) end end end
    end }
  -- 3 Penguin: a belly slide
  M[3] = { n = 26, pose = function(q, f) if f < 3 then q.up = ({ 3, 6, 5 })[f + 1] elseif f < 22 then q.quarter, q.up = 1, -2; q.dx = near(11 * sin((f - 3) / 19 * 2 * pi)); q.turned = f > 7 and f < 18; if q.turned then q.quarter = 3 end else q.up = arc(f, 21, 25, 4) end end,
    front = function(f) if f > 3 and f < 21 then local x = 20 + 11 * sin((f - 3) / 19 * 2 * pi); local m = (f > 7 and f < 18) and 1 or -1; for i = 0, 4 do R(i % 2 == 0 and W or SKY, near(x + m * (18 + i * 2 + f % 3)), 38 - (i * 3 + f * 2) % 9, 2, 2) end end end }
  -- 4 Robot: its head springs off
  local SPRING = { 0, 1, 1, 0, -6, -13, -17, -18, -17, -13, -15, -16, -13, -9, -11, -9, -5, -7, -4, -1, 0, 1, 0, 0 }
  M[4] = { n = 24, pose = function(q, f) q.hy = SPRING[f + 1]; q.by = f < 4 and 2 or 0; q.ly, q.ry = f % 8 < 4 and -8 or 0, f % 8 < 4 and 0 or -8; q.lx, q.rx = 0, 0 end,
    back = function(f) local y = 23 + SPRING[f + 1]; local z = 0; for i = y, 24, 2 do z = z + 1; L(z % 2 == 0 and STEEL or GOLD, 16, i, 25, i + 1); D(K, 15, i, 26, i + 1) end end,
    front = function(f) if f > 4 and f < 9 then for m = -1, 1, 2 do L(GOLD, 20 + m * 10, 21, 20 + m * 14, 18); L(GOLD, 20 + m * 11, 23, 20 + m * 15, 23) end end end }
  -- 5 Ghost: gone, and then...
  M[5] = { n = 30, pose = function(q, f) q.mood = f < 11 and nil or "happy"; if f < 7 then q.fade = f / 7; q.ly, q.ry = -2, -2 elseif f < 12 then q.fade = 1 else q.up = f < 14 and 6 or near(4 + 3 * sin(f * 0.6)); q.ly, q.ry = -14, -14; q.bx = f < 18 and (f % 2 * 2 - 1) or 0 end end,
    front = function(f) if f >= 6 and f < 12 then for i = 0, 3 do if (f + i) % 3 == 0 then star(W, 8 + i * 8, 10 + (i * 11) % 20) end end elseif f >= 12 and f < 22 then say("BOO", 10, -24, GOLD) end end }
  -- 6 Astronaut: a jetpack
  M[6] = { n = 28, pose = function(q, f) q.up = f < 3 and 0 or f < 23 and near(14 * sin((f - 3) / 20 * pi) ^ 0.6) or 0; if q.up == 0 then q.by = 2; q.ly, q.ry = 0, 0 else q.ly, q.ry = -4, -4; q.bx = f % 2; q.lf, q.rf = 0, 1 end end,
    front = function(f) local u = f < 3 and 0 or f < 23 and near(14 * sin((f - 3) / 20 * pi) ^ 0.6) or 0
      if f > 1 and f < 22 then for m = -1, 1, 2 do local x, y, z = 20.5 + m * 6, 41 - u, f % 2 * 3; P(ORANGE, x - 4, y, x + 4, y, x + 2, y + 6 + z, x, y + 9 + z, x - 2, y + 6 + z); F(GOLD, x - 2, y, x + 2, y, x, y + 5 + z) end end
      if f > 2 and f < 12 then for m = -1, 1, 2 do puff(20 + m * (8 + f), 38, 4 - f * 0.25) end end end }
  -- 7 Ninja: smoke, and it's somewhere else
  M[7] = { n = 28, pose = function(q, f) if f < 3 then q.by, q.ly, q.ry = 3, 1, 1 elseif f < 11 then q.fade = 1 else q.up = arc(f, 11, 16, 6); q.ly, q.ry, q.lx, q.rx = f < 24 and -9 or -2, 0, -1, 2; q.lf = f < 24 and f > 15 and 4 or 0 end end,
    front = function(f)
      local k = f >= 2 and f < 9 and f - 2 or f >= 9 and f < 15 and f - 9
      if k then for i = 0, 6 do local a = i * 0.9; puff(near(20 + cos(a) * (6 + k * 2)), near(24 + sin(a) * (6 + k * 2)), 7 - k) end end
      if f > 14 then local x, y = -4, 4; local r = f % 2 == 0; if r then R(STEEL, x - 4, y, 9, 1); R(STEEL, x, y - 4, 1, 9) else L(STEEL, x - 3, y - 3, x + 3, y + 3); L(STEEL, x - 3, y + 3, x + 3, y - 3) end R(K, x, y, 1, 1) end
    end }
  -- 8 Wizard: a spiral of stars from the staff
  M[8] = { n = 26, pose = function(q, f) q.ry = f < 4 and 1 or -9; q.ly = f < 4 and 0 or -6; q.up = f > 5 and f < 22 and near(4 + 2 * sin(f * 0.7)) or 0; q.by = f < 4 and 2 or 0 end,
    front = function(f) if f > 4 then local r = min(27, (f - 4) * 2.2); for i = 0, 7 do local a = i / 8 * 2 * pi + f * 0.22; star(MIX[i % 6 + 1], 20 + cos(a) * r, 13 + sin(a) * r * 0.8, f < 20 and 2 or 1) end end end }
  -- 9 Viking: brings the axe down
  M[9] = { n = 22, pose = function(q, f) local down = f >= 9 and f < 16; q.ry, q.ly = down and 3 or -9, down and 0 or -7; q.rx = down and 3 or 0; q.by = down and (f < 11 and 4 or 2) or 0; q.up = (f == 7 or f == 8) and 5 or 0; q.bx = f == 10 and 2 or f == 11 and -1 or 0 end,
    front = function(f)
      if f >= 9 and f < 16 then R(K, 34, 33, 10, 3); R(WOOD, 34, 34, 10, 1); P(STEEL, 41, 27, 46, 28, 49, 34, 47, 41, 41, 39); if f < 13 then local k = f - 8; for m = -1, 1, 2 do puff(44 + m * k * 2 - 4, 39, 5 - k) end for i = 0, 3 do L(GOLD, 40 + i * 3, 24 - k * 2, 39 + i * 4, 20 - k * 3) end end
      else local u = (f == 7 or f == 8) and 5 or 0; R(K, 34, -10 - u, 3, 32); R(WOOD, 35, -9 - u, 1, 30); P(STEEL, 37, -11 - u, 43, -13 - u, 46, -7 - u, 43, 0 - u, 37, -2 - u); if f % 6 < 2 then star(W, 42, -9 - u) end end
    end }
  -- 10 Pirate: treasure
  M[10] = { n = 26, pose = function(q, f) if f < 6 then q.by = 1; q.ly, q.ry = 2, 2; q.mood = nil else q.up = 3 + (f % 6 < 3 and 1 or 0) end end,
    front = function(f)
      if f > 6 then for i = 0, 9 do local k = (f - 6 - i * 0.8) * 0.55; if k > 0 then local x, y = thrown(20 + (i % 2 * 2 - 1) * 8, 26, (i % 2 * 2 - 1) * (2 + i * 5 % 6), 11 + i % 4, k); if y < 39 then R(K, near(x) - 1, near(y) - 1, 4, 4); R(f % 4 < 2 and GOLD or W, near(x), near(y), 2, 2) end end end end
      local s = f < 6 and f % 2 or 0; at(s, 0); P(WOOD, 8, 30, 33, 30, 33, 41, 8, 41); R(GOLD, 8, 34, 26, 1); R(GOLD, 12, 30, 2, 11); R(GOLD, 28, 30, 2, 11); B(GOLD, 19, 32, 3, 4)
      if f < 6 then P(WOOD, 8, 30, 8, 26, 11, 24, 30, 24, 33, 26, 33, 30); R(GOLD, 12, 25, 2, 5); R(GOLD, 28, 25, 2, 5) else F(GOLD, 10, 30, 13, 27, 17, 29, 21, 26, 26, 28, 31, 30) end at()
    end }
  -- 11 Fox: pounces head first into the snow
  M[11] = { n = 32, pose = function(q, f) if f < 7 then q.by = 3; q.ly, q.ry = 1, 1; q.tx = f % 2 * 4 - 2; q.mood = nil elseif f < 11 then q.up = ({ 7, 13, 15, 12 })[f - 6]; q.quarter = f > 9 and 3 or 0 elseif f < 25 then q.quarter, q.up, q.dig = 2, -17, true; q.lf, q.rf = f % 4 < 2 and 3 or 0, f % 4 < 2 and 0 or 3; q.tx = f % 4 < 2 and 2 or -2 else q.up = arc(f, 24, 29, 9) end end,
    front = function(f) if f > 9 then P(W, -2, 41, 3, 37, 10, 38, 15, 35, 22, 37, 29, 35, 34, 38, 41, 38, 45, 41); F(SNOW, 24, 39, 30, 37, 36, 40, 26, 40) end if f > 10 and f < 15 or f > 23 and f < 28 then local k = f < 15 and f - 10 or f - 23; for i = -2, 2 do R(W, near(20 + i * (4 + k * 3)), near(34 - k * 4 + k * k + abs(i) * 2), 3, 3) end end
      if f > 26 then R(W, 12, 4 + (f == 27 and -5 or 0), 9, 2) end end }
  -- 12 Panda: bamboo, one bite at a time
  M[12] = { n = 30, pose = function(q, f) q.ly, q.ry, q.lx, q.rx = -2, -4, 1, -2; q.mood = f < 24 and (f % 4 < 2 and "happy" or nil) or "happy"; q.hy = f < 24 and f % 4 < 2 and 1 or 0; if f >= 24 then q.up = arc(f, 24, 29, 5); q.ly, q.ry = -8, -8 end end,
    front = function(f) if f < 24 then local n = 24 - floor(f / 4) * 4; for i = 0, n - 1, 4 do local x, y = 23 + i, 21 - floor(i * 0.9); P(hex "78C050", x, y - 2, x + 4, y - 6, x + 6, y - 3, x + 2, y + 1) end local x, y = 23 + n, 21 - floor(n * 0.9); P(GREEN, x, y - 4, x + 6, y - 9, x + 9, y - 6, x + 3, y - 2); for i = 1, 3 do if f % 4 < 2 then R(hex "78C050", 19 + i * 3, 24 + (f + i * 2) % 5, 1, 1) end end end end }
  -- 13 Frog: lunch
  M[13] = { n = 30, pose = function(q, f) q.mood = f >= 12 and "happy" or nil; if f < 18 then q.ly, q.ry = 0, 0; q.hx = 0; q.by = f == 12 and 2 or 0 else q.up = arc(f - 18, 1, 6, 6) + arc(f - 18, 7, 11, 5) end end,
    front = function(f)
      local a = min(f, 12); local x, y = 36 + 6 * cos(a * 0.7), -6 + 5 * sin(a * 1.1)
      if f >= 12 and f < 17 then local k = ({ 0.6, 1, 0.7, 0.3, 0 })[f - 11]; local tx, ty = 20 + (x - 20) * k, 20 + (y - 20) * k; for o = 0, 2 do L(o == 1 and PINK or K, 19 + o, 20, near(tx) + o - 1, near(ty)) end R(PINK, near(tx) - 1, near(ty) - 1, 3, 3); if f > 12 then x, y = tx, ty end end
      if f < 16 then R(K, near(x), near(y), 3, 2); R(W, near(x) + (f % 2 == 0 and -2 or 3), near(y) - 1, 2, 1) end
      if f > 18 and f < 24 then R(PINK, 18, 23 - arc(f - 18, 1, 6, 6), 5, 2) end
    end }
  -- 14 Hammerhead: under, round and out
  M[14] = { n = 32, pose = function(q, f) q.dig = true; if f < 5 then q.up = -f * 10 elseif f < 19 then q.fade = 1 else q.up = f < 27 and near(-14 + 32 * sin((f - 18) / 9 * pi * 0.93)) or 0; if q.up > 8 then q.bx = 0; q.ls, q.rs = -1, 1 end end end,
    front = function(f, C) if f < 28 then if f >= 5 and f < 19 then local x = near(20 + 22 * sin((f - 5) / 14 * 2 * pi)); local m = cos((f - 5) / 14 * 2 * pi) > 0 and 1 or -1; P(C, x - 6 * m, 40, x - 2 * m, 31, x + 3 * m, 28, x + 4 * m, 34, x + 6 * m, 40) end water(f, 38) end if f > 18 and f < 25 or f == 3 or f == 4 then local k = f > 18 and f - 18 or f - 2; for i = -2, 2 do R(SKY, near(20 + i * (4 + k * 2)), near(34 - k * 5 + k * k * 0.9 + abs(i) * 2), 2, 3) end end end }
  -- 15 Octopus: juggling
  M[15] = { n = 24, pose = function(q, f) q.ly, q.ry = -9 - f % 4, -9 - (f + 2) % 4; q.by = f % 6 < 3 and 1 or 0; q.hx = f % 12 < 6 and -1 or 1 end,
    front = function(f) for i = 0, 4 do local k = ((f + i * 4.8) % 24) / 24; local x = k < 0.5 and -4 + 96 * k or 44 - 96 * (k - 0.5); local y = k < 0.5 and 14 - 36 * sin(k * 2 * pi) or 14 - 24 * sin((k - 0.5) * 2 * pi); B(MIX[i + 1], near(x) - 2, near(y) - 2, 5, 5); D(W, near(x) - 1, near(y) - 1) end end }
  -- 16 Yeti: a snowball that keeps growing
  M[16] = { n = 28, pose = function(q, f) q.ly, q.ry = f < 21 and -14 or -4, f < 21 and -14 or -4; q.by = f > 15 and f < 21 and f % 2 + 1 or f % 8 < 4 and 1 or 0 end,
    front = function(f) if f < 21 then local r = 3 + f * 0.45; puff(20, near(-2 - r), near(r), SNOW); if f > 6 then D(GREY, 24, -6, 22, -8, 17, near(-3 - r)) end else local k = f - 20; for i = 0, 11 do local x, y = thrown(20, -12, (i - 5.5) * 1.1, (i * 5) % 7 - 1, k * 0.55 + 0.4); R(W, near(x) - 1, near(y), 3, 3) end end end }
  -- 17 Moose: fairy lights
  local BULBS = { 0, -4, 6, -1, 2, 4, 10, -4, 11, 5, 41, -4, 35, -1, 39, 4, 31, -4, 30, 5 }
  M[17] = { n = 24, pose = function(q, f) q.hx = ({ -1, 0, 1, 0 })[floor(f / 3) % 4 + 1]; q.by = f % 6 < 3 and 1 or 0; q.lf, q.rf = f % 12 < 3 and 2 or 0, f % 12 >= 6 and f % 12 < 9 and 2 or 0; q.ly, q.ry = -5, -5 end,
    front = function(f) at(T.bx + T.hx, T.by + T.hy); for i = 1, #BULBS, 2 do local on = (floor(f / 3) + (i + 1) / 2) % 3 > 0; B(on and MIX[(i + 1) / 2 % 6 + 1] or DARK, BULBS[i] - 1, BULBS[i + 1], 3, 3); if on then D(W, BULBS[i] - 1, BULBS[i + 1]) end end at(); if f % 8 < 4 then star(GOLD, 20, -12, 2) else star(W, 20, -12) end end }
  -- 18 Highland cow: a guitar solo
  M[18] = { n = 16, pose = function(q, f) q.hy = ({ 0, 2, 4, 5, 4, 2, 0, -1 })[f % 8 + 1]; q.hx = f % 8 < 4 and -1 or 0; q.by = f % 8 < 4 and 1 or 0; q.ly, q.lx, q.ry, q.rx = -4, 1, f % 4 < 2 and 0 or 3, -7; q.ls, q.rs = -1, 1 end,
    front = function(f) at(0, T.by); P(RED, 17, 30, 23, 26, 27, 28, 31, 27, 33, 32, 30, 38, 24, 36, 20, 39, 16, 35); R(W, 24, 30, 4, 4); L(K, 22, 29, 3, 20); L(WOOD, 22, 30, 3, 21); L(WOOD, 22, 31, 3, 22); L(K, 22, 32, 3, 23); B(DARK, 0, 18, 4, 5); L(STEEL, 27, 32, 6, 22); at(); for i = 0, 2 do local k = (f + i * 5) % 16; if k < 10 then local x = i == 1 and -4 or 40 + i; L(GOLD, x, 14 - k, x + 3, 10 - k); L(GOLD, x + 3, 10 - k, x, 9 - k); L(GOLD, x, 9 - k, x + 3, 4 - k) end end end }
  -- 19 Cactus: in bloom
  local BUDS = { 15, 9, 27, 14, 3, 14, 36, 13, 14, 25, 27, 27, 35, 22, 6, 24 }
  M[19] = { n = 30, pose = function(q, f) q.by = f % 6 < 3 and 1 or 0; q.hx = 0; q.ly, q.ry = f % 8 < 4 and -3 or 0, f % 8 < 4 and 0 or -3 end,
    front = function(f) for i = 1, #BUDS, 2 do local k = f - i; local x, y, c = BUDS[i], BUDS[i + 1], MIX[(i * 2) % 6 + 1]; if f > 22 then y = y + (f - 22) * 2; x = x + (i % 4 - 1.5) * (f - 22) end if k > 0 and y < 40 then x = near(x); if k > 3 then R(K, x - 3, y - 2, 7, 5); R(K, x - 2, y - 3, 5, 7); R(c, x - 2, y - 1, 5, 3); R(c, x - 1, y - 2, 3, 5); R(GOLD, x, y, 1, 1) else B(c, x - 1, y - 1, 2, 2) end end end end }
  -- 20 Avocado: its stone goes for a walk
  M[20] = { n = 22, pose = function(q, f) q.by = f < 3 and 2 or f > 18 and 2 or 0; q.ly, q.ry = f < 3 and 0 or -7, f < 3 and 0 or -7; q.hy = 0 end,
    front = function(f) if f > 2 and f < 20 then F(hex "C8C878", 17, 25, 24, 25, 26, 28, 26, 31, 24, 33, 17, 33, 15, 31, 15, 28); L(hex "A8A860", 17, 25, 24, 25); local y = -arc(f, 2, 20, 42); at(0, y); P(hex "A06030", 17, 24, 24, 24, 27, 27, 27, 31, 24, 34, 17, 34, 14, 31, 14, 27); local e = f % 6; R(hex "D09060", 16 + (e > 2 and 5 or 0), 26, 3, 2); at() end end }
  -- 21 Toast: ping!
  M[21] = { n = 30, pose = function(q, f) q.dig = true; if f < 9 then q.up = -9 - (f % 4 < 2 and 1 or 0); q.mood = nil elseif f < 20 then q.up = near(-9 + 30 * sin((f - 8) / 12 * pi)); q.mood = "happy" else q.up = -9; q.mood = nil; q.blink = f < 24 end end,
    front = function(f) local s = f < 9 and f > 5 and f % 2 or 0; at(s, 0); P(STEEL, 1, 41, 1, 33, 4, 30, 37, 30, 40, 33, 40, 41); F(hex "8890B0", 32, 32, 36, 32, 39, 34, 39, 40, 32, 40); R(W, 5, 32, 14, 1); R(K, 1, 39, 40, 1); B(RED, 41, f < 9 and 35 or 31, 3, 3); at()
      if f == 9 or f == 10 then for m = -1, 1, 2 do L(GOLD, 20 + m * 12, 20, 20 + m * 17, 14); L(GOLD, 20 + m * 17, 21, 20 + m * 23, 18) end end if f < 8 or f > 20 then for m = 0, 1 do local k = (f + m * 4) % 8; R(W, 12 + m * 14 + (k % 4 < 2 and 0 or 1), -4 - k, 1, 3) end end end }
  -- 22 Donut: rolls along, losing sprinkles
  M[22] = { n = 28, pose = function(q, f) q.dx = near(11 * sin(f / 28 * 2 * pi)); q.quarter = near(q.dx / 2.6); q.up = -1; q.ly, q.ry = -2, -2 end,
    front = function(f) local x0 = 20 + 11 * sin(f / 28 * 2 * pi); for i = 0, 8 do local k = (f + i * 3.1) % 14 * 0.4; local x, y = thrown(x0, 10, (i * 5) % 9 - 4, 6 + i % 3, k); if y < 40 then R(MIX[i % 6 + 1], near(x), near(y), i % 2 == 0 and 3 or 1, i % 2 == 0 and 1 or 3) end end end }
  -- 23 Volcano: goes up
  M[23] = { n = 26, pose = function(q, f) if f < 6 then q.by = f % 2; q.ly, q.ry = 0, 0; q.mood = nil else q.bx = f % 2 * 2 - 1; q.ly, q.ry = -8, -8 end end,
    front = function(f) if f > 5 then local z = f % 2 * 2; P(ORANGE, 14, 9, 15, -6 - z, 18, -14 - z, 21, -9, 24, -16 + z, 26, -4 - z, 27, 9); F(GOLD, 17, 9, 18, -4 - z, 21, -8 + z, 23, -5 - z, 24, 9); for i = 0, 13 do local k = ((f - 6) * 0.55 - i * 0.35); k = k > 0 and k % 5.2 or -1; if k > 0 then local x, y = thrown(20, 4, ((i * 7) % 13 - 6) * 0.9, 8 + i % 5 * 1.1, k); if y < 38 then R(K, near(x) - 1, near(y) - 1, 5, 5); R(i % 3 == 0 and RED or i % 3 == 1 and ORANGE or GOLD, near(x), near(y), 3, 3) end end end end end }
  -- 24 Dragon: fire
  M[24] = { n = 28, pose = function(q, f) if f < 7 then q.hx, q.hy = 2, -1; q.by = 0; q.ly, q.ry = 0, 0; q.mood = nil; q.blink = f > 2 elseif f < 19 then q.hx = 7; q.bx = f % 2; q.ty = f % 4 < 2 and -2 or 1; q.ly, q.ry = -3, -3 else q.up = arc(f, 19, 24, 6) end end,
    front = function(f) if f >= 7 and f < 19 then local z, k = f % 3, min(1, (f - 6) / 3); local x = 11; local l = 21 * k; P(RED, x, 18, x - l * 0.5, 9 + z, x - l * 0.7, 12, x - l, 6 + z * 2, x - l * 0.9, 15, x - l - 1, 18 + z, x - l * 0.85, 23, x - l, 30 - z * 2, x - l * 0.6, 26, x - l * 0.4, 28 - z, x, 21); F(ORANGE, x - 1, 19, x - l * 0.5, 13 + z, x - l * 0.85, 13 + z, x - l * 0.7, 19, x - l * 0.85, 25 - z, x - l * 0.45, 24 - z, x - 1, 21); F(GOLD, x - 1, 19, x - l * 0.5, 17, x - l * 0.6, 20, x - l * 0.45, 22, x - 1, 21) elseif f >= 19 and f < 26 then local k = f - 19; puff(4 - k, near(14 - k * 2), 4 - k * 0.5) end end }
  -- 25 Nessie: dives, and shows off her humps
  M[25] = { n = 34, pose = function(q, f) q.dig = true; if f < 5 then q.up = -f * 9 elseif f < 21 then q.fade = 1 else q.up = f < 26 and -near(38 * (1 - (f - 20) / 5)) or 0; q.hx = f % 4 < 2 and 1 or -1 end end,
    front = function(f, C) if f >= 5 and f < 21 then for i = 0, 2 do local k = sin(max(0, min(1, (f - 5 - i * 3) / 9)) * pi); local x, r = 6 + i * 14, near(12 * k); if r > 1 then P(C, x - 7, 41, x - 6, 41 - r * 0.6, x - 3, 41 - r, x + 3, 41 - r, x + 6, 41 - r * 0.6, x + 7, 41) end end end
      if f > 1 then water(f, 38) end if f > 20 and f < 30 then local k = f - 20; for m = -1, 1, 2 do for i = 0, 3 do local x, y = thrown(20 + m * 12, 36, m * (1 + i * 0.7), 9 + i, k * 0.5 - i * 0.3); if y < 38 then R(i % 2 == 0 and SKY or W, near(x), near(y), 2, 3) end end end end end }
  -- 26 Beaver: straight through a log
  M[26] = { n = 28, pose = function(q, f) if f < 18 then q.ly, q.ry, q.lx, q.rx = 0, 0, -2, 2; q.hy = f % 3; q.mood = nil; q.blink = f % 3 == 2 else q.up = arc(f, 18, 23, 6) end end,
    front = function(f)
      local function log(x, w, y, tip) P(hex "805030", x, y, x + w, y - (tip or 0), x + w, y + 8 - (tip or 0), x, y + 8); L(WOOD, x + 2, y + 2, x + w - 2, y + 2 - (tip or 0)); L(WOOD, x + 3, y + 5, x + w - 4, y + 5 - (tip or 0)) end
      if f < 18 then local bite = floor(f / 3) * 1.5; log(-6, 53, 24); F(hex "F0D8A0", 20 - bite, 24, 21 + bite, 24, 21 + bite * 0.5, 24 + bite, 20 - bite * 0.5, 24 + bite); for i = 0, 3 do R(hex "F0D8A0", 14 + i * 4 + (i - 1) * (f % 3) * 2, 22 - (f % 3) * 3 + i % 2 * 3, 2, 1) end
      else local k = f - 18; if k < 9 then log(-6 - k, 24, near(24 + k * k * 0.35), -k); log(23 + k, 24, near(24 + k * k * 0.35), k) end end
    end }
  -- 27 Goose: HONK
  local NECK = { 0, 1, 1, 0, -6, -11, -13, -13, -12, -13, -13, -12, -13, -13, -8, -3, 0, 0, 0, 0 }
  M[27] = { n = 20, pose = function(q, f) q.hy = NECK[f + 1]; q.mood = f > 3 and f < 15 and "happy" or nil; q.ry = f % 4 < 2 and -5 or 1; q.by = f < 4 and 1 or 0; q.hx = f > 4 and f < 14 and f % 2 or 0 end,
    back = function(f) local y = NECK[f + 1]; if y < -1 then P(hex "383848", 14, 10 + y, 22, 10 + y, 23, 26, 13, 26) end end,
    front = function(f) if f > 4 and f < 14 then say("HONK", 6, -29 + (f < 6 and 2 or 0), GOLD); local y = -5; for i = -1, 1 do L(W, 0, y + i * 4, -5 - f % 2 * 2, y + i * 7) end end end }
  -- 28 Alien: its lift has arrived
  M[28] = { n = 28, pose = function(q, f) q.up = f > 6 and f < 25 and near(9 * sin((f - 6) / 19 * pi)) or 0; q.ly, q.ry = -3 - f % 4, -3 - f % 4; q.lf, q.rf = q.up > 0 and f % 4 < 2 and 2 or 0, 0 end,
    back = function(f) if f > 4 and f < 26 then for y = -14, 39 do local w = 9 + (y + 14) * 0.24; for x = near(20 - w), near(20 + w) do if (x + y + f) % 3 == 0 then D(hex "F8F0A0", x, y) end end end end end,
    front = function(f) local y = f < 5 and -8 + f * 2 - 10 or f > 25 and -(f - 25) * 5 or 0; y = min(0, y); at(f % 8 < 4 and 0 or 1, y); P(SNOW, 13, -20, 15, -25, 19, -27, 23, -27, 26, -25, 28, -20); P(STEEL, 1, -17, 8, -21, 33, -21, 40, -17, 33, -14, 8, -14); for i = 0, 4 do R((i + floor(f / 2)) % 3 == 0 and RED or GOLD, 7 + i * 7, -18, 2, 2) end at() end }
  -- 29 Knight: sword high
  M[29] = { n = 24, pose = function(q, f) local sw = f >= 14 and f < 19; q.ry = f < 3 and 0 or sw and 1 or -9; q.rx = sw and 2 or 0; q.ly = -2; q.by = sw and 2 or 0; q.up = f > 2 and f < 7 and 3 or 0 end,
    front = function(f)
      if f >= 14 and f < 19 then P(STEEL, 40, 29, 49, 28, 51, 30, 49, 32, 40, 31); B(GOLD, 38, 26, 2, 8); if f < 17 then for i = 0, 2 do L(W, 41 + i, -10 + i * 4, 49, 6 + i * 3); L(W, 49, 6 + i * 3, 48, 22) end end
      else local y = f > 2 and f < 7 and -3 or f < 3 and 8 or 0; P(STEEL, 32, 14 + y, 32, -10 + y, 34, -14 + y, 36, -10 + y, 36, 14 + y); L(W, 33, 12 + y, 33, -9 + y); B(GOLD, 29, 15 + y, 11, 2); B(WOOD, 33, 18 + y, 3, 4); local g = (f * 3) % 30; if f > 5 and g < 24 then star(W, 34, 12 - g + y, 2) end end
    end }
  -- 30 Snowman: throws its own head
  M[30] = { n = 24, pose = function(q, f) q.hy = f < 3 and 2 or -arc(f, 2, 20, 18); q.hx = near(5 * sin(f / 24 * 2 * pi)); q.ly, q.ry = f < 3 and 2 or -7, f < 3 and 2 or -7; q.by = f > 19 and 2 or 0; q.lx, q.rx = q.hx * 0.6, q.hx * 0.6 end,
    front = function(f) for i = 0, 4 do local k = (f + i * 5) % 24; R(W, 0 + i * 10 + near(2 * sin(k)), -24 + k * 2.6, 2, 2) end end }
  -- 31 Pumpkin: lit from inside, with bats
  M[31] = { n = 26, pose = function(q, f) q.up = arc(f, 3, 9, 6); q.by = f < 3 and 2 or 0; q.bx = f > 10 and f % 4 < 2 and 1 or 0 end,
    front = function(f) at(T.bx, T.by - T.up); if f > 3 and f % 7 ~= 5 then over(K, f % 4 < 2 and GOLD or ORANGE, 8, 15, 25, 16) end at()
      if f > 4 then for i = 0, 2 do local k = f - 4 - i * 3; if k > 0 then local x, y = near(20 + ({ -1, 1, -0.4 })[i + 1] * k * 1.7), near(12 - k * 2.1 + 3 * sin(k)); local u = f % 4 < 2 and -2 or 1; R(K, x, y, 3, 3); D(K, x, y - 1, x + 2, y - 1); L(K, x - 1, y + 1, x - 5, y + u); L(K, x - 1, y, x - 5, y + u - 1); L(K, x + 3, y + 1, x + 7, y + u); L(K, x + 3, y, x + 7, y + u - 1); D(GOLD, x, y + 1, x + 2, y + 1) end end end end }
  -- 32 Crab: castanets
  M[32] = { n = 16, pose = function(q, f) local s = f < 8 and 1 or -1; q.bx = s * (f % 8 < 4 and 2 or 4); q.ls, q.rs = q.bx, q.bx; q.ly, q.ry = f % 4 < 2 and -7 or -2, f % 4 < 2 and -2 or -7; q.lf, q.rf = f % 4 < 2 and 2 or 0, f % 4 < 2 and 0 or 2; q.by = f % 4 < 2 and 1 or 0 end,
    front = function(f) local m = f % 4 < 2; local x = T.bx + (m and 3 or 38); for i = -1, 1 do L(GOLD, x + i * 4, 1, x + i * 7, -4 + abs(i) * 2) end noteAt(m and SKY or PINK, m and 40 or -4, 0 - f % 8 * 2) end }
  -- 33 Owl: all the way round
  M[33] = { n = 24, pose = function(q, f) q.mood = (f < 5 or f > 14) and (f > 14 and "happy" or nil) or nil; q.hx = f >= 5 and f <= 14 and (f < 10 and 1 or -1) or 0; q.ly, q.ry = f > 14 and -7 or 0, f > 14 and -7 or 0; q.up = arc(f, 15, 21, 6) end,
    front = function(f, C, Q) if f >= 5 and f <= 14 then local s = near((9.5 - f) * 2); at(T.bx + T.hx, T.by + T.hy); local t = T.hat > 1 and 8 or 1; P(C, 7, t, 14, 6, 27, 6, 34, t, 34, 17, 29, 24, 12, 24, 7, 17); F(Q, 32, 8, 33, 17, 29, 23, 26, 22, 30, 16); for i = 0, 2 do for k = 0, 2 do R(Q, 13 + i * 6 + s % 6, 9 + k * 4, 2, 2) end end at() elseif f > 15 and f < 22 then star(GOLD, 2, 0, 2); star(GOLD, 39, -2, 2) end end }
  -- 34 Unicorn: a rainbow
  M[34] = { n = 28, pose = function(q, f) q.up = arc(f, 3, 15, 13) + arc(f, 17, 25, 6); if q.up > 0 then q.lf, q.rf, q.ls, q.rs = 2, 1, -1, 1 else q.by = 2 end end,
    back = function(f) if f > 2 then local to = min(1, (f - 2) / 10) * pi; local C = { RED, ORANGE, GOLD, GREEN, SKY, LAVENDER }; local thin = f > 24; for i = 0, 5 do if not thin or i % 2 == f % 2 then local r = 31 - i * 2; for a = 0, to, 0.028 do R(C[i + 1], near(20 - cos(a) * r), near(39 - sin(a) * r * 1.15), 2, 2) end end end end end,
    front = function(f) for i = 0, 3 do if (f + i * 3) % 6 < 3 then star(W, -4 + i * 16, 2 + (i * 13) % 20) end end end }
  -- 35 Raccoon: out of the bin
  M[35] = { n = 30, pose = function(q, f) q.dig = true; if f < 5 then q.fade = 1 elseif f < 12 then q.up = -6; q.mood, q.blink = nil, f == 8; q.hx = f < 8 and -2 or 2; q.ly, q.ry = 0, 0 elseif f < 27 then q.up = f < 14 and 5 or 0 - f % 6 / 3; q.ly, q.ry = -9, -9 else q.up = -(f - 26) * 12 end end,
    back = function(f) if f >= 12 and f < 27 then P(DARK, 33, 24, 44, 12, 46, 14, 36, 27) elseif f >= 5 and f < 12 then P(STEEL, 34, 24, 40, 6, 44, 7, 38, 26) end end,
    front = function(f) at(f < 5 and f % 2 or 0, 0); P(hex "8890B0", 6, 24, 35, 24, 32, 41, 9, 41); for x = 12, 29, 5 do L(DARK, x, 27, x + (x < 20 and 1 or -1), 39) end F(hex "687090", 29, 25, 34, 25, 31, 40, 28, 40); B(STEEL, 5, 23, 31, 2); if f < 5 or f > 26 then P(STEEL, 6, 23, 10, 19, 31, 19, 35, 23); B(DARK, 18, 16, 5, 2) end at()
      if f >= 12 then for i = 0, 3 do local k = (f - 12 - i) * 0.5; if k > 0 then local x, y = thrown(20, 14, ({ -4, 4, -6, 6 })[i + 1], ({ 9, 10, 7, 7 })[i + 1], k); x, y = near(x), near(y); if y < 40 then if i == 0 then R(W, x, y, 6, 1); R(W, x + 1, y - 1, 1, 3); R(W, x + 3, y - 1, 1, 3); R(W, x + 6, y - 1, 2, 3) elseif i == 1 then B(RED, x, y, 3, 5); R(W, x, y + 1, 3, 1) elseif i == 2 then P(GOLD, x, y, x + 5, y + 1, x + 1, y + 4) else B(GREEN, x, y, 4, 4) end end end end end end }
  -- 36 Bee: loops the loop
  M[36] = { n = 24, pose = function(q, f) local a = f / 24 * 2 * pi; q.dx, q.up = near(10 * sin(a)), near(12 - 12 * cos(a)); q.quarter = -near(a / (pi / 2)); q.ly, q.ry = -2, -2 end,
    back = function(f) for i = 1, 11 do local a = (f - i - 1) / 24 * 2 * pi; if i % 2 == f % 2 then R(W, near(20 + 10 * sin(a)), near(20 - 12 + 12 * cos(a)), 2, 2) end end end }
  -- 37 a person: cartwheels
  M[37] = { n = 24, pose = function(q, f) q.dx = near(12 * sin(f / 24 * 2 * pi)); q.quarter = near(q.dx / 3); q.ly, q.ry, q.lx, q.rx = -9, -9, -1, 1; q.ls, q.rs = -3, 3; q.lf, q.rf = 1, 1; q.up = q.quarter % 4 == 0 and 0 or 2 end,
    front = function(f) for i = 0, 3 do if (f + i * 2) % 8 < 3 then star(MIX[i + 1], ({ -5, 45, 0, 40 })[i + 1], ({ 0, 4, -14, -12 })[i + 1]) end end end }
  return M
end
