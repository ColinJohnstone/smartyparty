-- Sound: short effects, plus the music. Every part of the game has its own track.
-- S.update(dt, track, rush, level) says what should be playing, how fast (1 is normal) and how loud.
local unpack = unpack or table.unpack
local S = { on = true, src = {}, music = 2, fx = 2, host = 1 }
S.HOSTS = { [0] = "Off", "Max", "Holly" }
S.VOLUMES = { [0] = "Off", "Low", "Medium", "High" }
local MUSIC, FX = { [0] = 0, 0.22, 0.42, 0.7 }, { [0] = 0, 0.4, 0.75, 1 }
local TRACKS = { "menu", "r1", "r2", "r3", "r4", "final", "win" }      -- r1 to r4 are the first four rounds
-- Other versions of each. One's picked whenever that part of the music starts, never the same twice running.
local MORE = { menu = { "menu_b", "menu_c" }, r1 = { "r1_b", "r1_c" }, r2 = { "r2_b", "r2_c" }, r3 = { "r3_b", "r3_c" }, r4 = { "r4_b", "r4_c" }, final = { "final_b", "final_c" }, win = { "win_b" } }
local bags, lastOf, part = {}, {}, nil
local NAMES = { "move", "ok", "lock", "right", "wrong", "no", "open", "tick", "join", "say", "stamp", "whoosh", "snow", "go", "sting", "win", "pipes", "buzz2", "buzz3", "buzz4", "buzz5", "buzz6", "fuse", "boom", "hit", "roar", "heal" }
local GAP = { move = 0.05, tick = 0.5, say = 0.12, lock = 0.05 }       -- shortest time between repeats
local VARY = { move = true, lock = true, ok = true, say = true, tick = true }
local tracks, playing, last, clock, duck, pitch = {}, nil, {}, 0, 1, 1

function S.load(read)
  for _, n in ipairs(NAMES) do
    local ok, s = pcall(love.audio.newSource, "audio/" .. n .. ".ogg", "static")
    if ok then S.src[n] = s end
  end
  local function add(n, kind)
    local ok, s = pcall(love.audio.newSource, "audio/music_" .. n .. ".ogg", kind)
    if ok then s:setLooping(true); s:setVolume(0); tracks[n] = { src = s, v = 0 } end
  end
  for _, n in ipairs(TRACKS) do add(n, "static"); for _, m in ipairs(MORE[n]) do add(m, "stream") end end      -- the extra ones play from the file, to save memory
  local m, f = (read("sound.txt") or ""):match("(%d)%D+(%d)")
  S.music, S.fx = math.min(3, tonumber(m) or 2), math.min(3, tonumber(f) or 2)
  S.host = math.min(2, tonumber((read("sound.txt") or ""):match("^%d%D+%d%D+(%d)")) or 1)
  S.on = not require("store").read("muted.txt")
end

function S.save() require("store").write("sound.txt", S.music .. " " .. S.fx .. " " .. S.host) end

-- vol is optional: 1 is this sound's own level.
function S.play(n, vol)
  local s = S.src[n]
  if not s or not S.on or S.fx == 0 or (last[n] and clock - last[n] < (GAP[n] or 0)) then return end
  last[n] = clock
  s:stop(); s:setVolume(FX[S.fx] * (vol or 1))
  if VARY[n] then s:setPitch(0.97 + love.math.random() * 0.06) end     -- never quite the same twice
  s:play()
