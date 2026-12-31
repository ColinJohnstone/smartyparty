-- Round: The Warm-Up. Four-way questions that climb in value.
return function(sh, K)
  local R = { title = "The Warm-Up" }
  local Q
  function R.prepare() R.all = sh.together() end
  function R.start()
    Q = sh.quiz
    R.list, R.k = {}, 0
    R.cats = K.shuffle({ unpack(sh.cats) })
    if R.all then for i = 1, 6 do R.list[i] = { v = math.ceil(i / 2) * 200, d = math.ceil(i / 2) } end
    else for v = sh.crowd() and 2 or 1, 3 do for _, sd in ipairs(sh.sides) do R.list[#R.list + 1] = { v = v * 200, d = v, sd = sd } end end end
    R.next()
  end
  function R.next()
    R.k = R.k + 1
    local it = R.list[R.k]
    if not it then return sh.finishRound() end
    local q = sh.draw(R.cats[(R.k - 1) % #R.cats + 1], it.d, 1.7)
    Q.start(q, it.sd and { it.sd } or sh.sides, 18 * K.relax(), function(right)
      for _, sd in ipairs(right) do sh.award(sd, Q.points(sd, it.v), q.cat) end
    end, (it.sd and sh.name(it.sd) .. ": question " or "Question ") .. R.k .. " of " .. #R.list)
  end
  function R.advance()
    for _, sd in ipairs(Q.sides) do sh.rotate(sd) end
    sh.checkpoint(R.next)
  end
  function R.update(dt) Q.update(dt); if Q.over() then R.advance() end end
  function R.press(dev, kind, v, p) if Q.skip(kind, v) then R.advance() else Q.press(dev, kind, v, p) end end
  function R.free(seat) return Q.free(seat) end
  function R.progress() return R.list and (R.k - 1) / #R.list or 0 end
  function R.draw() Q.draw(R.list[R.k] and R.list[R.k].v) end
  return R
end
