-- The drawing board for the characters: small, flat pixel art with a black line round everything
-- and one hard-edged shade. A frame is built a pixel at a time and turned into a picture, so it
-- needs no shaders and looks the same on every machine.
return function(A, W0, H0, OX0, OY0)
  local floor, abs, max, min = math.floor, math.abs, math.max, math.min
  local char, concat = string.char, table.concat
  local S = {}
  S.W, S.H, S.OX, S.OY = W0 or 64, H0 or 72, OX0 or 12, OY0 or 29                    -- a frame's size, and where the drawing's 0, 0 is in it
  local W, H, OX, OY = S.W, S.H, S.OX, S.OY
  local pix, ox, oy, flip = {}, 0, 0, false
  local coded = {}
  local function code(c)                                   -- a colour as four bytes
    local k = coded[c]
    if not k then k = char(floor(max(0, min(1, c[1])) * 255 + 0.5), floor(max(0, min(1, c[2])) * 255 + 0.5), floor(max(0, min(1, c[3])) * 255 + 0.5), 255); coded[c] = k end
    return k
  end
  setmetatable(coded, { __mode = "k" })
  S.K = { 16 / 255, 16 / 255, 24 / 255 }
  S.WHITE = { 248 / 255, 248 / 255, 248 / 255 }
  local function dot(x, y, k) if x >= 0 and x < W and y >= 0 and y < H then pix[y * W + x + 1] = k end end
  local function line(x0, y0, x1, y1, k)
    local dx, dy, sx, sy = abs(x1 - x0), -abs(y1 - y0), x0 < x1 and 1 or -1, y0 < y1 and 1 or -1
    local e = dx + dy
    while true do
      dot(x0, y0, k)
      if x0 == x1 and y0 == y1 then return end
      local q = 2 * e
      if q >= dy then e = e + dy; x0 = x0 + sx end
      if q <= dx then e = e + dx; y0 = y0 + sy end
    end
  end
  local function place(p) local o = {}; for i = 1, #p, 2 do o[i], o[i + 1] = floor(p[i] + ox + 0.5) + OX, floor(p[i + 1] + oy + 0.5) + OY end return o end
  local function fill(p, k, edge)
    local n = #p
    local top, low = 1e9, -1e9
    for i = 2, n, 2 do top, low = min(top, p[i]), max(low, p[i]) end
    for y = top, low do                                    -- between each pair of sides
      local xs, yy = {}, y + 0.01
      local x1, y1 = p[n - 1], p[n]
      for i = 1, n, 2 do local x2, y2 = p[i], p[i + 1]; if (y1 > yy) ~= (y2 > yy) then xs[#xs + 1] = x1 + (yy - y1) * (x2 - x1) / (y2 - y1) end x1, y1 = x2, y2 end
      table.sort(xs)
      for i = 1, #xs - 1, 2 do for x = math.ceil(xs[i] - 0.5), floor(xs[i + 1] + 0.5) do dot(x, y, k) end end
    end
    local x1, y1 = p[n - 1], p[n]
    for i = 1, n, 2 do line(x1, y1, p[i], p[i + 1], edge); x1, y1 = p[i], p[i + 1] end
  end
  function S.clear() pix, ox, oy = {}, 0, 0 end
  function S.at(x, y) ox, oy = x or 0, y or 0 end          -- moves everything drawn next
  function S.where() return ox, oy end
  function S.P(c, ...) fill(place { ... }, code(c), code(S.K)) end      -- a shape with a black line round it
  function S.F(c, ...) local k = code(c); fill(place { ... }, k, k) end -- a patch with none
  function S.L(c, ...) local p, k = place { ... }, code(c); for i = 1, #p - 2, 2 do line(p[i], p[i + 1], p[i + 2], p[i + 3], k) end end
  function S.D(c, ...) local p, k = place { ... }, code(c); for i = 1, #p, 2 do dot(p[i], p[i + 1], k) end end
  function S.R(c, x, y, w, h) local k = code(c); x, y = floor(x + ox + 0.5) + OX, floor(y + oy + 0.5) + OY; for j = y, y + (h or 1) - 1 do for i = x, x + (w or 1) - 1 do dot(i, j, k) end end end
  function S.B(c, x, y, w, h) S.R(S.K, x - 1, y - 1, w + 2, h + 2); S.R(c, x, y, w, h) end      -- a box with a line round it
  -- Colours over what's already there, and nowhere else: stripes and shade that follow a shape.
  function S.over(from, to, x, y, w, h)
    local a, b = code(from), code(to); x, y = floor(x + ox + 0.5) + OX, floor(y + oy + 0.5) + OY
    for j = max(0, y), min(H - 1, y + h - 1) do for i = max(0, x), min(W - 1, x + w - 1) do local q = j * W + i + 1; if pix[q] == a then pix[q] = b end end end
  end
  -- Moves everything drawn so far: o.up lifts it, o.dx slides it, o.turned faces it the other way,
  -- o.quarter turns it by quarters, o.dig cuts off what's under the floor (the row at y = floorY),
  -- and o.fade from 0 to 1 dissolves it.
  function S.move(o)
    local q, up, dx, new = (o.quarter or 0) % 4, floor((o.up or 0) + 0.5), floor((o.dx or 0) + 0.5), {}
    local cx, cy = OX + 20.5, OY + 21.5
    local low = o.dig and OY + 40 or H
    local gone = o.fade or 0
    if gone < 1 then
      for i, k in pairs(pix) do
        local x, y = (i - 1) % W, floor((i - 1) / W)
        if o.turned then x = 2 * cx - x end
        if q == 1 then x, y = cx - (y - cy), cy + (x - cx) elseif q == 2 then x, y = 2 * cx - x, 2 * cy - y elseif q == 3 then x, y = cx + (y - cy), cy - (x - cx) end
        x, y = x + dx, y - up
        if x >= 0 and x < W and y >= 0 and y < H and y <= low and (gone == 0 or (x * 7 + y * 13 + (x * y) % 5) % 16 >= gone * 16) then new[y * W + x + 1] = k end
      end
    end
    pix = new
  end
  function S.under(fn) local top = pix; pix = {}; fn(); for i, k in pairs(top) do pix[i] = k end end      -- draws behind what's there
  -- The finished frame, moved up by lift, with a white line outside the black one so it stands
  -- out on a dark stage. turned faces it the other way.
  function S.finish(lift, turned)
    local o, clear, white = {}, "\0\0\0\0", code(S.WHITE)
    lift = floor((lift or 0) + 0.5)
    local n = 0
    local function get(x, y) if x < 0 or x >= W or y < 0 or y >= H then return nil end if turned then x = 2 * (OX + 20) + 1 - x; if x < 0 or x >= W then return nil end end return pix[y * W + x + 1] end
    for y = 0, H - 1 do
      local sy = y + lift
      for x = 0, W - 1 do
        n = n + 1
        o[n] = get(x, sy) or ((get(x - 1, sy) or get(x + 1, sy) or get(x, sy - 1) or get(x, sy + 1)) and white) or clear
      end
    end
    local im = love.graphics.newImage(love.image.newImageData(W, H, "rgba8", concat(o)))
    im:setFilter("nearest", "nearest")
    return im
  end
  return S
end
