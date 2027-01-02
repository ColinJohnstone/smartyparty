-- Everything you see is drawn from shapes here; there are no image files.
local A = {}
local unpack = unpack or table.unpack
local g = love.graphics
local pi = math.pi

-- Keep corners tight everywhere, and give outlines the same cut corners as the panels.
local rect = g.rectangle
g.rectangle = function(m, x, y, w, h, r, ...)
  if m == "line" and r and r >= 12 then return A.outline(x, y, w, h, 16) end
  return rect(m, x, y, w, h, r and math.min(r, 3), ...)
end

local function hex(h, a)
  return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, a or 1 }
end
A.hex = hex
A.c = {
  ink = hex "050B12", deep = hex "10212E", slate = hex "284557", mist = hex "8FB0BE", snow = hex "F2F8FA", sel = hex "FFB627",
  sun = hex "FFC247", hot = hex "FF5A36", pine = hex "2B1A00", good = hex "2EE59D", bad = hex "FF4557", aurora = hex "19E3B1",
}
A.pc = { hex "FF6A3D", hex "FFCB3D", hex "3CC8FF", hex "D67BFF", hex "6FDB5C", hex "FF6FA8", hex "2FD8B4", hex "C9D3DC" }
A.names = {}

A.scale = 1
local fonts = {}
function A.font(kind, size)
  local k = kind .. size
  if not fonts[k] then fonts[k] = g.newFont("fonts/" .. kind .. ".ttf", size, "normal", A.scale) end
  return fonts[k]
end
function A.rescale(s) if math.abs(s - A.scale) > 0.01 then A.scale = s; fonts = {} end end

function A.col(c, a) g.setColor(c[1], c[2], c[3], (c[4] or 1) * (a or 1)) end

-- Capitals, accented ones too.
local function upper(s) return (s:upper():gsub("\195([\160-\182\184-\190])", function(c) return "\195" .. string.char(c:byte() - 32) end)) end
function A.text(s, x, y, w, kind, size, c, align, a)
  if kind == "display" then s = upper(s) end
  g.setFont(A.font(kind, size)); A.col(c, a); g.printf(s, x, y, w, align or "left")
end

