-- The row of players along the bottom, for the games where everyone's on points.
return function(K)
  local A, C, g, FX = K.A, K.C, K.g, K.FX
  function K.newPoints(M)                                  -- a fresh score for everyone; M.all if each has a controller
    M.all = true
    local seen = {}
    for _, s in ipairs(K.seats()) do K.newLog(s); s.pts, s.shown, s.gain, s.ok = 0, 0, nil, nil; if seen[s.dev] then M.all = false end seen[s.dev] = true end
  end
  function K.countUp(dt) for _, s in ipairs(K.seats()) do s.shown = s.shown + (s.pts - s.shown) * math.min(1, dt * 6) end end
  function K.leaders()
    local best, win = -1e9, {}
    for i, s in ipairs(K.seats()) do if s.pts > best then best, win = s.pts, { i } elseif s.pts == best then win[#win + 1] = i end end
    return best, win
  end
  -- o.who: whose turn it is, if it's only one. o.t: how long the answer's been showing, or nil.
  -- o.mood(i), o.done(i) and o.note(i, s), which gives some words and a colour.
  function K.strip(o)
    local list, t = K.seats(), K.time()
    local n = #list
    local w = math.min(290, 1220 / n - 10)
    local top = 1
    for _, s in ipairs(list) do top = math.max(top, s.pts) end
    for i, s in ipairs(list) do
      local x = 640 + (i - (n + 1) / 2) * (w + 10)
      local l, col = x - w / 2, A.pc[i]
      if o.who == i then A.col(col, 0.24); g.polygon("fill", x - 26, 530, x + 26, 530, x + w / 2, 616, l, 616) end
      A.climber(i, x, 616, 1.15, o.mood and o.mood(i) or nil, t + i)
      K.panel(l, 612, w, 98, C.deep, 0.97, 14)
      A.col(col); g.rectangle("fill", l, 612, w, 6)
      A.fit(A.names[i], l + 10, 619, w - 20, 26, "display", 23, col, "center", 12)
      A.text(tostring(math.floor(s.shown + 0.5)), l, 642, w, "display", 32, s.shown == top and n > 1 and C.sun or C.snow, "center")
      local note, nc = nil, nil
      if o.note then note, nc = o.note(i, s) end
      if note then A.fit(note, l + 6, 682, w - 12, 24, "body", 20, nc or C.mist, "center", 11) end
      if o.done and o.done(i) then A.col(C.sun); g.circle("fill", x + 46, 556, 14); A.tick(x + 46, 556, 12, C.ink) end
      if o.t and s.gain and s.gain ~= 0 and o.t < 1.8 then
        local z = 1 + 0.5 * math.max(0, 1 - o.t * 5)
        g.push(); g.translate(x, 540 - o.t * 16); g.scale(z); A.text((s.gain > 0 and "+" or "") .. s.gain, -80, -18, 160, "display", 34, s.gain > 0 and C.good or C.bad, "center", math.min(1, (1.8 - o.t) * 2)); g.pop()
      end
    end
  end
  function K.nextHint() A.col(C.ink, 0.85); g.rectangle("fill", 1060, 524, 110, 42); K.hint(1068, 525, "right", "Next") end
end
