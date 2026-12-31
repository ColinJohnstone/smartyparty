-- Sparks, rings, trails, fireworks, shakes and screen changes. Everything is drawn on top of
-- the current screen, in the same 1280 by 720 space. One fixed pool, so it can't pile up.
local g = love.graphics
local F = {}
local MAX = 420
local pool, live = {}, 0
for i = 1, MAX do pool[i] = {} end
local R = love.math.random
local rings, shake, flash, turn = {}, 0, nil, nil
local late = {}
F.on = true

local function add() if live < MAX then live = live + 1; return pool[live] end end
-- One particle. shape: "spark" (a streak), "square", "star", "dot", "puff".
function F.dot(x, y, vx, vy, life, size, c, shape, grav, drag)
  local p = add()
  if not p then return end
  p.x, p.y, p.vx, p.vy, p.t, p.life, p.size, p.c, p.shape, p.grav, p.drag = x, y, vx, vy, 0, life, size, c, shape or "square", grav or 500, drag or 1.2
  p.r, p.vr = R() * 6.28, (R() - 0.5) * 12
end
-- A spray from a point. o: n, speed, life, size, shape, grav, angle and spread (radians), colors.
function F.burst(x, y, c, o)
  o = o or {}
  for i = 1, o.n or 16 do
    local a = (o.angle or -1.57) + (R() - 0.5) * (o.spread or 6.28)
    local v = (o.speed or 300) * (0.35 + 0.65 * R())
    F.dot(x, y, math.cos(a) * v, math.sin(a) * v, (o.life or 0.8) * (0.6 + 0.4 * R()), (o.size or 7) * (0.6 + 0.6 * R()), o.colors and o.colors[R(#o.colors)] or c, o.shape, o.grav, o.drag)
  end
end
-- Sparks from all round the edge of a box.
function F.edge(x, y, w, h, c, n)
  for _ = 1, n or 26 do
    local d = R() * 2 * (w + h)
    local px, py, vx, vy
    if d < w then px, py, vx, vy = x + d, y, 0, -1 elseif d < w + h then px, py, vx, vy = x + w, y + d - w, 1, 0
    elseif d < 2 * w + h then px, py, vx, vy = x + d - w - h, y + h, 0, 1 else px, py, vx, vy = x, y + d - 2 * w - h, -1, 0 end
    local v = 90 + R() * 260
    F.dot(px, py, vx * v + (R() - 0.5) * 120, vy * v + (R() - 0.5) * 120 - 60, 0.45 + R() * 0.5, 4 + R() * 6, c, R(3) == 1 and "star" or "spark", 420)
  end
end
function F.ring(x, y, c, r, life, wide) if #rings < 14 then rings[#rings + 1] = { x = x, y = y, c = c, r = r or 90, t = 0, life = life or 0.45, w = wide or 7 } end end
function F.shake(p) shake = math.max(shake, p) end
function F.flash(c, a, life) flash = { c = c, a = a or 0.25, t = 0, life = life or 0.35 } end
function F.after(s, fn) late[#late + 1] = { s, fn } end
-- A rocket that climbs and bursts.
function F.firework(x, y, c, c2)
  F.after(0.45, function()
    F.burst(x, y, c, { n = 26, speed = 330, life = 1.25, size = 8, shape = "spark", grav = 170, drag = 1.6 })
    F.burst(x, y, c2 or c, { n = 12, speed = 170, life = 1.4, size = 9, shape = "star", grav = 120, drag = 1.4 })
    F.ring(x, y, c, 120, 0.4, 5)
  end)
  local from = 640
  for i = 0, 8 do F.after(i * 0.05, function() local k = i / 8; F.dot(x, from + (y - from) * (1 - (1 - k) ^ 2), (R() - 0.5) * 20, 40, 0.4, 6, c, "square", 60) end) end
end
-- A change of screen: the new one appears from behind a sheet of squares.
function F.turn() turn = 0 end
function F.clear() live, rings, shake, flash, late = 0, {}, 0, nil, {} end

function F.update(dt)
  for i = #late, 1, -1 do late[i][1] = late[i][1] - dt; if late[i][1] <= 0 then local fn = table.remove(late, i)[2]; fn() end end
  local i = 1
  while i <= live do
    local p = pool[i]
    p.t = p.t + dt
    if p.t >= p.life then pool[i], pool[live] = pool[live], p; live = live - 1
    else
      local d = math.max(0, 1 - p.drag * dt)
      p.vx, p.vy = p.vx * d, p.vy * d + p.grav * dt
      p.x, p.y, p.r = p.x + p.vx * dt, p.y + p.vy * dt, p.r + p.vr * dt
      i = i + 1
    end
  end
  for k = #rings, 1, -1 do rings[k].t = rings[k].t + dt; if rings[k].t >= rings[k].life then table.remove(rings, k) end end
  shake = math.max(0, shake - dt * (12 + shake * 3))
  if flash then flash.t = flash.t + dt; if flash.t >= flash.life then flash = nil end end
  if turn then turn = turn + dt / 0.42; if turn >= 1 then turn = nil end end
end
function F.offset(t) if shake < 0.3 then return 0, 0 end return math.sin(t * 71) * shake, math.cos(t * 57) * shake * 0.7 end
function F.count() return live end

function F.draw()
  for i = 1, live do
    local p = pool[i]
    local k = p.t / p.life
    local a = math.min(1, (1 - k) * 2.2)
    local s = p.size * (p.shape == "puff" and 0.6 + k * 1.6 or 1 - k * 0.55)
    g.setColor(p.c[1], p.c[2], p.c[3], a * (p.shape == "puff" and 0.35 or 1))
    if p.shape == "spark" then
      local v = math.sqrt(p.vx * p.vx + p.vy * p.vy) + 1
      local l = math.min(26, 4 + v * 0.045)
      local ux, uy = p.vx / v, p.vy / v
      g.polygon("fill", p.x + ux * l, p.y + uy * l, p.x - uy * s * 0.35, p.y + ux * s * 0.35, p.x - ux * l * 0.6, p.y - uy * l * 0.6, p.x + uy * s * 0.35, p.y - ux * s * 0.35)
    elseif p.shape == "star" then
      local q = s * 0.3
      g.polygon("fill", p.x, p.y - s, p.x + q, p.y - q, p.x + s, p.y, p.x + q, p.y + q, p.x, p.y + s, p.x - q, p.y + q, p.x - s, p.y, p.x - q, p.y - q)
    elseif p.shape == "square" then
      local c, n = math.cos(p.r) * s * 0.7, math.sin(p.r) * s * 0.7
      g.polygon("fill", p.x + c, p.y + n, p.x - n, p.y + c, p.x - c, p.y - n, p.x + n, p.y - c)
    else g.circle("fill", p.x, p.y, s) end
  end
  for _, r in ipairs(rings) do
    local k = 1 - (1 - r.t / r.life) ^ 2
    g.setColor(r.c[1], r.c[2], r.c[3], 1 - k); g.setLineWidth(math.max(0.5, r.w * (1 - k))); g.circle("line", r.x, r.y, r.r * k)
  end
  if flash then g.setColor(flash.c[1], flash.c[2], flash.c[3], flash.a * (1 - flash.t / flash.life)); g.rectangle("fill", 0, 0, 1280, 720) end
  if turn then
    for r = 0, 8 do for c = 0, 15 do
      local k = math.max(0, math.min(1, (turn * 1.7 - (c + r) / 23 * 0.7)))
      if k < 1 then
        local s = 80 * (1 - k * k)
        if (c * 7 + r * 5) % 11 == 0 then g.setColor(0.10, 0.89, 0.70) elseif (c * 3 + r * 7) % 13 == 0 then g.setColor(1, 0.76, 0.28) else g.setColor(0.03, 0.08, 0.12) end
        g.rectangle("fill", c * 80 + 40 - s / 2, r * 80 + 40 - s / 2, s, s)
      end
    end end
  end
end
return F
