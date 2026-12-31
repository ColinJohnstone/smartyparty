-- Opens the Switch's own controller screen (up to eight controllers).
-- LOVE for Switch has a function that does this, but offers no command for it. This finds
-- that function inside the running program and calls it. It knows one version, love-nx
-- 11.5-nx1, and checks the program is exactly that before touching anything. With any other
-- version it does nothing, and the game falls back to its own controllers screen.
local N = { slots = 8 }
local SHOW, STATE, STRIDE = 0x11d4f0, 0xd091f8, 0x78        -- the function, and its table of controllers
local SIZE, TEXT, BSS = 0xcf9000, 0x937000, 0x169000
local MAPS = { [0xa229c0] = true, [0xa228e0] = true, [0xa22800] = true }
local CODE = { 0xd11203ff, 0xa9007bfd, 0x910003fd, 0xa90153f3 }  -- how the function starts
local ffi, base

function N.find(fn, lib)
  ffi = lib
  local at = tonumber(tostring(fn):match("0x%x+$") or "")
  if not at or not ffi.abi("gc64") then return end
  local p = tonumber(ffi.cast("uint64_t *", at + 40)[0])     -- the C code behind a LOVE function
  p = p - p % 4096
  for _ = 0, TEXT / 4096 do                                  -- walk back to the start of the program
    local h = ffi.cast("uint32_t *", p)
    if h[4] == 0x304f524e then
      if h[6] ~= SIZE or h[9] ~= TEXT or h[14] ~= BSS then return end
      local f = ffi.cast("uint32_t *", p + SHOW)
      for i, w in ipairs(CODE) do if f[i - 1] ~= w then return end end
      for i = 0, N.slots - 1 do
        local map = tonumber(ffi.cast("uint64_t *", p + STATE + i * STRIDE + 0x60)[0])
        if not MAPS[map - p] then return end
      end
      return p
    end
    p = p - 4096
  end
end
function N.load()
  if love.system.getOS() ~= "NX" then return end
  local ok, lib = pcall(require, "ffi")
  if not ok then return end
  local good, b = pcall(N.find, love.timer.getTime, lib)
  base = good and b or nil
  N.ready = base ~= nil
end
function N.call(address) ffi.cast("void (*)(uint32_t)", address)(0) end
-- Shows the screen, waits until it's closed, and returns the connected slots, such as { 1, 2, 5 }.
function N.show()
  N.call(base + SHOW)
  return N.connected()
end
function N.connected()
  local o = {}
  for i = 0, N.slots - 1 do
    if ffi.cast("uint32_t *", base + STATE + i * STRIDE + 0x68)[0] ~= 0 then o[#o + 1] = i + 1 end
  end
  if o[1] ~= 1 and ffi.cast("uint8_t *", base + STATE + 3)[0] ~= 0 then table.insert(o, 1, 1) end   -- Joy-Cons on the console
  return o
end
-- True when the Joy-Cons attached to the console (or a Switch Lite's buttons) are the only
-- controls there are. The Switch's screen turns those away unless it's opened for one player,
-- so the game must not open it then.
function N.attached()
  if not base or ffi.cast("uint8_t *", base + STATE + 3)[0] == 0 then return false end
  for i = 0, N.slots - 1 do if ffi.cast("uint8_t *", base + STATE + i * STRIDE + 1)[0] ~= 0 then return false end end
  return true
end
function N.setBase(b) base = b end
return N