-- Draw text as large as fits in the box, vertically centred.
function A.fit(s, x, y, w, h, kind, size, c, align, min)
  if kind == "display" then s = upper(s) end
  local f, lines
  while true do
    f = A.font(kind, size)
    local widest
    widest, lines = f:getWrap(s, w)
    local ok = #lines * f:getHeight() <= h
    if ok then for word in s:gmatch("%S+") do if f:getWidth(word) > w then ok = false end end end
    if ok or size <= (min or 14) then break end
    size = size - 2
  end
  g.setFont(f); A.col(c)
  g.printf(s, x, y + (h - #lines * f:getHeight()) / 2, w, align or "center")
end

local quad                                -- one reusable gradient mesh for panels and light

-- A four-corner gradient. c1..c4: top-left, top-right, bottom-right, bottom-left, each { r, g, b, a }.
function A.gradient(x1, y1, x2, y2, x3, y3, x4, y4, c1, c2, c3, c4)
  quad:setVertices({ { x1, y1, 0, 0, unpack(c1) }, { x2, y2, 0, 0, unpack(c2) }, { x3, y3, 0, 0, unpack(c3) }, { x4, y4, 0, 0, unpack(c4) } })
  g.setColor(1, 1, 1); g.draw(quad)
end
local function rgba(c, a, k) k = k or 1; return { math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), a or 1 } end

-- The house panel: glassy, lit from above, with two cut corners.
local slab
function A.slab(x, y, w, h, c, a, cut)
  cut = math.min(cut or 16, h / 3, w / 3); a = a or 1
  local t, b = rgba(c, a, 1.22), rgba(c, a, 0.74)
  local function v(px, py) local k = (py - y) / h; return { px, py, 0, 0, t[1] + (b[1] - t[1]) * k, t[2] + (b[2] - t[2]) * k, t[3] + (b[3] - t[3]) * k, a } end
  slab:setVertices({ v(x, y), v(x + w - cut, y), v(x + w, y + cut), v(x + w, y + h), v(x + cut, y + h), v(x, y + h - cut) })
  g.setColor(1, 1, 1); g.draw(slab)
  g.setLineWidth(1.5); g.setColor(1, 1, 1, 0.22 * a); g.line(x + 1, y + h - cut, x + 1, y + 1, x + w - cut, y + 1, x + w - 1, y + cut)
end
function A.outline(x, y, w, h, cut) cut = math.min(cut or 16, h / 3, w / 3); g.polygon("line", x, y, x + w - cut, y, x + w, y + cut, x + w, y + h, x + cut, y + h, x, y + h - cut) end

function A.load()
  quad = g.newMesh(4, "fan", "stream"); slab = g.newMesh(6, "fan", "stream")
end

-- The set: a wall of small lit squares, and the front row of the audience.
function A.wall(t, a)
  local cs = { A.c.sun, A.c.hot, A.c.aurora, A.pc[3], A.pc[4] }
  for r = 0, 6 do for c = 0, 15 do
    local k = (c * 7 + r * 13) % 23
    local on = math.max(0, math.sin(t * 0.55 + k * 1.9 + c * 0.35)) ^ 5
    A.col(A.c.snow, 0.022 * a); g.rectangle("fill", 8 + c * 80, 14 + r * 82, 66, 68, 3)
    if on > 0.05 then A.col(cs[k % 5 + 1], 0.15 * on * a); g.rectangle("fill", 8 + c * 80, 14 + r * 82, 66, 68, 3) end
  end end
end
-- Little squares of light drifting up through the beams.
local function dust(t, a)
  for i = 1, 26 do
    local sp = 9 + (i * 17) % 16
    local y = 700 - (t * sp + i * 97) % 720
    local x = (i * 173) % 1280 + math.sin(t * 0.4 + i) * 26
    local s = 2 + i % 4
    A.col(i % 3 == 0 and A.c.sun or i % 3 == 1 and A.c.aurora or A.c.snow, a * (0.10 + 0.22 * math.abs(math.sin(t * 0.9 + i * 2.1))))
    g.polygon("fill", x, y - s, x + s, y, x, y + s, x - s, y)
  end
end
A.cheer = 0                                               -- how excited the audience is; it settles by itself
function A.front()
  g.setColor(0.010, 0.026, 0.042)
  g.rectangle("fill", 0, 704, 1280, 16)
  local t = love.timer.getTime()
  for i = 0, 26 do
    local x, y = 10 + i * 49 + (i * 37) % 13, 708 - (i * 29) % 11
    y = y + math.sin(t * 1.3 + i * 1.9) * 1.6 - math.abs(math.sin(t * 7 + i * 2.3)) * 11 * A.cheer
    g.circle("fill", x, y - 6, 15); g.ellipse("fill", x, y + 18, 25, 18)
  end
end

-- Soft coloured light across the back of the set.
local BANDS = { { hex "19E3B1", 250, 230, 0.55, 0 }, { hex "3C8DFF", 200, 260, 0.38, 2.1 }, { hex "FF5A7A", 330, 170, 0.26, 4.4 } }
-- All the lights are one mesh, so they stay smooth at any resolution and cost one draw.
local skyMesh, skyV, skyAt
local STEP = 20
local function paintSky(t)
  if not skyMesh then
    skyV = {}
    for i = 1, #BANDS * (1280 / STEP) * 12 do skyV[i] = { 0, 0, 0, 0, 0, 0, 0, 1 } end
    skyMesh = g.newMesh(#skyV, "triangles", "stream")
  end
  local n = 0
  local function v(x, y, c, a) n = n + 1; local q = skyV[n]; q[1], q[2], q[5], q[6], q[7] = x, y, c[1] * a, c[2] * a, c[3] * a end
  for _, b in ipairs(BANDS) do
    local c = b[1]
    local function edge(x) return b[2] + math.sin(x / 210 + t * 0.22 + b[5]) * 62 + math.sin(x / 87 - t * 0.31 + b[5]) * 20 end
    local function glow(x) return (0.55 + 0.45 * math.sin(x / 61 + t * 0.9 + b[5])) * b[4] end
    local y1, a1 = edge(0), glow(0)
    for x = 0, 1280 - STEP, STEP do
      local x2 = x + STEP
      local y2, a2 = edge(x2), glow(x2)
      v(x, y1 - b[3], c, 0); v(x2, y2 - b[3], c, 0); v(x2, y2, c, a2); v(x, y1 - b[3], c, 0); v(x2, y2, c, a2); v(x, y1, c, a1)
      v(x, y1, c, a1); v(x2, y2, c, a2); v(x2, y2 + 46, c, 0); v(x, y1, c, a1); v(x2, y2 + 46, c, 0); v(x, y1 + 46, c, 0)
      y1, a1 = y2, a2
    end
  end
  skyMesh:setVertices(skyV)
end
function A.aurora(t, power)
  local now = love.timer.getTime()
  if not skyAt or now - skyAt > 0.03 then skyAt = now; paintSky(t) end
  g.setBlendMode("add", "premultiplied"); g.setColor(power, power, power)
  g.draw(skyMesh); g.setBlendMode("alpha")
end

function A.scene(t, dim)
  local top, low = { 0.012, 0.03, 0.065, 1 }, { 0.05, 0.15, 0.21, 1 }
  A.gradient(0, 0, 1280, 0, 1280, 720, 0, 720, top, top, low, low)
  A.wall(t, 1)
  A.aurora(t, 0.62 - (dim or 0) * 0.35)
  dust(t, 1 - (dim or 0) * 0.4)
  if dim then A.col(A.c.ink, dim * 0.75); g.rectangle("fill", 0, 0, 1280, 720) end
end

-- The staircase in Step Up. Position of step i (0 to 15), then the drawing.
-- The staircase for Step Up. A.TOP is how many steps there are (8, 12 or 15).
A.TOP = 12
function A.step(i) local k = math.max(0, math.min(A.TOP, i)) / A.TOP; return 622 + k * 612, 640 - k * 462 end
function A.stairs(t)
  local h = 306 / A.TOP - 0.5
  for i = A.TOP, 0, -1 do
    local x, y = A.step(i)
    local c = i == A.TOP and A.c.sun or A.pc[3]
    local glow = 0.5 + 0.5 * math.sin(t * 2.4 - i * 0.6)
    A.gradient(x - h, y, x + h, y, x + h, 720, x - h, 720, { c[1] * 0.34, c[2] * 0.34, c[3] * 0.38, 1 }, { c[1] * 0.26, c[2] * 0.26, c[3] * 0.3, 1 }, { 0.01, 0.03, 0.05, 1 }, { 0.01, 0.03, 0.05, 1 })
    A.col(c, 0.6 + 0.4 * glow); g.rectangle("fill", x - h, y, h * 2, 6)
    A.text(i == A.TOP and "Top" or i == 0 and "" or tostring(i), x - h, y + 12, h * 2, "display", 21, A.c.snow, "center", 0.75)
  end
end

-- Players are characters from cast.lua, standing on a disc of light in their colour.
A.rect = rect
local drawCharacter, drawEffect
A.animals, drawCharacter, drawEffect, A.finish = require("cast")(A)
A.PERSON = #A.animals                                     -- the last one is a person, built from parts (person.lua)
A.worn = { "coat", "hat", "scarf", "eyes", "beard", "fx", "move" }      -- everything a look is made of, besides a
for _, k in ipairs(A.person.FIELDS) do A.worn[#A.worn + 1] = k end
A.coats = { "Natural", "Ice", "Midnight", "Ember", "Jade", "Amethyst", "Gold", "Rose", "Mint", "Copper", "Silver", "Shadow", "Rainbow" }
A.hats = { "None", "Shades", "Bobble hat", "Headphones", "Party hat", "Bonnet", "Crown", "Top hat", "Cowboy hat", "Chef's hat", "Bike helmet", "Halo", "Flower crown", "Pirate hat", "Propeller cap" }
A.scarves = { "None", "Scarf", "Bow tie", "Medal", "Cape", "Wings", "Necktie", "Flower garland", "Bandana", "Backpack" }
A.eyes = { "Normal", "Sleepy", "Wide", "Fierce", "Lashes", "Round glasses", "Monocle", "Eye patch", "Starry" }
A.beards = { "None", "Moustache", "Handlebar", "Goatee", "Full beard", "White beard" }
A.effects = { "None", "Sparkles", "Snow", "Bubbles", "Hearts", "Music notes", "Embers", "Confetti" }
A.moves = { "Signature", "Spin", "Backflip", "Wiggle", "Big jump", "Moonwalk", "Grow" }
A.buzzers = { "Classic", "Bell", "Horn", "Pluck", "Bubble", "Laser" }
A.emotes = { "Classic", "Cheeky", "Piper", "Party", "Cats", "Sporty" }
A.defaults = {}
for i = 1, 8 do A.defaults[i] = { a = i, coat = 1, hat = 1, scarf = 1, eyes = 1, beard = 1, fx = 1, move = 1 } end
A.looks = {}
A.at = {}                                                 -- where each seat's character was last drawn
local since = {}                                          -- when each seat's last change of mood was, so a move starts at its beginning

-- (x, y) is where the feet are; s = 1 is about 60px tall.
-- who is a seat number, or a look table { a, coat, hat, scarf, col }.
local DISC = { { 14, -4, 1 }, { 17, -3, 6 }, { 14, 3, 1 }, { 0, 0, 0 }, { 11, -3, 1 }, { 14, -2, 4 }, { 11, 2, 1 } }      -- the light they stand on: half width, top, height
function A.climber(who, x, y, s, mood, t)
  local L = type(who) == "table" and who or A.looks[who] or A.defaults[who]
  local col = type(who) == "table" and (who.col or A.pc[1]) or A.pc[who]
  t = t or 0
  if type(who) == "number" then                          -- remember where they are, for reactions and sparks
    local p = A.at[who] or {}; A.at[who] = p
    local now = love.timer.getTime()
    p.x, p.y, p.s, p.t = x, y, s, now
    if mood then
      local q = since[who] or {}; since[who] = q
      local e = q[mood]
      if not e then e = { at = now, seen = now }; q[mood] = e elseif now - e.seen > 0.25 then e.at = now end
      e.seen = now; t = now - e.at
    end
  end
  g.push(); g.translate(x, y); g.scale(s * 1.55)           -- one unit is now one pixel of the character
  for i, q in ipairs(DISC) do A.col(col, i < 5 and 0.28 or 0.9); rect("fill", -q[1], q[2], q[1] * 2, q[3]) end
  local mv = L.move or 1
  if mood == "happy" and mv > 1 then
    local c = (t * 0.9) % 1
    if mv == 2 then g.scale(math.cos(t * 7), 1)
    elseif mv == 3 then local k = math.min(1, c * 1.6); g.translate(0, -math.sin(k * math.pi) * 21 - 19); g.rotate(-k * 2 * math.pi); g.translate(0, 19)
    elseif mv == 4 then g.rotate(math.sin(t * 11) * 0.2)
    elseif mv == 5 then g.translate(0, -math.abs(math.sin(t * 4)) * 18)
    elseif mv == 6 then g.translate(math.sin(t * 2.6) * 8, -math.abs(math.sin(t * 9)) * 1.2); g.scale(math.cos(t * 2.6) > 0 and -1 or 1, 1)
    else local z = 1 + 0.24 * math.abs(math.sin(t * 5)); g.scale(z, z) end
  end
  drawCharacter(L, col, mood, t, s * 1.55 * A.scale)
  g.pop()
  if (L.fx or 1) > 1 then drawEffect(L.fx, x, y, s * 1.55, t, col) end
end

-- A cone of light for showing a character off.
function A.spot(x, y, w, h, c, a)
  a = a or 0.5
  A.gradient(x - w * 0.24, y - h, x + w * 0.24, y - h, x + w / 2, y, x - w / 2, y, { c[1], c[2], c[3], a * 0.35 }, { c[1], c[2], c[3], a * 0.35 }, { c[1], c[2], c[3], a }, { c[1], c[2], c[3], a })
  A.col(c, a); g.ellipse("fill", x, y, w / 2, w * 0.09)
end

-- The four-button diamond with one position lit up.
function A.diamond(x, y, r, lit, c)
  for name, o in pairs { top = { 0, -1 }, right = { 1, 0 }, bottom = { 0, 1 }, left = { -1, 0 } } do
    if name == lit then A.col(c or A.c.sun); g.circle("fill", x + o[1] * r, y + o[2] * r, r * 0.62)
    else A.col(A.c.snow, 0.35); g.circle("fill", x + o[1] * r, y + o[2] * r, r * 0.46) end
  end
end

function A.tick(x, y, s, c) A.col(c); g.setLineWidth(s * 0.3); g.setLineJoin("bevel"); g.line(x - s * 0.55, y, x - s * 0.12, y + s * 0.45, x + s * 0.6, y - s * 0.5) end
function A.cross(x, y, s, c) A.col(c); g.setLineWidth(s * 0.3); g.line(x - s / 2, y - s / 2, x + s / 2, y + s / 2); g.line(x - s / 2, y + s / 2, x + s / 2, y - s / 2) end

-- The show's stage: beams over a wall of light and a glossy floor.
function A.stage(t, heat)
  heat = heat or 0
  local top = { 0.02 + heat * 0.10, 0.035, 0.075, 1 }
  local low = { 0.05 + heat * 0.26, 0.15 - heat * 0.04, 0.21 - heat * 0.07, 1 }
  A.gradient(0, 0, 1280, 0, 1280, 600, 0, 600, top, top, low, low)
  A.aurora(t * (1 + heat), 0.5)
  A.wall(t * (1 + heat), 0.8)
  g.setBlendMode("add")
  for i = 0, 6 do                                        -- soft beams from the rig
    local x = 40 + i * 200
    local a = math.sin(t * (0.45 + heat * 0.9) + i * 1.3) * 210
    local c = heat > 0.6 and A.c.hot or i % 2 == 0 and A.c.aurora or hex "3C8DFF"
    A.gradient(x - 5, 0, x + 5, 0, x + a + 80, 600, x + a - 80, 600, rgba(c, 0.34 + heat * 0.1), rgba(c, 0.34 + heat * 0.1), rgba(c, 0), rgba(c, 0))
  end
  g.setBlendMode("alpha")
  dust(t * (1 + heat), 1)
  local f1, f2 = { 0.03, 0.075, 0.105, 1 }, { 0.008, 0.02, 0.032, 1 }
  A.gradient(0, 588, 1280, 588, 1280, 720, 0, 720, f1, f1, f2, f2)
  local ec = heat > 0.6 and A.c.hot or A.c.aurora
  A.col(ec, 0.85); g.rectangle("fill", 0, 586, 1280, 2)
  A.gradient(0, 588, 1280, 588, 1280, 622, 0, 622, rgba(ec, 0.28), rgba(ec, 0.28), rgba(ec, 0), rgba(ec, 0))
  for i = 0, 31 do                                       -- light bar chasing along the top
    local on = 0.22 + 0.78 * math.max(0, math.sin(t * (2 + heat * 5) - i * 0.42)) ^ 6
    A.col(ec, on); g.rectangle("fill", 6 + i * 40, 0, 28, 4)
  end
end

function A.confetti(t)
  local rng = love.math.newRandomGenerator(11)
  local cs = { A.c.sun, A.c.hot, A.c.good, A.c.mist, A.pc[4] }
  for i = 1, 110 do
    local x, sp, off = rng:random() * 1280, 120 + rng:random() * 190, rng:random() * 800
    local y = (t * sp + off) % 800 - 40
    g.push(); g.translate(x + math.sin(t * 2 + i) * 26, y); g.rotate(t * 3 + i)
    A.col(cs[i % #cs + 1]); g.rectangle("fill", -6, -4 * math.cos(t * 5 + i), 12, 8 * math.cos(t * 5 + i)); g.pop()
  end
end

return A
