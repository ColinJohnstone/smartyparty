-- Loads question packs (packs/*.txt) and deals questions without repeats.
local P = { list = {}, level = 2, off = {}, pics = 2 }
P.LEVELS = { "Family", "Mixed", "Expert" }
-- How often a picture or a tune turns up in place of an ordinary question.
P.PICS = { "None", "A few", "Lots" }
local OFTEN = { 0, 0.2, 0.45 }

local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

-- Reads a save file, or returns nil if it isn't there yet.
function P.readSave(name)
  return require("store").read(name)
end

-- True if the file is plain UTF-8 text (drawing anything else would crash).
local function validText(s)
  local rest = s:gsub("[%z\1-\127]", "")
  rest = rest:gsub("[\194-\223][\128-\191]", "")
  rest = rest:gsub("[\224-\239][\128-\191][\128-\191]", "")
  rest = rest:gsub("[\240-\244][\128-\191][\128-\191][\128-\191]", "")
  return rest == ""
end

local function split(s)
  local o = {}
  for part in ((s or "") .. ","):gmatch("(.-),") do part = trim(part); if part ~= "" then o[#o + 1] = part end end
  return o
end

local function parse(file, text)
  local pack = { file = file, name = file:gsub("%.txt$", ""), on = true, qs = {}, extra = { list = {}, number = {}, dash = {}, media = {} }, bad = {} }
  text = text:gsub("^\239\187\191", ""):gsub("\r\n?", "\n")
  local cat, n = "General", 0
  for line in (text .. "\n"):gmatch("(.-)\n") do
    n = n + 1
    line = trim(line)
    if line:match("^#") then
      cat = trim(line:gsub("^#+", ""))
    elseif line:lower():match("^name:") then
      pack.name = trim(line:sub(6))
    elseif line ~= "" then
      local f = {}
      for part in (line .. "|"):gmatch("(.-)|") do f[#f + 1] = trim(part) end
      local d, ok = tonumber(f[1]), #f == 6
      for i = 2, 6 do if not f[i] or f[i] == "" then ok = false end end
      local kind = (f[1] or ""):lower()
      local x = kind ~= "media" and pack.extra[kind]
      local med, lvl = kind:match("^(%a+)([123])$")
      if med == "picture" or med == "tune" then            -- a picture or a tune, with four answers
        local good = f[7] and f[7] ~= "" and not f[7]:match("[/\\]")
        for i = 2, 6 do if not f[i] or f[i] == "" then good = false end end
        if good then
          local m = pack.extra.media
          m[#m + 1] = { d = tonumber(lvl), cat = cat, q = f[2], a = { f[3], f[4], f[5], f[6] }, kind = med, right = f[7], style = f[8] }
        else pack.bad[#pack.bad + 1] = n end
      elseif x then
        local item = { cat = cat, q = f[2] }
        local good = f[2] and f[2] ~= ""
        if kind == "list" then
          item.right, item.wrong = split(f[3]), split(f[4])
          good = good and #item.right >= 7 and #item.wrong >= 5
        elseif kind == "number" then
          item.a, item.lo, item.hi, item.unit = tonumber(f[3]), tonumber(f[4]), tonumber(f[5]), f[6] or ""
          good = good and item.a and item.lo and item.hi and item.lo < item.a and item.a < item.hi
        else
          item.right, item.wrong = f[3], f[4]
          good = good and f[3] and f[4] and f[3] ~= "" and f[4] ~= ""
        end
        if good then x[#x + 1] = item else pack.bad[#pack.bad + 1] = n end
      elseif ok and (d == 1 or d == 2 or d == 3) then
        pack.qs[#pack.qs + 1] = { d = d, cat = cat, q = f[2], a = { f[3], f[4], f[5], f[6] } }
      else
        pack.bad[#pack.bad + 1] = n
      end
    end
  end
  return pack
end
P.parse = parse

function P.load()
  P.list, P.off = {}, {}
  for l in (P.readSave("cats_off.txt") or ""):gmatch("[^\n]+") do P.off[l] = true end
  local off = {}
  local s = P.readSave("packs_off.txt")
  if s then for l in s:gmatch("[^\n]+") do off[l] = true end end
  local files = love.filesystem.getDirectoryItems("packs")
  table.sort(files)
  for _, f in ipairs(files) do
    if f:lower():match("%.txt$") and not f:match("^%.") then
      local t = love.filesystem.read("packs/" .. f)
      -- skip files that are not valid UTF-8 text rather than crash while drawing them
      if t and validText(t) then
        local p = parse(f, t)
        p.on = not off[f] and P.size(p) > 0
        P.list[#P.list + 1] = p
      elseif t then
        P.list[#P.list + 1] = { file = f, name = f, on = false, qs = {}, extra = { list = {}, number = {}, dash = {}, media = {} }, bad = {}, enc = true }
      end
    end
  end
  P.loadSeen()
end

function P.size(p) return #p.qs + #p.extra.list + #p.extra.number + #p.extra.dash + #p.extra.media end

function P.toggle(p)
  if P.size(p) == 0 then return end
  p.on = not p.on
  if P.count() == 0 then p.on = true; return end
  local o = {}
  for _, x in ipairs(P.list) do if not x.on and P.size(x) > 0 then o[#o + 1] = x.file end end
  require("store").write("packs_off.txt", table.concat(o, "\n"))
end

function P.count()
  local n = 0
  for _, p in ipairs(P.list) do if p.on then for _, q in ipairs(p.qs) do if not P.off[q.cat] then n = n + 1 end end end end
  return n
end

function P.categories()
  local set, out = {}, {}
  for _, p in ipairs(P.list) do if p.on then
    for _, q in ipairs(p.qs) do
      if not set[q.cat] and not P.off[q.cat] then set[q.cat] = true; out[#out + 1] = q.cat end
    end
  end end
  return out
end

-- Every category in the packs that are on, switched on or not: { name, n = questions }.
function P.every()
  local o, at = {}, {}
  for _, p in ipairs(P.list) do if p.on then
    for _, l in ipairs { p.qs, p.extra.list, p.extra.number, p.extra.dash, p.extra.media } do for _, q in ipairs(l) do
      if not at[q.cat] then at[q.cat] = { q.cat, n = 0 }; o[#o + 1] = at[q.cat] end
      at[q.cat].n = at[q.cat].n + 1
    end end
  end end
  return o
end
-- Switches a category on or off. The show needs six, so the last six stay on.
P.LEAST = 6
function P.toggleCat(c)
  if not P.off[c] and #P.categories() <= P.LEAST then return false end
  P.off[c] = not P.off[c] or nil
  local o = {}
  for k in pairs(P.off) do o[#o + 1] = k end
  require("store").write("cats_off.txt", table.concat(o, "\n"))
  return true
end
function P.allCatsOn() P.off = {}; require("store").write("cats_off.txt", "") end

-- What each profile has already been asked, and how long ago. Guests share one history.
-- P.players() lists whoever is playing now. A question nobody here has seen always comes
-- first; one they have seen turns up only about once in a hundred, and then it's an old one.
P.hist, P.legacy = {}, {}
P.REPEAT = 0.01
function P.players() return { "*" } end
local function hist(who) if not P.hist[who] then P.hist[who] = { n = 0, seen = {} } end return P.hist[who] end
local DIG = "0123456789abcdefghijklmnopqrstuvwxyz"
local function b36(n) local o = "" repeat local d = n % 36; o = DIG:sub(d + 1, d + 1) .. o; n = (n - d) / 36 until n == 0 return o end
local function hash(s) local h = 7; for i = 1, #s do h = (h * 31 + s:byte(i)) % 2147483647 end return b36(h) end
local function keyOf(q) if not q.key then q.key = hash(q.q .. (type(q.right) == "string" and q.right or "")) end return q.key end
-- Questions ago that anyone here last saw it (nil if none of them has).
local function age(q)
  local k, best = keyOf(q), nil
  for _, who in ipairs(P.players()) do
    local h = hist(who)
    local a = h.seen[k] and h.n - h.seen[k] or P.legacy[k] and h.n + 200 or nil
    if a and (not best or a < best) then best = a end
  end
  return best
end
function P.mark(q)
  local k, done = keyOf(q), {}
  for _, who in ipairs(P.players()) do if not done[who] then done[who] = true; local h = hist(who); h.n = h.n + 1; h.seen[k] = h.n end end
  P.unsaved = true
  return q
end
-- Picks from a list: something new to everyone here if possible, otherwise from the oldest.
-- Returns nil if there's nothing new and mustBeNew is set.
local function choose(list, mustBeNew)
  local new, old = {}, {}
  for _, q in ipairs(list) do local a = age(q); if a then old[#old + 1] = { q, a } else new[#new + 1] = q end end
  if #new > 0 and (#old == 0 or love.math.random() >= P.REPEAT) then return P.mark(new[love.math.random(#new)]) end
  if mustBeNew and #new == 0 or #old == 0 then return end
  table.sort(old, function(a, b) return a[2] > b[2] end)
  return P.mark(old[love.math.random(math.max(1, math.ceil(#old * 0.2)))][1])
end
function P.saveSeen()
  if not P.unsaved then return end
  P.unsaved = false
  local o = {}
  for who, h in pairs(P.hist) do
    local l = {}
    for k, n in pairs(h.seen) do if h.n - n < 6000 then l[#l + 1] = k .. ":" .. b36(h.n - n) end end
    o[#o + 1] = who .. "\t" .. h.n .. "\t" .. table.concat(l, " ")
  end
  require("store").write("history.txt", table.concat(o, "\n"))
end
function P.loadSeen()
  for l in ((P.readSave("history.txt") or "") .. "\n"):gmatch("(.-)\n") do
    local who, n, list = l:match("^(.-)\t(%d+)\t(.*)$")
    if who then
      local h = { n = tonumber(n), seen = {} }
      for k, a in list:gmatch("(%w+):(%w+)") do h.seen[k] = h.n - tonumber(a, 36) end
      P.hist[who] = h
    end
  end
  for l in (P.readSave("seen.txt") or ""):gmatch("[^\n]+") do P.legacy[hash(l)] = true end      -- from older versions
end
function P.renamePlayer(from, to) if from ~= to then P.hist[to], P.hist[from] = P.hist[from], nil; P.unsaved = true; P.saveSeen() end end

-- A source says where questions come from: nil for anywhere, a category name, or a table
-- { cat = ..., pack = file name } with either part left out.
local function from(src, p, q)
  if not src then return true end
  if type(src) == "string" then return q.cat == src end
  return (not src.cat or q.cat == src.cat) and (not src.pack or p.file == src.pack)
end
local function gather(kind, allow, anyPack)
  local o = {}
  for _, p in ipairs(P.list) do if p.on or anyPack then
    for _, q in ipairs(kind == "qs" and p.qs or p.extra[kind]) do if (anyPack or not P.off[q.cat] or q.cat == P.only) and allow(p, q) then o[#o + 1] = q end end
  end end
  return o
end
-- How often each difficulty comes up. Rounds ask for stage 1, 2 or 3 as they build.
local MIX = {
  { { 85, 15, 0 }, { 55, 45, 0 }, { 25, 55, 20 } },        -- Family
  { { 60, 40, 0 }, { 25, 50, 25 }, { 5, 45, 50 } },        -- Mixed
  { { 0, 60, 40 }, { 0, 30, 70 }, { 0, 0, 100 } },         -- Expert
}
function P.stage(d)
  local m, r = MIX[P.level][d], love.math.random(100)
  return r <= m[1] and 1 or r <= m[1] + m[2] and 2 or 3
end
-- A game that lets you choose how hard a question is (Step Up) has to mean it: on Mixed you get
-- exactly what you picked, on Expert at least that, and Family stays gentler.
function P.exactly(d)
  if P.level == 2 then return d end
  local s = P.stage(d)
  return P.level == 3 and math.max(d, s) or s
end
-- The pictures and tunes that are really there: a pack can name a file that isn't.
local there
local function found(q)
  if not there then
    there = {}
    for _, d in ipairs { "pictures", "tunes" } do for _, f in ipairs(love.filesystem.getDirectoryItems("packs/" .. d)) do there[d .. "/" .. f] = true end end
  end
  return there[q.kind .. "s/" .. q.right]
end
P.canHear = function() return true end                     -- main.lua says no when the sound's off
local NEAR = { { 1, 2, 3 }, { 2, 3, 1 }, { 3, 2, 1 } }     -- if that difficulty has run dry
local function deal(q)                                     -- shuffles the four answers
  local idx = { 1, 2, 3, 4 }
  for i = 4, 2, -1 do local j = love.math.random(i); idx[i], idx[j] = idx[j], idx[i] end
  local out = { q = q.q, cat = q.cat, d = q.d, opts = {}, kind = q.kind, media = q.kind and q.right, style = q.style }
  for i = 1, 4 do out.opts[i] = q.a[idx[i]]; if idx[i] == 1 then out.correct = i end end
  if out.style == "mystery" then out.style = love.math.random(2) == 1 and "silhouette" or "pixels" end
  return out
end
-- A picture or a tune. want is "picture", "tune" or "any". Every category gets an equal go,
-- however many it has. With mustBeNew, returns nil if everyone here has seen them all.
function P.media(src, stage, want, mustBeNew, exact)
  local by, cats = {}, {}
  for _, q in ipairs(gather("media", function(p, q) return from(src, p, q) and (want == "any" or q.kind == want) and found(q) and (q.kind ~= "tune" or P.canHear()) end)) do
    if not by[q.cat] then by[q.cat] = { {}, {}, {} }; cats[#cats + 1] = q.cat end
    table.insert(by[q.cat][q.d], q)
  end
  for i = #cats, 2, -1 do local j = love.math.random(i); cats[i], cats[j] = cats[j], cats[i] end
  local order = exact and { exact } or NEAR[P.stage(stage)]
  for _, new in ipairs(mustBeNew and { true } or { true, false }) do
    for _, d in ipairs(order) do for _, c in ipairs(cats) do
      local q = choose(by[c][d], new)
      if q then return deal(q) end
    end end
  end
end
-- pics: how often to use a picture or tune instead, compared with the setting. 0 is never.
-- exact: stage is a promise. An old question of that difficulty beats a new one that's easier.
-- With brief, only questions up to that many letters long.
-- fit(q) can turn a question down.
function P.draw(src, stage, pics, exact, brief, fit)
  exact = exact and P.exactly(stage)
  if love.math.random() < OFTEN[P.pics] * (pics or 1) then
    local m = P.media(src, stage, "any", true, exact)
    if m then return m end
  end
  local all, q = gather("qs", function(p, q) return from(src, p, q) and (not brief or #q.q <= brief) and (not fit or fit(q)) end), nil
  if #all == 0 and (brief or fit) then return P.draw(src, stage, pics, exact) end
  local order = NEAR[exact or P.stage(stage)]
  local function try(d, new)
    if q then return end
    local l = {}
    for _, x in ipairs(all) do if x.d == d then l[#l + 1] = x end end
    q = choose(l, new)
  end
  if exact then try(exact, true); try(exact, false) end
  for _, new in ipairs { true, false } do for _, d in ipairs(order) do try(d, new) end end
  return q and deal(q)
end

-- Special questions for the show: kind is "list", "number" or "dash".
-- cats is a set of allowed categories. Falls back rather than return nothing.
function P.special(kind, cats)
  return choose(gather(kind, function(_, q) return cats[q.cat] end)) or choose(gather(kind, function() return true end))
    or choose(gather(kind, function() return true end, true))
end
-- One from a source. With mustBeNew, returns nil if everyone here has seen them all.
function P.specialFrom(kind, src, mustBeNew) return choose(gather(kind, function(p, q) return from(src, p, q) end), mustBeNew) end
-- A two-answer question: the ready-made ones first, then four-answer ones cut down to two.
function P.duel(src)
  local x = P.specialFrom("dash", src, true)
  if x then return { q = x.q, right = x.right, wrong = x.wrong, cat = x.cat } end
  local q = P.draw(src, love.math.random(1, 2), 0)
  if q then return { q = q.q, right = q.opts[q.correct], wrong = q.opts[q.correct % 4 + 1], cat = q.cat } end
  x = P.specialFrom("dash", src) or P.special("dash", {})
  return { q = x.q, right = x.right, wrong = x.wrong, cat = x.cat }
end
-- Everything that can be a square, grouped the way the picker shows it.
-- Returns a list of tabs: { name, list = { { label, cat, pack, n } } }.
function P.sources()
  local tabs, all, at = { { name = "All packs", list = {} } }, {}, {}
  for _, p in ipairs(P.list) do if p.on and #p.qs > 0 then
    local whole = { label = p.name, pack = p.file, n = 0, whole = true }
    local tab = { name = p.name, list = { whole } }
    local mine = {}
    for _, q in ipairs(p.qs) do if not P.off[q.cat] then
      whole.n = whole.n + 1
      if not at[q.cat] then at[q.cat] = { label = q.cat, cat = q.cat, n = 0 }; table.insert(tabs[1].list, at[q.cat]) end
      at[q.cat].n = at[q.cat].n + 1
      if not mine[q.cat] then mine[q.cat] = { label = p.name .. ": " .. q.cat, cat = q.cat, pack = p.file, n = 0 }; table.insert(tab.list, mine[q.cat]) end
      mine[q.cat].n = mine[q.cat].n + 1
    end end
    if whole.n > 0 then tabs[#tabs + 1] = tab end
  end end
  return tabs
end

function P.total() local n = 0; for _, c in ipairs(P.every()) do if not P.off[c[1]] then n = n + c.n end end return n end

return P
