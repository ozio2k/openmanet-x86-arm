-- SPDX-License-Identifier: GPL-3.0-only
-- Transmit load for the single-radio hardware test (tools/hw/omu-hw-run.sh).
-- Sends 1400-byte UDP broadcast datagrams (to 255.255.255.255, port 9, the
-- discard port) out of one network device as fast as it accepts them, for a
-- given number of seconds. Nothing needs to receive them.
-- Usage: lua omu-load.lua <device> <seconds>
local nixio = require "nixio"
local dev, secs = arg[1], tonumber(arg[2] or "0")
assert(dev and secs and secs > 0, "usage: lua omu-load.lua <device> <seconds>")
-- Reopen the socket after send errors: when the radio re-enumerates, its
-- network device is recreated and a socket bound to the old one stays broken.
local function open()
  local s = nixio.socket("inet", "dgram")
  if s and s:setsockopt("socket", "broadcast", 1) and s:setsockopt("socket", "bindtodevice", dev) then return s end
  if s then s:close() end
end
local payload = string.rep("U", 1400)
local stop = os.time() + secs
local sent, errs, reopens = 0, 0, 0
local s = open()
while os.time() < stop do
  if not s then nixio.nanosleep(1); s = open(); reopens = reopens + 1 end
  if s then
    local ok = 0
    for _ = 1, 50 do
      if s:sendto(payload, "255.255.255.255", 9) then ok = ok + 1 else errs = errs + 1 end
    end
    sent = sent + ok
    if ok == 0 then s:close(); s = nil end
  end
end
print(string.format("omu-load: %d datagrams sent, %d send errors, %d socket reopens, on %s in %d s", sent, errs, reopens, dev, secs))
