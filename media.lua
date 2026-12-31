-- Picture questions and tunes: loads the files, draws the picture panel and plays the tune.
return function(K)
  local A, S, C, g = K.A, K.S, K.C, K.g
  local M = {}
  local cache, order = {}, {}                              -- the last few pictures
  local function picture(f)
    if cache[f] == nil then
      local ok, im = pcall(g.newImage, "packs/pictures/" .. f)
      cache[f] = ok and im and { im = im } or false
      order[#order + 1] = f
      if #order > 6 then
        local old = table.remove(order, 1)
        if cache[old] then cache[old].im:release(); for _, c in pairs(cache[old].small or {}) do c:release() end end
        cache[old] = nil
      end
    end
    return cache[f]
  end
  local LEVELS = { 7, 10, 14, 20, 30, 46 }                 -- how many blocks across, as it sharpens
  local function blocks(p, n)
    p.small = p.small or {}
    if not p.small[n] then
      local w, h = p.im:getDimensions()
      local k = n / math.max(w, h)
      local cw, ch = math.max(1, math.floor(w * k + 0.5)), math.max(1, math.floor(h * k + 0.5))
      local c = g.newCanvas(cw, ch, { dpiscale = 1, msaa = 0 })
      c:setFilter("nearest", "nearest")
      local sx, sy, sw, sh = g.getScissor()
      g.push("all"); g.reset(); g.setCanvas(c); g.clear(0, 0, 0, 0); g.setColor(1, 1, 1); g.draw(p.im, 0, 0, 0, cw / w, ch / h); g.pop()
      if sx then g.setScissor(sx, sy, sw, sh) end
      p.small[n] = c
    end
    return p.small[n]
  end

  ---------------------------------------------------------------- the tune
  local tune                                               -- { f, src, t, live }
  function M.stop() if tune then if tune.src then tune.src:stop(); tune.src:release() end tune = nil end end
  -- Called every frame. A tune plays for as long as its question is being drawn, then stops.
  function M.update(dt, quiet)
    if not tune then return end
    tune.idle = (tune.idle or 0) + 1
    if tune.idle > 3 and not quiet then return M.stop() end
    if tune.broken then return end
    if not tune.src then
      local ok, s = pcall(love.audio.newSource, "packs/tunes/" .. tune.f, "static")
      if not ok then tune.src = nil; tune.broken = true; return end
      s:setLooping(true); tune.src = s
      s:setVolume(0); s:play()
    end
    if tune.shown then tune.after = (tune.after or 0) + dt end
    local v = (tune.shown and math.max(0, math.min(1, (3.4 - tune.after) / 1.4)) * 0.6 or 1) * (S.talking() and 0.55 or 1)
    tune.v = (tune.v or 0) + ((quiet and 0 or v) - (tune.v or 0)) * math.min(1, dt * 7)
    if quiet and not tune.held then tune.src:pause(); tune.held = true elseif not quiet and tune.held then tune.src:play(); tune.held = nil end
    tune.src:setVolume(S.on and S.fx > 0 and math.min(1, tune.v * ({ 0.55, 0.85, 1 })[S.fx]) or 0)
  end
  -- How loud the music may be: silent while a tune plays.
  function M.music() return tune and not (tune.after and tune.after > 2.6) and 0 or 1 end

  local function equalizer(q, x, y, w, h, playing, t, cc)
    local n, bw = 15, w / 15
    for i = 1, n do
      local k = playing and (0.25 + 0.75 * math.abs(math.sin(t * (3.1 + i % 4 * 0.9) + i * 1.7) * math.sin(t * 1.3 + i * 0.6))) or 0.08
      local bh = math.max(8, (h - 150) * k)
      for b = 0, math.floor(bh / 16) do
        A.col(b * 16 > (h - 150) * 0.72 and C.hot or b * 16 > (h - 150) * 0.45 and C.sun or cc, playing and 0.95 or 0.35)
        g.rectangle("fill", x + (i - 1) * bw + 4, y + h - 34 - b * 16, bw - 8, 12, 2)
      end
    end
  end

  -- The picture panel. held: still reading the question. k: how much of the clock is left, 1 to 0.
  function M.draw(q, x, y, w, h, held, k, cc)
    local t = K.time()
    if q.kind == "tune" then
      K.panel(x, y, w, h, C.ink, 0.95, 20)
      if not held then
        if not tune or tune.q ~= q then M.stop(); tune = { f = q.media, q = q } end
        tune.idle, tune.shown = 0, q.show
      end
      equalizer(q, x + 24, y + 30, w - 48, h - 40, not held and not (tune.after and tune.after > 3), t, cc)
      A.text(held and "Listen up..." or q.show and "That was" or "Name that tune!", x, y + 34, w, "display", 34, C.snow, "center")
      if q.show then A.fit(q.opts[q.correct], x + 20, y + 70, w - 40, 70, "display", 40, C.good, "center", 18) end
      return
    end
    local p = picture(q.media)
    local shape = q.style == "silhouette"
    local since = q.shownAt and t - q.shownAt or 0
    if shape and not (q.show and since > 0.25) then
      K.panel(x, y, w, h, held and C.ink or C.mist, 0.97, 20)
    else K.panel(x, y, w, h, C.ink, 0.95, 20) end
    if held or not p then                                  -- six flickering squares until the clock starts
      local s = 58
      for i = 0, 5 do
        local on = 0.25 + 0.6 * math.max(0, math.sin(t * 5 - i * 0.9))
        A.col(cc, on); g.rectangle("fill", x + w / 2 - s * 1.72 + i % 3 * s * 1.17, y + h / 2 - s * 1.1 + math.floor(i / 3) * s * 1.17, s, s, 4)
      end
      if not p then A.text("The picture's missing", x, y + h - 60, w, "body", 22, C.mist, "center") end
      return
    end
    local iw, ih = p.im:getDimensions()
    local z = math.min((w - 44) / iw, (h - 60) / ih, 1.05)
    local cx, cy = x + w / 2, y + h / 2 + 8
    local pop = q.goAt and math.min(1, (t - q.goAt) / 0.28) or 1
    pop = 1 + 0.12 * math.sin(pop * math.pi) - 0.25 * (1 - pop) ^ 2
    if q.show then pop = 1 + 0.07 * math.sin(math.min(1, since / 0.45) * math.pi) end
    if q.style == "pixels" and not q.show then
      local done = 1 - math.max(0, math.min(1, k))         -- clear by the time two thirds of the clock has gone
      local l = math.floor(done / 0.66 * #LEVELS) + 1
      if l <= #LEVELS then
        local n = LEVELS[l]
        local c = blocks(p, n)
        g.setColor(1, 1, 1); g.setBlendMode("alpha", "premultiplied")
        g.draw(c, cx, cy, 0, z * pop * iw / c:getWidth(), z * pop * ih / c:getHeight(), c:getWidth() / 2, c:getHeight() / 2)
        g.setBlendMode("alpha")
        return
      end
    end
    if shape and not q.show then g.setColor(0.02, 0.05, 0.08) else g.setColor(1, 1, 1) end
    g.draw(p.im, cx, cy, 0, z * pop, z * pop, iw / 2, ih / 2)
    if shape and q.show and since < 0.3 then g.setColor(0.02, 0.05, 0.08, 1 - since / 0.3); g.draw(p.im, cx, cy, 0, z * pop, z * pop, iw / 2, ih / 2) end
  end
  -- Loads the picture while the category card is up, so nothing stutters later.
  function M.ready(q) if q.kind == "picture" and not q.loaded then q.loaded = true; local p = picture(q.media); if p and q.style == "pixels" then for _, n in ipairs(LEVELS) do blocks(p, n) end end end end
  return M
end
