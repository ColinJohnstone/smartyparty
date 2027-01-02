-- Smarty Party: an original party quiz for 1-8 players.
local NAME = require "name"
local A, I, P, S, F = require "art", require "input", require "packs", require "sfx", require "profiles"
local FX = require "fx"
local g, C = love.graphics, A.c

----------------------------------------------------------------- settings
local TIME         = { climb = 20, avalanche = 15, solo = 15 }
local LAST_ROUND   = 15          -- Blackout ends here if anyone is left
local ROPES        = 3           -- wrong answers allowed in Three Strikes

local time, state, paused = 0, nil, nil
local seats, hits, view = {}, {}, { s = 1, x = 0, y = 0 }
local relaxed = false
local pace = 2                       -- 1 quick, 2 normal, 3 slow: the breathing space between questions
local best = 0
local POSN = { "top", "right", "bottom", "left" }
local INDEX = { top = 1, right = 2, bottom = 3, left = 4 }
local DIFF = { "Easy", "Medium", "Hard" }
local K = { inGame = {}, brain = {}, test = {}, potato = {}, wager = {}, party = {}, boss = {}, buzzer = {}, timeline = {}, higher = {}, onecat = {}, crowd = {} }           -- shared with show.lua and the round files
local options, editor = {}, {}
local title, lobby, modes, packs, climb, avalanche, solo, results, cats, stats, picture = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}

local function go(s, ...)
  if state and state ~= s and not s.ownTurn then FX.turn() end
  if K.touch then K.touch.wrap(s) end
  state = s; if s.enter then s.enter(...) end
