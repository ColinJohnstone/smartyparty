-- People: a player built from parts. Skin, face, hair, eyes, brows, nose, mouth, cheeks and an
-- outfit, all in the same small pixel art as the rest of the cast. h is what cast.lua shares.
return function(A, h)
  local S, T, tone, tail, leg, body, arm, head, eye = h.S, h.T, h.tone, h.tail, h.leg, h.body, h.arm, h.head, h.eye
  local P, F, L, D, R, B, over, at = S.P, S.F, S.L, S.D, S.R, S.B, S.over, S.at
  local K, W, hex = S.K, S.WHITE, A.hex
  local RED, GOLD, DENIM, DARK, SKY = hex "E84038", hex "F8D058", hex "4868A8", hex "383848", hex "68B8F8"
  local M = {}
  local function list(s) local o = {}; for x in s:gmatch("[^,]+") do o[#o + 1] = x end return o end
  local function colors(s) local o = {}; for x in s:gmatch("%S+") do o[#o + 1] = hex(x) end return o end

  A.skins = list "Porcelain,Fair,Peach,Honey,Tan,Olive,Caramel,Bronze,Brown,Deep,Espresso,Alien green"
  A.faces = list "Round,Oval,Square,Long,Heart,Wide"
  A.hairs = list "Bald,Buzz cut,Short,Side part,Spiky,Quiff,Curly top,Afro,Bowl cut,Bob,Long,Long and wavy,Ponytail,Pigtails,Bun,Plaits,Mohawk,Receding,Locs,Undercut,Space buns,Headscarf"
  A.hairColours = list "Black,Dark brown,Brown,Light brown,Auburn,Ginger,Blonde,Platinum,Grey,White,Blue,Pink,Green,Purple"
  A.eyeColours = list "Dark,Brown,Hazel,Green,Blue,Grey,Violet"
  A.eyeShapes = list "Normal,Big,Small,Close together,Wide apart,High,Low"
  A.brows = list "Thin,None,Thick,Arched,Flat,Cross,Worried,One long one"
  A.noses = list "Button,None,Round,Long,Pointy,Wide,Hooked,Big"
  A.mouths = list "Smile,Small,Wide,Grin,Lips,Flat,Smirk,Tongue out"
  A.cheeks = list "None,Rosy,Freckles,Beauty spot,Dimples,Saltire paint,Maple leaf paint,Stubble"
  A.outfits = list "T-shirt,Hoodie,Suit,Dress,Dungarees,Sports kit,Kilt,Striped jumper,Lab coat,Superhero,Pyjamas,Leather jacket"
  local SKIN = colors "FBE3D3 F6CFB2 F0BB93 E3A873 D39660 BF8F5C B87A4B 9C6238 7F4B2B 633922 47281A 8FCB74"
  local HAIR = colors "20222B 3B2A22 5E3F2A 8A5F3C 7E3323 D4652A EBC163 F4E6C0 8E97A3 EDF1F5 3E7BE0 F06FA6 3DB77A 8A5BD6"
  local EYES = colors "1A2230 5A3620 7A6426 2F7D4A 2F6FC4 66758A 7A4FC0"
  M.hairColor = function(L) return HAIR[L.hcol or 1] or HAIR[1] end
  -- field, list name: what the maker offers, in order.
  M.ROWS = { { "Skin", "skin", "skins" }, { "Face shape", "face", "faces" }, { "Hair", "hair", "hairs" }, { "Hair colour", "hcol", "hairColours" }, { "Eye shape", "eshape", "eyeShapes" },
    { "Eye colour", "ecol", "eyeColours" }, { "Eyebrows", "brow", "brows" }, { "Nose", "nose", "noses" }, { "Mouth", "mouth", "mouths" }, { "Cheeks", "cheek", "cheeks" }, { "Outfit", "outfit", "outfits" } }
  M.FIELDS = {}
  for i, r in ipairs(M.ROWS) do M.FIELDS[i] = r[2] end
  function M.swatch(field, i) return field == "skin" and SKIN[i] or field == "hcol" and HAIR[i] or field == "ecol" and EYES[i] or nil end
  -- Fills in a random person. pick(n) gives 1 to n.
  function M.random(L, pick)
    pick = pick or love.math.random
    for _, r in ipairs(M.ROWS) do L[r[2]] = pick(#A[r[3]]) end
    if L.skin == 12 and pick(3) > 1 then L.skin = pick(11) end
    if L.hcol > 10 and pick(2) == 1 then L.hcol = pick(8) end
    if L.cheek > 4 and pick(3) > 1 then L.cheek = 1 end
    if L.brow == 8 and pick(2) == 1 then L.brow = 1 end
    return L
  end

  ------------------------------------------------------------- the head
  -- Each face: its edges { left, right, top, bottom }, then its shape.
  local HEAD = {
    { { 10, 31, 5, 24 }, { 10, 9, 14, 5, 27, 5, 31, 9, 31, 19, 27, 24, 14, 24, 10, 19 } }, { { 11, 30, 5, 25 }, { 11, 10, 15, 5, 26, 5, 30, 10, 30, 19, 25, 25, 16, 25, 11, 19 } },
    { { 10, 31, 5, 24 }, { 10, 5, 31, 5, 31, 24, 10, 24 } }, { { 12, 29, 3, 26 }, { 12, 7, 15, 3, 26, 3, 29, 7, 29, 22, 25, 26, 16, 26, 12, 22 } },
    { { 9, 32, 5, 25 }, { 9, 7, 13, 5, 28, 5, 32, 7, 31, 16, 23, 25, 18, 25, 10, 16 } }, { { 8, 33, 6, 24 }, { 8, 10, 12, 6, 29, 6, 33, 10, 33, 19, 29, 24, 12, 24, 8, 19 } },
  }
  local unpack = unpack or table.unpack
  -- Hair, by style: what goes behind the head, then what goes over it. l, r, t and b are the
  -- head's edges, m its middle, c the hair's colour and d the same in shade.
  local back, front = {}, {}
  local function cap(c, d, l, r, t, low, fringe) P(c, l - 1, t + low, l - 1, t, l + 3, t - 3, r - 3, t - 3, r + 1, t, r + 1, t + low, r - 1, t + low, r - 2, t + fringe, l + 2, t + fringe, l + 1, t + low); F(d, r - 3, t - 1, r, t + 1, r, t + low - 1, r - 2, t + fringe - 1) end
  local function parted(c, d, l, r, t, low) local m = math.floor((l + r) / 2); P(c, l - 1, t + low, l - 2, t, l + 3, t - 3, r - 3, t - 3, r + 2, t, r + 1, t + low, r - 1, t + 6, m, t + 1, l + 1, t + 6); F(d, r - 3, t - 1, r + 1, t + 1, r, t + low - 1, r - 1, t + 5, r - 5, t + 2) end
  front[2] = function(c, d, l, r, t) local q = tone(c, 1.15); F(q, l + 1, t + 5, l + 1, t + 3, l + 4, t + 1, r - 4, t + 1, r - 1, t + 3, r - 1, t + 5, r - 3, t + 3, l + 3, t + 3) end
  front[3] = function(c, d, l, r, t) cap(c, d, l, r, t, 6, 3); D(c, l + 5, t + 4, l + 9, t + 4, l + 13, t + 4) end
  front[4] = function(c, d, l, r, t) P(c, l - 1, t + 8, l - 2, t, l + 4, t - 4, r - 3, t - 3, r + 1, t, r + 1, t + 7, r - 2, t + 4, l + 9, t + 1, l + 2, t + 6); F(d, r - 3, t - 1, r, t + 1, r, t + 5, r - 2, t + 2) end
  front[5] = function(c, d, l, r, t) P(c, l - 1, t + 6, l - 4, t + 1, l, t, l - 1, t - 6, l + 5, t - 3, l + 9, t - 9, l + 13, t - 3, r - 1, t - 7, r - 1, t - 1, r + 4, t, r + 1, t + 6, r - 2, t + 3, l + 2, t + 3); F(d, r - 3, t - 2, r + 1, t + 1, r, t + 5, r - 3, t + 2) end
  front[6] = function(c, d, l, r, t) P(c, l - 1, t + 5, l - 1, t - 2, l + 3, t - 7, r - 4, t - 8, r + 2, t - 4, r + 1, t + 5, r - 2, t + 2, l + 2, t + 2); F(d, r - 5, t - 6, r, t - 3, r, t + 4, r - 4, t + 1); L(d, l + 3, t - 3, l + 9, t - 5) end
  front[7] = function(c, d, l, r, t) P(c, l - 1, t + 6, l - 3, t + 1, l, t - 3, l + 4, t - 4, l + 7, t - 7, l + 12, t - 6, l + 16, t - 7, r, t - 4, r + 3, t + 1, r + 1, t + 6, r - 2, t + 3, l + 2, t + 3); D(d, l + 2, t - 1, l + 6, t - 3, l + 10, t, l + 14, t - 3, r - 2, t, r, t + 2) end
  back[8] = function(c, d, l, r, t) P(c, l - 6, t + 8, l - 6, t - 2, l - 1, t - 8, r + 1, t - 8, r + 6, t - 2, r + 6, t + 8, r + 2, t + 14, l - 2, t + 14); F(d, r + 2, t - 5, r + 5, t - 1, r + 5, t + 8, r + 1, t + 13) end
  front[8] = function(c, d, l, r, t) P(c, l, t + 6, l, t + 1, l + 4, t - 1, r - 4, t - 1, r, t + 1, r, t + 6, r - 2, t + 3, l + 2, t + 3) end
  front[9] = function(c, d, l, r, t) P(c, l - 2, t + 10, l - 2, t, l + 3, t - 4, r - 3, t - 4, r + 2, t, r + 2, t + 10, r - 1, t + 10, r - 1, t + 6, l + 1, t + 6, l + 1, t + 10); F(d, r - 3, t - 2, r + 1, t + 1, r + 1, t + 9, r, t + 9, r, t + 5, r - 3, t + 5) end
  back[10] = function(c, d, l, r, t, b) P(c, l - 3, t + 1, l + 2, t - 3, r - 2, t - 3, r + 3, t + 1, r + 4, b, l - 4, b); F(d, r, t, r + 2, t + 2, r + 3, b - 1, r, b - 1) end
  front[10] = function(c, d, l, r, t) cap(c, d, l, r, t, 9, 4) end
  back[11] = function(c, d, l, r, t, b) P(c, l - 3, t + 1, l + 2, t - 4, r - 2, t - 4, r + 3, t + 1, r + 4, b + 9, l - 4, b + 9); F(d, r, t, r + 2, t + 2, r + 3, b + 8, r - 1, b + 8) end
  front[11] = function(c, d, l, r, t) parted(c, d, l, r, t, 11) end
  back[12] = function(c, d, l, r, t, b) P(c, l - 3, t + 1, l + 2, t - 4, r - 2, t - 4, r + 3, t + 1, r + 6, t + 8, r + 3, t + 12, r + 7, b, r + 2, b + 7, l - 2, b + 7, l - 7, b, l - 3, t + 12, l - 6, t + 8); F(d, r, t, r + 5, t + 8, r + 2, t + 12, r + 6, b, r + 1, b + 6) end
  front[12] = function(...) front[4](...) end
  back[13] = function(c, d, l, r, t) at(T.bx + T.hx + T.tx, T.by + T.hy) P(c, r - 1, t, r + 5, t - 1, r + 9, t + 8, r + 6, t + 17, r + 4, t + 9, r, t + 6); B(RED, r + 1, t + 1, 2, 3); head() end
  front[13] = function(c, d, l, r, t) cap(c, d, l, r, t, 6, 3) end
  back[14] = function(c, d, l, r, t) for m = -1, 1, 2 do local e = m < 0 and l or r; at(T.bx + T.hx + (T.tx > 0 and m or 0), T.by + T.hy) P(m < 0 and c or d, e, t + 2, e + m * 6, t + 1, e + m * 9, t + 8, e + m * 7, t + 15, e + m * 3, t + 11, e + m, t + 7) end head() end
  front[14] = function(c, d, l, r, t) cap(c, d, l, r, t, 6, 3); B(RED, l - 2, t + 3, 2, 3); B(RED, r + 1, t + 3, 2, 3) end
  back[15] = function(c, d, l, r, t) P(c, 16, t - 2, 15, t - 6, 18, t - 9, 23, t - 9, 26, t - 6, 25, t - 2); F(d, 23, t - 7, 25, t - 6, 24, t - 3, 22, t - 3) end
  front[15] = function(...) front[13](...) end
  back[16] = function(c, d, l, r, t, b) for m = -1, 1, 2 do local e = m < 0 and l - 5 or r + 2; for i = 0, 3 do B(i % 2 == 0 and c or d, e, t + 8 + i * 4, 4, 3) end B(RED, e, t + 24, 4, 1) end end
  front[16] = function(c, d, l, r, t) parted(c, d, l, r, t, 9) end
  front[17] = function(c, d, l, r, t) R(d, l + 1, t + 2, 2, 6); R(d, r - 2, t + 2, 2, 6); P(c, 17, t + 3, 15, t - 4, 17, t - 9, 20, t - 6, 22, t - 11, 24, t - 6, 26, t - 8, 25, t + 3); F(d, 23, t - 4, 24, t - 5, 24, t + 2, 22, t + 2) end
  front[18] = function(c, d, l, r, t) B(c, l - 1, t + 6, 2, 7); B(d, r, t + 6, 2, 7); R(c, 16, t - 1, 9, 1) end
  back[19] = function(c, d, l, r, t, b) for i = 0, 6 do local x = l - 4 + i * (r - l + 6) / 6; P(i % 2 == 0 and c or d, x, t + 2, x + 3, t + 2, x + 3 + (T.tx > 0 and 1 or 0), b + 7 - i % 2 * 2, x + (T.tx > 0 and 1 or 0), b + 7 - i % 2 * 2) end P(c, l - 2, t + 8, l - 2, t, l + 3, t - 4, r - 3, t - 4, r + 2, t, r + 2, t + 8) end
  front[19] = function(c, d, l, r, t) parted(c, d, l, r, t, 8); L(d, l + 5, t - 2, l + 3, t + 2) end
  front[20] = function(c, d, l, r, t) R(d, l + 1, t + 2, 2, 5); P(c, l + 2, t + 3, l + 2, t - 2, l + 8, t - 6, r - 1, t - 4, r + 4, t + 2, r + 3, t + 9, r - 1, t + 5, l + 10, t + 3); F(d, r - 2, t - 2, r + 2, t + 2, r + 2, t + 7, r - 1, t + 3) end
  back[21] = function(c, d, l, r, t) P(c, l - 1, t, l - 2, t - 5, l + 2, t - 8, l + 6, t - 6, l + 6, t - 1); P(d, r + 1, t, r + 2, t - 5, r - 2, t - 8, r - 6, t - 6, r - 6, t - 1) end
  front[21] = function(c, d, l, r, t) cap(c, d, l, r, t, 6, 3) end
  back[22] = function(c, d, l, r, t, b, M, Q) P(M, l - 2, t, r + 2, t, r + 3, b, r - 2, b + 5, l + 2, b + 5, l - 3, b); F(Q, r - 1, t + 6, r + 1, t + 6, r + 2, b, r - 3, b + 4, r - 4, b) end
  front[22] = function(c, d, l, r, t, b, M, Q) P(M, l - 2, t + 14, l - 2, t, l + 3, t - 4, r - 3, t - 4, r + 2, t, r + 2, t + 14, r - 1, t + 9, r - 3, t + 4, l + 3, t + 4, l + 1, t + 9); F(Q, r - 3, t - 2, r + 1, t + 1, r + 1, t + 12, r, t + 8, r - 2, t + 3) end

  ------------------------------------------------------------- the outfit
  local function legs(c, shoe, bare) for m = -1, 1, 2 do local x = m < 0 and 13 or 22; leg(m) P(bare or c, x, 33, x + 6, 33, x + 6, 38, x, 38); if bare and c ~= bare then R(c, x + 1, 33, 5, 2) end P(shoe, x - (m < 0 and 2 or 0), 37, x + 6 + (m > 0 and 2 or 0), 37, x + 6 + (m > 0 and 2 or 0), 40, x - (m < 0 and 2 or 0), 40) end end
  local function torso(c, d) body() P(c, 12, 24, 29, 24, 30, 34, 11, 34); F(d, 26, 25, 28, 25, 29, 33, 26, 33) end
  local function long(c, d, hand) arm(-1) P(c, 12, 25, 6, 27, 5, 31, 10, 32); B(hand, 5, 31, 4, 3); arm(1) P(d, 29, 25, 35, 27, 36, 31, 31, 32); B(hand, 33, 31, 4, 3); body() end
  local function short(c, d, skin) arm(-1) P(skin, 10, 27, 6, 28, 5, 34, 9, 34, 11, 30); P(c, 12, 25, 7, 26, 6, 29, 11, 30); arm(1) P(skin, 31, 27, 35, 28, 36, 34, 32, 34, 30, 30); P(d, 29, 25, 34, 26, 35, 29, 30, 30); body() end
  local wear = {
    function(M, Q, s) legs(DENIM, W); torso(M, Q); short(M, Q, s) end,
    function(M, Q, s) legs(DARK, W); torso(M, Q); B(Q, 16, 29, 9, 4); L(W, 18, 25, 18, 28); L(W, 23, 25, 23, 28); long(M, Q, s) end,
    function(M, Q, s) legs(Q, K); torso(M, Q); P(W, 17, 24, 24, 24, 20, 32); R(RED, 20, 25, 1, 6); R(RED, 20, 28, 2, 2); long(M, Q, s) end,
    function(M, Q, s) legs(s, K, s); body() P(M, 13, 24, 28, 24, 27, 29, 34, 37, 7, 37, 14, 29); F(Q, 25, 25, 27, 25, 26, 29, 32, 36, 27, 36); R(W, 14, 29, 13, 1); short(M, Q, s) end,
    function(M, Q, s) legs(M, K); torso(W, hex "B8C0D8"); for y = 25, 31, 3 do R(RED, 12, y, 17, 1) end P(M, 15, 28, 26, 28, 30, 34, 11, 34); L(M, 15, 24, 15, 28); L(M, 26, 24, 26, 28); D(GOLD, 15, 28, 26, 28); long(W, hex "B8C0D8", s) end,
    function(M, Q, s) legs(W, K, s); torso(M, Q); R(W, 12, 32, 18, 2); R(W, 18, 26, 5, 1); D(W, 22, 27, 21, 28, 21, 29, 20, 30); short(M, Q, s) end,
    function(M, Q, s) legs(W, K); torso(W, hex "B8C0D8"); P(M, 11, 31, 30, 31, 33, 37, 8, 37); over(M, Q, 26, 32, 8, 5); for _, x in ipairs { 12, 18, 25, 30 } do over(M, GOLD, x, 31, 1, 7); over(Q, GOLD, x, 31, 1, 7) end over(M, GOLD, 8, 34, 26, 1); over(Q, GOLD, 8, 34, 26, 1); B(hex "E8E0D0", 19, 32, 3, 4); long(W, hex "B8C0D8", s) end,
    function(M, Q, s) legs(DENIM, K); torso(M, Q); for y = 25, 32, 4 do R(W, 12, y, 17, 2) end long(M, Q, s) end,
    function(M, Q, s) legs(DARK, K); torso(M, Q); P(W, 12, 24, 17, 24, 18, 36, 10, 36); P(W, 24, 24, 29, 24, 31, 36, 23, 36); F(hex "B8C0D8", 28, 25, 28, 25, 30, 35, 28, 35); B(hex "B8C0D8", 25, 28, 2, 2); R(RED, 26, 26, 1, 2); long(W, hex "B8C0D8", s) end,
    function(M, Q, s) local w = T.tx; body() P(RED, 12, 24, 29, 24, 36 + w, 38, 20 + w, 39, 5 + w, 38); legs(M, RED); torso(M, Q); R(GOLD, 11, 32, 19, 2); P(GOLD, 17, 25, 24, 25, 25, 28, 20, 31, 16, 28); D(RED, 20, 26, 21, 26, 19, 27, 20, 27, 21, 27, 22, 27, 20, 28, 21, 28); long(M, Q, RED) end,
    function(M, Q, s) legs(M, tone(M, 1.3)); torso(M, Q); L(W, 20, 26, 20, 26); D(W, 20, 25, 20, 28, 20, 31, 14, 27, 26, 28, 15, 32, 25, 32); long(M, Q, s) end,
    function(M, Q, s) legs(DENIM, K); torso(M, Q); P(DARK, 12, 24, 17, 24, 19, 34, 11, 34); P(DARK, 24, 24, 29, 24, 30, 34, 22, 34); D(hex "B8C0D8", 15, 26, 26, 26, 14, 30, 27, 30); long(DARK, hex "202030", s) end,
  }

  function M.draw(c, q, Lk)
    local now = h.now()
    local skin = SKIN[Lk.skin or 1] or SKIN[1]
    local ds = { skin[1] * 0.76, skin[2] * 0.66, skin[3] * 0.66, 1 }
    local hc = M.hairColor(Lk)
    local hd = { hc[1] * 0.66, hc[2] * 0.6, hc[3] * 0.72, 1 }
    local H = HEAD[Lk.face or 1] or HEAD[1]
    local l, r, t, b = unpack(H[1])
    local style = Lk.hair or 1
    local covered = (Lk.hat or 1) > 2 and not ({ [4] = true, [5] = true, [7] = true, [12] = true, [13] = true })[Lk.hat]
    now.hair = hc
    head() if back[style] and not (covered and (style == 15 or style == 21)) then back[style](hc, hd, l, r, t, b, c, q) end
    wear[Lk.outfit or 1](c, q, skin)
    head()
    if style ~= 22 then B(skin, l - 1, 13, 2, 4); B(ds, r, 13, 2, 4) end
    P(skin, unpack(H[2])); F(ds, r - 2, t + 7, r - 1, t + 7, r - 1, b - 6, r - 4, b - 1, r - 6, b - 1, r - 3, b - 6)
    if Lk.skin == 12 then L(K, l + 5, t, l + 4, t - 5); L(K, r - 5, t, r - 4, t - 5); B(skin, l + 3, t - 7, 2, 2); B(skin, r - 5, t - 7, 2, 2) end
    local k = Lk.cheek or 1
    if k == 2 then R(hex "F88090", l + 2, 18, 3, 2); R(hex "F88090", r - 4, 18, 3, 2) elseif k == 3 then D(ds, l + 2, 18, l + 4, 19, l + 3, 20, r - 2, 18, r - 4, 19, r - 3, 20) elseif k == 4 then D(K, r - 5, 20) elseif k == 5 then D(ds, 16, 20, 25, 20, 15, 21, 26, 21)
    elseif k == 6 then for _, x in ipairs { l + 2, r - 6 } do R(hex "2860C8", x, 17, 5, 4); D(W, x, 17, x + 1, 18, x + 3, 18, x + 4, 17, x, 20, x + 1, 19, x + 3, 19, x + 4, 20, x + 2, 18, x + 2, 19) end
    elseif k == 7 then for _, x in ipairs { l + 2, r - 6 } do D(RED, x + 2, 16, x + 1, 17, x + 2, 17, x + 3, 17, x, 18, x + 1, 18, x + 2, 18, x + 3, 18, x + 4, 18, x + 1, 19, x + 2, 19, x + 3, 19, x + 2, 20) end
    elseif k == 8 then F(ds, l + 2, 18, l + 5, 20, r - 5, 20, r - 2, 18, r - 5, b - 1, l + 5, b - 1) end
    local e = Lk.eshape or 1
    local x1, x2, y = ({ 14, 14, 14, 16, 12, 14, 14 })[e], ({ 25, 25, 25, 23, 27, 25, 25 })[e], ({ 14, 13, 15, 14, 14, 12, 15 })[e]
    local iris = (Lk.ecol or 1) > 1 and EYES[Lk.ecol] or nil
    local size = e == 2 and "big" or e == 3 and "small" or nil
    eye(x1, y, nil, iris, size) eye(x2, y, nil, iris, size)
    -- brows
    local w, bc = Lk.brow or 1, (Lk.hcol or 1) >= 7 and hd or hc
    local by = y - 3 - (T.mood == "happy" and 1 or 0)
    if w == 8 then R(bc, x1 - 1, by, x2 - x1 + 4, 1)
    elseif w ~= 2 and T.mood ~= "sad" then
      for m = -1, 1, 2 do
        local x = m < 0 and x1 - 1 or x2 - 1
        if w == 4 then R(bc, x + 1, by - 1, 2, 1); D(bc, x, by, x + 3, by) elseif w == 6 or w == 7 then local a = (w == 6) == (m < 0); D(bc, x, by - (a and 1 or 0), x + 1, by - (a and 1 or 0), x + 2, by - (a and 0 or 1), x + 3, by - (a and 0 or 1)) else R(bc, x, by - (w == 3 and 1 or 0), 4, w == 3 and 2 or 1) end
      end
    end
    -- nose
    local n = Lk.nose or 1
    if n == 1 then R(ds, 20, 18, 2, 1) elseif n == 3 then B(skin, 20, 17, 2, 2) elseif n == 4 then L(ds, 21, 14, 21, 18); D(ds, 20, 18) elseif n == 5 then F(ds, 21, 15, 23, 18, 20, 18) elseif n == 6 then R(ds, 18, 18, 6, 1); D(ds, 19, 17, 22, 17) elseif n == 7 then L(ds, 21, 14, 19, 17, 21, 18) elseif n == 8 then P(ds, 19, 16, 22, 16, 23, 19, 18, 19) end
    -- mouth
    local my, z = 21, Lk.mouth or 1
    now.mouth = { 20.5, my }
    if T.mood then h.mouth(18, my, 5)
    elseif z == 1 then R(K, 19, my + 1, 3, 1); D(K, 18, my, 22, my) elseif z == 2 then R(K, 19, my, 3, 1) elseif z == 3 then R(K, 17, my + 1, 7, 1); D(K, 16, my, 24, my)
    elseif z == 4 then R(K, 17, my - 1, 8, 4); R(W, 18, my, 6, 2) elseif z == 5 then R(hex "D85070", 18, my - 1, 5, 1); R(hex "902848", 17, my, 7, 1); R(hex "D85070", 18, my + 1, 5, 1)
    elseif z == 6 then R(K, 17, my, 7, 1) elseif z == 7 then R(K, 17, my + 1, 5, 1); D(K, 22, my, 23, my - 1) else R(K, 17, my, 7, 1); R(hex "F86888", 20, my + 1, 3, 2); D(K, 19, my + 1, 23, my + 1, 19, my + 2, 23, my + 2, 20, my + 3, 21, my + 3, 22, my + 3) end
    if style == 22 then front[22](hc, hd, l, r, t, b, c, q)
    elseif covered then if style > 1 then R(hc, l, t + 4, 2, 5); R(hd, r - 1, t + 4, 2, 5) end
    elseif front[style] then front[style](hc, hd, l, r, t, b, c, q) end
  end
  return M
end
