-- Round: Your Pick. The leader picks the category. Get it right for a big score;
-- get it wrong and anyone who knew it collects instead.
return function(sh, K)
  local R = { title = "Your Pick" }
  local A, S, C, g = K.A, K.S, K.C, K.g
  local Q
  function R.prepare() R.all = sh.together() end
  function R.start()
    Q = sh.quiz
    R.queue, R.k, R.turns = {}, 0, (sh.crowd() and 1 or 2) * #sh.sides
    R.used = {}
    R.next()
  end
  function R.next()
    R.k = R.k + 1
    if R.k > #R.queue and R.k <= R.turns then for _, sd in ipairs(sh.lowFirst()) do R.queue[#R.queue + 1] = sd end end   -- lowest score leads first, every time round
    R.lead = R.queue[R.k]
    if not R.lead then return sh.finishRound() end
    R.phase, R.left, R.i = "pick", 15 * K.relax(), 1
    S.talk(3, 0.5, K.called(sh.active(R.lead)), "pick")
    if #sh.cats > 0 then while R.used[R.i] and R.i < #sh.cats do R.i = R.i + 1 end end
  end
  local function choose(i)
    if R.used[i] then S.play("no"); return end
    R.used[i] = true
    local n = 0; for _ in pairs(R.used) do n = n + 1 end
    if n == #sh.cats then R.used = {} end
    S.play("ok")
    R.phase = "quiz"
    local lead = R.lead
    local q = sh.draw(sh.cats[i], love.math.random(2, 3), 1.3)
    Q.start(q, R.all and sh.sides or { lead }, 18 * K.relax(), function(right)
      local led = false
      for _, sd in ipairs(right) do if sd == lead then led = true end end
      for _, sd in ipairs(right) do
        if sd == lead then sh.award(sd, Q.points(sd, 600), q.cat) else sh.award(sd, Q.points(sd, led and 200 or 400), q.cat) end
      end
    end, sh.name(lead) .. "'s pick, worth up to 600")
  end
  function R.advance()
    for _, sd in ipairs(Q.sides) do sh.rotate(sd) end
    sh.checkpoint(R.next)
  end
  function R.update(dt)
    if R.phase == "pick" then
      local b = R.left; R.left = b - dt; sh.tick(b, R.left)
      if R.left <= 0 then
        for i = 1, #sh.cats do if not R.used[i] then return choose(i) end end
      end
    else Q.update(dt); if Q.over() then R.advance() end end
  end
  function R.press(dev, kind, v, p)
    if R.phase == "pick" then
      if dev ~= sh.dev(R.lead) and dev ~= "touch" then return end
      if kind == "nav" then
        local to = R.i + ({ left = -1, right = 1, up = -3, down = 3 })[v]
        if to >= 1 and to <= #sh.cats then R.i = to; S.play("move") end
      elseif v == "right" then choose(R.i) end
    elseif Q.skip(kind, v) then R.advance() else Q.press(dev, kind, v, p) end
  end
  function R.free(seat)
    if R.phase == "pick" then return sh.active(R.lead) ~= seat end
    return Q.free(seat)
  end
  function R.progress() return R.queue and (R.k - 1) / R.turns or 0 end
  function R.draw()
    if R.phase == "quiz" then return Q.draw(600) end
    local lead = R.lead
    A.text(sh.name(lead) .. (#lead.members > 1 and ", choose your category" or ", choose a category"), 0, 52, 1280, "display", 46, sh.color(lead), "center")
    sh.bar(R.left, 15 * K.relax(), 122)
    for i, c in ipairs(sh.cats) do
      local x, y = 110 + ((i - 1) % 3) * 360, 156 + math.floor((i - 1) / 3) * 186
      local on, used = R.i == i, R.used[i]
      K.panel(x, y, 340, 166, used and C.slate or K.catColor(c), used and 0.45 or 0.98, 20)
      if on then A.col(C.snow); g.setLineWidth(7); g.rectangle("line", x - 2, y - 2, 344, 170, 22) end
      A.col(C.ink, used and 0.3 or 0.85); g.rectangle("fill", x + 24, y + 22, 52, 52, 4); sh.square(x + 29, y + 27, 42, K.catColor(c), lead.sq[i], used and 0.4 or 1)
      A.fit(c, x + 24, y + 86, 292, 70, "display", 32, used and C.mist or C.ink, "left", 18)
      if lead.sq[i] then A.text("Got it", x + 180, y + 36, 140, "body", 22, C.ink, "right", used and 0.4 or 1)
      elseif not used then A.text("Need this", x + 160, y + 36, 160, "body", 22, C.ink, "right") end
      K.hit(x, y, 340, 166, function() if K.touch.mine(sh.active(R.lead)) and not R.used[i] then R.i = i; choose(i) end end)
    end
    sh.podiums { active = lead.i }
  end
  return R
end
