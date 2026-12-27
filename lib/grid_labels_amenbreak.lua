-- grid_labels for amenbreak: a short name for what each grid key does (the grid_labels mod
-- publishes them for a host that shows the grid). follows ggrid.lua's key_press, in its order:
-- where two parts claim a key (row 6, columns 11-14) the one key_press reaches first names it.

local gl = {}

local function cut(s, n) return s and #s > n and s:sub(1, n) or (s or "") end

-- patterns, rows 1-2 of columns 6-8 (PTTRN_NAME: STEP, AMEN, BREK, DRUM)
local function pattern(row, c)
  if row == 1 then return "step " .. c end
  return string.lower(PTTRN_NAME and PTTRN_NAME[c + 1] or "ptn")
end

-- retrig, rows 3-5 of columns 6-8: the step length by row, how many by column
local RETRIG = {"1-3x", "4-7x", "8-12x"}
local FX = {
  {"stretch", "louder", "pitch"},  -- row 6
  {"delay", "reverse", "gate"},    -- row 7 (the README's names)
  {"tapestp", "filter", "mute"},   -- row 8
}
local REPEAT = {"rpt 1/2", "rpt 1/3", "rpt 3/8", "rpt 2/3"}

-- the bass keyboard, rows 7-8 of columns 9-16: note offsets from bass_basenote (ggrid.lua's
-- m.keyboard: the black keys above, the white below)
local KEYS = {
  [7] = {nil, 1, 3, nil, 6, 8, 10, nil},
  [8] = {0, 2, 4, 5, 7, 9, 11, 12},
}

local function note_name(offset)
  local base = params.lookup["bass_basenote"] and params:get("bass_basenote") or 0
  return musicutil.note_num_to_name(base + offset, true)
end

-- a loop key: the file it plays (its parameter's name), none if nothing is loaded
local function loop_name(row, c)
  local l = loops and loops[row] and loops[row][c]
  if not (l and l.loaded) then return "" end
  local id = "loop" .. row .. "_toggle" .. c
  local p = params.lookup[id] and params.params[params.lookup[id]]
  return cut(p and p.name or ("loop " .. c), 7)
end

local function key_name(x, y)
  if x == 1 then
    if y == 8 then return clock_run == nil and "play" or "stop" end
    return "+" .. math.floor(2 ^ (y - 1))
  elseif x <= 5 then
    return "s" .. ((y - 1) * 4 + x - 1)
  elseif x <= 8 then
    local c = x - 5
    if y <= 2 then return pattern(y, c)
    elseif y <= 5 then return RETRIG[c]
    else return FX[y - 5][c] end
  elseif y == 6 then
    if x >= 15 then return x == 15 and "oct -" or "oct +"
    elseif x >= 11 then return REPEAT[x - 10]
    else return "bass p" .. (x - 8) end
  elseif y <= 5 then
    return loop_name(y, x - 8)
  else
    local o = KEYS[y][x - 8]
    return o and note_name(o) or ""
  end
end

local GROUPS = {
  {1, 1, 1, 7, "sample"},
  {2, 1, 5, 8, "slices"},
  {6, 1, 8, 2, "patterns"},
  {6, 3, 8, 3, "retrig 2-4"},
  {6, 4, 8, 4, "retrig 5-8"},
  {6, 5, 8, 5, "retrig 9-12"},
  {6, 6, 8, 8, "fx"},
  {9, 1, 16, 5, "loops"},
  {9, 6, 10, 6, "bass pat"},
  {11, 6, 14, 6, "repeat"},
  {15, 6, 16, 6, "octave"},
  {9, 7, 16, 8, "bass"},
}

function gl.layout(cols, rows)
  local t = {keys = {}, groups = {}}
  for y = 1, rows do
    t.keys[y] = {}
    for x = 1, cols do
      t.keys[y][x] = (x <= 16 and y <= 8) and key_name(x, y) or ""
    end
  end
  for _, g in ipairs(GROUPS) do
    if g[3] <= cols and g[4] <= rows then table.insert(t.groups, g) end
  end
  local track = params.lookup["track"] and params:get("track") or 1
  local file = amen_files and amen_files[track]
  t.title = "amenbreak  " .. track .. (file and ("  " .. file:gsub("%.%w+$", "")) or "")
  return t
end

return gl
