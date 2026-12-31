-- Player profiles: name, look and lifetime stats, kept in the save folder.
local F = { list = {} }
local FILE, STATS = "profiles.txt", "stats.txt"
local FIELDS = { "a", "coat", "hat", "scarf", "games", "wins", "right", "asked", "emote", "eyes", "beard", "fx", "move", "buzz", "streak", "ms", "timed",
  "skin", "face", "hair", "hcol", "eshape", "ecol", "brow", "nose", "mouth", "cheek", "outfit", "brain" }      -- new ones go on the end, so old saves still load
F.CROWN_WINS, F.GOLD_RIGHT, F.RAINBOW_WINS = 5, 150, 10

function F.new() return { name = "", a = love.math.random(36), coat = 1, hat = 1, scarf = 1, games = 0, wins = 0, right = 0, asked = 0, emote = 1, eyes = 1, beard = 1, fx = 1, move = 1, buzz = 1, streak = 0, ms = 0, timed = 0, cats = {} } end

function F.load(read, art)
  F.list = {}
  local max = { a = #art.animals, coat = #art.coats, hat = #art.hats, scarf = #art.scarves, emote = #art.emotes, eyes = #art.eyes, beard = #art.beards, fx = #art.effects, move = #art.moves, buzz = #art.buzzers }
  max.brain = 4
  for _, r in ipairs(art.person.ROWS) do max[r[2]] = #art[r[3]] end
  for line in ((read(FILE) or "") .. "\n"):gmatch("(.-)\n") do
    local v = {}
    for x in (line .. "\t"):gmatch("(.-)\t") do v[#v + 1] = x end
    if #v >= 9 and v[1] ~= "" then
      local p = { name = v[1]:gsub("[^%w %-']", ""):sub(1, 10) }
      for i, k in ipairs(FIELDS) do
        p[k] = math.max(0, math.floor(tonumber(v[i + 1]) or 0))
        if k == "brain" and p[k] == 0 then p[k] = 2 end
        if max[k] then p[k] = math.max(1, math.min(max[k], p[k])) end
      end
      p.cats = {}
      F.list[#F.list + 1] = p
    end
  end
  -- Right answers in each category: a line per player, then name|right|asked for each.
  for line in ((read(STATS) or "") .. "\n"):gmatch("(.-)\n") do
    local who, rest = line:match("^([^\t]+)\t(.*)$")
    for _, p in ipairs(F.list) do if p.name == who then
      for x in (rest .. "\t"):gmatch("(.-)\t") do
        local c, r, n = x:match("^(.*)|(%d+)|(%d+)$")
        if c then p.cats[c] = { tonumber(r), tonumber(n) } end
      end
    end end
  end
end

function F.save()
  local o = {}
  for _, p in ipairs(F.list) do
    local v = { p.name }
    for _, k in ipairs(FIELDS) do v[#v + 1] = tostring(p[k] or 0) end
    o[#o + 1] = table.concat(v, "\t")
  end
  require("store").write(FILE, table.concat(o, "\n"))
  local st = {}
  for _, p in ipairs(F.list) do
    local v = { p.name }
    for c, x in pairs(p.cats or {}) do v[#v + 1] = c .. "|" .. x[1] .. "|" .. x[2] end
    if #v > 1 then st[#st + 1] = table.concat(v, "\t") end
  end
  require("store").write(STATS, table.concat(st, "\n"))
end

function F.remove(p) for i, x in ipairs(F.list) do if x == p then table.remove(F.list, i) end end F.save() end

-- Why a coat or hat can't be worn yet, or nil if it can.
function F.locked(p, kind, i)
  if kind == "hat" and i == 7 and p.wins < F.CROWN_WINS then return "Win " .. F.CROWN_WINS .. " games to unlock" end
  if kind == "coat" and i == 7 and p.right < F.GOLD_RIGHT then return "Get " .. F.GOLD_RIGHT .. " answers right to unlock" end
  if kind == "coat" and i == 13 and p.wins < F.RAINBOW_WINS then return "Win " .. F.RAINBOW_WINS .. " games to unlock" end
end
return F