end
-- The answer's in: a chime if anyone got it, and two soft low notes if anyone didn't. When
-- it's some of each, the chime leads and the low notes are only a murmur behind it.
local later = {}
-- n is how many people were answering, so the host knows whether it was everybody.
function S.verdict(right, wrong, n, chance)
  local r = love.math.random
  if r() < (chance or 0.45) then
    if right and not wrong then S.talk(1, 0.75, (n or 1) > 2 and "all" .. r(2) or "right" .. r(5))
    elseif wrong and not right and (n or 1) > 1 then S.talk(1, 1.1, "none" .. r(3))
    elseif right and r() < 0.5 then S.talk(1, 0.75, "right" .. r(5)) end
  end
  if right then S.play("right") end
  if wrong then later[#later + 1] = { n = "wrong", t = right and 0.6 or 0, v = right and 0.45 or 1 } end
end
function S.buzz(i) S.play(i and i > 1 and "buzz" .. i or "lock") end
function S.stop(n) if S.src[n] then S.src[n]:stop() end end

-- The host. Every line is a short recording, and all of one host's recordings sit in a single
-- file (voice/max.dat), with voice/max.lua saying where each one starts.
local voice, talk = {}, nil
local function clips()
  local n = S.HOSTS[S.host]
  if S.host == 0 then return end
  if not voice[n] then
    local ok, index = pcall(require, "voice." .. n:lower())
    local data = ok and love.filesystem.read("voice/" .. n:lower() .. ".dat")
    voice[n] = data and { index = index, data = data } or {}
  end
  return voice[n].index and voice[n]
end
function S.has(id) local v = clips(); return v and v.index[id] ~= nil end
-- Says some lines one after another. The more important line wins: 1 is chatter, 4 is news.
-- Returns when each line starts, in seconds from now, or nil if it won't be said.
function S.talk(rank, delay, ...)
  local v = S.on and S.fx > 0 and clips()
  if not v or talk and talk.rank >= rank then return end
  local ids, at, t = {}, {}, delay
  for _, id in ipairs { ... } do local c = v.index[id]; if c then ids[#ids + 1] = id; at[#at + 1] = t; t = t + c[3] + 0.05 end end
  if #ids == 0 then return end
  if talk and talk.src then talk.src:stop() end
  talk = { rank = rank, wait = delay, ids = ids, i = 0 }
  return at
end
function S.hush() if talk and talk.src then talk.src:stop() end talk = nil end
-- The lines being said, which one it's up to, and how far into that recording it is.
function S.saying() if talk and talk.src and talk.i > 0 then return talk.ids, talk.i, talk.src:tell() end end
function S.line(id) local v = clips(); return v and v.index[id] end
function S.talking() return talk ~= nil and talk.src ~= nil end
local function speak(dt)
  if not talk then return end
  if talk.src and talk.src:isPlaying() then return end
  talk.wait = talk.wait - dt
  if talk.wait > 0 then return end
  talk.i = talk.i + 1
  local v, id = clips(), talk.ids[talk.i]
  local c = v and id and v.index[id]
  if not c then talk = nil; return end
  local ok, src = pcall(function() return love.audio.newSource(love.filesystem.newFileData(v.data:sub(c[1] + 1, c[1] + c[2]), "line.ogg"), "static") end)
  if not ok then talk = nil; return end
  src:setVolume(math.min(1, FX[S.fx] * 1.25)); src:play()
  talk.src, talk.wait = src, 0.05
end

-- Goes through every version of a part in a shuffled order before any comes round again.
local function version(n)
  local bag = bags[n]
  if not bag or #bag == 0 then
    bag = tracks[n] and { n } or {}
    for _, m in ipairs(MORE[n] or {}) do if tracks[m] then bag[#bag + 1] = m end end
    for i = #bag, 2, -1 do local j = love.math.random(i); bag[i], bag[j] = bag[j], bag[i] end
    if #bag > 1 and bag[#bag] == lastOf[n] then bag[1], bag[#bag] = bag[#bag], bag[1] end
    bags[n] = bag
  end
  lastOf[n] = table.remove(bag)
  return lastOf[n]
end

function S.update(dt, track, rush, level)
  clock = clock + dt
  for i = #later, 1, -1 do later[i].t = later[i].t - dt; if later[i].t <= 0 then S.play(later[i].n, later[i].v); table.remove(later, i) end end
  speak(dt)
  local jingle = (S.src.pipes and S.src.pipes:isPlaying()) or (S.src.win and S.src.win:isPlaying())
  local verdict = (S.src.right and S.src.right:isPlaying()) or (S.src.wrong and S.src.wrong:isPlaying())
  local want = (jingle and 0.1 or verdict and 0.6 or S.talking() and 0.45 or 1) * (level or 1)
  duck = duck + (want - duck) * math.min(1, dt * ((verdict or S.talking()) and 9 or 2.5))
  if track ~= part then                                    -- the new track starts from its first beat
    part = track
    local name = version(track)
    local t = tracks[name]
    if t then
    playing, pitch = name, rush or 1
    if t.v < 0.05 then t.src:stop(); t.src:seek(0) end
    t.src:setVolume(0); t.src:play()
    end
  end
  pitch = pitch + ((rush or 1) - pitch) * math.min(1, dt * 0.8)
  local top = S.on and MUSIC[S.music] * duck or 0
  for n, t in pairs(tracks) do
    local on = n == playing
    if on or t.v > 0 then
      t.v = math.max(0, math.min(1, t.v + (on and dt * 3 or -dt * 1.4)))
      if on then t.src:setPitch(pitch) end
      t.src:setVolume(t.v * t.v * top)
      if t.v == 0 and not on then t.src:stop() end
    end
  end
end
function S.track() return playing, pitch, part end

function S.toggle()
  S.on = not S.on
  if S.on then require("store").remove("muted.txt"); S.play("ok") else S.hush(); S.stop("pipes"); S.stop("win"); require("store").write("muted.txt", "1") end
end
return S
