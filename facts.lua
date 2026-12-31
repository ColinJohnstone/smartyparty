-- The facts behind Timeline and Higher or Lower. They live in the facts folder as plain text,
-- so anyone can add to them. A line that can't be read is skipped.
return function(K)
  local M = { times = {}, sizes = {} }
  local R = love.math.random
  local function each(file, head, line)
    for l in ((love.filesystem.read("facts/" .. file) or "") .. "\n"):gmatch("(.-)\r?\n") do
      l = l:match("^%s*(.-)%s*$")
      if l ~= "" and l:sub(1, 1) ~= "#" then
        local h = l:match("^%[(.*)%]$")
        if h then head(h) else local a, b = l:match("^(.-)%s*|%s*(.-)$"); if a then line(a, b) end end
      end
    end
  end
  function M.load()
    local cur
    M.times, M.sizes = {}, {}
    each("timeline.txt", function(h) cur = { name = h, list = {} }; M.times[#M.times + 1] = cur end,
      function(a, b) local y = tonumber(a); if cur and y and b ~= "" then cur.list[#cur.list + 1] = { y = y, s = b } end end)
    cur = nil
    each("higher.txt", function(h)
      local p = {}
      for x in (h .. "|"):gmatch("%s*(.-)%s*|") do p[#p + 1] = x end
      cur = { name = p[1], more = p[2] or "Higher", less = p[3] or "Lower", unit = p[4] or "", times = tonumber((p[5] or ""):match("^x(.+)")), plus = tonumber((p[5] or ""):match("^%+(.+)")), list = {} }
      M.sizes[#M.sizes + 1] = cur
    end, function(a, b) local v = tonumber(b); if cur and v and a ~= "" then cur.list[#cur.list + 1] = { s = a, v = v } end end)
    for _, k in ipairs { "times", "sizes" } do for i = #M[k], 1, -1 do if #M[k][i].list < 8 then table.remove(M[k], i) end end end
    M.old = { times = {}, sizes = {} }                     -- what's come up lately, so it doesn't come straight back
    for l in ((K.P.readSave("facts.txt") or "") .. "\n"):gmatch("(.-)\n") do local k, n = l:match("^(%a+)\t(.+)$"); if M.old[k] then table.insert(M.old[k], n) end end
  end
  function M.save()
    local o = {}
    for k, l in pairs(M.old) do for _, n in ipairs(l) do o[#o + 1] = k .. "\t" .. n end end
    require("store").write("facts.txt", table.concat(o, "\n"))
  end
  -- A theme that hasn't come up for a while.
  function M.next(kind)
    local old, all, o = M.old[kind], M[kind], {}
    while #old > #all * 0.7 do table.remove(old, 1) end
    local was = {}; for _, n in ipairs(old) do was[n] = true end
    for _, t in ipairs(all) do if not was[t.name] then o[#o + 1] = t end end
    local t = o[R(#o)]
    old[#old + 1] = t.name
    return t
  end
  -- Four things to put in order. The harder it's meant to be, the closer together they are.
  function M.four(theme, stage)
    local sets = {}
    for _ = 1, 24 do
      local c = {}; for i, x in ipairs(theme.list) do c[i] = x end
      K.shuffle(c)
      local s = { c[1], c[2], c[3], c[4] }
      table.sort(s, function(a, b) return a.y < b.y end)
      local near = 1e9; for i = 1, 3 do near = math.min(near, s[i + 1].y - s[i].y) end
      if near >= 2 then sets[#sets + 1] = { s, near } end   -- never the same year, or the one after
    end
    if #sets == 0 then                                     -- a tightly packed theme: at least all different
      local s, seen = {}, {}
      for _, x in ipairs(theme.list) do if not seen[x.y] and #s < 4 then seen[x.y] = true; s[#s + 1] = x end end
      table.sort(s, function(a, b) return a.y < b.y end); return s
    end
    table.sort(sets, function(a, b) return a[2] > b[2] end)
    local n = #sets
    local lo, hi = ({ 1, math.ceil(n * 0.25), math.ceil(n * 0.6) })[stage], ({ math.ceil(n * 0.2), math.ceil(n * 0.6), n })[stage]
    return sets[R(lo, math.max(lo, hi))][1]
  end
  function M.apart(topic, a, b)
    if topic.plus then return math.abs(a - b) >= topic.plus end
    local hi, lo = math.max(a, b), math.min(a, b)
    return hi > lo and (lo <= 0 or hi / lo >= (topic.times or 1.05))
  end
  -- What to compare next with a, out of the ones not used yet. As likely higher as lower.
  function M.against(topic, a, used, stage)
    local up, down = {}, {}
    for _, x in ipairs(topic.list) do if not used[x] and x ~= a and M.apart(topic, a.v, x.v) then table.insert(x.v > a.v and up or down, x) end end
    local l = R(2) == 1 and up or down
    if #l == 0 then l = l == up and down or up end
    if #l == 0 then return end
    table.sort(l, function(p, q) return math.abs(p.v - a.v) > math.abs(q.v - a.v) end)      -- easy ones first
    local n = #l
    local lo, hi = ({ 1, 1, math.ceil(n / 2) })[stage], ({ math.ceil(n / 2), n, n })[stage]
    return l[R(lo, hi)]
  end
  function M.first(topic)                                  -- somewhere in the middle, so it could go either way
    local l = {}; for i, x in ipairs(topic.list) do l[i] = x end
    table.sort(l, function(p, q) return p.v < q.v end)
    return l[R(math.ceil(#l * 0.3), math.ceil(#l * 0.7))]
  end
  function M.year(y) return y < 0 and -y .. " BC" or tostring(y) end
  function M.num(v)
    local s = v == math.floor(v) and string.format("%d", v) or (string.format("%.2f", v):gsub("0+$", ""))
    local whole, rest = s:match("^(%d+)(.*)$")
    while true do local k; whole, k = whole:gsub("^(%d+)(%d%d%d)", "%1,%2"); if k == 0 then break end end
    return whole .. rest
  end
  return M
end