end
-- Something to tap. With drag, it goes on being called as the finger moves.
local function hit(x, y, w, h, fn, drag) hits[#hits + 1] = { x, y, w, h, fn, drag } end
local MAX = 8                       -- players
local GUESTS = { "Flint", "Ridge", "Blaze", "Storm", "Frost", "Misty", "Rocky", "Breeze" }
-- Give each seat its profile's name and look, or a guest's.
local function dress()
  for i = 1, MAX do
    local p = seats[i] and (seats[i].prof or seats[i].look)
    A.looks[i], A.names[i] = p, p and p.name or GUESTS[i]
  end
end
function K.rumbles(v) if v ~= nil then K.shakes = v end return K.shakes ~= false end
local function saveSettings() require("store").write("settings.txt", P.level .. "\n" .. (relaxed and 1 or 0) .. "\n" .. pace .. "\n" .. P.pics .. "\n" .. (K.rumbles() and 1 or 0)) end
local function limit(k) return TIME[k] * (relaxed and 2 or 1) end
local function shuffle(t) for i = #t, 2, -1 do local j = love.math.random(i); t[i], t[j] = t[j], t[i] end return t end

----------------------------------------------------------------- widgets
local function panel(x, y, w, h, c, a, r)
  A.col(C.ink, 0.45 * (a or 1)); g.rectangle("fill", x + 3, y + 6, w, h)
  A.slab(x, y, w, h, c, a, r and math.min(r, 18) or 16)
  if c == C.sel then                                       -- the thing you're on: it pops when you land on it, then gleams
    local p = K.sel
    if not p or p.x ~= x or p.y ~= y or time - p.seen > 0.25 then p = { x = x, y = y, t = time }; K.sel = p end
    p.seen = time
    local age = time - p.t
    if age < 0.22 then local k = age / 0.22; A.col(C.sel, 1 - k); g.setLineWidth(5 * (1 - k) + 0.5); A.outline(x - 10 * k, y - 10 * k, w + 20 * k, h + 20 * k, 18) end
    local at = x - 90 + (age * 0.45 % 1.6) * (w + 180)
    local x0, x1 = math.max(x + 2, at), math.min(x + w - 18, at + 70)
    if x1 > x0 then
      local mid = (x0 + x1) / 2
      A.gradient(x0, y + 2, mid, y + 2, mid, y + h - 18, x0, y + h - 18, { 1, 1, 1, 0 }, { 1, 1, 1, 0.38 }, { 1, 1, 1, 0.12 }, { 1, 1, 1, 0 })
      A.gradient(mid, y + 2, x1, y + 2, x1, y + h - 18, mid, y + h - 18, { 1, 1, 1, 0.38 }, { 1, 1, 1, 0 }, { 1, 1, 1, 0 }, { 1, 1, 1, 0.12 })
    end
  end
end

-- A button hint: diamond, label, and a tap target.
local function hint(x, y, pos, label, dev)
  local f = A.font("body", 22)
  local w = f:getWidth(label) + 62
  if K.touch.on and pos ~= "" then                         -- on the touch screen, hints look like the buttons they are
    A.col(C.ink); g.rectangle("fill", x - 5, y - 5, w + 2, 50, 10); A.col(C.slate); g.rectangle("fill", x - 5, y - 5, w + 2, 48, 10); A.col(C.aurora, 0.9); g.setLineWidth(2); g.rectangle("line", x - 5, y - 5, w + 2, 48, 10)
  end
  A.diamond(x + 20, y + 20, 11, pos)
  A.text(label, x + 46, y + 20 - f:getHeight() / 2, 700, "body", 22, C.snow)
  hit(x - 6, y - 8, w, 56, function() K.tapPress(pos) end)
  return x + w + 20
end

-- The same heading on every menu: title on the left, everyone who's playing on the right.
local function header(title, sub, alone)
  local slide = 1 - (1 - math.min(1, (time - (K.headAt or 0)) / 0.25)) ^ 3
  if K.headFor ~= title or time - (K.headSeen or 0) > 0.3 then K.headFor, K.headAt, slide = title, time, 0 end
  K.headSeen = time
  A.text(title, 50 - (1 - slide) * 40, 18, 900, "display", 58, C.snow, "left", slide)
  A.col(C.aurora); g.rectangle("fill", 52, 84, 30 + 60 * slide, 5)
  local n = alone and 0 or #seats
  if sub then A.fit(sub, 160, 76, 1060 - n * 60, 24, "body", 19, C.mist, "left", 13) end
  for i = 1, n do
    local x = 1230 - (n - i + 0.5) * 60
    A.climber(i, x, 74, 0.68, nil, time + i)
    A.fit(A.names[i], x - 28, 78, 56, 18, "body", 14, A.pc[i], "center", 8)
  end
end
-- A setting with every choice on show. opts is a list of names, at the one that's on.
-- pick(k) is called when one's tapped.
local function choice(x, y, w, h, label, opts, at, on, pick)
  panel(x, y, w, h, on and C.sel or C.deep, 0.97, 12)
  local lw = w * 0.31
  A.fit(label, x + 22, y, lw - 30, h, "display", math.min(30, h * 0.6), on and C.ink or C.snow, "left", 14)
  local sx, sw = x + lw, (w - lw - 22) / #opts
  A.col(on and C.ink or C.ink, on and 0.16 or 0.55); g.rectangle("fill", sx, y + 6, w - lw - 22, h - 12, 5)
  for k, o in ipairs(opts) do
    local cx, now = sx + (k - 1) * sw, k == at
    if now then A.col(on and C.ink or C.aurora); g.rectangle("fill", cx + 2, y + 8, sw - 4, h - 16, 4) end
    A.fit(o, cx + 6, y + 6, sw - 12, h - 12, "body", math.min(23, h * 0.48), now and (on and C.sun or C.ink) or on and C.ink or C.mist, "center", 11)
    hit(cx, y, sw, h, function() pick(k) end)
  end
end

-- Setup screens: some rows of choices, then Start. M is the screen, with M.row and M.t. Each row
-- is { name, choices, the one that's on, function(k) to change it }.
function K.setupPress(M, rows, start, kind, v)
  if M.t < 0.15 then return end
  local n = #rows + 1
  local r = rows[M.row]
  local function turn(d) r[4]((r[3] - 1 + d) % #r[2] + 1); S.play("move") end
  if kind == "nav" then
    if v == "up" then M.row = (M.row - 2) % n + 1; S.play("move") elseif v == "down" then M.row = M.row % n + 1; S.play("move")
    elseif r then turn(v == "left" and -1 or 1) end
  elseif v == "right" then if r then turn(1) else S.play("ok"); start() end
  elseif v == "bottom" then S.play("move"); go(modes) end
end
function K.setupDraw(M, rows, start, title, sub, note)
  A.scene(time, 0.2); A.front(); header(title, sub)
  for i, r in ipairs(rows) do choice(50, 130 + (i - 1) * 82, 790, 66, r[1], r[2], r[3], M.row == i, function(k) M.row = i; r[4](k); S.play("move") end) end
  local y = 126 + #rows * 82
  A.fit(note, 54, y, 780, 66, "body", 24, C.mist, "left", 15)
  local on = M.row == #rows + 1
  panel(50, y + 82, 400, 86, on and C.sel or C.deep, 0.97); A.text("Start", 50, y + 96, 400, "display", 48, on and C.ink or C.snow, "center")
  hit(50, y + 82, 400, 86, function() M.row = #rows + 1; K.setupPress(M, rows, start, "face", "right") end)
  local w = math.min(150, 780 / #seats)
  for i = 1, #seats do
    local x = 440 + (i - (#seats + 1) / 2) * w
    A.climber(i, x, 596, math.min(1.7, w / 68), nil, time + i); A.fit(A.names[i], x - w / 2 + 3, 604, w - 6, 26, "display", 22, A.pc[i], "center", 10)
  end
  hint(hint(50, 646, "right", on and "Start" or "Change"), 646, "bottom", "Back")
end

local function flag(x, y, w, text, c)
  A.col(c); g.rectangle("fill", x, y, w, 34, 8)
  A.fit(text, x + 10, y, w - 20, 34, "body", 20, C.ink, "center", 12)
end

-- Every category has its own colour. In the show, two that look too alike can't share a box,
-- so the second one borrows a colour from the main set.
local CAT = { "FFC93C", "FF6464", "2ED3B7", "56B4FF", "B08CFF", "B9E34B", "F59BB8", "C6CFD6" }
local HOME = {
  ["Wide World"] = "4FA8FF", ["Lab Notes"] = "2ED3B7", ["Way Back When"] = "E8A15A", ["Wild Things"] = "7BD650", ["Stage and Page"] = "C77DFF",
  ["Game On"] = "FF6464", ["Level Up"] = "8C7BFF", ["Pipes and Drums"] = "FFC93C", ["Second Helpings"] = "FF9140", ["Reel Talk"] = "FF7EB6",
  ["Turn It Up"] = "F04FD0", ["True North"] = "C6CFD6", ["On the Move"] = "B9E34B", ["Out There"] = "3ED0F5", ["Word Nerds"] = "D9B38C",
  ["Myths and Monsters"] = "3FBF7F", ["Logged In"] = "9DB8FF", ["Harry Potter"] = "E85A4A",
  ["Colombian Food"] = "F4EE70", ["Cocktails"] = "D8FFBE", ["Brand Slogans"] = "F2B1FF", ["League of Legends"] = "64A8AA",
}
local catCol = {}
local function home(c)
  if not HOME[c] then local h = 0; for i = 1, #c do h = (h * 31 + c:byte(i)) % 9973 end HOME[c] = CAT[h % #CAT + 1] end
  return HOME[c]
end
local function catColor(c)
  if not catCol[c] then catCol[c] = A.hex(home(c)) end
  return catCol[c]
end
local function apart(a, b)                              -- how different two colours look, roughly
  local r, d1, d2, d3 = (a[1] + b[1]) / 2, a[1] - b[1], a[2] - b[2], a[3] - b[3]
  return math.sqrt((2 + r) * d1 * d1 + 4 * d2 * d2 + (3 - r) * d3 * d3)
end
local function setColors(list)
  catCol = {}
  local used = {}
  local function near(c) local m = 9; for _, u in ipairs(used) do m = math.min(m, apart(c, u)) end return m end
  for _, c in ipairs(list) do
    local col = A.hex(home(c))
    if near(col) < 0.45 then
      for _, h in ipairs(CAT) do local x = A.hex(h); if near(x) > near(col) then col = x end end
    end
    catCol[c] = col; used[#used + 1] = col
  end
end

----------------------------------------------------------------- question card (shared by all modes)
-- Every question arrives in three beats: its category, then the question to read, then the
-- answers and the clock. K.arm starts that; K.waiting runs it, and is true until it's done.
local function beat(s) return s * ({ 0.45, 1, 1.5 })[pace] end
K.beat = beat
function K.arm(q, label)
  q.label, q.intro, q.read = label, beat(1.5), beat(1.7)
  q.wait = q.intro + q.read
  S.play("whoosh"); S.talk(2, 0.3, "c_" .. q.cat, q.kind == "tune" and "tuneq" or q.kind == "picture" and "picq" or nil)
  return q
end
function K.waiting(q, dt)
  if not q or not q.wait or q.wait <= 0 then return false end
  local was = q.wait
  q.wait = was - dt
  if was > q.read and q.wait <= q.read then S.play("say") end
  if q.wait <= 0 then S.play("go"); q.goAt = time end
  return true
end
local function drawInterlude(q)
  local cc = catColor(q.cat)
  local k = 1 - (q.wait - q.read) / q.intro                -- 0 to 1
  local x = 1280 * (1 - math.min(1, k * 4)) ^ 3 - 1280 * math.max(0, k * 6 - 5) ^ 3
  for i = 0, 5 do                                          -- streaks of the category's colour
    local z = ((time * 0.9 + i * 0.37) % 1)
    A.col(cc, 0.16 * math.sin(z * math.pi)); g.rectangle("fill", -300 + z * 1700, 146 + i * 46, 240, 10)
  end
  panel(x + 240, 130, 800, 300, C.ink, 0.95, 24)
  A.col(cc); g.rectangle("fill", x + 240, 130, 800, 10)
  if q.label then A.text(q.label, x + 240, 164, 800, "body", 28, C.mist, "center") end
  A.fit(q.cat, x + 270, 200, 740, 100, "display", 78, cc, "center", 30)
  if q.kind then
    K.media.ready(q)
    flag(x + 445, 318, 230, q.kind == "tune" and "Name that tune" or "Picture question", C.sun); flag(x + 685, 318, 150, DIFF[q.d], C.snow)
  else flag(x + 565, 318, 150, DIFF[q.d], C.snow) end
  for i = 1, 3 do A.col(cc, k * 3.6 > i and 1 or 0.25); g.circle("fill", x + 600 + i * 20, 392, 6) end
end

K.interlude = drawInterlude

local function out3(k) k = math.max(0, math.min(1, k)); return 1 - (1 - k) ^ 3 end
local function back(k) k = math.max(0, math.min(1, k)) - 1; return 1 + 2.4 * k * k * k + 1.4 * k * k end      -- overshoots a little
-- q.show: nil while answering, true once the answer is revealed
local WIDE = { q = { 110, 34, 1060, 172 }, w = 460, h = 88, { 410, 228 }, { 700, 330 }, { 410, 432 }, { 120, 330 } }
local SIDE = { q = { 580, 34, 590, 172 }, w = 288, h = 88, { 731, 228 }, { 882, 330 }, { 731, 432 }, { 580, 330 } }      -- with a picture on the left
local function drawQuestion(q, left, total, picks)
  K.host.asked(q)
  if q.wait and q.wait > q.read then return drawInterlude(q) end
  local held = q.wait and q.wait > 0
  local cc = catColor(q.cat)
  local L = (q.kind or q.boss) and SIDE or WIDE            -- the monster stands on the left
  if q.show and not q.shownAt then q.shownAt = time end
  local since = q.shownAt and time - q.shownAt or 0
  local enter = held and out3((q.read - q.wait) / 0.35) or 1
  local qx, qy, qw, qh = L.q[1], L.q[2] - (1 - enter) * 230, L.q[3], L.q[4]
  if q.kind then K.media.draw(q, 110 - (1 - enter) * 560, 34, 452, 486, held, left and left / total or 1, cc) end
  panel(qx, qy, qw, qh, C.ink, 0.93, 20)
  local fx = q.boss and 604 or 134
  flag(fx, 18 - (1 - enter) * 60, L == SIDE and 230 or 260, q.cat, cc)
  flag(fx + (L == SIDE and 240 or 270), 18 - (1 - enter) * 60, 110, DIFF[q.d], C.snow)
  A.fit(q.q, qx + (L == SIDE and 26 or 40), qy + 28, qw - (L == SIDE and 52 or 80), 124, "body", 40, C.snow, "center", 20)
  local bx, bw = qx + 24, qw - 48
  if held then                                            -- the bar fills while you read
    A.col(C.slate); g.rectangle("fill", bx, 194, bw, 8, 4); A.col(C.snow, 0.7); g.rectangle("fill", bx, 194, bw * (1 - q.wait / q.read), 8, 4)
  elseif left and not q.show then
    local k = math.max(0, left / total)
    local rush = left < 5
    A.col(C.slate); g.rectangle("fill", bx, 194, bw, 8, 4)
    A.col(rush and C.hot or cc); g.rectangle("fill", bx, 194, bw * k, 8, 4)
    A.col(C.snow, 0.6 + 0.4 * math.sin(time * 14)); g.circle("fill", bx + bw * k, 198, rush and 8 or 6)
    local beatk = rush and (1 - left % 1) or 1             -- the number thumps on each of the last seconds
    local z = 1 + (rush and 0.45 * math.max(0, 1 - beatk * 3) or 0)
    g.push(); g.translate(qx + qw - 38, qy + 26); g.scale(z)
    A.text(tostring(math.ceil(math.max(0, left))), -60, -20, 84, "display", 34, rush and C.hot or C.snow, "right"); g.pop()
    if left < 3.05 then                                    -- and the edges of the screen glow
      local a = 0.30 * math.max(0, 1 - beatk * 1.4)
      local c1, c0 = { C.hot[1], C.hot[2], C.hot[3], a }, { C.hot[1], C.hot[2], C.hot[3], 0 }
      A.gradient(0, 0, 90, 0, 90, 720, 0, 720, c1, c0, c0, c1); A.gradient(1190, 0, 1280, 0, 1280, 720, 1190, 720, c0, c1, c1, c0)
    end
  end
  for i = 1, 4 do
    local x, y, w, h = L[i][1], L[i][2], L.w, L.h
    local small = L == SIDE
    local c, tc, al = C.snow, C.ink, 1
    if q.show then
      if i == q.correct then c = C.good else c, tc, al = C.slate, C.snow, 0.75 end
    elseif q.locked == i then c = C.sun end
    local z = 1
    if held then z = back((q.read - q.wait - 0.12 - i * 0.05) / 0.3)
    elseif q.show then z = i == q.correct and 1 + 0.07 * math.sin(math.min(1, since / 0.4) * math.pi) or 1 - 0.04 * out3(since / 0.25)
    elseif q.goAt then local k = (time - q.goAt - (i - 1) * 0.045) / 0.22; z = k < 0 and 0.94 or 1 + 0.05 * math.sin(math.min(1, k) * math.pi) end
    if z > 0.02 then
    g.push(); g.translate(x + w / 2, y + h / 2); g.scale(z); g.translate(-x - w / 2, -y - h / 2)
    if held then panel(x, y, w, h, C.deep, 0.6, 18) else
    panel(x, y, w, h, c, al, 18)
    local dx = small and 36 or 46
    A.col(C.deep); g.circle("fill", x + dx, y + 44, small and 26 or 31)
    if q.show and i == q.correct then A.tick(x + dx, y + 44, small and 22 or 26, C.good)
    else A.diamond(x + dx, y + 44, small and 12 or 14, POSN[i]) end
    A.fit(q.opts[i], x + (small and 68 or 86), y + 6, w - (small and 80 or 104), h - 12, "body", small and 26 or 30, tc, "left", 14)
    if picks and q.show then
      local n = 0
      for si, p in pairs(picks) do if p.i == i then
        local drop = back((since - n * 0.06) / 0.25)
        if drop > 0.05 then A.col(C.ink); g.circle("fill", x + w - 18 - n * 30, y, 17 * drop)
        A.col(A.pc[si]); g.circle("fill", x + w - 18 - n * 30, y, 13 * drop) end n = n + 1
      end end
    end
    end
    g.pop()
    end
    if q.show and i == q.correct and not q.sparked then
      q.sparked = true; FX.edge(x, y, w, h, C.good, 34); FX.ring(x + w / 2, y + h / 2, C.good, w * 0.6, 0.45)
    end
    if not q.show and not held then hit(x, y, w, h, function() state.press("touch", "face", POSN[i]) end) end
  end
end

local function answerFrom(kind, v, p)
  if kind == "face" then return INDEX[v] end
  if kind == "nav" and p then return INDEX[p] end      -- d-pad works as answers too
end

----------------------------------------------------------------- reactions
-- Hold ZL or ZR for the emoji wheel (wheel.lua). Locking in an answer has its own sound and pop.
function K.react(seat, i) K.wheel.send(seat, i) end
function K.rumble(seat, power, secs) local q = seats[seat]; if K.rumbles() and q and not q.cpu then I.rumble(q.dev, power, secs) end end
function K.buzz(seat)
  K.rumble(seat, 0.18, 0.05)
  local p = seats[seat] and seats[seat].prof; S.buzz(p and p.buzz or 1)
  local x, y, z = K.wheel.where(seat)
  if x then FX.ring(x, y - 34 * z, A.pc[seat], 70 * z, 0.35, 6); FX.burst(x, y - 34 * z, A.pc[seat], { n = 10, speed = 240, life = 0.45, size = 6, grav = 300 }) end
end
-- Sparkles over someone who got it right, a grey puff over someone who didn't.
function K.cheer(seat, ok)
  local x, y, z = K.wheel.where(seat)
  if not x then return end
  if ok then
    A.cheer = 1
    FX.burst(x, y - 46 * z, A.pc[seat], { n = 16, speed = 330, life = 0.9, size = 8, shape = "star", angle = -math.pi / 2, spread = 2.2, grav = 520, colors = { A.pc[seat], C.sun, C.snow } })
  else FX.burst(x, y - 30 * z, C.mist, { n = 6, speed = 90, life = 0.7, size = 9, shape = "puff", grav = -40 }) end
end

----------------------------------------------------------------- title
-- Full HD by default. The setting is kept in the save folder.
local hd = true
local function setDisplay(on, keep)
  hd = on
  local w, h, f = love.window.getMode()
  local W, H = hd and 1920 or 1280, hd and 1080 or 720
  if not f.fullscreen and (w ~= W or h ~= H) then pcall(love.window.setMode, W, H, { resizable = true, msaa = 4 }) end
  if keep then require("store").write("display.txt", hd and "1080" or "720") end
end

-- The Switch's own controller screen. It covers the game until it's closed, so it's opened
-- from love.update, and whoever is connected afterwards is seated.
local NATIVE = require "native"
local pairing
local function pairNow()
  local mid = K.inGame[state]
  local devs, on = {}, {}
  for _, n in ipairs(NATIVE.show()) do local d = I.slotDev(n); if d and not on[d] then devs[#devs + 1] = d; on[d] = true end end
  I.quiet = love.timer.getTime() + 0.35                  -- ignore the press that closed the screen
  if #devs == 0 then return end
  local taken, new = {}, {}
  for _, s in ipairs(seats) do if on[s.dev] then taken[s.dev] = true end end
  if mid then                                            -- keep the game, give each player a working controller
    for _, s in ipairs(seats) do
      if s.dev:match("^pad") and not on[s.dev] then
        for _, d in ipairs(devs) do if not taken[d] then s.dev = d; taken[d] = true; break end end
      end
    end
    paused = {}
    return
  end
  for _, s in ipairs(seats) do if on[s.dev] or not s.dev:match("^pad") then new[#new + 1] = s end end
  for _, d in ipairs(devs) do if not taken[d] then new[#new + 1] = { dev = d } end end
  seats = K.cpu.tidy(new); while #seats > MAX do table.remove(seats) end
  S.play("join"); go(lobby)
end

-- Opens the controller setup screen, then seats everyone who set one up.
local controls
local notice                                             -- "your Joy-Cons are attached" is showing
local function setupControllers(j)
  if NATIVE.ready then
    if NATIVE.attached() then notice = true; S.play("move") else pairing = 1 end
    return
  end
  local from, wasPaused = state, paused
  local mid = K.inGame[state]
  local function back()
    if mid then state, paused = from, wasPaused elseif #seats == 0 then go(title) else state = from end
  end
  paused = nil
  go(controls, j, back, function(devs)
    local ok = {}
    for _, d in ipairs(devs) do ok[d] = true end
    if mid then                                          -- keep the game, give each player a working controller
      local taken = {}
      for _, s in ipairs(seats) do if ok[s.dev] then taken[s.dev] = true end end
      for _, s in ipairs(seats) do
        if s.dev:match("^pad") and not ok[s.dev] then
          for _, d in ipairs(devs) do if not taken[d] then s.dev = d; taken[d] = true; break end end
        end
      end
      state, paused = from, {}
      return
    end
    local old, new = seats, {}
    for _, d in ipairs(devs) do
      local had = false
      for _, s in ipairs(old) do if s.dev == d then new[#new + 1] = s; had = true end end
      if not had then new[#new + 1] = { dev = d } end
    end
    for _, s in ipairs(old) do if not s.dev:match("^pad") then new[#new + 1] = s end end
    seats = K.cpu.tidy(new); while #seats > MAX do table.remove(seats) end
    go(lobby)
  end)
end
I.unknown = function(j) setupControllers(j) end


----------------------------------------------------------------- who has which controller
-- The title, player, menu, category, stats and results screens are in menus.lua.
local function seatsOf(dev) local n = 0; for _, s in ipairs(seats) do if s.dev == dev then n = n + 1 end end return n end
local function lastSeat(dev) for i = #seats, 1, -1 do if seats[i].dev == dev then return i end end end

----------------------------------------------------------------- profile editor
local MORE = { { "Headwear", "hat", "hats" }, { "Eyewear", "eyes", "eyes" }, { "Facial hair", "beard", "beards" },
  { "Extra", "scarf", "scarves" }, { "Effect", "fx", "effects" }, { "Victory move", "move", "moves" }, { "Buzzer", "buzz", "buzzers" }, { "Emojis", "emote", "emotes" } }
-- The rows on offer. A person has a lot more to choose, so the list scrolls.
local function editorRows(d)
  local person = d.a == A.PERSON
  local o = { { "Name" }, { "You are", "kind" }, { "Surprise me", "shuffle" } }
  if person then for _, r in ipairs(A.person.ROWS) do o[#o + 1] = r end o[#o + 1] = { "Outfit colour", "coat", "coats" }
  else o[#o + 1] = { "Character", "a", "animals" }; o[#o + 1] = { "Colour", "coat", "coats" } end
  for _, r in ipairs(MORE) do o[#o + 1] = r end
  return o
end
local ROWS = {}
local SHOWN = 11
local PAD = {}
for ch in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-'"):gmatch(".") do PAD[#PAD + 1] = ch end
PAD[39], PAD[40] = " ", "<"
local function tidy(n) return (n:lower():gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end)) end
function editor.enter(seat, prof)
  local d = {}
  for k, v in pairs(prof or F.new()) do d[k] = v end
  editor.seat, editor.prof, editor.d, editor.i, editor.pad, editor.k, editor.msg, editor.sure = seat, prof, d, 1, prof == nil, 1, nil, false
  editor.dev = seats[seat].dev
  editor.last, editor.top = d.a ~= A.PERSON and d.a or love.math.random(A.PERSON - 1), 0
  ROWS = editorRows(d)
end
local function typeKey(ch)
  local d = editor.d
  if ch == "<" then d.name = d.name:sub(1, -2)
  elseif #d.name < 10 and not (ch == " " and (d.name == "" or d.name:sub(-1) == " ")) then d.name = tidy(d.name .. ch) end
  S.play("move")
end
local function changeRow(dir)
  local row, d = ROWS[editor.i], editor.d
  if not row[2] then return end
  editor.shown = time
  if row[2] == "kind" then                                 -- a person or a character
    if d.a == A.PERSON then d.a = editor.last
    else
      editor.last, d.a = d.a, A.PERSON
      local plain = true
      for _, k in ipairs(A.person.FIELDS) do if (d[k] or 1) > 1 then plain = false end end
      if plain then A.person.random(d) end
    end
    ROWS = editorRows(d); S.play("ok"); return
  elseif row[2] == "shuffle" then
    local R = love.math.random
    if d.a == A.PERSON then A.person.random(d) else d.a = R(A.PERSON - 1) end
    repeat d.coat = R(#A.coats) until not F.locked(d, "coat", d.coat)
    repeat d.hat = R(3) == 1 and R(#A.hats) or 1 until not F.locked(d, "hat", d.hat)
    d.eyes, d.beard, d.scarf = R(3) == 1 and R(#A.eyes) or 1, R(5) == 1 and R(#A.beards) or 1, R(3) == 1 and R(#A.scarves) or 1
    S.play("ok"); return
  elseif row[2] == "a" then d.a = (d.a - 1 + dir) % (A.PERSON - 1) + 1; S.play("move"); return end
  d[row[2]] = (d[row[2]] - 1 + dir) % #A[row[3]] + 1
  editor.shown = time
  if row[2] == "buzz" then S.buzz(d.buzz) else S.play("move") end
end
local function saveProfile()
  local d = editor.d
  d.name = d.name:gsub("%s+$", "")
  if d.name == "" then editor.msg = "Enter a name first."; editor.i, editor.pad = 1, true; S.play("no"); return end
  for _, p in ipairs(F.list) do if p ~= editor.prof and p.name == d.name then editor.msg = "That name's taken."; S.play("no"); return end end
  for _, kind in ipairs { "coat", "hat" } do
    local why = F.locked(d, kind, d[kind])
    if why then editor.msg = why .. "."; S.play("no"); return end
  end
  local p = editor.prof
  local old = p and p.name
  if not p then p = d; F.list[#F.list + 1] = p else for k, v in pairs(d) do p[k] = v end end
  seats[editor.seat].prof = p
  if old and old ~= p.name then P.renamePlayer(old, p.name) end
  F.save(); S.play("right"); go(lobby)
end
function editor.scroll(d)
  if editor.pad then return end
  editor.top = math.max(0, math.min(#ROWS - SHOWN, editor.top + d))
  editor.i = math.max(editor.top + 2, math.min(editor.top + SHOWN - 1, editor.i))
end
function editor.press(dev, kind, v)
  if dev ~= editor.dev and dev ~= "touch" then return end
  if kind == "face" and v ~= "left" then editor.sure = false end
  editor.msg = nil
  if editor.pad then
    if kind == "nav" then
      local c, rw = (editor.k - 1) % 10, math.floor((editor.k - 1) / 10)
      if v == "left" then c = (c - 1) % 10 elseif v == "right" then c = (c + 1) % 10 elseif v == "up" then rw = (rw - 1) % 4 else rw = (rw + 1) % 4 end
      editor.k = rw * 10 + c + 1; S.play("move")
    elseif v == "right" then typeKey(PAD[editor.k]) elseif v == "bottom" then typeKey("<")
    elseif v == "top" then editor.pad = false; editor.i = 2; S.play("ok") end
    return
  end
  if kind == "nav" then
    if v == "up" then editor.i = (editor.i - 2) % #ROWS + 1; S.play("move") elseif v == "down" then editor.i = editor.i % #ROWS + 1; S.play("move")
    else changeRow(v == "left" and -1 or 1) end
  elseif v == "right" then if editor.i == 1 then editor.pad = true; S.play("ok") else changeRow(1) end
  elseif v == "top" then saveProfile()
  elseif v == "bottom" then S.play("move"); go(lobby)
  elseif v == "left" and editor.prof then
    if not editor.sure then editor.sure = true; editor.msg = "Press again to delete " .. editor.prof.name .. " for good."
    else for _, s in ipairs(seats) do if s.prof == editor.prof then s.prof = nil end end P.hist[editor.prof.name] = nil; F.remove(editor.prof); S.play("no"); go(lobby) end
  end
end
local PEEK = { a = true, coat = true, hat = true, eyes = true, beard = true, scarf = true }
local NOPEEK = { fx = true, move = true, buzz = true, emote = true }
function editor.draw()
  A.scene(time, 0.6)
  local d = editor.d
  header(editor.prof and "Edit profile" or "New profile", nil, true)
  panel(70, 110, 390, 470, C.deep, 0.97, 26)
  A.spot(265, 392, 300, 276, A.pc[editor.seat], 0.45)
  local look = { col = A.pc[editor.seat] }
  look.a = d.a; for _, k in ipairs(A.worn) do look[k] = d[k] end
  A.climber(look, 265, 390, 3.7, not editor.pad and ROWS[editor.i][2] == "move" and "happy" or nil, time)
  A.fit(d.name == "" and "Your name" or d.name, 90, 402, 350, 60, "display", 48, d.name == "" and C.mist or A.pc[editor.seat])
  local row = not editor.pad and ROWS[editor.i] or {}
  local strip = PEEK[row[2]] or A.person.swatch and row[3] and row[1] ~= "Outfit colour" and d.a == A.PERSON and not NOPEEK[row[2]]
  if strip then                                            -- the choices either side of this one, so you can see what's coming
    local list = A[row[3]]
    local m = row[2] == "a" and A.PERSON - 1 or #list
    local v, few = d[row[2]] or 1, m < 5 and 1 or 2
    local face = d.a == A.PERSON and row[2] ~= "outfit" and row[2] ~= "coat" and row[2] ~= "scarf"
    for k = -few, few do
      local L = { col = A.pc[editor.seat] }; for q, z in pairs(look) do L[q] = z end
      L[row[2]] = (v - 1 + k) % m + 1
      L.fx = 1
      if row[2] == "hair" or row[2] == "hcol" then L.hat = 1 end      -- hats off to see it
      local x, w = 265 + k * 74, 68
      A.col(k == 0 and C.sun or C.ink, k == 0 and 1 or 0.7); g.rectangle("fill", x - w / 2 - 2, 474, w + 4, 96, 6)
      A.col(C.slate); g.rectangle("fill", x - w / 2, 476, w, 92, 5)
      g.setScissor(view.x + (x - w / 2) * view.s, view.y + 476 * view.s, w * view.s, 92 * view.s)
      if face then A.climber(L, x, 600, 1.75, nil, time) else A.climber(L, x, 562, 1.05, nil, time) end
      g.setScissor()
      if F.locked(d, row[2], L[row[2]]) then A.col(C.ink, 0.72); g.rectangle("fill", x - w / 2, 476, w, 92, 5); A.text("Locked", x - w / 2, 512, w, "body", 16, C.bad, "center") end
      if k ~= 0 then hit(x - w / 2, 476, w, 92, function() for _ = 1, math.abs(k) do changeRow(k < 0 and -1 or 1) end end) end
    end
  elseif row[2] ~= "emote" then
    A.text(d.games .. " games, " .. d.wins .. " wins", 90, 484, 350, "body", 22, C.snow, "center")
    A.text(d.asked > 0 and d.right .. " of " .. d.asked .. " right (" .. math.floor(100 * d.right / d.asked + 0.5) .. "%)" or "No answers yet", 90, 516, 350, "body", 22, C.mist, "center")
  end
  if not editor.pad and ROWS[editor.i][2] == "emote" then
    A.col(C.ink, 0.9); g.rectangle("fill", 80, 498, 370, 48)
    for i = 1, 8 do K.wheel.emoji(d.emote, i, 104 + (i - 1) * 46, 522 - 3 * math.abs(math.sin(time * 4 + i)), 38) end
  end
  if editor.pad then
    panel(500, 110, 710, 90, C.snow, 0.98, 18)
    A.fit(d.name .. (time % 1 < 0.5 and "_" or " "), 520, 110, 670, 90, "display", 52, C.ink, "left")
    for k, ch in ipairs(PAD) do
      local x, y, on = 500 + ((k - 1) % 10) * 71, 220 + math.floor((k - 1) / 10) * 90, k == editor.k
      panel(x, y, 63, 78, on and C.sun or C.deep, 0.97, 12)
      A.fit(ch == " " and "space" or ch == "<" and "del" or ch, x + 3, y, 57, 78, ch == " " and "body" or ch == "<" and "body" or "display", (ch == " " or ch == "<") and 20 or 36, on and C.ink or C.snow)
      hit(x, y, 63, 78, function() editor.k = k; typeKey(ch) end)
    end
    hint(hint(hint(500, 628, "right", "Type"), 628, "bottom", "Delete"), 628, "top", "Done")
  else
    editor.top = math.max(0, math.min(#ROWS - SHOWN, math.max(editor.i - SHOWN + 1, math.min(editor.top, editor.i - 2))))
    for i = editor.top + 1, math.min(#ROWS, editor.top + SHOWN) do
      local row = ROWS[i]
      local y, on = 110 + (i - editor.top - 1) * 42.8, i == editor.i
      panel(500, y, 710, 39, on and C.sel or C.deep, 0.97, 10)
      A.fit(row[1], 526, y, 190, 40, "display", 25, on and C.ink or C.snow, "left")
      local val, why
      if row[2] == "kind" then val = d.a == A.PERSON and "A person" or "A character"
      elseif row[2] == "shuffle" then val = "Press to mix up a new look"
      else
        val = row[2] and A[row[3]][d[row[2]] or 1] or (d.name == "" and "Enter a name" or d.name)
        why = row[2] and F.locked(d, row[2], d[row[2]])
      end
      A.fit(why and val .. ": " .. why:lower() or val, 750, y, 380, 40, "body", 23, why and (on and C.ink or C.bad) or on and C.ink or C.mist, "center", 14)
      local sw = row[2] == "coat" and d.coat > 1 and A.finish[d.coat] or row[2] and A.person.swatch(row[2], d[row[2]] or 1)
      if sw then A.col(C.ink); g.circle("fill", 1172, y + 20, 13); A.col(sw); g.circle("fill", 1172, y + 20, 11) end
      if on and row[2] and row[2] ~= "shuffle" then A.col(C.ink); g.polygon("fill", 730, y + 20, 744, y + 10, 744, y + 30); g.polygon("fill", 1150, y + 20, 1136, y + 10, 1136, y + 30) end
      hit(500, y, 710, 40, function(x) editor.i = i; editor.msg = nil; if i == 1 then editor.pad = true else changeRow(x and x < 940 and -1 or 1) end end)
    end
    if #ROWS > SHOWN then                                  -- where you are in the list
      A.col(C.slate); g.rectangle("fill", 1222, 110, 6, 467); A.col(C.sun); g.rectangle("fill", 1222, 110 + 467 * editor.top / #ROWS, 6, 467 * SHOWN / #ROWS)
    end
    local x = hint(500, 628, "top", "Save")
    x = hint(x, 628, "bottom", "Cancel")
    if editor.prof then hint(x, 628, "left", "Delete profile") end
  end
  if editor.msg then A.text(editor.msg, 0, 590, 1280, "body", 25, C.sun, "center") end
end

----------------------------------------------------------------- options
function options.enter() options.i = 1 end
-- name, choices, the one that's on, what it means, and the heading it starts (if any)
local function optionRows()
  local vol = { S.VOLUMES[0], S.VOLUMES[1], S.VOLUMES[2], S.VOLUMES[3] }
  return {
    { "Challenge", P.LEVELS, P.level, ({ "Mostly easy, with a few to think about.", "Easy, medium and hard, building as you go.", "Nothing but the hard ones." })[P.level], "Questions" },
    { "Timer", { "Normal", "Relaxed" }, relaxed and 2 or 1, relaxed and "Twice as long to answer." or "Keep it moving." },
    { "Pace", { "Quick", "Normal", "Slow" }, pace, ({ "Straight into the next question.", "A pause to breathe and time to read.", "Plenty of time between questions." })[pace] },
    { "Pictures", P.PICS, P.pics, ({ "Words only.", "A picture or a tune now and then.", "Nearly half the questions have a picture or a tune." })[P.pics] },
    { "Music", vol, S.music + 1, "A new tune each round, faster and tenser towards the final.", "Sound" },
    { "Effects", vol, S.fx + 1, "Buttons, answers and jingles." },
    { "Host", { S.HOSTS[0], S.HOSTS[1], S.HOSTS[2] }, S.host + 1, S.host == 0 and "No voice, just the music and effects." or "Reads out rounds, categories, winners and names." },
    { "Resolution", { "720p", "1080p" }, hd and 2 or 1, "Drawing at " .. g.getWidth() .. " by " .. g.getHeight() .. ". Try 720p if it ever feels slow.", "Screen and controllers" },
    { "Rumble", { "Off", "On" }, K.rumbles() and 2 or 1, "A small shake when you answer, and a bigger one when it goes wrong." },
    { "Controllers", { I.nx and "Connect or change" or "Set up" }, 0, I.nx and "Connect or change controllers, up to 8." or "Teach the game how each one is held." },
  }
end
local function setOption(i, k)                             -- k counts from 1
  if i == 10 then S.play("ok"); return setupControllers() end
  if i == 9 then K.rumbles(k == 2); saveSettings(); S.play("move"); if k == 2 then K.rumble(1, 0.6, 0.25) end return end
  if i == 7 then S.hush(); S.host = k - 1; S.save(); S.play("move"); S.talk(4, 0.3, "hello"); return end
  if i == 8 then S.play("move"); if (k == 2) ~= hd then setDisplay(k == 2, true) end return end
  if i == 1 then K.setLevel(k) elseif i == 2 then relaxed = k == 2 elseif i == 3 then pace = k elseif i == 4 then P.pics = k
  elseif i == 5 then S.music = k - 1; S.save() else S.fx = k - 1; S.save() end
  if i < 5 then saveSettings() elseif not S.on then S.toggle() end
  S.play(i == 6 and "ok" or "move")
end
local function changeOption(d) local r = optionRows()[options.i]; setOption(options.i, (r[3] - 1 + d) % #r[2] + 1) end
function options.press(_, kind, v)
  if kind == "nav" then
    if v == "up" then options.i = (options.i - 2) % 10 + 1; S.play("move") elseif v == "down" then options.i = options.i % 10 + 1; S.play("move")
    elseif options.i < 10 then changeOption(v == "left" and -1 or 1) end
  elseif v == "right" then changeOption(1) elseif v == "bottom" then S.play("move"); go(modes) end
end
-- The box on the right of a settings screen: what the one you're on does.
local function explain(title, text, y, h)
  panel(870, y, 360, h, C.ink, 0.92, 18); A.col(C.sun); g.rectangle("fill", 870, y, 360, 6)
  A.fit(title, 896, y + 20, 310, 50, "display", 40, C.sun, "left", 18)
  A.fit(text, 896, y + 76, 310, 110, "body", 24, C.snow, "left", 15)
end
function options.draw()
  A.scene(time, 0.55); A.front(); header("Options")
  local rows, y = optionRows(), 104
  for i, r in ipairs(rows) do
    if r[5] then A.text(r[5], 54, y, 500, "body", 19, C.aurora); y = y + 25 end
    choice(50, y, 790, 41, r[1], r[2], r[3], options.i == i, function(k) options.i = i; setOption(i, k) end)
    y = y + 45
  end
  local r = rows[options.i]
  explain(r[1], r[4], 130, 490)
  if K.host.who() and options.i == 7 then                  -- meet the host
    A.spot(1050, 600, 300, 260, C.sun, 0.3); K.host.figure(K.host.who(), 1050, 594, 3.4, nil, time)
  elseif #seats > 0 then
    A.spot(1050, 600, 250, 220, C.aurora, 0.3)
    A.climber(1, 1050, 594, 2.7, options.i == 7 and S.talking() and "cheer" or nil, time)
  end
  hint(hint(50, 646, "right", options.i == 10 and "Open" or "Change"), 646, "bottom", "Back")
end

----------------------------------------------------------------- Step Up
-- A right answer takes you up as many steps as you picked, a wrong one takes you down as many.
-- There are no safe steps. The first player to reach the top wins there and then.
local function offerTrails()
  local cats = shuffle(P.categories())
  climb.trails = {}
  for d = 1, 3 do climb.trails[d] = { cat = cats[(d - 1) % #cats + 1], d = d } end
  climb.i = 1
end
-- How long to play: until somebody reaches the top, or for a number of rounds (highest wins).
local LENGTHS, HEIGHTS = { 0, 5, 10, 15, 20 }, { 8, 12, 15 }
climb.len, climb.high = 1, 2
local function rounds() return K.party.on and math.max(2, math.floor(16 / #seats)) or LENGTHS[climb.len] end            -- 0 is endless
function climb.load(text)
  local a, b = (text or ""):match("^(%d) (%d)")
  climb.len, climb.high = LENGTHS[tonumber(a)] and tonumber(a) or 1, HEIGHTS[tonumber(b)] and tonumber(b) or 2
end
function climb.enter()
  climb.phase, climb.row, climb.t, climb.turn, climb.round, climb.q = "setup", 3, 0, 1, 1, nil
  if K.party.on then climb.start() end                     -- a short climb, straight in
end
local function climbStart()
  A.TOP = K.party.on and 8 or HEIGHTS[climb.high]
  if not K.party.on then require("store").write("climb.txt", climb.len .. " " .. climb.high) end
  climb.turn, climb.round = 1, 1
  for _, s in ipairs(seats) do K.newLog(s); s.pos, s.shown, s.won, s.run, s.idle = 0, 0, false, 0, 0 end
  climb.phase = "choose"; climb.t = 0; offerTrails()
end
climb.start = climbStart
local function climbSet(d)
  if climb.row == 1 then climb.len = (climb.len - 1 + d) % #LENGTHS + 1 elseif climb.row == 2 then climb.high = (climb.high - 1 + d) % #HEIGHTS + 1 end
  S.play("move")
end
local function setupPress(kind, v)
  if climb.t < 0.15 then return end
  if kind == "nav" then
    if v == "up" then climb.row = (climb.row - 2) % 3 + 1; S.play("move") elseif v == "down" then climb.row = climb.row % 3 + 1; S.play("move")
    elseif climb.row < 3 then climbSet(v == "left" and -1 or 1) end
  elseif v == "right" then if climb.row == 3 then S.play("ok"); climbStart() else climbSet(1) end
  elseif v == "bottom" then S.play("move"); go(modes) end
end
local function drawSetup()
  A.scene(time, 0.2); A.front(); header("Step Up", "Right answers take you up. Wrong ones take you down just as far.")
  local n, on = rounds(), climb.row == 3
  local len = {}; for k, v in ipairs(LENGTHS) do len[k] = v == 0 and "Endless" or tostring(v) end
  choice(50, 130, 790, 66, "Rounds", len, climb.len, climb.row == 1, function(k) climb.row, climb.len = 1, k; S.play("move") end)
  choice(50, 212, 790, 66, "Steps to the top", { "8", "12", "15" }, climb.high, climb.row == 2, function(k) climb.row, climb.high = 2, k; S.play("move") end)
  A.fit((n == 0 and "The game goes on until someone reaches the top." or "Reach the top to win early. After " .. n .. " rounds, the highest player wins.") .. " " .. (#seats > 1 and "When it's not your turn, guess along: three right in a row takes you up a step." or ({ "It's a short climb.", "It's a good length for most games.", "It's a long, hard climb." })[climb.high]), 54, 288, 780, 66, "body", 24, C.mist, "left", 15)
  panel(50, 372, 400, 86, on and C.sel or C.deep, 0.97); A.text("Start", 50, 386, 400, "display", 48, on and C.ink or C.snow, "center")
  hit(50, 372, 400, 86, function() if climb.row == 3 then setupPress("face", "right") else climb.row = 3; S.play("move") end end)
  local top = HEIGHTS[climb.high]                          -- the climb you've picked, with everyone at the foot of it
  for k = 0, top do
    local x, y, w = 872 + k * 360 / (top + 1), 600 - k * 380 / top, 360 / (top + 1)
    local c = k == top and C.sun or A.pc[3]
    A.gradient(x, y, x + w - 1, y, x + w - 1, 640, x, 640, { c[1] * 0.45, c[2] * 0.45, c[3] * 0.5, 1 }, { c[1] * 0.35, c[2] * 0.35, c[3] * 0.4, 1 }, { 0.01, 0.03, 0.05, 1 }, { 0.01, 0.03, 0.05, 1 })
    A.col(c); g.rectangle("fill", x, y, w - 1, 5)
  end
  local k = math.floor(time * 1.6) % (top + 3)
  local f = k < top and math.max(0, (time * 1.6) % 1 * 1.6 - 0.6) or 0
  A.climber(1, 872 + (math.min(k + f, top) + 0.5) * 360 / (top + 1), 600 - math.min(k + math.min(1, f * 1.4), top) * 380 / top - math.sin(f * math.pi) * 10, 1.1, k >= top and "happy" or "walk", time)
  local w = math.min(150, 780 / #seats)                    -- everyone who's climbing
  for i = 1, #seats do
    local x = 440 + (i - (#seats + 1) / 2) * w
    A.climber(i, x, 596, math.min(1.7, w / 68), nil, time + i); A.fit(A.names[i], x - w / 2 + 3, 604, w - 6, 26, "display", 22, A.pc[i], "center", 10)
  end
  hint(hint(50, 646, "right", on and "Start" or "Change"), 646, "bottom", "Back")
end
-- While somebody plays, everyone else can guess too. It doesn't change that player's go, but
-- three right in a row takes the guesser up a step. A wrong guess, or none, starts them again.
-- You need a controller to yourself, or there'd be no telling who was guessing.
local RUN, GRACE = 3, 3                                     -- guesses in a row for a step; seconds to finish guessing
local function canGuess(i)
  return i ~= climb.turn and seats[i] and seats[i].dev ~= seats[climb.turn].dev and (seats[i].cpu or seatsOf(seats[i].dev) == 1)
end
local function climbAsk(d, cat)
  climb.guess, climb.lock, climb.bonus = {}, nil, {}
  local others = false
  for i = 1, #seats do others = others or canGuess(i) and not seats[i].cpu end
  climb.q = K.arm(P.draw(cat, d, 1, true), A.names[climb.turn] .. "'s question" .. (others and climb.round < 3 and ". Everyone else, guess too" or ""))
  climb.gain = d
  climb.phase, climb.left, climb.t = "ask", limit("climb"), 0
end
local function steps(n) return n .. (n == 1 and " step" or " steps") end
local function climbReveal(i)
  local s, q = seats[climb.turn], climb.q
  q.show, q.locked, climb.pick = true, i, { [climb.turn] = { i = i } }
  climb.phase, climb.t, climb.lock = "reveal", 0, nil
  climb.ok = i == q.correct
  K.tally(climb.turn, climb.ok, q.cat, i and limit("climb") - climb.left)
  local from = s.pos
  s.pos = math.max(0, math.min(A.TOP, from + (climb.ok and climb.gain or -climb.gain)))
  if climb.ok then
    S.play("right")
    if s.pos == A.TOP then
      s.won = true; climb.note = A.names[climb.turn] .. " reaches the top!"
    else
      climb.note = "Up " .. steps(s.pos - from)
      if s.pos >= A.TOP - 3 and from < A.TOP - 3 then S.talk(3, 0.8, "top") end      -- "One question from the top!"
    end
  else
    S.play("wrong")
    climb.note = (i and "" or "Out of time. ") .. (s.pos == from and "Still at the bottom" or "Down " .. steps(from - s.pos))
  end
  local up, top = {}, {}
  for k, o in ipairs(seats) do
    if canGuess(k) then
      local a = climb.guess[k]
      if a then climb.pick[k] = { i = a }; K.cheer(k, a == q.correct) end
      o.idle = a and 0 or o.idle + 1
      o.run = a == q.correct and o.run + 1 or 0
      if o.run >= RUN and not s.won then                    -- if the player has just won, it's over
        o.run, o.pos = 0, math.min(A.TOP, o.pos + 1); climb.bonus[k] = true; up[#up + 1] = A.names[k]
        if o.pos == A.TOP then o.won = true; top[#top + 1] = A.names[k] end
      end
    end
  end
  if #top > 0 then
    climb.note = table.concat(top, " and ") .. (#top == 1 and " guesses the way to the top!" or " guess their way to the top!")
  elseif #up > 0 then climb.note = climb.note .. ". Three in a row: " .. table.concat(up, ", ") .. " up 1" end
  if #up > 0 then FX.after(0.5, function() S.play("ok") end) end
end
-- The player has chosen. Anyone still thinking gets a few seconds, unless they haven't been joining in.
local function stillGuessing()
  for i, s in ipairs(seats) do if canGuess(i) and not s.cpu and not climb.guess[i] and s.idle < 2 then return true end end
end
local function climbLock(a)
  climb.lock = { i = a, left = GRACE }
  for i, s in ipairs(seats) do if s.cpu and canGuess(i) and not climb.guess[i] then climb.guess[i] = K.cpu.guess(climb.q) end end
  if stillGuessing() then K.buzz(climb.turn) else climbReveal(a) end
end
local function climbNext()
  local won = {}
  for i, s in ipairs(seats) do if s.won then won[#won + 1] = i end end
  if #won > 0 then return go(results, won, climb) end
  climb.turn = climb.turn + 1; climb.q = nil
  if climb.turn > #seats then
    climb.turn, climb.round = 1, climb.round + 1
    if rounds() > 0 and climb.round > rounds() then
      local top, win = -1, {}
      for i, s in ipairs(seats) do
        if s.pos > top then top, win = s.pos, { i } elseif s.pos == top then win[#win + 1] = i end
      end
      return go(results, win, climb, nil, nil, "Nobody reached the top, so the highest step wins")
    end
  end
  climb.phase, climb.t = "choose", 0; offerTrails()
end
-- After an answer, everyone who's moved goes up or down the stairs before the next turn.
local UP, DOWN = 0.40, 0.21                                 -- seconds for each step
local function climbMove()
  local moving = false
  for _, s in ipairs(seats) do if s.shown ~= s.pos then moving = true; s.from = s.shown end end
  if not moving then return climbNext() end
  climb.phase, climb.t, climb.rest = "move", 0, 0; S.play("whoosh")
end
local function topped()                                    -- somebody's just reached the top
  S.play("sting"); FX.shake(5)
  for k = 1, 5 do FX.after(k * 0.22, function() FX.firework(700 + k * 90, 90 + k % 2 * 70, k % 2 == 0 and C.sun or C.aurora, C.snow) end) end
end
local function climbWalk(dt)
  climb.t = climb.t + dt
  if climb.t < 0.35 then return end
  local moving, won = false, false
  for i, s in ipairs(seats) do
    won = won or s.won
    if s.shown ~= s.pos then
      local was, up = s.shown, s.pos > s.shown
      s.shown = up and math.min(s.pos, was + dt / UP) or math.max(s.pos, was - dt / DOWN)
      if s.shown == s.pos then
        if s.won then topped() else K.cheer(i, up); if not up then S.play("snow", 0.6); FX.shake(4); K.rumble(i, 0.5, 0.18) end end
      elseif math.floor(was) ~= math.floor(s.shown) or was == s.from then S.play("move", 0.8) end
      if s.shown ~= s.pos then moving = true end
    end
  end
  if not moving then climb.rest = climb.rest + dt; if climb.rest > (won and 2.4 or 0.55 + beat(0.35)) then climbNext() end end
end
function climb.update(dt)
  if climb.phase == "setup" then climb.t = climb.t + dt; return end
  if climb.phase == "move" then return climbWalk(dt) end
  if climb.phase == "ask" and K.waiting(climb.q, dt) then return end
  climb.t = climb.t + dt
  if climb.phase == "ask" and climb.lock then
    climb.lock.left = climb.lock.left - dt
    if climb.lock.left <= 0 or not stillGuessing() then climbReveal(climb.lock.i) end
  elseif climb.phase == "ask" then
    local before = math.ceil(climb.left); climb.left = climb.left - dt
    if climb.left < 3 and math.ceil(climb.left) ~= before and climb.left > 0 then S.play("tick") end
    if climb.left <= 0 then climbReveal(nil) end
  elseif climb.phase == "reveal" and climb.t > 3.2 then      -- straight to the winner
    for _, s in ipairs(seats) do if s.won then return climbMove() end end
  end
end
function climb.press(dev, kind, v, p)
  if climb.phase == "setup" then return setupPress(kind, v) end
  local me = seats[climb.turn]
  if climb.phase == "reveal" then
    if kind == "face" and v == "right" and climb.t > beat(1.4) then S.play("move"); climbMove() end
    return
  end
  if climb.phase == "move" then                            -- in a hurry
    if kind == "face" and v == "right" and climb.t > 0.5 then for _, s in ipairs(seats) do s.shown = s.pos end climbNext() end
    return
  end
  if dev ~= me.dev and dev ~= "touch" then
    local i = lastSeat(dev)
    if climb.phase == "ask" and climb.t > 0.05 and climb.q.wait <= 0 and i and canGuess(i) and not climb.guess[i] then
      local a = answerFrom(kind, v, p)
      if a then climb.guess[i] = a; K.buzz(i) end
    end
    return
  end
  if climb.phase == "choose" then
    if kind == "nav" then
      if v == "up" then climb.i = (climb.i - 2) % 3 + 1; S.play("move") elseif v == "down" then climb.i = climb.i % 3 + 1; S.play("move") end
    elseif v == "right" then local t = climb.trails[climb.i]; S.play("ok"); climbAsk(t.d, t.cat) end
  elseif climb.phase == "ask" and climb.t > 0.05 and climb.q.wait <= 0 and not climb.lock then
    local a = answerFrom(kind, v, p)
    if a then climbLock(a) end
  end
end
local function track()                    -- strip of players under the question
  panel(110, 548, 1060, 150, C.ink, 0.8, 20)
  local x0, x1, y = 170, 1100, 682
  A.col(C.slate); g.setLineWidth(6); g.line(x0, y, x1, y)
  for i = 0, A.TOP do
    local x = x0 + (x1 - x0) * i / A.TOP
    if i == A.TOP then A.col(C.sun); g.rectangle("fill", x - 14, y - 14, 28, 28)
    else A.col(C.mist); g.circle("fill", x, y, 5) end
  end
  for _, s in ipairs(seats) do if s.shown ~= s.pos then     -- where they're about to go
    local a, b = x0 + (x1 - x0) * s.shown / A.TOP, x0 + (x1 - x0) * s.pos / A.TOP
    A.col(b > a and C.good or C.hot, 0.6 + 0.4 * math.sin(time * 8)); g.setLineWidth(8); g.line(a, y, b, y); local d = b > a and 1 or -1; g.polygon("fill", b, y - 13, b, y + 13, b + d * 15, y)
  end end
  for i, s in ipairs(seats) do
    local now = i == climb.turn
    local mood = now and climb.q and climb.q.show and (climb.ok and "happy" or "sad")
    if not now then A.climber(i, x0 + (x1 - x0) * s.shown / A.TOP + (i - (#seats + 1) / 2) * 12, y, 0.85, climb.q.show and climb.guess[i] == climb.q.correct and "happy" or nil, time + i) end
    if now then climb.me = { i, x0 + (x1 - x0) * s.shown / A.TOP + (i - (#seats + 1) / 2) * 12, mood } end
  end
  A.climber(climb.me[1], climb.me[2], y, 1.05, climb.me[3], time)
end
-- Everyone who's guessing: locked in or not, and how many of the three they've got.
local function guessers(x1)
  local list = {}
  for i = 1, #seats do if canGuess(i) then list[#list + 1] = i end end
  local w = 66
  for k, i in ipairs(list) do
    local x, y, s, a, show = x1 - (#list - k + 1) * w, 556, seats[i], climb.guess[i], climb.q.show
    local ok = show and a == climb.q.correct
    A.col(a and A.pc[i] or C.slate, a and (show and not ok and 0.3 or 0.95) or 0.55); g.rectangle("fill", x, y, w - 6, 44, 6)
    A.fit(A.names[i], x + 4, y + 2, w - 14, 20, "body", 16, a and not (show and not ok) and C.ink or C.snow, "center", 9)
    local run = climb.bonus[i] and RUN or s.run
    for p = 1, RUN do
      A.col(C.ink, 0.75); g.circle("fill", x + 14 + (p - 1) * 16, y + 32, 7)
      if p <= run then local z = p == run and ok and 1 + 0.6 * math.max(0, 1 - climb.t * 2.5) or 1; A.col(climb.bonus[i] and C.sun or C.good); g.circle("fill", x + 14 + (p - 1) * 16, y + 32, 5.5 * z) end
    end
    if climb.bonus[i] then                                 -- a step up, floating off
      local z = math.min(1, climb.t / 0.5)
      A.text("+1", x - 10, y - 16 - 22 * z, w + 14, "display", 34, C.sun, "center", math.max(0, math.min(1, 3 - climb.t)))
    end
  end
  return x1 - #list * w
end
local function onStairs(big)                               -- everybody, whoever's turn it is in front
  for k = 1, #seats do
    local i = (climb.turn + k - 1) % #seats + 1
    local s = seats[i]
    local x, y = A.step(s.shown)
    local same = 0
    for j = 1, i - 1 do if seats[j].pos == s.pos then same = same + 1 end end
    local mood = i == climb.turn and climb.phase == "choose" and "cheer" or nil
    if climb.phase == "move" then
      local f = s.shown % 1
      if s.shown ~= s.pos and climb.t > 0.35 then
        local up = s.pos > s.shown
        mood = up and "walk" or "fall"
        y = y - math.sin(f * math.pi) * (up and 13 or 22)
        if up then local x0, y0 = A.step(math.floor(s.shown)); local h = math.min(1, f * 1.5); local _, y1 = A.step(math.floor(s.shown) + 1); y = y0 + (y1 - y0) * h - math.sin(f * math.pi) * 13 end
      elseif s.shown ~= s.pos then mood = s.pos > s.shown and "cheer" or "scared"
      elseif s.from and s.from ~= s.pos then mood = s.pos > s.from and "happy" or "sad" end
    end
    A.climber(i, x + (s.pos == 0 and s.shown == 0 and -same * 30 or same * 9), y + 2, i == climb.turn and 1.25 or 0.95, mood, time + i)
  end
end
function climb.draw()
  if climb.phase == "setup" then return drawSetup() end
  local s = seats[climb.turn]
  A.scene(time, climb.phase ~= "choose" and climb.phase ~= "move" and 0.35 or nil)
  if climb.phase == "move" then
    A.stairs(time); onStairs()
    local up = s.pos >= (s.from or 0)
    A.fit(A.names[climb.turn], 60, 120, 500, 90, "display", 82, A.pc[climb.turn], "left", 30)
    A.fit(climb.note, 62, 214, 480, 120, "display", 44, climb.ok and C.good or C.sun, "left", 20)
    return
  end
  if climb.phase == "choose" then
    A.stairs(time)
    onStairs()
    A.text("Round " .. climb.round .. (rounds() == 0 and ", until someone reaches the top" or climb.round == rounds() and ": the last one!" or " of " .. rounds()), 78, 626, 500, "body", 22, C.sun)
    A.climber(climb.turn, 100, 128, 1.4, nil, time)
    A.text(A.names[climb.turn] .. "'s turn", 178, 58, 400, "display", 50, A.pc[climb.turn])
      for i, t in ipairs(climb.trails) do
        local on, y = i == climb.i, 160 + (i - 1) * 124
        local x = on and 72 or 60
        panel(x, y, 460, 108, on and C.sel or C.deep, 0.97, 20)
        A.col(catColor(t.cat)); g.rectangle("fill", x, y, 16, 108, 8)
        A.fit(t.cat, x + 36, y + 10, 290, 54, "display", 34, on and C.ink or C.snow, "left", 18)
        A.text(({ "Easier", "Medium", "Harder" })[i], x + 36, y + 66, 200, "body", 23, on and C.pine or C.mist)
        A.text("+" .. i, x + 316, y + 8, 120, "display", 50, on and C.ink or C.sun, "right")
        A.text("or down " .. i, x + 316, y + 66, 120, "body", 22, on and C.ink or C.hot, "right")
        hit(x, y, 460, 108, function() if K.touch.mine(climb.turn) then climb.i = i; climb.press("touch", "face", "right") end end)
      end
      hint(70, 556, "right", "Pick this one")
      A.text(K.touch.say("Up and down to choose", "Or tap one to pick it"), 300, 563, 330, "body", 20, C.snow)
  else
    drawQuestion(climb.q, climb.left, limit("climb"), climb.pick)
    track()
    if climb.phase == "reveal" then
      A.fit(climb.note, 140, 554, guessers(980) - 156, 48, "display", 30, climb.ok and C.good or C.sun, "left", 15)
      hint(990, 556, "right", "Continue")
    else
      local w = guessers(1146) - 156
      if climb.lock then A.fit("Locked in. Last guesses: " .. math.ceil(math.max(0, climb.lock.left)), 140, 554, w, 48, "display", 30, C.sun, "left", 15)
      else A.fit(A.names[climb.turn] .. ": up " .. steps(climb.gain) .. " or down " .. climb.gain, 140, 554, w, 48, "display", 30, A.pc[climb.turn], "left", 15) end
    end
  end
end

----------------------------------------------------------------- Blackout
function avalanche.enter()
  for _, s in ipairs(seats) do K.newLog(s); s.pos, s.shown, s.out = 4, 4, nil end
  avalanche.snow, avalanche.snowShown, avalanche.n = 0, 0, 0
  avalanche.ask(); S.hush(); S.talk(3, 0.4, "dark")
end
function avalanche.ask()
  avalanche.n = avalanche.n + 1
  local n = avalanche.n
  avalanche.q = K.arm(P.draw(nil, n <= 4 and 1 or n <= 9 and 2 or 3), "Question " .. n)
  avalanche.phase, avalanche.left, avalanche.t, avalanche.pick, avalanche.order = "ask", limit("avalanche"), 0, {}, 0
end
local function alive() local n = 0; for _, s in ipairs(seats) do if not s.out then n = n + 1 end end return n end
local function avReveal()
  local av = avalanche
  av.phase, av.t, av.q.show = "reveal", 0, true
  local fastest
  for i, s in ipairs(seats) do if not s.out then
    local p = av.pick[i]
    s.ok = p and p.i == av.q.correct
    K.tally(i, s.ok, av.q.cat, p and p.at)
    if s.ok then
      s.pos = s.pos + 2
      if not fastest or p.o < av.pick[fastest].o then fastest = i end
    end
  end end
  if fastest then seats[fastest].pos = seats[fastest].pos + 1; av.fast = fastest else av.fast = nil end
  local missed = false
  for _, s in ipairs(seats) do if not s.out and not s.ok then missed = true end end
  S.verdict(fastest ~= nil, missed, alive())
  av.rush = av.n <= 3 and 1 or av.n <= 8 and 2 or 3
  av.moved = false
end
local function avSnow()
  local av = avalanche
  av.moved = true; av.snow = av.snow + av.rush; S.play("snow"); FX.shake(5)
  for k = 0, 5 do FX.after(k * 0.05, function() FX.burst(256 + k * 8, 600 + k * 14, C.sun, { n = 7, speed = 260, life = 0.6, size = 6, shape = "spark", angle = -0.3, spread = 1.6 }) end) end
  for i, s in ipairs(seats) do if not s.out and s.pos <= av.snow then s.out = av.n; S.talk(3, 0.5, K.called(i), "out") end end
end
local function avNext()
  local av = avalanche
  if alive() <= 1 or av.n >= LAST_ROUND then
    local win, bestS = {}, nil
    for i, s in ipairs(seats) do
      local v = (s.out or 999) * 1000 + s.pos
      if not bestS or v > bestS then bestS, win = v, { i } elseif v == bestS then win[#win + 1] = i end
    end
    return go(results, win, avalanche)
  end
  av.ask()
end
function avalanche.update(dt)
  local av = avalanche
  for _, s in ipairs(seats) do s.shown = s.shown + (s.pos - s.shown) * math.min(1, dt * 4) end
  av.snowShown = av.snowShown + (av.snow - av.snowShown) * math.min(1, dt * 3)
  if av.phase == "ask" and K.waiting(av.q, dt) then return end
  av.t = av.t + dt
  if av.phase == "ask" then
    local before = math.ceil(av.left); av.left = av.left - dt
    if av.left < 3 and math.ceil(av.left) ~= before and av.left > 0 then S.play("tick") end
    if av.left <= 0 then avReveal() end
  elseif not av.moved and av.t > 1.4 then avSnow()
  elseif av.moved and av.t > 3.4 + K.beat(3) then avNext() end
end
function avalanche.press(dev, kind, v, p)
  local av = avalanche
  if av.phase == "reveal" then
    if kind == "face" and v == "right" and av.moved and av.t > 2.4 then avNext() end
    return
  end
  if av.q.wait > 0 or av.t < 0.05 then return end
  local a = answerFrom(kind, v, p)
  if not a then return end
  for i, s in ipairs(seats) do
    if s.dev == dev and not s.out and not av.pick[i] then
      av.order = av.order + 1; av.pick[i] = { i = a, o = av.order, at = limit("avalanche") - av.left }; K.buzz(i)
      if av.order == alive() then avReveal() end
      return
    end
  end
end
function avalanche.draw()
  local av = avalanche
  A.scene(time, 0.35)
  drawQuestion(av.q, av.left, limit("avalanche"), av.pick)
  g.setScissor(view.x + 110 * view.s, view.y + 548 * view.s, 1060 * view.s, 150 * view.s)
  A.gradient(110, 548, 1170, 548, 1170, 698, 110, 698, { 0.05, 0.16, 0.22, 1 }, { 0.10, 0.28, 0.34, 1 }, { 0.05, 0.13, 0.17, 1 }, { 0.02, 0.06, 0.09, 1 })
  local gap = 4
  for _, s in ipairs(seats) do if not s.out then gap = math.max(gap, s.shown - av.snowShown) end end
  local unit = 860 / (gap + 2)
  local front = 250
  local function sx(p) return front + (p - av.snowShown) * unit end
  local function sy() return 676 end
  for p = math.floor(av.snowShown) - 4, math.ceil(av.snowShown + 900 / unit) + 1 do      -- a lamp on every step
    local x = sx(p)
    local lit = p > av.snowShown + 0.05
    local soon = p <= av.snow + (av.phase == "ask" and (av.n <= 3 and 1 or av.n <= 8 and 2 or 3) or 0)
    local k = lit and (soon and 0.55 + 0.45 * math.sin(time * 17 + p) or 1) or 0
    if k > 0 then local w = math.min(60, unit * 0.48); A.gradient(x - 7, 602, x + 7, 602, x + w, 686, x - w, 686, { 1, 0.85, 0.5, 0.42 * k }, { 1, 0.85, 0.5, 0.42 * k }, { 1, 0.8, 0.4, 0 }, { 1, 0.8, 0.4, 0 }) end
    A.col(k > 0 and (soon and C.hot or C.sun) or C.slate, 0.4 + 0.6 * k); g.circle("fill", x, 599, 7)
  end
  A.col(C.ink); g.rectangle("fill", 110, 686, 1060, 12)
  local rows = #seats > 4 and 2 or 1                       -- a crowd stands in two rows, the back one drawn first
  local per = math.ceil(#seats / rows)
  local space = math.min(44, unit * 0.86 / per)
  for row = rows, 1, -1 do for i, s in ipairs(seats) do if not s.out and (i - 1) % rows + 1 == row then
    local x = sx(s.shown) + (math.ceil(i / rows) - (per + 1) / 2) * space + (row - 1) * space * 0.5
    local deep = (row - 1) * 24
    local soon = s.pos <= av.snow + (av.phase == "ask" and (av.n <= 3 and 1 or av.n <= 8 and 2 or 3) or av.moved and 0 or av.rush)      -- the dark's about to get them
    local mood = s.pos - s.shown > 0.06 and "walk" or av.q.show and (not av.moved and (s.ok and not soon and "happy" or soon and "scared" or "sad") or s.pos - av.snow <= 1 and "scared" or nil) or soon and "scared" or nil
    A.climber(i, x, sy(x) + 4 - deep, 1 - deep * 0.005, mood, time + i)
  end end end
  g.setColor(0.004, 0.010, 0.018); g.rectangle("fill", 110, 592, front - 150, 106)
  A.gradient(front - 40, 592, front + 26, 592, front + 26, 698, front - 40, 698, { 0.004, 0.010, 0.018, 1 }, { 0.004, 0.010, 0.018, 0 }, { 0.004, 0.010, 0.018, 0 }, { 0.004, 0.010, 0.018, 1 })
  local lost = 0
  for i, s in ipairs(seats) do if s.out == av.n and av.moved and av.t < 2.6 then      -- running, but not fast enough
    local k = math.max(0, math.min(1, (av.t - 1.4) / 1.2)); A.climber(i, front + 16 + (i % 3) * 14 - k * k * 110, 680, 1, "run", time + i)
  elseif s.out then lost = lost + 1; A.climber(i, 108 + lost * 32, 686, 0.62, "sad", time + i) end end
  g.setScissor()
  if av.phase == "reveal" then
    local note = not av.fast and "Nobody got it. Here comes the dark!" or A.names[av.fast] .. (alive() > 1 and " was quickest: one bonus step" or " got it")
    if av.moved then
      local gone = {}
      for i, s in ipairs(seats) do if s.out == av.n then gone[#gone + 1] = A.names[i] end end
      if #gone > 0 then note = "Left in the dark: " .. table.concat(gone, " and ") end
    end
    A.text(note, 300, 556, 640, "display", 26, C.sun)
    if av.moved and av.t > 2.4 then hint(1000, 552, "right", "Continue") end
  else
    A.text("Question " .. av.n .. (#seats > 6 and "" or ": everyone answer!"), 300, 556, 300, "display", 26, C.snow)
    -- who's answered: easier to read here than over a crowd of heads
    local w = math.min(100, 560 / #seats)
    for i, s in ipairs(seats) do
      local x, done = 1160 - (#seats - i + 1) * w, av.pick[i]
      A.col(done and C.sun or C.ink, s.out and 0.25 or done and 1 or 0.7); g.rectangle("fill", x + 2, 554, w - 4, 26, 4)
      A.fit(A.names[i], x + 6, 554, w - (done and 28 or 12), 26, "display", 20, s.out and C.slate or done and C.ink or A.pc[i], done and "left" or "center", 9)
      if done then A.tick(x + w - 14, 567, 9, C.ink) end
    end
  end
end

----------------------------------------------------------------- Three Strikes (solo)
-- With more than one person signed in, ask who's playing first. K.alone is whoever it is, so
-- that only their question history and stats are used.
local function people() local o = {}; for i, s in ipairs(seats) do if not s.cpu then o[#o + 1] = i end end return o end
local function soloStart(i)
  solo.who, K.alone = i, i
  solo.ropes, solo.height, solo.n, solo.streak = ROPES, 0, 0, 0
  K.newLog(seats[i])
  solo.ask()
end
function solo.enter(again)
  solo.list = people()
  if #solo.list < 2 then return soloStart(solo.list[1] or 1) end
  solo.phase, solo.t, solo.n, solo.ropes, solo.q, K.alone = "who", 0, 0, ROPES, nil, nil
  solo.at = 1
  for k, i in ipairs(solo.list) do if i == solo.who then solo.at = k end end      -- whoever played last
end
function solo.ask()
  solo.n = solo.n + 1
  solo.q = K.arm(P.draw(nil, solo.n <= 5 and 1 or solo.n <= 12 and 2 or 3), "Question " .. solo.n)
  solo.phase, solo.left, solo.t, solo.pick = "ask", limit("solo"), 0, nil
end
local function soloReveal(i)
  local q = solo.q
  q.show, solo.phase, solo.t, solo.pick = true, "reveal", 0, { { i = i } }
  solo.ok = i == q.correct; K.tally(solo.who, solo.ok, q.cat, i and limit("solo") - solo.left)
  if solo.ok then
    solo.streak = solo.streak + 1
    local speed = math.max(0, solo.left) / limit("solo")
    local gain = math.floor(q.d * 100 * (0.5 + 0.5 * speed) / 10 + 0.5) * 10 + math.min(5, solo.streak - 1) * 20
    solo.height = solo.height + gain
    solo.note = "Plus " .. gain .. (solo.streak > 1 and "  (" .. solo.streak .. " in a row)" or ""); S.play("right")
  else
    solo.streak, solo.ropes = 0, solo.ropes - 1
    FX.shake(8); FX.burst(640 + (ROPES - solo.ropes) * 62, 659, C.bad, { n = 22, speed = 300, life = 0.7, shape = "spark" })
    solo.note = (i and "" or "Out of time. ") .. (solo.ropes > 0 and "Strike " .. ROPES - solo.ropes .. "!" or "Strike three. You're out!"); S.play("wrong"); S.talk(3, 0.7, "strike" .. ROPES - solo.ropes)
  end
end
function solo.update(dt)
  if solo.phase == "who" then solo.t = solo.t + dt; return end
  if solo.phase == "ask" and K.waiting(solo.q, dt) then return end
  solo.t = solo.t + dt
  if solo.phase == "ask" then
    local before = math.ceil(solo.left); solo.left = solo.left - dt
    if solo.left < 3 and math.ceil(solo.left) ~= before and solo.left > 0 then S.play("tick") end
    if solo.left <= 0 then soloReveal(nil) end
  end
end
local function soloPick(k) S.play("ok"); soloStart(solo.list[k]) end
function solo.press(dev, kind, v, p)
  if solo.phase == "who" then
    if kind == "nav" then
      local d = (v == "right" or v == "down") and 1 or -1
      solo.at = (solo.at - 1 + d) % #solo.list + 1; S.play("move")
    elseif v == "right" and solo.t > 0.15 then soloPick(solo.at)
    elseif v == "bottom" then S.play("move"); go(modes) end
    return
  end
  if dev ~= "touch" and dev ~= seats[solo.who].dev then return end      -- only the person playing
  if solo.phase == "reveal" then
    if kind == "face" and v == "right" and solo.t > beat(1.4) then
      if solo.ropes == 0 then
        local rec = solo.height > best
        if rec then best = solo.height; require("store").write("best.txt", tostring(best)) end
        go(results, { solo.who }, solo, solo.height, rec)
      else S.play("move"); solo.ask() end
    end
  elseif solo.t > 0.05 and solo.q.wait <= 0 then
    local a = answerFrom(kind, v, p)
    if a then soloReveal(a) end
  end
end
-- Choosing one person from everyone signed in. pick(k) is called when one's tapped.
function K.drawWho(list, at, title, sub, note, pick)
  A.scene(time, 0.2); A.front()
  A.text(title, 0, 40, 1280, "display", 72, C.snow, "center")
  A.text(sub, 0, 130, 1280, "body", 26, C.mist, "center")
  local n = #list
  local w = math.min(250, 1180 / n)
  for k, i in ipairs(list) do
    local x, on = 640 + (k - (n + 1) / 2) * w, k == at
    panel(x - w / 2 + 8, 200, w - 16, 340, on and C.sel or C.deep, 0.96, 18)
    A.climber(i, x, 440, math.min(on and 2.7 or 2.2, w / 62), on and "cheer" or nil, time + i)
    A.fit(A.names[i], x - w / 2 + 18, 462, w - 36, 56, "display", 40, on and C.ink or A.pc[i], "center", 14)
    hit(x - w / 2 + 8, 200, w - 16, 340, function() pick(k) end)
  end
  A.text(note, 0, 560, 1280, "body", 26, C.sun, "center")
  hint(hint(470, 626, "right", "Play"), 626, "bottom", "Main menu")
end
function solo.draw()
  if solo.phase == "who" then
    return K.drawWho(solo.list, solo.at, "Who's playing?", "Three Strikes is for one player. " .. K.touch.say("Left and right to choose.", "Tap whoever's playing."), best > 0 and "Score to beat: " .. best or "No record yet",
      function(k) solo.at = k; soloPick(k) end)
  end
  A.scene(time, math.min(0.7, 0.2 + solo.n * 0.02))
  drawQuestion(solo.q, solo.left, limit("solo"), solo.pick)
  panel(110, 548, 1060, 150, C.ink, 0.8, 20)
  A.climber(solo.who, 180, 684, 1.7, solo.q.show and (solo.ok and "happy" or "sad"), time)
  A.text(solo.height .. " points", 260, 566, 400, "display", 58, C.snow)
  A.text(best > 0 and "Score to beat: " .. best or "No record yet", 262, 640, 400, "body", 22, C.mist)
  for i = 1, ROPES do
    local x, gone = 640 + i * 62, i <= ROPES - solo.ropes
    A.col(gone and C.bad or C.ink, gone and 1 or 0.7); g.rectangle("fill", x - 25, 634, 50, 50, 3)
    A.cross(x, 659, 26, gone and C.snow or C.slate)
  end
  A.text("Strikes", 560, 644, 110, "body", 22, C.mist)
  if solo.phase == "reveal" then
    A.text(solo.note, 560, 570, 420, "display", 26, solo.ok and C.good or C.sun)
    hint(1000, 562, "right", "Continue")
  end
end

----------------------------------------------------------------- pause
local function pausePress(dev, kind, v)
  if paused.lost then                          -- a controller dropped out mid-game
    local free = seatsOf(dev) == 0
    if dev == "touch" then return end
    if kind == "start" then setupControllers()
    elseif kind == "face" and free then
      for _, s in ipairs(seats) do if s.dev == paused.lost then s.dev = dev end end
      S.play("join"); paused = nil
    elseif kind == "face" and v == "bottom" then paused = nil; go(title) end
    return
  end
  local list = K.pauseRows()
  if kind == "start" then paused = nil; S.play("ok"); return end
  if paused.page then                                      -- how to play, or are you sure?
    if kind ~= "face" then return end
    if paused.page == "leave" and v == "right" then paused = nil; S.stop("pipes"); S.stop("win"); S.hush(); S.play("move"); go(modes)
    elseif v == "right" or v == "bottom" then paused.page = nil; S.play("move") end
    return
  end
  if kind == "nav" then
    if v == "up" or v == "down" then paused.i = ((paused.i or 1) - 1 + (v == "up" and -1 or 1)) % #list + 1; S.play("move")
    else local r = list[paused.i or 1]; if r.turn then r.turn(v == "left" and -1 or 1) end end
  elseif v == "right" then local r = list[paused.i or 1]; if r.go then r.go() else r.turn(1) end
  elseif v == "bottom" then paused = nil; S.play("ok") end
end
-- What each game is about, for the pause menu.
local GUIDE = {
  [climb] = { "Step Up", "On your turn, pick a category worth 1, 2 or 3 steps.", "Get it right and you climb. Get it wrong and you fall just as far.", "When it isn't your turn, guess along. Three right in a row takes you up a step.", "First to the top wins." },
  [avalanche] = { "Blackout", "Everyone answers at once, and right answers move you ahead.", "The quickest right answer gets one step extra.", "The dark keeps coming, and it speeds up. If it reaches you, you're out.", "The last one in the light wins." },
  [solo] = { "Three Strikes", "Keep answering for as long as you can.", "Quick answers and streaks score more.", "Three wrong answers and it's over." },
  [picture] = { "Picture This", "Twelve pictures and tunes. Everyone answers at once, or in turn if you're sharing.", "Some start blurred or in shadow and get clearer. Guess early for more points.", "The last three count double." },
  [K.brain] = { "Brain Race", "Everyone has their own panel and their own speed.", "Three right in a row makes the next ones harder, and worth more.", "Points are the same on every level, so pick the one that's fair for you.", "First to the target wins." },
  [K.test] = { "Brain Test", "Five puzzles, one after the other, against the clock.", "They get harder as you get them right.", "You'll get a score and a grade at the end." },
  [K.potato] = { "Hot Potato", "Answer right to pass the bomb. Get it wrong and you keep it.", "Nobody knows how long the fuse is.", "If it blows while you're holding it, you lose a life. The last one standing wins." },
  [K.wager] = { "Wager", "You see the category first, then you bet.", "Bets are secret until everyone's in.", "Get it right to win your bet. Get it wrong and you lose it.", "Most points after eight questions wins." },
  [K.boss] = { "Boss Battle", "You're all on one team. Right answers hit the monster, and fast ones hit harder.", "Wrong answers cost you a heart, and every fourth question can cost two.", "Knocked out? Your next right answer gets you back up.", "Three right in a row gives a heart to whoever needs it most." },
  [K.buzzer] = { "Buzzer Battle", "The question appears a word at a time. Press any button to buzz.", "Then you've six seconds to pick the answer.", "It's worth 300 at the first word and 100 by the last, so buzz early if you dare.", "Get it wrong and you lose 100 and you're locked out. The last three count double." },
  [K.timeline] = { "Timeline", "Four things that happened, one on each button.", "Press them in order, earliest first. Press one again to take it back.", "You get 50 for each one in the right place, and up to 200 more if they all are.", "The last round counts double." },
  [K.higher] = { "Higher or Lower", "You can see the first number. Is the next one higher or lower?", "Press the top button for higher, or the bottom one for lower.", "Right answers are worth 100, then 200, 300, 400 and 500 as your streak grows. A miss starts it again.", "On your own, you've three lives and a best score to beat." },
  [K.onecat] = { "One Category", "Every question comes from the category you picked.", "Everyone answers at once, or in turn if you're sharing a controller.", "Harder questions and faster answers score more. The last three count double.", "On your own, there's a best score for every category." },
  [K.crowd] = { "Phone Party", "Scan the code with a phone on the same Wi-Fi. There's no app to install.", "The question's on the TV, and the answers are on your phone.", "A right answer scores up to 1,000. The quicker, the better.", "Each one in a row adds 100 more, up to 500. The last question counts double." },
  [K.party] = { "Party Night", "Different games in a row, on one scoreboard.", "First place gets 10 party points, then 7, 5, 4, 3, 2 and 1.", "The last game counts double." },
}
local SHOWGUIDE = { "The Big Show", "Every round scores points, and enough points win you a coloured square.", "The square is the colour of the category that took you over the line.", "Before the final you can hold up to four. Then it's one race for each category.", "Fill your box to win. If nobody does, the most squares wins." }
function K.guide(s) return GUIDE[s] or SHOWGUIDE end
function K.pauseRows()
  local function vol(k, d) S[k] = math.max(0, math.min(3, S[k] + d)); S.save(); if not S.on then S.toggle() end S.play("ok") end
  return {
    { "Keep playing", go = function() paused = nil; S.play("ok") end },
    { "How to play", go = function() paused.page = "how"; S.play("move") end },
    { "Music", S.on and S.VOLUMES[S.music] or "Off", turn = function(d) vol("music", d) end },
    { "Effects", S.on and S.VOLUMES[S.fx] or "Off", turn = function(d) vol("fx", d) end },
    { "Controllers", go = setupControllers },
    { K.party.on and "Leave Party Night" or "Leave this game", go = function() paused.page = "leave"; S.play("move") end },
  }
end
local function drawPause()
  hits = {}
  A.col(C.ink, paused.lost and 0.965 or 0.9); g.rectangle("fill", 0, 0, 1280, 720)
  if paused.lost then
    hit(0, 0, 1280, 720, function() for _, s in ipairs(seats) do if s.dev == paused.lost then s.dev = K.touch.FINGER end end S.play("join"); paused = nil end)
    local ph = K.phones.byDev(paused.lost)
    A.text(ph and ph.name .. "'s phone dropped out" or "Controller lost", 0, 220, 1280, "display", 72, C.snow, "center")
    A.text(ph and "Wake it up and it should come straight back. Or pick up a spare controller and press any button." or "Reconnect it, or pick up a spare, and press any button. Plus or minus opens setup.", 0, 330, 1280, "body", 28, C.snow, "center")
    A.text("Or tap here to carry on with the touch screen.", 0, 380, 1280, "body", 28, C.sun, "center")
    return
  end
  if paused.page == "how" then
    local q = K.guide(state)
    panel(240, 90, 800, 540, C.deep, 0.98, 20); A.col(C.sun); g.rectangle("fill", 240, 90, 800, 6)
    A.fit(q[1], 280, 112, 720, 76, "display", 62, C.sun, "left", 24)
    for i = 2, #q do
      local y = 206 + (i - 2) * 88
      A.col(C.aurora); g.rectangle("fill", 280, y + 4, 40, 40, 4); A.text(tostring(i - 1), 280, y + 2, 40, "display", 32, C.ink, "center")
      A.fit(q[i], 344, y - 6, 656, 70, "body", 26, C.snow, "left", 18)
    end
    hint(280, 572, "bottom", "Back")
    return
  elseif paused.page == "leave" then
    panel(340, 220, 600, 270, C.deep, 0.98, 20); A.col(C.hot); g.rectangle("fill", 340, 220, 600, 6)
    A.text(K.party.on and "Leave Party Night?" or "Leave this game?", 340, 246, 600, "display", 52, C.snow, "center")
    A.text("You'll lose your place. Profiles and stats are kept.", 370, 324, 540, "body", 24, C.mist, "center")
    hint(hint(420, 414, "right", "Leave"), 414, "bottom", "Keep playing")
    return
  end
  paused.t = paused.t or time
  local k = out3((time - paused.t) / 0.25)
  panel(360, 60 + (1 - k) * 40, 560, 600, C.deep, 0.98 * k, 20)
  A.text("Paused", 360, 72 + (1 - k) * 40, 560, "display", 66, C.snow, "center", k)
  for i, r in ipairs(K.pauseRows()) do
    local kk = out3((time - paused.t - i * 0.04) / 0.25)
    local x, y, on = 400 + (1 - kk) * 60, 160 + (i - 1) * 74, i == (paused.i or 1)
    panel(x, y, 480, 62, on and C.sel or C.ink, 0.95 * kk, 14)
    if kk > 0.5 then
      A.fit(r[1], 426, y, r[2] and 200 or 430, 62, "display", 34, on and C.ink or C.snow, "left")
      if r[2] then
        A.fit(r[2], 670, y, 150, 62, "body", 26, on and C.ink or C.snow, "center")
        A.col(on and C.ink or C.sun); g.polygon("fill", 664, y + 22, 664, y + 40, 652, y + 31); g.polygon("fill", 826, y + 22, 826, y + 40, 838, y + 31)
      end
    end
    hit(400, y, 480, 62, function(px) paused.i = i; if r.go then r.go() else r.turn(px and px < 745 and -1 or 1) end end)
  end
  hint(hint(400, 612, "right", "Choose"), 612, "bottom", "Keep playing")
end

----------------------------------------------------------------- music
-- Which track to play, and how fast. The show gives each round its own track. The other games
-- move from a cheerful one to a tense one, then to the final's, and never back down.
local PATH = { [climb] = { "r2", "r3", "final" }, [avalanche] = { "r3", "r4", "final" }, [solo] = { "r1", "r4", "final" }, [picture] = { "r1", "r3", "final" }, [K.brain] = { "r2", "r4", "final" }, [K.test] = { "r2", "r3", "r4" },
  [K.potato] = { "r3", "r4", "final" }, [K.wager] = { "r2", "r4", "final" }, [K.party] = { "r1", "r1", "r2" }, [K.boss] = { "r3", "r4", "final" },
  [K.buzzer] = { "r2", "r4", "final" }, [K.timeline] = { "r1", "r3", "final" }, [K.higher] = { "r2", "r3", "final" }, [K.onecat] = { "r1", "r3", "final" }, [K.crowd] = { "r2", "r4", "final" } }
local function music()
  local x
  if state == climb then
    x = climb.phase == "setup" and 0 or rounds() > 0 and climb.round / rounds() * 0.9 or math.min(0.6, climb.round / 30)
    if climb.phase ~= "setup" then for _, s in ipairs(seats) do x = math.max(x, s.pos / A.TOP) end end
  elseif state == avalanche then
    x = avalanche.n / LAST_ROUND
    for _, s in ipairs(seats) do if not s.out and s.pos - avalanche.snow <= 2 then x = x + 0.1 end end
  elseif state == solo then x = solo.n / 20 + (ROPES - solo.ropes) * 0.2
  elseif state == picture then x = picture.n / picture.LENGTH * 0.95
  elseif state == K.brain then
    x = 0; if K.brain.phase ~= "setup" then for _, s in ipairs(seats) do x = math.max(x, (s.pts or 0) / K.brain.goal()) end end
  elseif state == K.test then if K.test.phase == "done" then return "win", 1 end x = (K.test.n or 0) / 5.2
  elseif state.heat01 and state ~= K.party then x = state.heat01()
  elseif state == K.party then
    if K.party.phase == "setup" then return "menu", 1 elseif K.party.phase == "final" then return "win", 1 end
    return "r1", 1
  elseif state == results then return "win", 1
  else return K.show.music(state) end
  if x < 0.12 then state.heat = 0 end                      -- a new game
  state.heat = math.max(state.heat or 0, math.min(1, x))
  local part = state.heat < 0.4 and 1 or state.heat < 0.72 and 2 or 3
  local from = ({ 0, 0.4, 0.72 })[part]
  return PATH[state][part], 1 + (part == 3 and 0.1 or 0.05) * (state.heat - from) / (part == 3 and 0.28 or 0.4)
end
K.music = music

----------------------------------------------------------------- LÖVE callbacks
K.A, K.I, K.P, K.S, K.C, K.g = A, I, P, S, C, g
K.go, K.hit, K.hint, K.panel, K.drawQuestion, K.answerFrom = go, hit, hint, panel, drawQuestion, answerFrom
K.shuffle, K.catColor, K.setColors = shuffle, catColor, setColors
K.title, K.lobby, K.modes, K.packs, K.results, K.cats, K.stats = title, lobby, modes, packs, results, cats, stats
K.editor, K.options, K.climb, K.avalanche, K.solo, K.picture = editor, options, climb, avalanche, solo, picture
K.FX, K.limit, K.flag = FX, limit, flag
K.header, K.choice, K.explain, K.view = header, choice, explain, view
K.F, K.view, K.MAX, K.POSN, K.dress, K.seatsOf, K.lastSeat, K.setupControllers = F, view, MAX, POSN, dress, seatsOf, lastSeat, setupControllers
function K.seats() return seats end
-- How the host says a player's name: the name itself if it was recorded, or their character.
function K.called(i)
  local n = "n_" .. (A.names[i] or ""):lower()
  if S.has(n) then return n end
  local w = "n_" .. (A.names[i] or ""):lower():match("^[%w']*")
  if S.has(w) then return w end
  local L = A.looks[i] or A.defaults[i]
  return "k_" .. A.animals[L.a]
end
function K.setSeats(t) seats = t end
function K.best() return best end
function K.pair() if NATIVE.ready and not NATIVE.attached() then S.play("ok"); pairing = 1 return true end end
function K.settings() return relaxed and "Relaxed" or "Normal", ({ "Quick", "Normal", "Slow" })[pace], hd and "1080p" or "720p" end
function P.players()
  local o = {}
  if state == solo and K.alone and seats[K.alone] then local p = seats[K.alone].prof; return { p and p.name or "*" } end
  for _, s in ipairs(seats) do if not s.cpu then o[#o + 1] = s.prof and s.prof.name or "*" end end
  return #o > 0 and o or { "*" }
end
function K.time() return time end
function K.relax() return relaxed and 2 or 1 end
function K.setPics(d) P.pics = (P.pics - 1 + d) % 3 + 1; saveSettings() end
function P.canHear() return S.on and S.fx > 0 end
function K.setLevel(l) P.level = l; saveSettings() end
K.media = require("media")(K)
K.wheel = require("wheel")(K)
K.host = require("host")(K)
I.block = K.wheel.busy
K.cpu = require("cpu")(K)
function K.now() return state end
function K.isPaused() return paused ~= nil or notice ~= nil end
K.phones = require("phones")(K)
K.touch = require("touch")(K, {
  state = function() return state end, hits = function() return hits end,
  at = function(x, y) return (x - view.x) / view.s, (y - view.y) / view.s end,
  covered = function() return paused or notice end,
  emojis = function() return not paused and not notice and (K.inGame[state] or state == results or state == K.show.final) and state.phase ~= "setup" and state.phase ~= "who" end,
})
require("picture")(K)
require("brain")(K)
require("potato")(K)
require("wager")(K)
require("boss")(K)
K.facts = require("facts")(K)
require("strip")(K)
require("buzzer")(K)
require("timeline")(K)
require("higher")(K)
require("onecat")(K)
require("crowd")(K)
require("menus")(K)
require("party")(K)
K.show = require("show")(K)
controls = require("controls")(K)

local inGame = K.inGame
for s in pairs { [climb] = true, [avalanche] = true, [solo] = true, [picture] = true, [K.brain] = true, [K.test] = true, [K.potato] = true, [K.wager] = true, [K.boss] = true, [K.party] = true, [K.buzzer] = true, [K.timeline] = true, [K.higher] = true, [K.onecat] = true, [K.crowd] = true } do inGame[s] = true end
local function press(dev, kind, v, p)
  if pairing then return end
  if dev:match("^phone") then K.touch.on = false
  elseif dev ~= "touch" then
    K.touch.on = false
    -- Joy-Cons on the console and the screen are the same person, so the buttons take over their seat.
    if seatsOf(dev) == 0 and seatsOf(K.touch.FINGER) == 1 and NATIVE.attached() then for _, s in ipairs(seats) do if s.dev == K.touch.FINGER then s.dev = dev end end end
  end
  if notice then
    if kind == "nav" then return end
    local broke = type(notice) == "table"
    notice = nil; S.play("ok")
    if kind == "face" and v == "top" and not broke then pairing = 1 end
    return
  end
  if paused then return pausePress(dev, kind, v) end
  if K.wheel.busy(dev) and kind ~= "start" then return end   -- pointing at an emoji, not playing
  if kind == "start" then
    if inGame[state] then paused = {}; S.play("move")
    elseif state == controls then state.press(dev, kind)
    elseif state == title or state == lobby or state == modes or state == options then S.play("ok"); setupControllers(dev:match("^pad") and I.last or nil) end
    return
  end
  state.press(dev, kind, v, p)
end
function I.emit(dev, kind, v, p) K.safely(function() press(dev, kind, v, p) end) end
function K.tapPress(pos) press("touch", "face", pos, pos) end
function K.pauseButton()
  local x, y = 12, 10
  A.col(C.ink, 0.9); g.rectangle("fill", x, y, 54, 54, 10); A.col(C.aurora, 0.9); g.setLineWidth(2); g.rectangle("line", x, y, 54, 54, 10)
  A.col(C.snow); g.rectangle("fill", x + 17, y + 15, 7, 24, 2); g.rectangle("fill", x + 30, y + 15, 7, 24, 2)
  hit(0, 0, 78, 74, function() paused = {}; S.play("move") end)
end

function love.load()
  A.load(); S.load(P.readSave); P.load()
  NATIVE.load()
  F.load(P.readSave, A); I.load(P.readSave)
  local dw, dh = love.window.getDesktopDimensions()
  if P.readSave("display.txt") == "720" then setDisplay(false)
  elseif love.system.getOS():match("Windows") or love.system.getOS():match("OS X") or love.system.getOS() == "Linux" then
    if dw <= 1920 or dh <= 1080 then pcall(love.window.setMode, math.min(1280, dw), math.min(720, dh), { resizable = true, msaa = 4 }) end   -- a 1080p window won't fit; F11 fills the screen
  end
  local set = P.readSave("settings.txt") or ""
  P.level = tonumber(set:match("^(%d)")) or 2
  if P.level < 1 or P.level > 3 then P.level = 2 end
  relaxed = set:match("^%d\n1") ~= nil
  K.crowd.load(P.readSave("phone_party.txt"))
  P.pics = math.max(1, math.min(3, tonumber(set:match("^%d\n%d\n%d\n(%d)")) or 2))
  pace = math.max(1, math.min(3, tonumber(set:match("^%d\n%d\n(%d)")) or 2))
  K.rumbles(set:match("^%d\n%d\n%d\n%d\n(%d)") ~= "0")
  best = tonumber(P.readSave("best.txt") or "") or 0
  K.show.loadChoice(); climb.load(P.readSave("climb.txt")); K.brain.load(P.readSave("brain_race.txt")); K.test.load(P.readSave("brain_test.txt")); K.potato.load(P.readSave("potato.txt")); K.party.load(P.readSave("party.txt")); K.boss.load(P.readSave("boss.txt")); K.facts.load(); K.onecat.load(P.readSave("category.txt")); K.higher.load(P.readSave("higher.txt"))
  love.keyboard.setKeyRepeat(false)
  go(title)
end
-- If something breaks mid-game, note it down and go back to the menu instead of stopping dead.
-- Twice in quick succession and it's let through, so it can't go round in circles.
K.careful = love.system.getOS() ~= "Web"
local brokeAt = -9
local function safely(fn)
  if not K.careful then return fn() end
  local ok, e = xpcall(fn, function(m) return debug.traceback(tostring(m), 2) end)
  if ok then return end
  local now = love.timer.getTime()
  if now - brokeAt < 2 then error(e, 0) end
  brokeAt = now
  pcall(function() require("store").write("problem.txt", os.date("%Y-%m-%d %H:%M") .. "\n" .. e) end)
  g.reset(); while g.getStackDepth() > 0 do g.pop() end
  g.setScissor(); g.setCanvas()
  paused, hits, K.party.on = nil, {}, nil
  FX.clear(); S.hush()
  notice = { "Something went wrong", "That game had to stop. Your profiles and stats are safe.", "The details are in problem.txt, in the game's save folder." }
  if #seats > 0 then go(modes) else go(title) end
end
K.safely = safely
local function tickGame(dt)
  if pairing then                              -- one more frame, so the button's sound and picture finish
    pairing = pairing - 1
    if pairing < 0 then pairing = nil; pairNow(); return end
  end
  -- The Switch's pairing screen (or HOME) freezes the game. Come back to the pause menu.
  if I.nx and dt > 1 and inGame[state] and not paused then paused = {} end
  dt = math.min(dt, 0.1)
  time = time + dt
  K.phones.update(dt)
  I.rep = state == editor or state == packs or state == lobby or state == cats or state == stats
  I.update(dt)
  local track, rush = music()
  S.update(dt, track, paused and 1 or rush, (paused and 0.3 or 1) * K.media.music())
  K.media.update(dt, paused and true or false)
  A.cheer = math.max(0, A.cheer - dt * 0.55)
  if not paused then FX.update(dt); K.wheel.update(dt, not notice and state ~= editor and state ~= controls and state ~= title) end
  if not paused and state.update then state.update(dt) end
  if not paused then K.cpu.update(state, dt); K.host.update(dt) end
end
local function drawGame()
  A.shown = (A.shown or 0) + 1
  local w, h = g.getDimensions()
  view.s = math.min(w / 1280, h / 720)
  view.x, view.y = (w - 1280 * view.s) / 2, (h - 720 * view.s) / 2
  A.rescale(view.s)
  hits = {}
  g.clear(C.ink)
  g.push(); g.translate(view.x, view.y); g.scale(view.s)
  local ox, oy = FX.offset(time)
  g.push(); g.translate(ox, oy)
  state.draw()
  if not paused and not notice then K.host.draw(state) end
  g.pop()
  FX.draw(); K.wheel.draw()
  if paused then drawPause() end
  if notice then
    hits = {}
    hit(0, 0, 1280, 720, function() notice = nil; S.play("ok") end)
    A.col(C.ink, 0.86); g.rectangle("fill", 0, 0, 1280, 720)
    panel(290, 170, 700, 370, C.deep, 0.99, 20)
    if type(notice) == "table" then
      A.text(notice[1], 290, 192, 700, "display", 46, C.snow, "center"); A.text(notice[2], 330, 272, 620, "body", 26, C.snow, "center"); A.text(notice[3], 330, 366, 620, "body", 22, C.mist, "center")
      hint(570, 464, "right", "OK")
    else
    A.text("Your Joy-Cons are attached", 290, 192, 700, "display", 46, C.snow, "center")
    A.text("That's all you need to play on your own. To play the longer games, add computer players on the Players screen.", 330, 262, 620, "body", 24, C.snow, "center")
    A.text("To add people, slide the Joy-Cons off the console first, then press plus or minus.", 330, 358, 620, "body", 24, C.sun, "center")
    hint(hint(360, 464, "right", "OK"), 464, "top", "Open the Switch's screen anyway")
    end
  elseif not paused and K.touch.on and inGame[state] and state.phase ~= "setup" and state.phase ~= "who" then
    K.pauseButton()
  end
  g.pop()
  if w * 720 ~= h * 1280 then                  -- tidy the letterbox edges
    A.col(C.ink)
    g.rectangle("fill", 0, 0, w, view.y); g.rectangle("fill", 0, h - view.y, w, view.y)
    g.rectangle("fill", 0, 0, view.x, h); g.rectangle("fill", w - view.x, 0, view.x, h)
  end
end
local frame = 0
function love.update(dt) frame = dt; safely(function() tickGame(frame) end) end
function love.draw() safely(drawGame) end
for name, fn in pairs { pressed = "pressed", moved = "moved", released = "released" } do
  love["touch" .. name] = function(id, x, y) safely(function() if not pairing then K.touch[fn](id, x, y) end end) end
  love["mouse" .. name] = function(x, y) safely(function() if not pairing then K.touch[fn]("mouse", x, y) end end) end
end
function love.keypressed(k)
  if k == "f11" then love.window.setFullscreen(not love.window.getFullscreen(), "desktop") else I.keypressed(k) end
end
-- A phone that's playing as a controller went quiet, came back, or left for good.
function K.phoneGone(p)
  if seatsOf(p.dev) > 0 and inGame[state] and state ~= K.crowd and not paused then paused = { lost = p.dev } end
end
function K.phoneBack(p)
  if paused and paused.lost == p.dev then paused = nil; S.play("join") end
  for _, s in ipairs(seats) do if s.dev == p.dev and s.look then s.look.name, s.look.a = p.name, p.a end end
  dress()
end
function K.phoneLeft(p)
  if seatsOf(p.dev) == 0 then return end
  if inGame[state] and state ~= K.crowd then paused = { lost = p.dev }; return end
  for i = #seats, 1, -1 do if seats[i].dev == p.dev then table.remove(seats, i) end end
  dress()
  if K.cpu.humans() == 0 then go(title) end
end
love.gamepadpressed = I.gamepadpressed
love.joystickpressed = I.joystickpressed
love.joystickhat = I.joystickhat
function love.joystickremoved(j)
  local dev = "pad" .. j:getID()
  if seatsOf(dev) == 0 or state == controls then return end
  if inGame[state] then paused = { lost = dev }
  elseif state ~= title then go(title) end
end
