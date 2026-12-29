-- MIDI for amenbreak's grid actions: what is played on the grid goes out as MIDI (to record it in
-- a sequencer: norns-ease's midi.record by default, what zynthian records), and the same MIDI coming in does the same
-- actions (to play it back, or to play amenbreak from any controller). by meaning, not by grid
-- position, all on one channel (the "channel" parameter, 1 by default): a sequencer track has one
-- channel, and zynthian's records notes and CCs, not program changes.
--
--   notes 0-35     the bass: semitones above the base note (the grid has 0-12)
--   notes 36-67    slices 1-32
--   notes 68-73    patterns: step 1-3, amen, brek, drum (held: slices pressed meanwhile record)
--   notes 74-82    retrig: rows short (2-4 steps), mid (5-8), long (9-12) x few, some, many
--   notes 83-91    fx: stretch, louder, pitch, delay, reverse, gate, tape stop, filter, mute
--   notes 92-95    beat repeat 1/2, 1/3, 3/8, 2/3
--   notes 96-97    bass patterns 1-2
--   notes 98-99    bass octave down, up
--   CC 20-59       the loops' on/off, row by row (row 1: 20-27, ..., row 5: 52-59): 127 press, 0 let go
--   CC 102         the sample (value 0 = sample 1)
--
-- note on = the key pressed, note off = let go. only the grid sends: what MIDI does is not sent
-- again, so a sequencer playing back into amenbreak doesn't echo.

local M = {}

local SLICE, PATTERN, RETRIG, FX, REPEAT, BASS_PATTERN, OCTAVE = 36, 68, 74, 83, 92, 96, 98
local BASS, BASS_TOP = 0, 35
local LOOP_CC, SAMPLE_CC = 20, 102

-- channel 1's notes <-> grid keys {row, col} (ggrid.lua's key_press)
local to_key, to_note = {}, {}
local function add(note, row, col)
  to_key[note] = {row, col}
  to_note[row .. "," .. col] = note
end
for row = 1, 8 do
  for col = 2, 5 do add(SLICE + (row - 1) * 4 + col - 2, row, col) end
end
for c = 1, 3 do add(PATTERN + c - 1, 1, c + 5) end -- step 1-3
for c = 1, 3 do add(PATTERN + 2 + c, 2, c + 5) end -- amen, brek, drum
for r = 1, 3 do
  for c = 1, 3 do add(RETRIG + (r - 1) * 3 + c - 1, r + 2, c + 5) end
end
for r = 1, 3 do
  for c = 1, 3 do add(FX + (r - 1) * 3 + c - 1, r + 5, c + 5) end
end
for i = 1, 4 do add(REPEAT + i - 1, 6, i + 10) end
for i = 1, 2 do add(BASS_PATTERN + i - 1, 6, i + 8) end
add(OCTAVE, 6, 15)
add(OCTAVE + 1, 6, 16)

-- the bass keyboard's keys (ggrid.lua's m.keyboard): note offsets from the base note
local KEYBOARD = {
  [7] = {nil, 1, 3, nil, 6, 8, 10, nil},
  [8] = {0, 2, 4, 5, 7, 9, 11, 12},
}

local out_dev = nil
local held = {} -- keys MIDI holds down ("row,col"), so a note off finds its note on
local bass_held = {}

local function channel() return params:get("midimap_channel") end

local function send_note(ch, note, on)
  if out_dev == nil then return end
  if on then out_dev:note_on(note, 127, ch) else out_dev:note_off(note, 0, ch) end
end

local function base_note() return params:get("bass_basenote") end

-- the grid did something (ggrid.lua's grid_key, after key_press): send it
function M.grid(row, col, on)
  if out_dev == nil then return end
  local ch = channel()
  local note = to_note[row .. "," .. col]
  if note then
    send_note(ch, note, on)
  elseif col == 1 and row <= 7 then
    if on then out_dev:cc(SAMPLE_CC, util.clamp(params:get("track") - 1, 0, 127), ch) end
  elseif row >= 7 and col >= 9 then
    local offset = KEYBOARD[row][col - 8]
    if offset then send_note(ch, BASS + offset, on) end
  elseif row <= 5 and col >= 9 then
    out_dev:cc(LOOP_CC + (row - 1) * 8 + col - 9, on and 127 or 0, ch)
  end
end

-- press or let go of a grid key for MIDI (not sent again)
local function key(row, col, on)
  local k = row .. "," .. col
  if on then
    if held[k] then return end
    held[k] = true
  else
    if not held[k] then return end -- its note on came before we listened
    held[k] = nil
  end
  g_:key_press(row, col, on)
  g_:grid_redraw()
end

-- a bass note: semitones above the base note
local function bass(offset, on)
  if on then
    bass_held[offset] = true
    g_.note_on(offset)
  elseif bass_held[offset] then
    bass_held[offset] = nil
    g_.reese_off(offset)
  end
end

-- a message from the "midi in" device
function M.event(port, msg)
  if g_ == nil or params:get("midimap_in") ~= port + 1 or msg.ch ~= channel() then return end
  if msg.type == "cc" then
    if msg.cc == SAMPLE_CC then
      params:set("track", util.clamp(msg.val + 1, 1, #amen_files))
    elseif msg.cc >= LOOP_CC and msg.cc < LOOP_CC + 40 then
      local i = msg.cc - LOOP_CC
      key(math.floor(i / 8) + 1, i % 8 + 9, msg.val >= 64)
    end
    return
  end
  local on = msg.type == "note_on" and msg.vel > 0
  local off = msg.type == "note_off" or (msg.type == "note_on" and msg.vel == 0)
  if not (on or off) then return end
  if msg.note >= BASS and msg.note <= BASS_TOP then
    bass(msg.note - BASS, on)
  else
    local k = to_key[msg.note]
    if k then key(k[1], k[2], on) end
  end
end

function M.params()
  local names = {"none"}
  for i = 1, #midi.vports do
    table.insert(names, i .. ": " .. (midi.vports[i].name or "?"))
  end
  -- out: norns-ease's midi.record (in zynthian: what zynthian records; no device in midi.devices),
  -- the default where it exists; else none, or a port
  local outs = {"none"}
  if midi.record then table.insert(outs, "record") end
  for i = 2, #names do table.insert(outs, names[i]) end
  params:add_group("MIDI MAP", 3)
  params:add_option("midimap_in", "midi in", names, 2)
  params:add_option("midimap_out", "midi out", outs, midi.record and 2 or 1)
  params:set_action("midimap_out", function(v)
    if outs[v] == "record" then
      out_dev = midi.record
    else
      local port = tonumber((outs[v] or ""):match("^(%d+):"))
      out_dev = port and midi.connect(port) or nil
    end
  end)
  params:add_number("midimap_channel", "channel", 1, 16, 1)
end

return M
