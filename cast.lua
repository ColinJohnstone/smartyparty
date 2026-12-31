-- The cast: 36 original characters and a person built from parts (person.lua), drawn as small
-- flat pixel art on sprite.lua's board. A character is about 40 pixels tall with its feet at
-- y = 40 and its middle at x = 20.
return function(A)
  local g, floor, sin, pi, max, min = love.graphics, math.floor, math.sin, math.pi, math.max, math.min
  local S = require("sprite")(A)
  local P, F, L, D, R, B, over, at = S.P, S.F, S.L, S.D, S.R, S.B, S.over, S.at
  local hex = A.hex
  local K, W = S.K, S.WHITE
  local RED, DRED, GOLD, ORANGE, PINK = hex "E84038", hex "A02030", hex "F8D058", hex "F8A030", hex "F890B0"
  local SKIN, CREAM, WOOD, NAVY, STEEL, DARK, GREEN, SKY = hex "F8C8A0", hex "F8E8C0", hex "A06838", hex "304878", hex "B8C0D8", hex "505870", hex "50A050", hex "68B8F8"
  local function tone(c, k) return { min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k), 1 } end
  local function near(v) return floor(v + 0.5) end

  ------------------------------------------------------------- movement
  -- Twelve frames a second. "idle" is how they stand, "sad" a slump, "cheer" arms up on the spot,
  -- and "sig" is the character's own victory move (signature.lua). The rest are for getting about:
  -- "walk", "run" (in a panic), "fall" (tumbling), "scared", "hit" and "down" (knocked out).
  local SIG
  local LOOPS = { walk = 12, run = 8, fall = 12, hit = 6, scared = 6, talk0 = 24, talk1 = 24, talk2 = 24, talk3 = 24, down = 12, idle = 36, sad = 24, cheer = 12, jump = 14, spin = 16, dance = 16, hops = 12, pump = 12, stomp = 16 }
  local T = {}                                             -- this frame: where every part is
  local function pose(act, f, sig)
    local n = sig and sig.n or LOOPS[act]
    local k = f / n
    T.act, T.f, T.n, T.k = act, f, n, k
    T.up, T.turned, T.mood, T.blink = 0, false, act == "sad" and "sad" or nil, false
    T.bx, T.by, T.hx, T.hy = 0, 0, 0, 0                    -- body, then head on top of that
    T.lx, T.ly, T.rx, T.ry = 0, 0, 0, 0                    -- arms
    T.lf, T.rf, T.ls, T.rs = 0, 0, 0, 0                    -- feet: up, and apart
    T.tx, T.ty = 0, 0                                      -- tails, wings and scarves
    T.dx, T.quarter, T.fade, T.dig = 0, 0, 0, false        -- see S.move
    T.talk = act:match("^talk(%d)"); T.talk = T.talk and tonumber(T.talk)
    if T.talk then                                         -- a hand goes out to make the point
      local q = f % 12; T.by = q >= 6 and 1 or 0; T.hy = q == 3 and 1 or 0; T.hx = f < 12 and 0 or 1
      T.ly = f < 9 and -4 or f < 12 and -6 or f < 20 and -2 or 0; T.lx = f < 12 and -2 or 0; T.ry = -1; T.blink = f == 16
    elseif act == "idle" then
      local b = f % 12
      T.by = b >= 6 and 1 or 0; T.hy = (b == 6 and -1 or b == 0 and 1 or 0)
      T.tx = ({ 0, 1, 1, 1, 0, -1 })[floor(f / 3) % 6 + 1]; T.ty = ({ 0, 0, -1, -1, 0, 0 })[floor(f / 3) % 6 + 1]
      T.blink = f == 10 or f == 11 or f == 28
      if f >= 14 and f <= 25 then T.ly = f == 14 and -3 or f == 25 and -3 or -7; T.lx = (floor(f / 2) % 2 == 0) and -1 or 0 end      -- a wave
    elseif act == "sad" then
      T.by = 2; T.hy = f % 12 < 6 and 1 or 2; T.ly, T.ry = 2, 2; T.ty = 2
      if f >= 10 and f <= 17 then T.hx = f % 4 < 2 and -1 or 1 end
    elseif act == "walk" then
      local q = f % 6; local lift = ({ [0] = 0, 2, 3, 3, 2, 1 })[q]
      T.mood = nil; T.by = q < 2 and 1 or 0; T.hx = 1; T.tx = -1; T.ty = q < 3 and 0 or -1
      if f < 6 then T.lf, T.ls, T.rs, T.ly, T.ry = lift, 1, -1, 1, -3 else T.rf, T.rs, T.ls, T.ly, T.ry = lift, 1, -1, -3, 1 end
    elseif act == "run" then
      local q = f % 4; T.mood = "shock"; T.by = q == 0 and 1 or 0; T.up = q == 2 and 2 or q == 0 and 0 or 1; T.hx, T.bx = 1, 1; T.tx = -2; T.ty = q < 2 and -2 or 0
      T.ly, T.ry = f % 2 == 0 and -9 or -6, f % 2 == 0 and -6 or -9
      if f < 4 then T.lf, T.ls, T.rs = 4, 2, -2 else T.rf, T.rs, T.ls = 4, 2, -2 end
    elseif act == "fall" then
      T.mood = "shock"; T.quarter = -floor(f / 3); T.ly, T.ry = -9, -9; T.lf, T.rf = f % 4 < 2 and 3 or 0, f % 4 < 2 and 0 or 3; T.ls, T.rs = -1, 1
    elseif act == "hit" then
      T.mood = "shock"; T.bx = f % 2 * 4 - 2; T.by = 2; T.ly, T.ry = -5, -5
    elseif act == "scared" then
      T.mood = "shock"; T.bx = f % 2; T.by = 1; T.ly, T.ry, T.lx, T.rx = -3, -3, 2, -2
    elseif act == "down" then
      T.mood = "ko"; T.quarter = 3; T.up = -4; T.ly, T.ry = 0, 0; T.by = 0; T.hy = f < 6 and 0 or 1
    else
      T.mood = "happy"
      T.ly, T.ry = -7, -7; T.lx, T.rx = -1, 1
      T.tx = f % 4 < 2 and 1 or -1; T.ty = f % 4 < 2 and -1 or 0
      if sig then sig.pose(T, f)
      elseif act == "cheer" then T.by = f % 6 < 3 and 1 or 0; T.ly = f % 6 < 3 and -6 or -8; T.ry = T.ly
      elseif act == "jump" then                            -- crouch, leap, kick, land
        T.up = ({ [0] = 0, 0, 0, 5, 9, 12, 13, 13, 12, 9, 5, 0, 0, 0 })[f]
        if f <= 2 or f >= 11 then T.by = ({ [0] = 1, 2, 3, [11] = 3, [12] = 2, [13] = 1 })[f]; T.ly, T.ry = f <= 2 and 1 or -3, f <= 2 and 1 or -3 else T.ls, T.rs = -1, 1; T.lf, T.rf = 2, f > 5 and f < 9 and 3 or 1 end
      elseif act == "spin" then                            -- turns twice in the air
        T.up = f < 3 and 0 or f < 13 and near(12 * sin((f - 2) / 11 * pi)) or 0; T.turned = f > 3 and f < 13 and floor((f - 4) / 2) % 2 == 0
        if T.up == 0 then T.by = 2; T.ly, T.ry = 0, 0 else T.lf, T.rf = 1, 1 end
      elseif act == "dance" then                           -- step from side to side
        local s = f < 8 and 1 or -1; T.bx = s * (f % 8 < 2 and 1 or 2); T.hx = s * (f % 8 < 4 and 1 or 0); T.by = f % 4 < 2 and 1 or 0
        if s > 0 then T.rs, T.ls, T.lf = 1, 1, f % 8 < 4 and 2 or 0; T.ry, T.ly = -9, -2 else T.ls, T.rs, T.rf = -1, -1, f % 8 < 4 and 2 or 0; T.ly, T.ry = -9, -2 end
      elseif act == "hops" then local q = f % 6; T.up = ({ [0] = 0, 3, 5, 5, 3, 0 })[q]; T.by = q == 0 and 2 or 0; T.lf, T.rf = q > 0 and q < 5 and (f < 6 and 2 or 0) or 0, q > 0 and q < 5 and (f < 6 and 0 or 2) or 0
      elseif act == "pump" then                            -- a fist pump
        local q = ({ [0] = 0, -3, -8, -10, -10, -9, -4, 0, 0, 1, 1, 0 })[f]; T.ly, T.lx = q, q < -6 and 0 or -1; T.ry, T.rx = 1, 0; T.by = q < -6 and 0 or 2; T.hy = q < -6 and -1 or 0; T.up = q < -8 and 2 or 0
      else                                                 -- stomp: one foot, then the other
        local q = f % 8; local up = q < 4 and 3 or 0; if f < 8 then T.lf = up; T.bx = 1 else T.rf = up; T.bx = -1 end T.by = q == 4 and 2 or 0; T.hy = q == 4 and 1 or 0; T.ly = q < 4 and -8 or -5; T.ry = T.ly
      end
    end
  end
  local function tail(k) at(T.tx * (k or 1), T.by + T.ty) end
  local function leg(m) if m < 0 then at(T.ls, -T.lf) else at(T.rs, -T.rf) end end
  local function body() at(T.bx, T.by) end
  local function arm(m) if m < 0 then at(T.bx + T.lx, T.by + T.ly) else at(T.bx + T.rx, T.by + T.ry) end end
  local function head() at(T.bx + T.hx, T.by + T.hy) end

  ------------------------------------------------------------- faces
  local now                                                -- the look being drawn, and what's been found so far
  -- One eye: two pixels wide and three tall. c is its colour if it isn't black, and iris a glint of colour.
  local function eye(x, y, c, iris, size)
    c = c or K
    now.eyes[#now.eyes + 1] = { x, y }
    local m = #now.eyes == 1 and -1 or 1
    local st = now.L.eyes or 1
    if st == 8 and m == -1 then return end                 -- under a patch
    if T.mood == "happy" then D(c, x - 1, y + 2, x, y + 1, x + 1, y + 1, x + 2, y + 2)
    elseif T.mood == "sad" then R(c, x, y + 1, 2, 2); D(c, x + (m < 0 and 1 or 0), y - 1, x + (m < 0 and 0 or 1), y, x + (m < 0 and -1 or 2), y); if m > 0 then local q = floor(T.f / 3) % 4; R(SKY, x + 2, y + 3 + q * 2, 1, 2) end
    elseif T.mood == "shock" then if c == K then R(K, x - 2, y - 2, 6, 6); R(W, x - 1, y - 1, 4, 4) else R(c, x - 1, y - 1, 4, 4) end R(K, x, y, 2, 2)
    elseif T.mood == "ko" then D(c, x - 1, y, x + 2, y, x, y + 1, x + 1, y + 1, x, y + 2, x + 1, y + 2, x - 1, y + 3, x + 2, y + 3)
    elseif T.blink then R(c, x - 1, y + 2, 4, 1)
    elseif st == 2 then R(c, x - 1, y + 1, 4, 1); R(c, x, y + 2, 2, 1)
    elseif st == 9 then R(GOLD, x - 1, y + 1, 4, 1); R(GOLD, x, y, 2, 3); D(W, x, y)
    else
      if st == 3 then R(c == K and W or c, x - 1, y - 1, 4, 5); R(K, x, y, 2, 3); D(W, x, y) elseif size == "big" then R(c, x - (m < 0 and 1 or 0), y, 3, 4); D(W, x - (m < 0 and 1 or 0), y) else R(c, x, y, 2, size == "small" and 2 or 3) end
      if iris and st ~= 3 then if size == "big" then R(iris, x - (m < 0 and 1 or 0), y + 3, 3, 1) else R(iris, x, y + (size == "small" and 1 or 2), 2, 1) end end
      if st == 4 then D(c, x + (m < 0 and -1 or 2), y - 3, x + (m < 0 and 0 or 1), y - 2, x + (m < 0 and 1 or 0), y - 2, x + (m < 0 and 2 or -1), y - 1) end
      if st == 5 then D(c, x + (m < 0 and -1 or 2), y, x + (m < 0 and -2 or 3), y - 1) end
    end
  end
  -- The mouth, from its left-hand end. rest draws it at rest: "smile", "line", or nothing.
  local function mouth(x, y, w, rest, c)
    now.mouth = { x + w / 2, y }
    c = c or K
    if T.mood == "happy" then R(K, x, y - 1, w, 3); R(RED, x + 1, y + 1, w - 2, 1)
    elseif T.mood == "shock" then local m = floor(x + w / 2); R(K, m - 2, y - 1, 4, 4); R(RED, m - 1, y + 1, 2, 1)
    elseif T.mood == "sad" or T.mood == "ko" then R(c, x + 1, y, w - 2, 1); D(c, x, y + 1, x + w - 1, y + 1)
    elseif rest == "smile" then R(c, x + 1, y + 1, w - 2, 1); D(c, x, y, x + w - 1, y) elseif rest == "line" then R(c, x, y, w, 1) end
  end

  local C = {}
  -- top: where a hat sits { x, y, half its width }. neck: where a scarf goes. yay: which celebration.
  local function add(name, colour, yay, top, neck, draw) C[#C + 1] = { name = name, c = hex(colour), yay = yay, top = top, neck = neck, draw = draw } end
  -- Two plain feet. x1 and x2 are their left edges.
  local function feet(c, x1, x2, w) w = w or 6; leg(-1) P(c, x1 + 1, 33, x1 + w, 33, x1 + w, 40, x1 - 1, 40, x1 - 1, 37); leg(1) P(c, x2, 33, x2 + w - 1, 33, x2 + w + 1, 37, x2 + w + 1, 40, x2, 40) end
  local function hands(c, x1, x2, y, s) s = s or 4; arm(-1) B(c, x1, y, s, s); arm(1) B(c, x2, y, s, s) end

  add("Haggis", "C08850", "hops", { 20, 9, 8 }, { 20, 27 }, function(M, Q)
    feet(WOOD, 11, 24); body()
    P(CREAM, 0, 19, 5, 22, 0, 25); P(CREAM, 41, 19, 36, 22, 41, 25)
    P(M, 8, 14, 14, 9, 27, 9, 33, 14, 36, 22, 33, 31, 27, 35, 14, 35, 8, 31, 5, 22); F(Q, 31, 14, 35, 22, 32, 30, 27, 34, 29, 24)
    over(M, RED, 5, 27, 32, 4); over(Q, DRED, 5, 27, 32, 4); over(RED, GOLD, 5, 28, 32, 1); for _, x in ipairs { 12, 20, 28 } do over(RED, GREEN, x, 27, 2, 4) end
    D(Q, 13, 13, 14, 14, 20, 11, 20, 12, 27, 13, 26, 14, 10, 23, 24, 25)
    arm(-1) P(M, 6, 20, 1, 27, 4, 30, 8, 26); arm(1) P(Q, 35, 20, 40, 27, 37, 30, 33, 26)
    body() eye(14, 17) eye(25, 17) mouth(18, 23, 5, "smile")
  end)
  add("Piper", "388860", "jump", { 20, 8, 9 }, { 20, 23 }, function(M, Q)
    tail() local V = hex "704838"; P(V, 34, 26, 40, 9, 43, 10, 37, 27); P(V, 32, 26, 34, 3, 37, 3, 35, 26); B(CREAM, 34, 1, 3, 3); B(CREAM, 41, 7, 3, 3)
    leg(-1) P(W, 13, 32, 18, 32, 18, 40, 11, 40, 11, 37); R(K, 11, 38, 7, 2); leg(1) P(W, 23, 32, 28, 32, 30, 37, 30, 40, 23, 40); R(K, 24, 38, 7, 2)
    body() P(NAVY, 11, 22, 30, 22, 31, 30, 10, 30); P(M, 10, 29, 31, 29, 33, 36, 8, 36); over(M, Q, 26, 30, 8, 6); for _, x in ipairs { 13, 19, 25, 30 } do over(M, GOLD, x, 30, 1, 6); over(Q, GOLD, x, 30, 1, 6) end over(M, GOLD, 8, 33, 26, 1); over(Q, GOLD, 8, 33, 26, 1); B(W, 19, 30, 3, 4)
    P(RED, 28, 21, 37, 21, 39, 29, 33, 32, 28, 28); D(GOLD, 31, 24, 34, 24, 31, 27, 34, 27, 36, 25)
    arm(-1) P(NAVY, 11, 23, 6, 25, 5, 30, 10, 30); B(SKIN, 5, 30, 4, 3); arm(1) B(SKIN, 33, 29, 4, 3)
    head() P(SKIN, 10, 8, 31, 8, 31, 20, 26, 24, 15, 24, 10, 20); P(hex "E07030", 10, 16, 14, 18, 27, 18, 31, 16, 31, 22, 26, 27, 15, 27, 10, 22); F(hex "B04820", 28, 18, 30, 17, 30, 21, 26, 26)
    eye(14, 12) eye(25, 12) mouth(18, 20, 5, "line")
    if now.L.hat < 3 then P(NAVY, 9, 9, 11, 3, 29, 2, 33, 6, 32, 9); R(RED, 10, 8, 22, 1); for x = 11, 31, 4 do R(W, x, 8, 2, 1) end B(RED, 19, 0, 4, 2) end
  end)
  add("Penguin", "5078C8", "dance", { 20, 4, 8 }, { 20, 25 }, function(M, Q)
    leg(-1) P(ORANGE, 11, 37, 18, 37, 19, 40, 8, 40); leg(1) P(ORANGE, 24, 37, 31, 37, 34, 40, 23, 40)
    arm(1) P(Q, 32, 20, 38, 29, 35, 32, 30, 27); body()
    P(M, 13, 10, 28, 10, 33, 22, 32, 34, 28, 38, 13, 38, 9, 34, 8, 22); F(Q, 28, 12, 32, 22, 31, 33, 27, 37, 26, 30, 29, 22); F(W, 13, 14, 26, 14, 28, 24, 26, 36, 15, 36, 12, 24)
    arm(-1) P(M, 9, 20, 3, 29, 6, 32, 11, 27)
    head() F(W, 12, 13, 28, 13, 28, 20, 12, 20); P(M, 12, 7, 17, 4, 24, 4, 29, 7, 30, 15, 24, 12, 20, 15, 16, 12, 11, 15); P(GOLD, 13, 8, 3, 5, 5, 9, 13, 11); P(GOLD, 28, 8, 38, 5, 36, 9, 28, 11)
    eye(14, 15) eye(25, 15) now.mouth = { 20.5, 22 }
    if T.mood == "happy" then P(ORANGE, 16, 18, 25, 18, 23, 24, 18, 24); R(RED, 18, 21, 6, 2) else P(ORANGE, 17, 19, 24, 19, 20, 23) end
  end)
  add("Robot", "70C8D8", "stomp", { 20, 6, 12 }, { 20, 23 }, function(M, Q)
    leg(-1) P(DARK, 13, 33, 18, 33, 18, 40, 10, 40, 10, 37, 13, 37); leg(1) P(DARK, 23, 33, 28, 33, 28, 37, 31, 37, 31, 40, 23, 40)
    body() P(M, 11, 23, 30, 23, 30, 35, 11, 35); R(Q, 26, 24, 4, 11); R(GOLD, 15, 28, 3, 3); R(T.f % 12 < 6 and RED or DRED, 20, 28, 3, 3)
    arm(-1) P(DARK, 11, 25, 6, 25, 6, 31, 11, 31); arm(1) P(DARK, 30, 25, 35, 25, 35, 31, 30, 31)
    head() R(K, 20, 2, 2, 4); B(T.f % 18 < 9 and RED or DRED, 19, -1, 4, 3)
    P(M, 6, 6, 35, 6, 35, 21, 6, 21); R(Q, 31, 7, 4, 14); P(hex "202840", 9, 9, 30, 9, 30, 18, 9, 18)
    local G = hex "60F8B0"; eye(14, 11, G) eye(25, 11, G) now.mouth = { 20.5, 17 } if T.mood == "happy" then R(G, 18, 15, 5, 1) end
  end)
  add("Ghost", "F8F8F8", "spin", { 20, 2, 9 }, { 20, 27 }, function(M, Q)
    Q = now.L.coat == 1 and hex "B0B8E0" or Q
    local w = floor(T.f / 3) % 2 * 2; at(T.bx + T.hx, T.by - 1)
    P(M, 13, 5, 18, 2, 25, 2, 31, 6, 34, 15, 34, 38, 30, 34 + w, 26, 38, 21, 34 + w, 16, 38, 12, 34 + w, 8, 38, 8, 15); F(Q, 30, 7, 33, 15, 33, 35, 30, 32, 28, 34, 29, 18)
    at(T.bx + T.lx, T.by + T.ly * 0.5) P(M, 8, 18, 2, 15, 2, 21, 8, 26); at(T.bx + T.rx, T.by + T.ry * 0.5) P(Q, 34, 18, 40, 15, 40, 21, 34, 26)
    at(T.bx + T.hx, T.by - 1) eye(14, 13) eye(25, 13) if T.mood then mouth(18, 21, 5) else now.mouth = { 20.5, 21 } R(K, 19, 20, 3, 3) end
  end)
  add("Astronaut", "F08038", "jump", { 20, 3, 11 }, { 20, 25 }, function(M, Q)
    body() B(DARK, 9, 23, 23, 12); feet(W, 12, 23); body() P(M, 12, 23, 29, 23, 30, 35, 11, 35); F(Q, 26, 24, 29, 24, 29, 34, 26, 34); B(W, 16, 26, 7, 5); R(RED, 17, 28, 2, 2); R(SKY, 20, 28, 2, 2)
    arm(-1) P(M, 12, 24, 6, 26, 5, 30, 11, 30); B(W, 4, 30, 5, 4); arm(1) P(Q, 29, 24, 35, 26, 36, 30, 30, 30); B(W, 33, 30, 5, 4)
    head() P(W, 11, 4, 30, 4, 35, 9, 35, 19, 30, 24, 11, 24, 6, 19, 6, 9); F(hex "B0B8E0", 31, 6, 34, 9, 34, 19, 30, 23, 31, 14); P(hex "203058", 11, 8, 29, 8, 31, 11, 31, 17, 29, 20, 11, 20, 9, 17, 9, 11); D(SKY, 11, 11, 12, 10, 13, 9, 11, 12)
    eye(14, 12, W) eye(25, 12, W) mouth(18, 17, 5, nil, W)
  end)
  add("Ninja", "489878", "spin", { 20, 3, 11 }, { 20, 24 }, function(M, Q)
    tail() P(RED, 30, 12, 40, 7, 38, 14, 30, 16); P(RED, 31, 14, 39, 17, 35, 21, 30, 17)
    leg(-1) P(M, 13, 31, 21, 31, 20, 35, 16, 40, 8, 40, 10, 35); leg(1) P(M, 20, 31, 29, 31, 31, 35, 33, 40, 26, 40, 21, 35); F(Q, 27, 32, 29, 33, 32, 39, 28, 39, 25, 34)
    body() P(M, 13, 23, 28, 23, 30, 32, 12, 32); F(Q, 26, 24, 28, 24, 29, 31, 25, 31); R(RED, 12, 30, 19, 3)
    arm(-1) P(M, 13, 24, 6, 27, 7, 32, 13, 31); B(SKIN, 3, 25, 5, 5); arm(1) P(Q, 28, 24, 34, 28, 31, 33, 28, 31); B(SKIN, 32, 31, 4, 4)
    head() P(M, 8, 8, 14, 3, 25, 3, 31, 9, 31, 20, 26, 25, 13, 25, 8, 20); F(Q, 28, 8, 30, 10, 30, 19, 25, 24, 24, 21, 27, 17); P(RED, 8, 8, 31, 8, 31, 12, 8, 12); P(SKIN, 9, 12, 30, 12, 30, 18, 9, 18)
    eye(13, 14) eye(24, 14) now.mouth = { 20, 21 }
  end)
  add("Wizard", "6058D8", "spin", { 20, 9, 9 }, { 20, 27 }, function(M, Q)
    at(T.bx + T.rx, T.by + min(0, T.ry) * 0.4) R(K, 36, 14, 3, 27); R(WOOD, 37, 15, 1, 25); P(hex "60F8D0", 37, 6, 41, 10, 37, 14, 33, 10)
    body() P(M, 13, 24, 28, 24, 34, 40, 7, 40); F(Q, 26, 25, 28, 25, 33, 39, 27, 39); F(GOLD, 8, 38, 33, 38, 33, 39, 7, 39); D(GOLD, 12, 33, 29, 32)
    arm(-1) P(M, 13, 25, 6, 29, 8, 34, 14, 32); B(SKIN, 4, 30, 4, 4); arm(1) B(SKIN, 34, 26, 4, 4)
    head() P(SKIN, 11, 10, 30, 10, 30, 20, 26, 23, 15, 23, 11, 20); P(W, 11, 18, 17, 17, 20, 18, 24, 17, 30, 18, 28, 27, 20, 35, 13, 27); F(hex "C8D0E8", 27, 19, 29, 19, 27, 27, 21, 33, 23, 26); eye(14, 13) eye(25, 13) mouth(18, 22, 5)
    if now.L.hat < 3 then P(M, 10, 9, 18, -6, 28, -10, 25, -3, 31, 9); F(Q, 24, -3, 26, 1, 30, 8, 25, 8); P(M, 4, 9, 36, 9, 38, 12, 3, 12); R(GOLD, 11, 7, 19, 2) end
  end)
  add("Viking", "A86038", "stomp", { 20, 9, 9 }, { 20, 26 }, function(M, Q)
    feet(hex "604030", 12, 23); body() P(M, 10, 23, 31, 23, 31, 35, 10, 35); F(Q, 27, 24, 30, 24, 30, 34, 27, 34); R(K, 10, 29, 21, 3); B(GOLD, 18, 29, 5, 3)
    arm(-1) P(SKIN, 10, 24, 4, 27, 4, 33, 10, 32); arm(1) P(SKIN, 31, 24, 37, 27, 37, 33, 31, 32)
    head() P(SKIN, 10, 9, 31, 9, 31, 20, 10, 20); P(hex "F0B840", 10, 16, 15, 18, 26, 18, 31, 16, 31, 24, 27, 28, 25, 26, 20, 31, 16, 26, 13, 28, 10, 24); F(hex "C08020", 28, 18, 30, 17, 30, 23, 27, 27, 26, 24); eye(14, 12) eye(25, 12) mouth(18, 21, 5, "line")
    if now.L.hat < 3 then P(CREAM, 10, 7, 4, 6, 1, -1, 6, 1, 10, 2); P(CREAM, 31, 7, 37, 6, 40, -1, 35, 1, 31, 2); P(STEEL, 9, 9, 11, 2, 17, -1, 24, -1, 30, 2, 32, 9); F(hex "7880A0", 27, 2, 29, 3, 31, 8, 27, 8); R(GOLD, 10, 7, 22, 2); R(GOLD, 20, 0, 2, 8) end
  end)
  add("Pirate", "E04840", "pump", { 20, 8, 9 }, { 20, 24 }, function(M, Q)
    leg(-1) P(NAVY, 13, 32, 18, 32, 18, 40, 10, 40, 10, 37); leg(1) P(NAVY, 23, 31, 28, 31, 28, 35, 23, 35); B(WOOD, 25, 35, 2, 5)
    body() P(W, 11, 23, 30, 23, 30, 34, 11, 34); for y = 24, 32, 3 do R(M, 12, y, 18, 1) end R(NAVY, 11, 31, 20, 3); B(GOLD, 18, 31, 4, 3)
    arm(-1) P(W, 11, 24, 5, 27, 6, 32, 11, 31); B(SKIN, 3, 30, 4, 4); arm(1) P(W, 30, 24, 36, 27, 35, 32, 30, 31); B(SKIN, 34, 30, 4, 4)
    head() P(SKIN, 10, 8, 31, 8, 31, 20, 26, 24, 15, 24, 10, 20); F(hex "D89870", 28, 10, 30, 10, 30, 19, 26, 23, 26, 17); if (now.L.eyes or 1) ~= 8 then L(K, 9, 11, 32, 15) B(K, 14, 13, 4, 4) end
    if (now.L.eyes or 1) == 1 then now.eyes[1] = { 15, 13 } else eye(15, 13) end eye(25, 13) mouth(18, 20, 5, "smile")
    if now.L.hat < 3 then tail() P(M, 31, 8, 39, 9, 37, 15, 31, 12); head() P(M, 9, 10, 10, 4, 16, 1, 25, 1, 31, 4, 32, 10); F(Q, 27, 3, 30, 5, 31, 9, 27, 9); R(W, 14, 5, 2, 2); R(W, 21, 4, 2, 2) end
  end)
  add("Fox", "F89038", "jump", { 19, 8, 9 }, { 20, 25 }, function(M, Q)
    tail() P(M, 27, 33, 32, 31, 34, 25, 34, 18, 38, 14, 41, 20, 41, 28, 37, 35, 29, 37); F(W, 35, 18, 38, 15, 40, 20, 40, 23, 37, 22, 35, 23)
    leg(-1) P(DARK, 13, 34, 19, 34, 19, 40, 12, 40); leg(1) P(DARK, 21, 34, 27, 34, 26, 40, 20, 40)
    body() P(M, 14, 24, 27, 24, 29, 31, 28, 37, 13, 37, 12, 31); F(Q, 25, 25, 28, 31, 27, 36, 25, 36); F(W, 15, 25, 22, 25, 22, 33, 16, 33)
    arm(-1) P(M, 14, 26, 9, 29, 8, 33, 11, 34, 15, 31)
    head() P(M, 8, 3, 13, 8, 23, 8, 29, 3, 30, 12, 32, 16, 28, 23, 20, 26, 12, 23, 3, 20, 3, 17, 7, 13); F(Q, 28, 6, 29, 12, 31, 16, 27, 22, 25, 21, 28, 15); F(W, 4, 18, 11, 17, 16, 20, 24, 19, 20, 25, 12, 22, 5, 20); R(K, 2, 16, 3, 2)
    eye(10, 12) eye(20, 12) mouth(9, 20, 5)
  end)
  add("Panda", "F8F8F8", "dance", { 20, 5, 9 }, { 20, 24 }, function(M, Q)
    Q = now.L.coat == 1 and hex "B8C0D8" or Q; local G = hex "383848"
    feet(G, 11, 24, 7); body() P(M, 11, 23, 30, 23, 33, 30, 31, 37, 10, 37, 8, 30); F(Q, 28, 24, 32, 30, 30, 36, 26, 36)
    arm(-1) P(G, 11, 23, 5, 27, 5, 33, 10, 33, 13, 28); arm(1) P(G, 30, 23, 36, 27, 36, 33, 31, 33, 28, 28)
    head() P(G, 7, 9, 5, 5, 8, 2, 13, 3, 14, 8); P(G, 34, 9, 36, 5, 33, 2, 28, 3, 27, 8); P(M, 12, 5, 29, 5, 34, 11, 34, 18, 29, 24, 12, 24, 7, 18, 7, 11); F(Q, 31, 8, 33, 12, 33, 18, 29, 23, 27, 20)
    F(G, 11, 12, 15, 11, 17, 13, 16, 18, 12, 18); F(G, 26, 11, 30, 12, 29, 18, 25, 18, 24, 13); eye(13, 13, W) eye(26, 13, W) R(K, 19, 17, 4, 2); mouth(18, 20, 6, "smile")
  end)
  add("Frog", "68C050", "hops", { 20, 8, 7 }, { 20, 25 }, function(M, Q)
    leg(-1) P(M, 8, 30, 14, 28, 17, 34, 17, 40, 4, 40, 6, 36); leg(1) P(Q, 27, 28, 33, 30, 35, 36, 37, 40, 24, 40, 24, 34)
    body() P(M, 13, 22, 28, 22, 30, 32, 27, 38, 14, 38, 11, 32); F(hex "E8F0A8", 15, 24, 26, 24, 27, 32, 25, 37, 16, 37, 14, 32)
    arm(-1) P(M, 13, 24, 7, 27, 7, 33, 11, 33); arm(1) P(Q, 28, 24, 34, 27, 34, 33, 30, 33)
    head() P(M, 6, 12, 7, 5, 11, 2, 16, 5, 17, 8, 24, 8, 25, 5, 30, 2, 34, 5, 35, 12, 36, 19, 31, 24, 10, 24, 5, 19); F(Q, 33, 8, 34, 12, 35, 19, 31, 23, 27, 22, 32, 16); R(W, 9, 5, 6, 6); R(W, 27, 5, 6, 6)
    eye(11, 7) eye(29, 7) now.eyes[1], now.eyes[2] = { 11, 7 }, { 29, 7 } if T.mood then mouth(16, 18, 9) else now.mouth = { 20.5, 18 } L(K, 11, 17, 14, 19, 27, 19, 30, 17) end
  end)
  add("Hammerhead", "6890C0", "dance", { 20, 8, 7 }, { 20, 24 }, function(M, Q)
    leg(-1) P(Q, 17, 35, 20, 38, 12, 41, 7, 40); leg(1) P(Q, 24, 35, 34, 40, 29, 41, 21, 38)
    body() P(M, 13, 17, 28, 17, 31, 27, 27, 38, 14, 38, 10, 27); F(Q, 27, 18, 30, 27, 26, 37, 25, 30); F(W, 14, 19, 24, 19, 25, 29, 23, 37, 16, 37, 13, 28)
    arm(-1) P(M, 12, 23, 4, 30, 7, 33, 12, 30); arm(1) P(Q, 29, 23, 37, 30, 34, 33, 29, 30)
    head() P(Q, 17, 9, 24, 9, 24, 1); P(M, 2, 8, 12, 9, 29, 9, 39, 8, 41, 13, 39, 18, 29, 19, 12, 19, 2, 18, 0, 13); F(Q, 34, 9, 38, 9, 40, 13, 38, 17, 30, 18, 33, 14); eye(4, 11) eye(36, 11)
    P(K, 14, 17, 27, 17, 25, 22, 16, 22); for x = 15, 25, 3 do R(W, x, 17, 2, 2) end now.mouth = { 20.5, 22 } if T.mood == "happy" then R(RED, 17, 20, 7, 1) end
  end)
  add("Octopus", "D060A0", "spin", { 20, 3, 9 }, { 20, 27 }, function(M, Q)
    for i = 0, 3 do local w = (floor(T.f / 3) + i) % 2; at(T.bx + (i < 2 and T.ls or T.rs), T.by * 0 - (i % 3 == 0 and max(0, -T.ly - 4) or 0)); local x = ({ 7, 14, 21, 28 })[i + 1]; local o = ({ -5, -2, 2, 5 })[i + 1]; P(i % 2 == 0 and Q or M, x, 25, x + 6, 25, x + 6 + o, 34, x + 7 + o + w, 40, x + 1 + o - w, 40, x + o, 34); D(W, x + 3 + o, 35, x + 3 + o, 38) end
    head() P(M, 12, 5, 17, 2, 24, 2, 30, 5, 34, 12, 33, 23, 28, 28, 13, 28, 8, 23, 7, 12); F(Q, 30, 7, 33, 12, 32, 22, 28, 27, 26, 23, 30, 15); R(Q, 13, 6, 2, 2); R(Q, 18, 4, 2, 1); eye(14, 15) eye(25, 15) mouth(18, 21, 5, "smile")
  end)
  add("Yeti", "D8F0F8", "stomp", { 20, 4, 9 }, { 20, 26 }, function(M, Q)
    local S2 = hex "60A0C8"; leg(-1) P(S2, 12, 33, 18, 33, 18, 40, 9, 40, 9, 37); leg(1) P(S2, 23, 33, 29, 33, 32, 37, 32, 40, 23, 40)
    body() P(M, 9, 20, 32, 20, 36, 28, 34, 36, 30, 34, 27, 37, 23, 34, 20, 37, 17, 34, 13, 37, 11, 34, 7, 36, 5, 28); F(Q, 31, 21, 35, 28, 33, 34, 30, 33, 27, 35, 28, 28)
    arm(-1) P(M, 9, 21, 2, 26, 2, 32, 9, 32, 12, 26); B(S2, 2, 31, 6, 4); arm(1) P(Q, 32, 21, 39, 26, 39, 32, 32, 32, 29, 26); B(S2, 34, 31, 6, 4)
    head() P(CREAM, 11, 6, 6, -3, 15, 3); P(CREAM, 30, 6, 35, -3, 26, 3); P(M, 12, 4, 29, 4, 34, 10, 36, 16, 33, 18, 34, 23, 29, 23, 26, 26, 15, 26, 12, 23, 7, 23, 8, 18, 5, 16, 7, 10); P(S2, 12, 11, 15, 9, 18, 11, 20, 9, 23, 11, 26, 9, 29, 11, 29, 19, 26, 22, 15, 22, 12, 19)
    eye(14, 13) eye(25, 13) mouth(17, 18, 7, "line") if not T.mood then R(W, 18, 19, 1, 2); R(W, 22, 19, 1, 2) end
  end)
  add("Moose", "986848", "jump", { 20, 7, 7 }, { 20, 25 }, function(M, Q)
    head() local H = hex "E8C890"; P(H, 13, 8, 7, 5, 4, 7, 0, 3, 1, -3, 4, 0, 5, -5, 8, -1, 11, -4, 11, 3, 15, 6); P(H, 28, 8, 34, 5, 37, 7, 41, 3, 40, -3, 37, 0, 36, -5, 33, -1, 30, -4, 30, 3, 26, 6)
    feet(K, 12, 23); body() P(M, 11, 23, 30, 23, 33, 30, 31, 36, 10, 36, 8, 30); F(Q, 28, 24, 32, 30, 30, 35, 26, 35); arm(-1) P(M, 11, 24, 5, 28, 6, 33, 11, 32); arm(1) P(Q, 30, 24, 36, 28, 35, 33, 30, 32)
    head() P(Q, 11, 10, 4, 10, 4, 14, 11, 15); P(Q, 30, 10, 37, 10, 37, 14, 30, 15); P(M, 13, 6, 28, 6, 30, 12, 29, 19, 12, 19, 11, 12); F(Q, 27, 7, 29, 12, 28, 18, 25, 18); P(hex "D0A078", 11, 16, 30, 16, 32, 21, 29, 26, 12, 26, 9, 21); R(K, 14, 19, 2, 2); R(K, 25, 19, 2, 2); eye(15, 10) eye(24, 10) mouth(17, 23, 7, "line")
  end)
  add("Highland cow", "E88840", "stomp", { 20, 5, 8 }, { 20, 26 }, function(M, Q)
    head() P(CREAM, 28, 10, 34, 10, 37, 2, 41, 5, 40, 13, 29, 15); P(CREAM, 14, 10, 8, 10, 5, 2, 1, 5, 2, 13, 13, 15)
    leg(-1) P(K, 13, 34, 19, 34, 19, 40, 12, 40); leg(1) P(K, 23, 34, 29, 34, 30, 40, 23, 40); body() P(M, 10, 23, 32, 23, 35, 30, 34, 37, 30, 35, 26, 38, 21, 35, 16, 38, 12, 35, 8, 37, 7, 30); F(Q, 29, 24, 34, 30, 33, 35, 30, 34, 27, 36, 28, 30)
    arm(-1) P(M, 10, 24, 4, 28, 5, 33, 10, 33); arm(1) P(Q, 32, 24, 38, 28, 37, 33, 32, 33)
    head() P(M, 11, 6, 31, 6, 33, 16, 30, 26, 12, 26, 9, 16); F(Q, 29, 8, 32, 16, 29, 20, 28, 14); P(hex "F8B8A0", 12, 18, 30, 18, 30, 26, 27, 29, 15, 29, 12, 26); R(K, 17, 20, 2, 2); R(K, 24, 20, 2, 2); eye(14, 13) eye(26, 13) mouth(18, 25, 6, "line")
    P(M, 11, 6, 21, 3, 31, 6, 33, 13, 28, 10, 25, 15, 21, 10, 17, 15, 14, 10, 9, 13)
  end)
  add("Cactus", "50A858", "dance", { 20, 3, 7 }, { 20, 27 }, function(M, Q)
    body() at(0, 0) P(hex "D07848", 11, 31, 30, 31, 28, 40, 13, 40); F(hex "A05030", 26, 32, 29, 32, 27, 39, 25, 39); B(hex "E89058", 9, 29, 23, 3)
    arm(-1) P(M, 13, 21, 7, 21, 7, 12, 2, 12, 2, 26, 13, 26); arm(1) P(Q, 28, 19, 33, 19, 33, 10, 38, 10, 38, 24, 28, 24)
    head() P(M, 14, 3, 27, 3, 30, 7, 30, 30, 11, 30, 11, 7); F(Q, 27, 5, 29, 8, 29, 29, 26, 29); L(Q, 15, 6, 15, 10); L(Q, 15, 24, 15, 28); L(Q, 21, 24, 21, 28); D(W, 13, 8, 28, 9, 13, 21, 28, 22, 18, 5)
    eye(14, 13) eye(25, 13) mouth(18, 19, 5, "smile") if now.L.hat < 3 then P(PINK, 20, -4, 24, -2, 25, 2, 20, 3, 15, 2, 16, -2); R(GOLD, 19, -1, 3, 3) end
  end)
  add("Avocado", "589038", "hops", { 20, 3, 6 }, { 20, 22 }, function(M, Q)
    feet(W, 12, 24, 5); arm(-1) P(DARK, 9, 23, 4, 28, 6, 30, 11, 27); B(W, 2, 28, 4, 4); arm(1) P(DARK, 32, 23, 37, 28, 35, 30, 30, 27); B(W, 35, 28, 4, 4)
    body() P(M, 17, 3, 24, 3, 28, 9, 31, 18, 34, 26, 31, 34, 26, 38, 15, 38, 10, 34, 7, 26, 10, 18, 13, 9); F(Q, 26, 8, 29, 18, 33, 26, 30, 33, 26, 37); F(hex "F0F0A0", 18, 6, 23, 6, 26, 12, 28, 20, 30, 26, 28, 32, 24, 35, 17, 35, 13, 32, 11, 26, 13, 20, 15, 12)
    P(hex "A06030", 17, 24, 24, 24, 27, 27, 27, 31, 24, 34, 17, 34, 14, 31, 14, 27); R(hex "D09060", 16, 26, 3, 2); eye(15, 13) eye(24, 13) mouth(18, 19, 5, "smile")
  end)
  add("Toast", "C88840", "pump", { 20, 5, 11 }, { 20, 29 }, function(M, Q)
    feet(W, 12, 24, 5); arm(-1) P(DARK, 7, 22, 3, 27, 5, 29, 8, 27); B(W, 1, 27, 4, 4); arm(1) P(DARK, 34, 22, 38, 27, 36, 29, 33, 27); B(W, 36, 27, 4, 4)
    body() P(M, 9, 5, 32, 5, 36, 9, 36, 15, 33, 18, 33, 36, 8, 36, 8, 18, 5, 15, 5, 9); F(hex "F8E0A8", 10, 8, 31, 8, 33, 10, 33, 14, 30, 17, 30, 33, 11, 33, 11, 17, 8, 14, 8, 10); F(Q, 34, 9, 35, 10, 35, 15, 32, 18, 32, 35, 31, 35, 31, 17, 34, 14)
    eye(14, 18) eye(25, 18) mouth(18, 24, 5, "smile") if now.L.hat < 3 then P(hex "F8F088", 14, 2, 26, 2, 28, 8, 24, 11, 21, 8, 16, 12, 12, 8) end
  end)
  add("Donut", "F880A8", "spin", { 20, 3, 9 }, { 20, 30 }, function(M, Q)
    feet(W, 12, 24, 5); arm(-1) P(DARK, 5, 22, 1, 27, 3, 29, 6, 27); B(W, -1, 27, 4, 4); arm(1) P(DARK, 36, 22, 40, 27, 38, 29, 35, 27); B(W, 38, 27, 4, 4)
    body() P(hex "E0A050", 13, 4, 28, 4, 36, 12, 37, 25, 29, 36, 12, 36, 4, 25, 5, 12); F(hex "B07030", 34, 12, 36, 25, 29, 35, 15, 35, 27, 31, 33, 24); P(M, 14, 5, 27, 5, 34, 12, 34, 20, 31, 27, 27, 25, 24, 30, 20, 27, 15, 30, 13, 26, 8, 27, 7, 13); F(Q, 31, 11, 33, 13, 33, 20, 31, 25, 28, 24, 30, 18)
    for i, p in ipairs { { 12, 9 }, { 19, 7 }, { 26, 9 }, { 10, 18 }, { 30, 13 }, { 28, 22 }, { 12, 24 } } do R(({ GOLD, SKY, W })[i % 3 + 1], p[1], p[2], i % 2 == 0 and 3 or 1, i % 2 == 0 and 1 or 3) end
    eye(14, 14) eye(25, 14) now.mouth = { 20.5, 22 } R(K, 18, 20, 5, T.mood == "happy" and 5 or 4); R(RED, 19, T.mood == "happy" and 23 or 22, 3, 1)
  end)
  add("Volcano", "887078", "stomp", { 20, 9, 7 }, { 20, 34 }, function(M, Q)
    local q = floor(T.f / 3) % 4; at(0, T.by) for i = 0, 2 do local r = (q + i * 2) % 6; R(i % 2 == 0 and ORANGE or GOLD, 18 + i * 3 - (i - 1) * r, 4 - r * 3, 2, 2) end
    arm(-1) P(Q, 10, 25, 4, 27, 4, 32, 10, 32); arm(1) P(Q, 31, 25, 37, 27, 37, 32, 31, 32)
    body() P(M, 14, 9, 27, 9, 30, 20, 37, 40, 4, 40, 11, 20); F(Q, 26, 10, 29, 20, 36, 39, 28, 39, 25, 22); P(ORANGE, 13, 8, 28, 8, 28, 12, 26, 12, 25, 18, 22, 18, 21, 13, 18, 13, 17, 16, 15, 16, 14, 12); R(GOLD, 15, 8, 11, 2)
    eye(14, 22) eye(25, 22) mouth(18, 29, 5, "smile")
  end)
  add("Dragon", "A880F0", "jump", { 17, 5, 8 }, { 20, 24 }, function(M, Q)
    at(T.bx + T.tx, T.by + T.ty * 2) P(Q, 26, 22, 30, 8, 41, 10, 37, 16, 41, 21, 34, 22, 31, 27); tail() P(M, 24, 33, 33, 33, 37, 28, 41, 30, 38, 37, 28, 39)
    leg(-1) P(M, 12, 33, 19, 33, 18, 40, 11, 40); leg(1) P(Q, 20, 33, 28, 33, 28, 40, 20, 40)
    body() P(M, 13, 20, 26, 20, 30, 28, 29, 37, 12, 37, 12, 28); F(Q, 25, 21, 29, 28, 28, 36, 25, 36); F(GOLD, 14, 23, 21, 23, 22, 35, 14, 35); L(hex "C89038", 14, 27, 21, 27); L(hex "C89038", 14, 31, 22, 31)
    arm(-1) P(M, 13, 24, 7, 26, 6, 30, 10, 31, 14, 29)
    head() P(GOLD, 21, 7, 24, 0, 26, 8); P(GOLD, 12, 6, 12, 0, 16, 6); P(M, 11, 6, 24, 5, 29, 11, 27, 19, 18, 22, 4, 20, 2, 15, 8, 12); F(Q, 25, 7, 28, 11, 26, 18, 22, 19); eye(12, 9) eye(20, 9) D(K, 4, 15); now.mouth = { 9, 18 } if T.mood == "happy" then P(RED, 4, 18, 13, 18, 10, 22, 5, 21) else L(K, 4, 18, 11, 18) end
  end)
  add("Nessie", "40A890", "dance", { 16, 4, 7 }, { 17, 22 }, function(M, Q)
    tail() P(M, 31, 34, 36, 30, 37, 24, 41, 26, 40, 34, 35, 39); at(0, 0) P(M, 12, 32, 17, 27, 28, 27, 34, 33, 34, 40, 10, 40); F(Q, 28, 28, 33, 34, 33, 39, 26, 39, 29, 34); R(Q, 20, 30, 2, 2); R(Q, 24, 33, 2, 2)
    arm(-1) P(Q, 12, 32, 6, 34, 5, 38, 12, 38)
    at((T.bx + T.hx) * 0.5, T.by) P(M, 13, 17, 21, 17, 22, 31, 13, 31); F(hex "C8F0C8", 14, 18, 17, 18, 17, 30, 14, 30); F(Q, 19, 18, 21, 18, 21, 30, 19, 30)
    head() L(K, 13, 1, 13, 5); L(K, 20, 1, 20, 5); B(Q, 12, 0, 2, 2); B(Q, 20, 0, 2, 2); P(M, 9, 5, 22, 4, 27, 9, 26, 16, 20, 20, 5, 19, 3, 14, 7, 11); F(Q, 23, 6, 26, 10, 25, 15, 20, 18, 21, 12); eye(10, 9) eye(18, 9) D(K, 5, 14); mouth(7, 17, 6, "line")
    at(0, 0) R(SKY, 3, 39, 36, 2); local w = floor(T.f / 4) % 2 * 3; for x = 3 + w, 36, 7 do R(W, x, 39, 3, 1) end
  end)
  add("Beaver", "A87048", "hops", { 20, 5, 9 }, { 20, 25 }, function(M, Q)
    tail() P(hex "705040", 27, 32, 36, 26, 41, 30, 40, 36, 30, 38); L(K, 32, 30, 37, 35); L(K, 36, 28, 33, 36)
    feet(Q, 12, 23); body() P(M, 11, 23, 30, 23, 32, 30, 30, 36, 11, 36, 9, 30); F(hex "E8B888", 14, 25, 25, 25, 26, 35, 14, 35); F(Q, 28, 24, 31, 30, 29, 35, 27, 35); arm(-1) P(M, 11, 24, 6, 28, 7, 33, 12, 31); arm(1) P(Q, 30, 24, 35, 28, 34, 33, 29, 31)
    head() B(M, 8, 4, 5, 4); B(Q, 28, 4, 5, 4); P(M, 11, 5, 30, 5, 34, 12, 32, 20, 28, 24, 13, 24, 9, 20, 7, 12); F(Q, 30, 7, 33, 12, 31, 19, 27, 23, 27, 16); P(hex "E8B888", 14, 16, 27, 16, 29, 20, 26, 23, 15, 23, 12, 20); R(K, 18, 15, 5, 3); eye(13, 11) eye(26, 11) B(W, 19, 22, 3, 4); L(K, 20, 22, 20, 25); now.mouth = { 20.5, 21 }
  end)
  add("Goose", "B09878", "pump", { 18, 1, 6 }, { 18, 21 }, function(M, Q)
    leg(-1) P(ORANGE, 14, 35, 17, 35, 18, 40, 10, 40); leg(1) P(ORANGE, 23, 35, 26, 35, 30, 40, 22, 40)
    tail() P(Q, 31, 26, 40, 20, 39, 29, 31, 33); body() P(M, 11, 23, 29, 23, 35, 28, 32, 36, 13, 36, 8, 30); F(W, 10, 28, 18, 30, 22, 35, 14, 35, 9, 30); F(Q, 28, 24, 34, 28, 31, 35, 25, 35, 29, 30)
    arm(1) P(Q, 18, 25, 30, 26, 31, 32, 22, 32)
    local G = hex "383848"; at(T.bx + T.hx * 0.5, T.by) P(G, 14, 11, 22, 11, 23, 26, 13, 26); head() P(G, 12, 3, 16, 1, 22, 1, 25, 5, 24, 13, 11, 13, 10, 7); F(W, 14, 9, 22, 9, 22, 14, 15, 14); eye(13, 5, W) eye(20, 5, W) now.mouth = { 9, 10 }
    if T.mood == "happy" then P(ORANGE, 11, 6, 3, 7, 11, 9); P(ORANGE, 11, 10, 4, 13, 12, 13) else P(ORANGE, 11, 7, 3, 10, 11, 12) end
  end)
  add("Alien", "80D860", "spin", { 20, 4, 9 }, { 20, 26 }, function(M, Q)
    feet(DARK, 14, 22, 5); body() P(STEEL, 14, 25, 27, 25, 28, 35, 13, 35); F(hex "8088A8", 24, 26, 26, 26, 27, 34, 24, 34); B(hex "60F8D0", 19, 28, 3, 3); arm(-1) P(M, 14, 26, 8, 29, 7, 33, 12, 32); arm(1) P(Q, 27, 26, 33, 29, 34, 33, 29, 32)
    head() L(K, 14, 5, 11, -1); L(K, 27, 5, 30, -1); B(hex "60F8D0", 10, -3, 3, 3); B(hex "60F8D0", 29, -3, 3, 3); P(M, 13, 4, 28, 4, 34, 10, 34, 16, 28, 24, 23, 27, 18, 27, 13, 24, 7, 16, 7, 10); F(Q, 31, 8, 33, 11, 33, 16, 27, 23, 22, 26, 27, 18)
    if T.mood == "happy" or T.blink then eye(14, 13) eye(25, 13) else now.eyes = { { 14, 13 }, { 25, 13 } } F(K, 10, 12, 14, 11, 18, 15, 17, 18, 13, 17); F(K, 31, 12, 27, 11, 23, 15, 24, 18, 28, 17); R(W, 13, 13, 2, 1); R(W, 26, 13, 2, 1); if T.mood == "sad" then R(SKY, 30, 20 + floor(T.f / 3) % 4 * 2, 1, 2) end end mouth(18, 21, 5, "line")
  end)
  add("Knight", "B8C0D8", "pump", { 20, 4, 10 }, { 20, 24 }, function(M, Q)
    leg(-1) P(Q, 13, 33, 19, 33, 19, 40, 10, 40); leg(1) P(Q, 23, 33, 29, 33, 31, 40, 23, 40); body() P(M, 11, 22, 30, 22, 31, 35, 11, 35); F(Q, 27, 23, 30, 23, 30, 34, 27, 34); P(RED, 15, 22, 25, 22, 25, 34, 20, 38, 15, 34); R(GOLD, 19, 24, 3, 9); R(GOLD, 17, 27, 7, 3)
    arm(-1) P(M, 11, 23, 5, 25, 5, 32, 11, 31); arm(1) P(M, 30, 23, 36, 25, 36, 32, 30, 31)
    if now.L.hat < 3 then at(T.bx + T.hx + (T.tx > 0 and 1 or 0), T.by + T.hy) P(RED, 18, 5, 16, 0, 26, 0, 34, 5, 34, 11, 28, 7, 24, 7) end
    head() P(M, 9, 8, 14, 4, 27, 4, 32, 8, 32, 20, 27, 23, 14, 23, 9, 20); F(Q, 28, 6, 31, 9, 31, 19, 27, 22); R(K, 9, 11, 23, 5); eye(14, 12, W) eye(25, 12, W) L(K, 18, 18, 18, 21); L(K, 23, 18, 23, 21); now.mouth = { 20.5, 19 }
  end)
  add("Snowman", "F8F8F8", "hops", { 20, 3, 8 }, { 20, 19 }, function(M, Q)
    Q = now.L.coat == 1 and hex "B0C0E8" or Q
    at(0, 0) P(M, 12, 28, 29, 28, 34, 32, 34, 37, 30, 40, 11, 40, 7, 37, 7, 32); F(Q, 30, 30, 33, 33, 33, 37, 30, 39, 24, 39, 29, 35); body() arm(-1) L(K, 12, 23, 4, 18); L(K, 7, 20, 4, 21); arm(1) L(K, 29, 23, 37, 18); L(K, 34, 20, 37, 21)
    body() P(M, 14, 17, 27, 17, 31, 21, 31, 27, 27, 30, 14, 30, 10, 27, 10, 21); F(Q, 28, 19, 30, 22, 30, 27, 27, 29, 24, 29, 27, 25); R(K, 20, 22, 2, 2); R(K, 20, 26, 2, 2)
    head() P(M, 14, 3, 27, 3, 31, 7, 31, 14, 27, 18, 14, 18, 10, 14, 10, 7); F(Q, 28, 5, 30, 8, 30, 14, 27, 17, 24, 17, 27, 12); eye(14, 7) eye(25, 7) mouth(17, 14, 7, "smile") F(ORANGE, 21, 9, 21, 12, 12, 12); L(K, 12, 13, 21, 13)
  end)
  add("Pumpkin", "F09030", "hops", { 20, 9, 8 }, { 20, 34 }, function(M, Q)
    feet(GREEN, 12, 24, 5); arm(-1) P(GREEN, 6, 23, 1, 28, 3, 31, 8, 28); arm(1) P(GREEN, 35, 23, 40, 28, 38, 31, 33, 28)
    body() if now.L.hat < 3 then P(GREEN, 18, 10, 17, 4, 23, 2, 23, 10) end P(M, 11, 9, 30, 9, 36, 15, 37, 26, 31, 36, 10, 36, 4, 26, 5, 15); F(Q, 32, 13, 35, 16, 36, 26, 30, 35, 26, 35, 31, 25); L(Q, 14, 10, 11, 17, 11, 28, 15, 35); L(Q, 24, 10, 24, 13); L(Q, 27, 10, 30, 16)
    eye(13, 17) eye(26, 17) now.mouth = { 20.5, 26 } if T.mood == "sad" then mouth(17, 26, 7) else P(K, 11, 24, 29, 24, 25, 30, 15, 30); R(M, 14, 24, 3, 2); R(M, 23, 24, 3, 2); R(M, 19, 28, 3, 2); if T.mood then R(GOLD, 15, 27, 3, 2); R(GOLD, 23, 27, 3, 2) end end
  end)
  add("Crab", "F06048", "dance", { 20, 18, 9 }, { 20, 33 }, function(M, Q)
    for m = -1, 1, 2 do leg(m) for i = 0, 2 do local w = (floor(T.f / 4) + i) % 2; L(K, 20 + m * (10 + i * 3), 34, 20 + m * (14 + i * 3), 37, 20 + m * (14 + i * 3 + w), 40); L(K, 21 + m * (10 + i * 3), 34, 21 + m * (14 + i * 3), 37, 21 + m * (14 + i * 3 + w), 40) end end
    arm(-1) P(M, 6, 27, 1, 23, 0, 16, 4, 12, 4, 17, 7, 12, 9, 17, 8, 23, 10, 26); arm(1) P(Q, 35, 27, 40, 23, 41, 16, 37, 12, 37, 17, 34, 12, 32, 17, 33, 23, 31, 26)
    body() P(M, 11, 20, 30, 20, 37, 26, 35, 33, 29, 37, 12, 37, 6, 33, 4, 26); F(Q, 31, 22, 36, 26, 34, 32, 29, 36, 25, 35, 32, 29); F(hex "F8C0A0", 11, 32, 28, 32, 27, 36, 13, 36); L(K, 14, 14, 14, 20); L(K, 15, 14, 15, 20); L(K, 26, 14, 26, 20); L(K, 27, 14, 27, 20); head() B(W, 11, 8, 7, 7); B(W, 23, 8, 7, 7); eye(14, 10) eye(25, 10) body() mouth(18, 28, 5, "smile")
  end)
  add("Owl", "B08050", "spin", { 20, 6, 9 }, { 20, 25 }, function(M, Q)
    leg(-1) P(ORANGE, 13, 36, 18, 36, 19, 40, 11, 40); leg(1) P(ORANGE, 23, 36, 28, 36, 30, 40, 22, 40)
    body() P(M, 11, 18, 30, 18, 33, 28, 29, 38, 12, 38, 8, 28); F(CREAM, 14, 25, 27, 25, 28, 31, 25, 37, 16, 37, 13, 31); for i = 0, 2 do D(M, 16 + i * 5, 28, 18 + i * 4, 32) end arm(-1) P(Q, 10, 21, 5, 28, 8, 35, 13, 29); arm(1) P(Q, 31, 21, 36, 28, 33, 35, 28, 29)
    head() P(M, 7, 1, 14, 6, 27, 6, 34, 1, 34, 17, 29, 24, 12, 24, 7, 17); F(Q, 32, 5, 33, 17, 29, 23, 26, 22, 30, 16); P(CREAM, 9, 10, 17, 10, 19, 14, 17, 19, 11, 19, 9, 16); P(CREAM, 32, 10, 24, 10, 22, 14, 24, 19, 30, 19, 32, 16); eye(13, 13) eye(26, 13) P(ORANGE, 18, 17, 23, 17, 20, 22); now.mouth = { 20.5, 22 }
  end)
  add("Unicorn", "F8F0F8", "jump", { 19, 7, 7 }, { 20, 25 }, function(M, Q)
    Q = now.L.coat == 1 and hex "D0B8E8" or Q; local V = hex "B080F0"
    tail() P(PINK, 28, 32, 34, 27, 40, 29, 41, 37, 36, 40, 34, 34); feet(V, 13, 23, 5); body() P(M, 12, 23, 28, 23, 31, 30, 29, 36, 12, 36, 10, 30); F(Q, 27, 24, 30, 30, 28, 35, 25, 35); arm(-1) P(M, 12, 24, 6, 27, 5, 32, 11, 32); R(V, 6, 30, 5, 2)
    head() P(PINK, 24, 4, 32, 6, 36, 14, 33, 25, 28, 24); P(SKY, 27, 14, 35, 15, 34, 25, 28, 24); P(M, 22, 7, 27, 0, 28, 9); if now.L.hat < 3 then P(GOLD, 14, 7, 12, -6, 19, 6) end P(M, 13, 6, 25, 6, 29, 12, 28, 20, 21, 24, 7, 24, 3, 20, 5, 16, 10, 13); F(Q, 26, 8, 28, 12, 27, 19, 21, 23, 20, 20, 25, 15); F(hex "F8C0D8", 5, 17, 10, 16, 12, 23, 7, 23, 4, 20); D(K, 6, 18); P(PINK, 14, 5, 22, 4, 25, 8, 19, 9, 16, 12, 13, 9); eye(13, 13) eye(22, 13) mouth(7, 21, 5)
  end)
  add("Raccoon", "98A8B8", "pump", { 20, 6, 9 }, { 20, 25 }, function(M, Q)
    local G = hex "383848"; tail() P(M, 27, 33, 32, 30, 34, 20, 39, 16, 42, 22, 40, 33, 35, 38, 29, 38); F(G, 34, 22, 41, 24, 41, 27, 34, 25); F(G, 32, 30, 39, 33, 37, 36, 31, 33); D(K, 33, 22, 42, 25, 33, 25)
    feet(G, 12, 23); body() P(M, 12, 23, 29, 23, 31, 30, 29, 36, 12, 36, 10, 30); F(W, 15, 25, 24, 25, 25, 34, 15, 34); F(Q, 27, 24, 30, 30, 28, 35, 26, 35); arm(-1) P(M, 12, 24, 6, 28, 7, 33, 12, 31); arm(1) P(Q, 29, 24, 35, 28, 34, 33, 28, 31)
    head() P(M, 8, 0, 14, 5, 27, 5, 33, 0, 34, 12, 36, 17, 28, 24, 13, 24, 5, 17, 7, 12); F(Q, 32, 3, 33, 12, 35, 17, 28, 23, 26, 20, 31, 14); F(W, 8, 17, 14, 18, 20, 16, 26, 18, 33, 17, 27, 22, 14, 22); F(G, 8, 13, 17, 11, 18, 16, 13, 18, 8, 17); F(G, 33, 13, 24, 11, 23, 16, 28, 18, 33, 17); eye(13, 13, W) eye(26, 13, W) R(K, 18, 17, 5, 3); mouth(18, 21, 5, "line")
  end)
  add("Bee", "F8D048", "hops", { 20, 6, 9 }, { 20, 26 }, function(M, Q)
    local w = T.f % 2 == 0 and 0 or 3; at(T.bx, T.by + w) P(hex "D8F0F8", 9, 20, 1, 9, 6, 5, 13, 14); P(hex "D8F0F8", 32, 20, 40, 9, 35, 5, 28, 14); at(0, 0) feet(K, 14, 23, 4)
    arm(-1) P(K, 9, 24, 4, 28, 6, 30, 10, 28); arm(1) P(K, 32, 24, 37, 28, 35, 30, 31, 28)
    body() L(K, 15, 6, 12, 0); L(K, 26, 6, 29, 0); B(GOLD, 11, -2, 2, 2); B(GOLD, 29, -2, 2, 2); P(M, 12, 6, 29, 6, 34, 13, 34, 27, 28, 36, 13, 36, 7, 27, 7, 13); F(Q, 31, 9, 33, 14, 33, 27, 28, 35, 25, 34, 30, 26); for _, y in ipairs { 23, 30 } do over(M, K, 7, y, 28, 3); over(Q, K, 7, y, 28, 3) end
    eye(14, 12) eye(25, 12) mouth(18, 18, 5, "smile")
  end)

  ------------------------------------------------------------- hats and extras
  local HATS = {}
  HATS[2] = function(x, y, w, col, e)                      -- shades, with a glint that slides across
    if not e[2] then return end
    local a, b = e[1], e[2]; R(K, a[1] - 3, a[2], b[1] - a[1] + 8, 1); for i, q in ipairs { a, b } do R(K, q[1] - 2, q[2], 6, 4) end
    local s = floor(T.f / 2) % 14; for _, q in ipairs { a, b } do if s < 5 then D(W, q[1] - 2 + s, q[2] + 2, q[1] - 1 + s, q[2] + 1) end end
  end
  HATS[3] = function(x, y, w, col) P(col, x - w, y + 3, x - w + 2, y - 4, x + w - 2, y - 4, x + w, y + 3); F(tone(col, 0.72), x + w - 4, y - 3, x + w - 2, y - 3, x + w - 1, y + 1, x + w - 4, y + 1); B(W, x - w, y + 1, w * 2 + 1, 3); B(W, x - 1, y - 8, 4, 4) end
  HATS[4] = function(x, y, w, col, e) local a, b = e[1] or { x - 6, y + 6 }, e[2] or { x + 5, y + 6 }; P(col, x - w - 2, a[2], x - w, y - 2, x - w + 3, y - 4, x + w - 3, y - 4, x + w, y - 2, x + w + 2, b[2], x + w, b[2], x + w - 2, y - 1, x - w + 2, y - 1, x - w, a[2]); B(DARK, x - w - 4, a[2] - 1, 4, 6); B(DARK, x + w + 1, b[2] - 1, 4, 6) end
  HATS[5] = function(x, y, w, col) P(col, x - 6, y + 1, x, y - 13, x + 6, y + 1); R(W, x - 1, y - 6, 2, 2); R(W, x + 1, y - 2, 2, 2); R(W, x - 3, y - 2, 2, 2); B(GOLD, x - 1, y - 15, 3, 3) end
  HATS[6] = function(x, y, w, col) P(NAVY, x - w, y + 2, x - w - 1, y - 3, x - w + 4, y - 6, x + w - 2, y - 5, x + w + 1, y - 1, x + w, y + 2); R(col, x - w + 1, y, w * 2 - 1, 2); for i = x - w + 2, x + w - 3, 4 do R(W, i, y, 2, 1) end B(RED, x - 1, y - 9, 4, 3); P(W, x - w + 2, y - 2, x - w - 2, y - 9, x - w + 5, y - 3) end
  HATS[7] = function(x, y, w, col) P(GOLD, x - 8, y + 2, x - 9, y - 6, x - 4, y - 2, x, y - 9, x + 4, y - 2, x + 9, y - 6, x + 8, y + 2); R(hex "C89038", x - 7, y + 1, 15, 1); R(RED, x - 1, y - 2, 2, 2); R(SKY, x - 6, y - 1, 2, 2); R(SKY, x + 5, y - 1, 2, 2); if T.f % 18 < 3 then D(W, x, y - 12, x - 1, y - 11, x + 1, y - 11, x, y - 11, x, y - 10) end end
  HATS[8] = function(x, y, w, col) B(hex "383848", x - 6, y - 12, 13, 12); R(hex "606880", x - 5, y - 11, 2, 7); R(col, x - 6, y - 3, 13, 2); B(hex "383848", x - 10, y, 21, 1) end
  HATS[9] = function(x, y, w, col) local c = hex "B07840"; P(c, x - 7, y, x - 6, y - 8, x, y - 5, x + 6, y - 8, x + 7, y); R(col, x - 6, y - 3, 13, 2); P(c, x - 15, y - 3, x - 9, y - 1, x + 9, y - 1, x + 15, y - 3, x + 10, y + 3, x - 10, y + 3) end
  HATS[10] = function(x, y, w, col) P(W, x - 7, y + 2, x - 7, y - 4, x - 10, y - 8, x - 7, y - 13, x + 7, y - 13, x + 10, y - 8, x + 7, y - 4, x + 7, y + 2); R(hex "B0B8D0", x - 6, y - 3, 13, 1); L(hex "B0B8D0", x - 2, y - 10, x - 2, y - 5); L(hex "B0B8D0", x + 3, y - 10, x + 3, y - 5) end
  HATS[11] = function(x, y, w, col) P(col, x - w - 1, y + 4, x - w, y - 2, x - w + 4, y - 6, x + w - 4, y - 6, x + w, y - 2, x + w + 1, y + 4); for i = -1, 1 do R(K, x + i * 6 - 1, y - 4, 2, 6) end R(W, x - w, y + 3, w * 2 + 1, 1) end
  HATS[12] = function(x, y, w, col) local b = y - 7 - (T.f % 12 < 6 and 0 or 1); b = b - 2; R(K, x - 6, b - 2, 13, 6); R(K, x - 8, b - 1, 17, 4); R(GOLD, x - 5, b - 1, 11, 1); R(GOLD, x - 7, b, 3, 2); R(GOLD, x + 5, b, 3, 2); R(GOLD, x - 5, b + 2, 11, 1) end
  HATS[13] = function(x, y, w, col) local cs = { PINK, GOLD, W, hex "B090F0", ORANGE }; for i = -2, 2 do local fx, fy = x + near(i * w * 0.45), y + math.abs(i); B(cs[i + 3], fx - 1, fy - 2, 3, 3); D(hex "F0C020", fx, fy - 1) end end
  HATS[14] = function(x, y, w, col) P(hex "383848", x - 14, y + 2, x - 7, y - 8, x, y - 10, x + 7, y - 8, x + 14, y + 2, x + 6, y, x - 6, y); R(W, x - 2, y - 7, 5, 3); D(K, x - 1, y - 6, x + 1, y - 6); R(W, x - 1, y - 4, 3, 1); L(GOLD, x - 12, y + 1, x - 6, y - 1, x + 6, y - 1, x + 12, y + 1) end
  HATS[15] = function(x, y, w, col) P(RED, x - w, y + 3, x - w + 1, y - 2, x - w + 4, y - 5, x + w - 4, y - 5, x + w - 1, y - 2, x + w, y + 3); F(GOLD, x - 5, y - 4, x - 1, y - 4, x - 2, y + 2, x - 6, y + 2); F(SKY, x + 1, y - 4, x + 4, y - 4, x + 6, y + 2, x + 1, y + 2); R(K, x, y - 8, 1, 3); local q = ({ 8, 5, 2, 5 })[T.f % 4 + 1]; B(col, x - q, y - 9, q * 2 + 1, 1) end
  local function eyewear(k, e)
    if #e < 2 then return end
    local a, b = e[1], e[2]
    if k == 6 then for _, q in ipairs { a, b } do local x, y = q[1], q[2]; L(GOLD, x - 1, y - 2, x + 2, y - 2, x + 3, y - 1, x + 3, y + 3, x + 2, y + 4, x - 1, y + 4, x - 2, y + 3, x - 2, y - 1, x - 1, y - 2) end L(GOLD, a[1] + 4, a[2] + 1, b[1] - 3, b[2] + 1)
    elseif k == 7 then local x, y = b[1], b[2]; L(GOLD, x - 1, y - 2, x + 2, y - 2, x + 3, y - 1, x + 3, y + 3, x + 2, y + 4, x - 1, y + 4, x - 2, y + 3, x - 2, y - 1, x - 1, y - 2); D(GOLD, x + 4, y + 5, x + 4, y + 7, x + 4, y + 9)
    elseif k == 8 then R(K, a[1] - 1, a[2] - 1, 4, 5); L(K, a[1] - 5, a[2] - 3, b[1] + 5, b[2]) end
  end
  local function beard(k, m, c)
    if not m then return end
    local x, y = floor(m[1]), m[2]
    c = k == 6 and hex "F0F0F8" or c or hex "704828"
    if k == 2 then P(c, x - 5, y - 1, x - 2, y - 3, x + 2, y - 3, x + 5, y - 1, x, y - 1)
    elseif k == 3 then P(c, x - 8, y - 5, x - 4, y - 2, x + 4, y - 2, x + 8, y - 5, x + 5, y, x, y - 1, x - 5, y)
    elseif k == 4 then P(c, x - 2, y + 2, x + 2, y + 2, x, y + 6)
    else local d = k == 6 and 13 or 8; P(c, x - 8, y - 4, x - 4, y - 2, x + 4, y - 2, x + 8, y - 4, x + 7, y + 3, x, y + d, x - 7, y + 3); if T.mood == "happy" then R(K, x - 2, y, 5, 2); R(RED, x - 1, y + 1, 3, 1) else R(K, x - 2, y, 5, 1) end end
  end
  -- Capes, wings and backpacks go behind.
  local function behind(k, col)
    local d = tone(col, 0.7)
    if k == 5 then body() local s = T.tx; P(col, 12, 22, 29, 22, 36 + s, 38, 28 + s, 36, 20 + s, 39, 12 + s, 36, 4 + s, 38); F(d, 27, 23, 29, 24, 35 + s, 37, 29 + s, 35)
    elseif k == 6 then at(T.bx, T.by + (floor(T.f / (T.mood == "happy" and 1 or 3)) % 2) * 2) P(W, 11, 25, 5, 14, -4, 12, -7, 19, -3, 20, -4, 25, 1, 25, 1, 30, 10, 31); P(W, 30, 25, 36, 14, 45, 12, 48, 19, 44, 20, 45, 25, 40, 25, 40, 30, 31, 31)
    elseif k == 10 then body() P(col, 6, 21, 35, 21, 37, 35, 4, 35); F(d, 31, 22, 34, 22, 36, 34, 32, 34) end
  end
  local function extra(k, n, col)
    if k < 2 then return end
    local x, y = n[1], n[2]
    local d = tone(col, 0.7)
    body()
    if k == 2 then B(col, x - 7, y - 1, 15, 3); R(d, x + 4, y, 4, 2); at(T.bx + (T.tx > 0 and 1 or 0), T.by) P(col, x + 2, y + 1, x + 7, y + 1, x + 8, y + 9, x + 3, y + 9)
    elseif k == 3 then P(col, x - 6, y - 2, x, y, x + 6, y - 2, x + 6, y + 4, x, y + 1, x - 6, y + 4); B(d, x - 1, y, 2, 2)
    elseif k == 4 then L(col, x - 5, y - 2, x, y + 4); L(col, x - 4, y - 2, x + 1, y + 4); L(col, x + 5, y - 2, x + 1, y + 4); L(col, x + 6, y - 2, x + 2, y + 4); B(GOLD, x - 2, y + 4, 5, 5); D(hex "C89038", x, y + 5, x, y + 6, x, y + 7)
    elseif k == 5 then R(K, x - 7, y - 2, 15, 3); R(col, x - 7, y - 1, 15, 1); B(GOLD, x - 1, y - 1, 3, 2)
    elseif k == 7 then P(col, x - 2, y - 1, x + 3, y - 1, x + 2, y + 2, x + 4, y + 9, x, y + 12, x - 3, y + 9, x - 1, y + 2)
    elseif k == 8 then for i = -2, 2 do local q = 3 - i * i; B(({ PINK, GOLD, W, ORANGE, SKY })[i + 3], x + i * 4 - 1, y + q, 3, 3); D(hex "F0C020", x + i * 4, y + q + 1) end
    elseif k == 9 then P(col, x - 8, y - 2, x + 8, y - 2, x, y + 7); D(W, x - 3, y, x, y, x + 3, y, x, y + 3)
    elseif k == 10 then R(d, x - 7, y - 1, 2, 9); R(d, x + 6, y - 1, 2, 9) end
  end

  local PERSON = require("person")(A, { S = S, T = T, tone = tone, tail = tail, leg = leg, body = body, arm = arm, head = head, eye = eye, mouth = mouth, feet = feet, now = function() return now end })
  A.person = PERSON
  C[#C + 1] = { name = "Person", c = hex "4078D8", yay = "jump", top = { 20, 5, 11 }, neck = { 20, 25 }, draw = PERSON.draw }      -- always the last one
  local FINISH = { false, hex "98E0F8", hex "5058B8", hex "E85038", hex "38B880", hex "A860E0", hex "F0B838", hex "F880A8", hex "90E8C0", hex "C87840", hex "C8D0E0", hex "485068" }
  FINISH[13] = hex "FFFFFF"
  local RAINBOW = {}; for i = 0, 5 do local h = i / 6 * 2 * pi; RAINBOW[i] = { 0.62 + 0.36 * sin(h), 0.62 + 0.36 * sin(h + 2.1), 0.62 + 0.36 * sin(h + 4.2), 1 } end
  local names = {}; for i, c in ipairs(C) do names[i] = c.name end
  SIG = require("signature")(A, { S = S, T = T })
  for i, q in ipairs(SIG) do LOOPS["sig" .. i] = q.n end
  local LEFT = { Fox = true, Dragon = true, Nessie = true, Goose = true, Unicorn = true }      -- these face the other way

  local function paint(L, col, act, f)
    local c = C[L.a] or C[1]
    local sig = act:sub(1, 3) == "sig" and SIG[L.a]
    T.hat = L.hat or 1
    pose(act, f, sig); S.clear()
    if (act == "walk" or act == "run" or act == "fall") and LEFT[c.name] then T.turned = not T.turned end
    local M = L.coat == 13 and RAINBOW[floor(f / LOOPS[act] * 6)] or FINISH[L.coat] or c.c
    local Q = { M[1] * 0.70, M[2] * 0.62, M[3] * 0.74, 1 }
    now = { L = L, eyes = {}, col = col, person = PERSON }
    behind(L.scarf or 1, col)
    c.draw(M, Q, L)
    extra(L.scarf or 1, c.neck, col)
    head()
    if L.a == 21 or L.a == 22 or L.a == 23 or L.a == 24 or L.a == 32 or L.a == 36 then body() end
    if (L.beard or 1) > 1 then beard(L.beard, now.mouth, now.hair) end
    eyewear(L.eyes or 1, now.eyes)
    if (L.hat or 1) > 1 then HATS[L.hat](c.top[1], c.top[2], c.top[3], col, now.eyes) end
    if sig or T.quarter ~= 0 then
      S.at(); S.move(T); S.at()
      if sig and sig.back then S.under(function() sig.back(f, M, Q); S.at() end) end
      if sig and sig.front then sig.front(f, M, Q); S.at() end
      if act == "down" then for i = 0, 2 do local a = f / 12 * 2 * pi + i * 2.1; local x, y = near(2 + 9 * math.cos(a)), near(15 + 3 * sin(a)); R(GOLD, x - 1, y, 3, 1); R(GOLD, x, y - 1, 1, 3) end end
      return S.finish()
    end
    return S.finish(T.up, T.turned)
  end

  ------------------------------------------------------------- the frames
  -- Finished frames are kept as pictures, so each is only worked out once. The ones that haven't
  -- been drawn for longest are let go.
  local FIELDS = { "a", "coat", "hat", "scarf", "eyes", "beard" }
  local frames, lastFor, total, clock, made, stamp = {}, {}, 0, 0, 0, -1
  local starved, hungry = false, false                     -- somebody has no picture at all yet, so they come first
  local function look(L, col)
    local h = floor(col[1] * 255) * 65536 + floor(col[2] * 255) * 256 + floor(col[3] * 255)
    for _, k in ipairs(FIELDS) do h = (h * 41 + (L[k] or 1)) % 9007199254740 end
    if L.a == A.PERSON then for _, k in ipairs(PERSON.FIELDS) do h = (h * 41 + (L[k] or 1)) % 9007199254740 end end
    return h
  end
  local function frame(L, col, act, t)
    local n = LOOPS[act]
    local f = floor((t or 0) * 12) % n
    local id = look(L, col)
    local key = id .. act .. f
    local e = frames[key]
    clock = clock + 1
    if not e then
      if A.shown ~= stamp then stamp, made, hungry, starved = A.shown, A.spentAt == A.shown and A.spent or 0, starved, false end
      local stand = lastFor[id .. act] or lastFor[id]
      if stand and (hungry or made > 0.005) then return stand.im end      -- enough for now: the last one will do
      if not stand and made > 0.012 then starved = true; return end
      local from = love.timer.getTime()
      e = { im = paint(L, col, act, f), id = id, act = act }; frames[key] = e; total = total + 1
      made = made + love.timer.getTime() - from
      if total > 900 then                                  -- drop the oldest third
        local l = {}; for k, q in pairs(frames) do l[#l + 1] = { k, q.at or clock } end
        table.sort(l, function(p, q) return p[2] < q[2] end)
        for i = 1, 300 do local q = frames[l[i][1]]; if lastFor[q.id] == q then lastFor[q.id] = nil end if lastFor[q.id .. q.act] == q then lastFor[q.id .. q.act] = nil end q.im:release(); q.im = nil; frames[l[i][1]] = nil end
        total = total - 300
      end
    end
    e.at = clock; lastFor[id .. act] = e; lastFor[id] = e
    return e.im
  end
  -- Draws character L with its feet at the origin, one unit to a pixel of its picture. zoom is
  -- how many screen pixels that is. The picture's blown up by a whole number first, so that its
  -- pixels all stay square whatever the size.
  local big = {}
  local function draw(L, col, mood, t, zoom)
    local act = mood == "sad" and "sad" or mood == "happy" and ((L.move or 1) > 1 and "cheer" or "sig" .. L.a) or LOOPS[mood] and mood or "idle"
    local im = frame(L, col, act, t)
    if not im then return end                              -- it'll be ready in a moment
    local n = max(1, min(8, math.ceil(zoom - 0.05)))
    local X, Y = S.OX + 20.5, S.OY + 41
    if math.abs(zoom - n) < 0.05 then g.setColor(1, 1, 1); g.draw(im, 0, 0, 0, 1, 1, X, Y); return end
    local c = big[n]
    if not c then c = g.newCanvas(S.W * n, S.H * n, { msaa = 0, dpiscale = 1 }); c:setFilter("linear", "linear"); big[n] = c end
    local x, y, w, h = g.getScissor()
    g.push("all"); g.origin(); g.setScissor(); g.setCanvas(c); g.clear(0, 0, 0, 0); g.setBlendMode("replace", "premultiplied"); g.setColor(1, 1, 1); g.draw(im, 0, 0, 0, n, n); g.pop()
    if x then g.setScissor(x, y, w, h) end                 -- it's lost its place on the way back from the canvas
    g.setBlendMode("alpha", "premultiplied"); g.setColor(1, 1, 1); g.draw(c, 0, 0, 0, 1 / n, 1 / n, X * n, Y * n); g.setBlendMode("alpha")
  end
  -- Little things that drift around a character, in the same blocky style. (x, y) is the feet and
  -- s the size of a pixel.
  local HEART, NOTE, SPARK = { 0, 0, 1, 1, 3, 1, 0, 1, 5, 1, 1, 2, 3, 1, 2, 3, 1, 1, 4, 0, 1, 1 }, { 2, 0, 1, 5, 3, 1, 1, 1, 0, 4, 3, 2 }, { 1, 0, 1, 3, 0, 1, 3, 1 }
  local function glyph(p, x, y, s, c, a) A.col(c, a); for i = 1, #p, 4 do A.rect("fill", x + p[i] * s, y + p[i + 1] * s, p[i + 2] * s, p[i + 3] * s) end end
  local function effect(k, x, y, s, t, col)
    for i = 0, 8 do
      local p = (t * (k == 3 and 0.28 or 0.36) + i * 0.37) % 1
      local side = (i * 0.618) % 1 * 2 - 1
      local a = min(1, p * 5, (1 - p) * 4)
      local up, px = y - (44 * p + 2) * s, x + near(side * 20 + sin(t * 2 + i * 2) * 2) * s
      local down = y - (46 - 44 * p) * s
      up, down = y - near((y - up) / s) * s, y - near((y - down) / s) * s
      if k == 2 then if sin(p * pi * 2) > 0 then glyph(SPARK, px, y - near(((i * 0.37) % 1) * 42 + 2) * s, s, hex "FFF0B0", 1) end
      elseif k == 3 then A.col(W, a); A.rect("fill", px, down, s * (1 + i % 2), s * (1 + i % 2))
      elseif k == 4 then A.col(SKY, a); A.rect("fill", px, up - s, s * 2, s); A.rect("fill", px - s, up, s, s * 2); A.rect("fill", px + s * 2, up, s, s * 2); A.rect("fill", px, up + s * 2, s * 2, s); A.col(W, a); A.rect("fill", px, up, s, s)
      elseif k == 5 then glyph({ 0, 0, 2, 1, 3, 0, 2, 1, 0, 1, 5, 1, 1, 2, 3, 1, 2, 3, 1, 1 }, px, up, s, hex "F860A0", a)
      elseif k == 6 then glyph({ 2, 0, 1, 5, 3, 1, 1, 1, 0, 4, 3, 2 }, px, up, s, i % 2 == 0 and A.c.aurora or GOLD, a)
      elseif k == 7 then A.col(i % 2 == 0 and ORANGE or GOLD, a); local q = p < 0.5 and 2 or 1; A.rect("fill", px, up, s * q, s * q)
      else A.col(({ RED, GOLD, A.c.aurora, SKY, PINK })[i % 5 + 1], a); local w = floor(t * 6 + i) % 2 == 0; A.rect("fill", px, down, s * (w and 2 or 1), s * (w and 1 or 2)) end
    end
  end
  local kit = { S = S, T = T, tone = tone, tail = tail, leg = leg, body = body, arm = arm, head = head, eye = eye, mouth = mouth }      -- for the hosts (host.lua)
  A.sprite = { kit = kit, paint = paint, loops = LOOPS, cast = C, S = S }
  return names, draw, effect, FINISH
end
