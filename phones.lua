-- Phones as controllers. The game runs a tiny web server on the local Wi-Fi: a phone opens the
-- address on the TV (or scans the code), gets one page (phone.html), and keeps a WebSocket open.
-- Nothing goes over the internet.
--
-- What a phone shows is worked out here, as a small table, and sent whenever it changes. So a
-- phone that drops out and comes back is always up to date.
return function(K)
  local A, I, S, C, g = K.A, K.I, K.S, K.C, K.g
  local N = { on = false, list = {}, MAX = 40, hold = {} }
  local PORTS = { 8080, 8081, 8090, 5000 }
  local GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
  local CONNS, LONGEST = 72, 600                           -- most connections at once, longest message
  local QUIET, GONE = 11, 8                                -- seconds without a word before it's cut off, and before its player counts as gone
  local okS, socket = pcall(require, "socket")
  local okB, bit = pcall(require, "bit")
  N.can = okS and type(socket) == "table" and socket.tcp ~= nil and okB and love.system.getOS() ~= "Web"
  local server, conns, banned = nil, {}, {}
  local clock, polled, pushed, looked, ids = 0, 0, 0, -99, 0
  local page, sheet
  local byte, char = string.byte, string.char

  ------------------------------------------------------------- small tools
  local function json(v)
    local t = type(v)
    if t == "string" then
      return '"' .. v:gsub('[%c"\\]', function(c) return c == '"' and '\\"' or c == "\\" and "\\\\" or ("\\u%04x"):format(byte(c)) end) .. '"'
    elseif t == "table" then
      local o = {}
      if #v > 0 then for i, x in ipairs(v) do o[i] = json(x) end return "[" .. table.concat(o, ",") .. "]" end
      local keys = {}
      for k in pairs(v) do keys[#keys + 1] = k end
      table.sort(keys)                                     -- always the same order, so the same table is the same text
      for i, k in ipairs(keys) do o[i] = json(k) .. ":" .. json(v[k]) end
      return "{" .. table.concat(o, ",") .. "}"
    end
    return tostring(v)
  end
  -- Only letters the game's own lettering has, and not too many of them.
  local function tidyName(s)
    local f, o, n = A.font("body", 20), {}, 0
    for c in (s or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
      local ok, has = pcall(f.hasGlyphs, f, c)
      if ok and has and not c:match("^[%c|<>]$") and n < 12 then n = n + 1; o[n] = c end
    end
    return (table.concat(o):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " "))
  end
  local function alone(name, me)                           -- no two players with the same name
    local taken, try, k = true, name, 1
    while taken do
      taken = false
      for _, p in ipairs(N.list) do if p ~= me and p.name:lower() == try:lower() then taken = true end end
      if taken then k = k + 1; try = name .. " " .. k end
    end
    return try
  end

  -- A whole number from a phone, or 0 if it sent something silly.
  function N.whole(s) local n = tonumber(s); return n and n == n and math.abs(n) < 1e6 and math.floor(n) or 0 end

  ------------------------------------------------------------- the address
  local function usable(ip) return type(ip) == "string" and ip:match("^%d+%.%d+%.%d+%.%d+$") and not ip:match("^127%.") and not ip:match("^0%.") and ip or nil end
  local function findIp()
    -- A Switch gives its own address when asked for its name.
    if I.nx then local ok, n = pcall(socket.dns.gethostname); if ok and usable(n) then return n end end
    -- Aiming a UDP socket somewhere sends nothing, but shows which address would be used.
    local ok, ip = pcall(function()
      local u = (socket.udp4 or socket.udp)()
      u:setpeername("192.0.2.1", 9)
      local a = u:getsockname()
      u:close()
      return a
    end)
    return ok and usable(ip) or nil
  end
  function N.address() return N.ip and N.port and N.ip .. ":" .. N.port end

  ------------------------------------------------------------- starting and stopping
  local function open()
    N.error = nil
    for _, port in ipairs(PORTS) do
      local s = (socket.tcp4 or socket.tcp)()
      if s then
        pcall(s.setoption, s, "reuseaddr", true)
        local ok, e = s:bind("*", port)
        if ok then ok, e = s:listen(16) end
        if ok then s:settimeout(0); server, N.port = s, port; return true end
        N.error = tostring(e); s:close()
      end
    end
    N.error = N.error or "The network isn't available"
    return false
  end
  function N.start()
    if N.on or not N.can then return N.on end
    N.ip, looked = findIp(), clock
    if not open() then return false end
    N.on = true
    return true
  end
  local function drop(c)
    if c.dead then return end
    c.dead = true
    pcall(c.s.close, c.s)
    if c.p and c.p.conn == c then c.p.conn, c.p.lost = nil, clock end
  end
  function N.stop()
    for _, c in ipairs(conns) do drop(c) end
    if server then pcall(server.close, server) end
    server, conns, N.on, N.list, banned = nil, {}, false, {}, {}
    for k in pairs(N.hold) do N.hold[k] = nil end
  end

  ------------------------------------------------------------- sending
  local function flush(c)
    while c.out and not c.dead do
      local n, e, last = c.s:send(c.out, c.at)
      if n then
        c.out = nil
        if c.close then pcall(c.s.shutdown, c.s, "send"); c.bye = clock end
      else
        c.at = (last or c.at - 1) + 1
        if e ~= "timeout" then drop(c) end
        return
      end
    end
  end
  local function send(c, data)
    if c.dead then return end
    if c.out then
      c.out = c.out:sub(c.at) .. data
      if #c.out > 200000 then return drop(c) end
    else c.out = data end
    c.at = 1
    flush(c)
  end
  local function frame(c, op, text)
    local n = #text
    send(c, char(128 + op) .. (n < 126 and char(n) or char(126, math.floor(n / 256), n % 256)) .. text)
  end
  local function reply(c, status, kind, body, keep)
    c.close = true
    send(c, "HTTP/1.1 " .. status .. "\r\nContent-Type: " .. kind .. "\r\nContent-Length: " .. #body .. "\r\nCache-Control: " .. (keep and "max-age=3600" or "no-store") .. "\r\nConnection: close\r\n\r\n" .. body)
  end
  function N.tell(p, t) if p.conn then frame(p.conn, 1, json(t)) end end

  -- Every animal on one picture, for choosing from.
  N.FACES = #A.animals - 1                                 -- all but the last, which is a person in parts
  local CELL, ACROSS = 96, 7
  function N.look(a, k) return { a = a, coat = 1, hat = 1, scarf = 1, eyes = 1, beard = 1, fx = 1, move = (k or a) % #A.moves + 1, col = A.pc[((k or a) - 1) % 8 + 1] } end
  local cv, painted = nil, 0
  local function paintFace()                               -- one a frame, so the game never stutters
    local i, Z = painted + 1, A.sprite.S
    if not cv then cv = g.newCanvas(CELL * ACROSS, CELL * math.ceil(N.FACES / ACROSS), { dpiscale = 1, msaa = 0 }) end
    local im = A.sprite.paint(N.look(i), C.slate, "idle", 0)
    g.push("all"); g.reset(); g.setCanvas(cv)
    if i == 1 then g.clear(0, 0, 0, 0) end
    g.setBlendMode("alpha", "premultiplied")
    g.setScissor((i - 1) % ACROSS * CELL, math.floor((i - 1) / ACROSS) * CELL, CELL, CELL)
    g.draw(im, (i - 1) % ACROSS * CELL + CELL / 2, math.floor((i - 1) / ACROSS) * CELL + CELL - 7, 0, 2, 2, Z.OX + 20.5, Z.OY + 41)
    g.pop(); im:release()
    painted = i
    if i == N.FACES then sheet = cv:newImageData():encode("png"):getString(); cv:release(); cv = nil end
  end
  local function pageText()
    if not page then
      local names = {}
      for i = 1, N.FACES do names[i] = A.animals[i] end
      page = (love.filesystem.read("phone.html") or "The page is missing"):gsub("__TITLE__", (require("name").title)):gsub("__FACES__", (json(names):gsub("%%", "%%%%")))
    end
    return page
  end

  ------------------------------------------------------------- players
  local function byToken(t) for _, p in ipairs(N.list) do if p.token == t then return p end end end
  function N.byDev(dev) for _, p in ipairs(N.list) do if p.dev == dev then return p end end end
  function N.count() local n = 0; for _, p in ipairs(N.list) do if p.conn then n = n + 1 end end return n end
  -- The first phone in can start things, in case nobody has a controller.
  function N.lead() for _, p in ipairs(N.list) do if p.conn then return p end end end
  function N.remove(p, ban)
    for i, x in ipairs(N.list) do if x == p then table.remove(N.list, i); break end end
    N.hold[p.dev] = nil
    if ban then banned[p.token] = true end
    if p.conn then frame(p.conn, 1, json { s = ban and "out" or "bye" }); p.conn.p = nil; p.conn = nil end
  end
  local function hello(c, token, name, a)
    if not token or not token:match("^%w+$") or #token < 8 or #token > 40 then return drop(c) end
    if banned[token] then return frame(c, 1, json { s = "out" }) end
    local p = byToken(token)
    if p then
      if p.conn and p.conn ~= c then frame(p.conn, 1, json { s = "moved" }); p.conn.p = nil; drop(p.conn) end
    else
      if #N.list >= N.MAX then return frame(c, 1, json { s = "full" }) end
      ids = ids + 1
      p = { id = ids, dev = "phone" .. ids, token = token }
      N.list[#N.list + 1] = p
      S.play("join")
    end
    if c.p and c.p ~= p then c.p.conn = nil end
    name = tidyName(name)
    p.name = alone(name ~= "" and name or "Player " .. p.id, p)
    p.a = math.max(1, math.min(N.FACES, N.whole(a)))
    p.L = N.look(p.a, p.id); p.L.name = p.name
    p.conn, c.p, p.sent, p.lost, p.gone = c, p, nil, nil, nil
    if K.phoneBack then K.phoneBack(p) end
  end

  local function hexOf(c) return ("%02X%02X%02X"):format(c[1] * 255, c[2] * 255, c[3] * 255) end

  -- What a phone should be showing.
  local function view(p)
    local st = K.now()
    local v
    if st.phoneView then v = st.phoneView(p)
    elseif K.seatsOf(p.dev) > 0 then
      v = { s = "pad", r = st == K.lobby and "ready" or nil }
    elseif st == K.lobby and K.canSeat() then v = { s = "ready", h = "You're connected", m = "Join in to use your phone as a controller.", go = "Join the game", act = "j" }
    else v = { s = "look", h = "You're connected", m = "You'll be in the next Phone Party. Watch the TV." } end
    local seat = v.s == "pad" and K.lastSeat(p.dev)
    v.n, v.a, v.c = p.name, p.a, seat and hexOf(A.pc[seat]) or p.L.hex
    return v
  end
  function N.push(p)
    if not p.conn then return end
    p.L.hex = p.L.hex or hexOf(p.L.col)
    local t = json(view(p))
    if t ~= p.sent then p.sent = t; frame(p.conn, 1, t) end
  end

  local NAV = { up = "top", down = "bottom", left = "left", right = "right" }
  local FACE = { top = true, right = true, bottom = true, left = true }
  local function heard(c, text)
    local w = {}
    for x in (text .. "\t"):gmatch("(.-)\t") do w[#w + 1] = x end
    local k, p = w[1], c.p
    if k == "hi" then hello(c, w[2], w[3], w[4])
    elseif k == "p" then frame(c, 1, '{"s":"p"}')          -- still here
    elseif not p then return
    elseif k == "x" then
      if K.phoneLeft then K.phoneLeft(p) end
      N.remove(p)
      return
    else
      local st = K.now()
      if st.phone then K.safely(function() st.phone(p, k, w[2], w[3]) end)
      elseif k == "j" then if st == K.lobby and K.seatsOf(p.dev) == 0 then K.safely(function() K.seatPhone(p) end) end
      elseif K.seatsOf(p.dev) == 0 then return
      elseif k == "n" and NAV[w[2]] then I.emit(p.dev, "nav", w[2], NAV[w[2]])
      elseif k == "f" and FACE[w[2]] then I.emit(p.dev, "face", w[2])
      elseif k == "h" then N.hold[p.dev] = math.max(-1, math.min(1, N.whole(w[2])))
      elseif k == "m" then if K.inGame[st] then I.emit(p.dev, "start") end
      elseif k == "e" then
        local i = N.whole(w[2])
        if i >= 1 and i <= 8 then K.wheel.send(K.lastSeat(p.dev), i) end
      end
    end
    if c.p then N.push(c.p) end
  end

  ------------------------------------------------------------- reading
  local function request(c)
    local stop = c.buf:find("\r\n\r\n", 1, true)
    if not stop then if #c.buf > 6000 then drop(c) end return end
    local head = c.buf:sub(1, stop + 1)
    c.buf = c.buf:sub(stop + 4)
    local path = head:match("^GET ([^%s?]*)")
    local key = head:match("\r\n[Ss][Ee][Cc]%-[Ww]eb[Ss]ocket%-[Kk]ey:%s*([^\r\n]-)%s*\r\n") or head:match("\r\nsec%-websocket%-key:%s*([^\r\n]-)%s*\r\n")
    if path == "/ws" and key then
      c.ws = true
      send(c, "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: " .. love.data.encode("string", "base64", love.data.hash("sha1", key .. GUID)) .. "\r\n\r\n")
    elseif path == "/" then reply(c, "200 OK", "text/html; charset=utf-8", pageText())
    elseif path == "/faces.png" then c.face = true         -- sent once they're painted
    else reply(c, path and "404 Not Found" or "400 Bad Request", "text/plain", "Nothing here") end
  end
  local function messages(c)
    while not c.dead do
      local b = c.buf
      if #b < 2 then return end
      local b1, b2 = byte(b, 1, 2)
      local op, n, at = b1 % 16, b2 % 128, 3
      if b2 < 128 or b1 < 128 or n == 127 then return drop(c) end      -- phones always mask, and never send much
      if n == 126 then if #b < 4 then return end local h, l = byte(b, 3, 4); n, at = h * 256 + l, 5 end
      if n > LONGEST then return drop(c) end
      if #b < at + 3 + n then return end
      local m, o = { byte(b, at, at + 3) }, {}
      for i = 1, n do o[i] = char(bit.bxor(byte(b, at + 3 + i), m[(i - 1) % 4 + 1])) end
      c.buf = b:sub(at + 4 + n)
      if op == 1 then if not pcall(heard, c, table.concat(o)) then return drop(c) end
      elseif op == 8 then return drop(c)
      elseif op == 9 then frame(c, 10, table.concat(o)) end
    end
  end
  local function read(c)
    for _ = 1, 3 do
      local d, e, part = c.s:receive(1024)
      local got = d or part
      if got and #got > 0 then c.buf, c.t = c.buf .. got, clock end
      if not d then if e ~= "timeout" then c.over = true end break end
    end
    if not c.close and not c.face then if c.ws then messages(c) else request(c); if c.ws then messages(c) end end end
    if c.over then drop(c) end
  end

  function N.update(dt)
    if not N.on then return end
    clock = clock + dt
    if not sheet then paintFace() end
    if clock - looked > 3 then                             -- the address can change, or turn up late
      looked = clock
      N.ip = findIp()
      if not server then open() end
    end
    if server then
      for _ = 1, 6 do
        local s, e = server:accept()
        if not s then
          if e ~= "timeout" then pcall(server.close, server); server, looked = nil, clock end      -- the Switch slept: open again shortly
          break
        end
        if #conns >= CONNS then s:close() else
          s:settimeout(0); pcall(s.setoption, s, "tcp-nodelay", true)
          conns[#conns + 1] = { s = s, buf = "", t = clock }
        end
      end
    end
    if clock - polled > 0.03 then
      polled = clock
      for _, c in ipairs(conns) do
        if not c.dead then read(c) end
        if c.face and sheet then c.face = nil; reply(c, "200 OK", "image/png", sheet, true) end
        if not c.dead and c.out then flush(c) end
        if not c.dead and (clock - c.t > (c.ws and QUIET or 20) or c.bye and clock - c.bye > 2) then drop(c) end
      end
      for i = #conns, 1, -1 do if conns[i].dead then table.remove(conns, i) end end
    end
    if clock - pushed > 0.1 then
      pushed = clock
      for _, p in ipairs(N.list) do N.push(p) end
    end
    for i = #N.list, 1, -1 do
      local p = N.list[i]
      if p.lost and not p.gone and clock - p.lost > GONE then
        p.gone = true; N.hold[p.dev] = nil
        if K.phoneGone then K.phoneGone(p) end
      end
      if p.lost and clock - p.lost > 30 and K.seatsOf(p.dev) == 0 and not (K.now().keepPhones and K.now().keepPhones()) then table.remove(N.list, i) end
    end
  end
  N.hold = I.phoneHeld
  function N.buzz(dev, secs) local p = N.byDev(dev); if p then N.tell(p, { s = "v", v = math.floor(secs * 1000) }) end end

  I.phone = N.buzz

  ------------------------------------------------------------- the QR code
  -- Version 3, error level M: 29 squares across, and room for 42 letters, which any address fits.
  local EXP, LOG = {}, {}
  local function field()
    local x = 1
    for i = 0, 254 do EXP[i], LOG[x] = x, i; x = x * 2; if x > 255 then x = bit.bxor(x, 0x11D) end end
  end
  local function qr(text)
    if not EXP[0] then field() end
    local DATA, EC, W = 44, 26, 29
    local bits = {}
    local function put(v, n) for i = n - 1, 0, -1 do bits[#bits + 1] = math.floor(v / 2 ^ i) % 2 end end
    put(4, 4); put(#text, 8)
    for i = 1, #text do put(byte(text, i), 8) end
    put(0, math.min(4, DATA * 8 - #bits))
    while #bits % 8 > 0 do bits[#bits + 1] = 0 end
    local pad = 236
    while #bits < DATA * 8 do put(pad, 8); pad = pad == 236 and 17 or 236 end
    local d = {}
    for i = 1, DATA do local v = 0; for k = 1, 8 do v = v * 2 + bits[(i - 1) * 8 + k] end d[i] = v end
    local gen = { 1 }                                      -- the generator, highest power first
    for i = 0, EC - 1 do
      local n = {}
      for k = 1, #gen + 1 do n[k] = bit.bxor(gen[k] or 0, gen[k - 1] and gen[k - 1] ~= 0 and EXP[(LOG[gen[k - 1]] + i) % 255] or 0) end
      gen = n
    end
    local r = {}
    for i = 1, EC do r[i] = 0 end
    for i = 1, DATA do
      local f = bit.bxor(d[i], r[1])
      for k = 1, EC do r[k] = bit.bxor(r[k + 1] or 0, f ~= 0 and EXP[(LOG[f] + LOG[gen[k + 1]]) % 255] or 0) end
    end
    for i = 1, EC do d[DATA + i] = r[i] end
    local m, fixed = {}, {}
    for y = 0, W - 1 do m[y], fixed[y] = {}, {} end
    local function set(x, y, v) if x >= 0 and y >= 0 and x < W and y < W then m[y][x], fixed[y][x] = v and 1 or 0, true end end
    for _, o in ipairs { { 0, 0 }, { W - 7, 0 }, { 0, W - 7 } } do
      for y = -1, 7 do for x = -1, 7 do
        local e = math.max(math.abs(x - 3), math.abs(y - 3))
        set(o[1] + x, o[2] + y, e ~= 2 and e ~= 4)
      end end
    end
    for y = -2, 2 do for x = -2, 2 do set(22 + x, 22 + y, math.max(math.abs(x), math.abs(y)) ~= 1) end end
    for i = 8, W - 9 do set(i, 6, i % 2 == 0); set(6, i, i % 2 == 0) end
    -- format: level M (00) and mask 0, with its check bits
    local f = 0
    for _ = 1, 10 do f = f * 2; if f >= 1024 then f = bit.bxor(f, 0x537) end end
    f = bit.bxor(f, 0x5412)
    local function fb(i) return math.floor(f / 2 ^ i) % 2 == 1 end
    for i = 0, 5 do set(8, i, fb(i)) end
    set(8, 7, fb(6)); set(8, 8, fb(7)); set(7, 8, fb(8))
    for i = 9, 14 do set(14 - i, 8, fb(i)) end
    for i = 0, 7 do set(W - 1 - i, 8, fb(i)) end
    for i = 8, 14 do set(8, W - 15 + i, fb(i)) end
    set(8, W - 8, true)
    local n, up, x = 0, true, W - 1
    while x > 0 do
      if x == 6 then x = 5 end
      for k = 0, W - 1 do
        local y = up and W - 1 - k or k
        for dx = 0, 1 do
          local cx = x - dx
          if not fixed[y][cx] then
            local v = math.floor((d[math.floor(n / 8) + 1] or 0) / 2 ^ (7 - n % 8)) % 2
            n = n + 1
            m[y][cx] = (cx + y) % 2 == 0 and 1 - v or v
          end
        end
      end
      up, x = not up, x - 2
    end
    return m, W
  end
  N.qr = qr
  local made = {}
  function N.drawCode(x, y, size)                          -- with the white edge a code needs
    local url = "http://" .. N.address()
    if made.url ~= url then made.url, made.m, made.w = url, qr(url) end
    local s = size / (made.w + 6)
    g.setColor(1, 1, 1); A.rect("fill", x, y, size, size)
    g.setColor(0, 0, 0)
    for r = 0, made.w - 1 do
      local c = 0
      while c < made.w do                                  -- runs of black in one piece, so no hairlines
        if made.m[r][c] == 1 then
          local e = c
          while e + 1 < made.w and made.m[r][e + 1] == 1 do e = e + 1 end
          A.rect("fill", x + (c + 3) * s, y + (r + 3) * s, (e - c + 1) * s, s + 0.15)
          c = e + 1
        else c = c + 1 end
      end
    end
  end
  -- The code, the address and a word of help, in a box w wide. Returns how tall it came out.
  function N.drawJoin(x, y, w)
    if not N.can or N.error or not N.address() then
      K.panel(x, y, w, w, C.ink, 0.9, 16)
      A.fit(not N.can and "Phones can't connect here" or N.error and "Couldn't start the connection" or "No Wi-Fi", x + 20, y + w * 0.12, w - 40, w * 0.24, "display", 40, C.hot, "center", 18)
      A.fit(not N.can and "This version of the game can't use the network." or N.error and "The console said: " .. N.error .. ". Go back and try again." or
        I.nx and "Connect the Switch to your Wi-Fi in System Settings, then come back here." or "Connect this computer to your Wi-Fi.", x + 24, y + w * 0.38, w - 48, w * 0.5, "body", 24, C.snow, "center", 14)
      return w
    end
    N.drawCode(x, y, w)
    A.text("Scan it, or type this in a browser", x - 10, y + w + 8, w + 20, "body", 18, C.mist, "center")
    A.fit(N.address(), x - 20, y + w + 30, w + 40, 44, "body", 32, C.sun, "center", 18)
    A.text("Same Wi-Fi as the " .. (I.nx and "Switch" or "computer"), x - 10, y + w + 74, w + 20, "body", 18, C.mist, "center")
    return w + 98
  end
  return N
end
