-- Money Makers: ranks resort buildings by daily and cumulative profit or income.
-- Presentation-only mod; reads world state and persists per-save history in obl.game_store.

local STORE_VERSION = 1

local FONT_TITLE = "guifont12b"
local FONT_BOLD = "guifont8b"
local FONT_BODY = "guifont8"
local FONT_SMALL = "guifont7"

-- Color palette (0xAARRGGBB): dark coastal slate with warm sand-gold accents.
local COL_SHADOW      = 0x90000000
local COL_BG          = 0xEB13212A
local COL_HEADER_BG   = 0xFF1C3240
local COL_SUBHDR_BG   = 0xFF172935
local COL_SUMMARY_BG  = 0xFF1A2F3D
local COL_BORDER      = 0xFFD4A857
local COL_INNER_LINE  = 0xFF2A4557
local COL_ROW_ALT     = 0x14FFFFFF
local COL_ROW_HOVER   = 0x33D4A857
local COL_ROW_LOSS    = 0x488C1D1D
local COL_ROW_LOSS_HV = 0x64A82828
local COL_LOSS_BAR    = 0xFFE5534B
local COL_SEL_BAR     = 0xFFFFD166
local COL_BTN_BG      = 0xE61C3240
local COL_BTN_HOVER   = 0xF2274558
local COL_BTN_ACTIVE  = 0xFFD4A857
local COL_BTN_DARK    = 0xFF13212A
local COL_TEXT_TITLE  = 0xFFFFE7A8
local COL_TEXT_MAIN   = 0xFFE8F1F5
local COL_TEXT_MUTED  = 0xFF93AEBE
local COL_TEXT_POS    = 0xFF7EE787
local COL_TEXT_NEG    = 0xFFFF7B72
local COL_TEXT_INC    = 0xFFFFDF8E

local panel_open = false
local metric_mode = "profit" -- "profit" or "income"
local sort_col = "total"     -- "name", "today", "yesterday", "avg", "total"
local sort_desc = true
local scroll_offset = 0

local mouse_x = -300
local mouse_y = -300

-- Runtime tracking state (reloaded from obl.game_store when entering a world or loading a save).
local in_world_active = false
local tracked_day = nil
local store_rev = 0
local records = {} -- [building_id] = { id, key, x, y, completed_days, past_inc, past_prof, yest_inc, yest_prof, last_inc, last_prof, alive, open, construction }
local store_dirty = false
local save_cooldown = 0

-- Hitboxes computed during layout/draw for the current frame.
local ui = {
  hud_btn = nil,
  panel = nil,
  close_btn = nil,
  profit_btn = nil,
  income_btn = nil,
  headers = {},
  rows = {},
  scroll_up = nil,
  scroll_down = nil,
  max_scroll = 0,
}

local function round_cents(n)
  if n >= 0 then
    return math.floor(n * 100 + 0.5) / 100
  end
  return math.ceil(n * 100 - 0.5) / 100
end

local function format_money(val)
  if val == nil then
    return "--"
  end
  local r = math.floor(val + (val >= 0 and 0.5 or -0.5))
  if r == 0 then
    return "$0"
  end
  local neg = r < 0
  local s = tostring(math.abs(r))
  local out = ""
  local len = #s
  for i = 1, len do
    out = out .. s:sub(i, i)
    local rem = len - i
    if rem > 0 and (rem % 3) == 0 then
      out = out .. ","
    end
  end
  if neg then
    return "-$" .. out
  end
  return "$" .. out
end

local function format_building_key(key)
  if not key or key == "" then
    return "Building"
  end
  local s = key:gsub("[_-]+", " ")
  s = s:gsub("(%a)(%d)", "%1 %2")
  s = s:gsub("(%d)(%a)", "%1 %2")
  s = s:gsub("(%S+)", function(word)
    return word:sub(1, 1):upper() .. word:sub(2):lower()
  end)
  return s
end

local function truncate_text(text, font, max_w)
  local w = obl.overlay.measure(text, font)
  if w <= max_w then
    return text
  end
  local ell = "..."
  local ew = obl.overlay.measure(ell, font)
  if ew >= max_w then
    return ""
  end
  local lo, hi = 1, #text
  local best = 0
  while lo <= hi do
    local mid = (lo + hi) // 2
    local cand = text:sub(1, mid)
    local cw = obl.overlay.measure(cand, font)
    if cw + ew <= max_w then
      best = mid
      lo = mid + 1
    else
      hi = mid - 1
    end
  end
  if best <= 0 then
    return ell
  end
  return text:sub(1, best) .. ell
end

local function hit_rect(rect, x, y)
  if not rect then
    return false
  end
  return x >= rect.x and x < (rect.x + rect.w) and y >= rect.y and y < (rect.y + rect.h)
end

local function serialize_records()
  local ids = {}
  for id, rec in pairs(records) do
    if rec.alive then
      ids[#ids + 1] = id
    end
  end
  table.sort(ids)
  local parts = {}
  for i = 1, #ids do
    local rec = records[ids[i]]
    local yi = rec.yest_inc ~= nil and string.format("%.2f", rec.yest_inc) or ""
    local yp = rec.yest_prof ~= nil and string.format("%.2f", rec.yest_prof) or ""
    local safe_key = (rec.key or ""):gsub("[|\r\n]", "_")
    parts[#parts + 1] = string.format(
      "%d|%s|%d|%.2f|%.2f|%s|%s|%.2f|%.2f",
      rec.id,
      safe_key,
      rec.completed_days or 0,
      rec.past_inc or 0,
      rec.past_prof or 0,
      yi,
      yp,
      rec.last_inc or 0,
      rec.last_prof or 0
    )
  end
  return table.concat(parts, "\n")
end

local function flush_game_store()
  if not obl.game.in_world() then
    return
  end
  store_rev = store_rev + 1
  local rows_str = serialize_records()
  -- Stay safely inside the 64 KiB per-mod game_store cap.
  if #rows_str > 60000 then
    rows_str = rows_str:sub(1, 60000)
    local last_nl = rows_str:match(".*()\n")
    if last_nl then
      rows_str = rows_str:sub(1, last_nl - 1)
    end
  end
  obl.game_store.set("v", STORE_VERSION)
  obl.game_store.set("day", tracked_day or 1)
  obl.game_store.set("rev", store_rev)
  obl.game_store.set("rows", rows_str)
  store_dirty = false
  save_cooldown = 0.5
end

local function load_game_store()
  records = {}
  tracked_day = nil
  store_dirty = false
  save_cooldown = 0

  local ver = obl.game_store.get("v")
  if ver ~= STORE_VERSION then
    store_rev = 0
    return
  end

  local day = obl.game_store.get("day")
  local rev = obl.game_store.get("rev")
  local rows_str = obl.game_store.get("rows")
  if type(day) == "number" then
    tracked_day = math.floor(day)
  end
  if type(rev) == "number" then
    store_rev = math.floor(rev)
  else
    store_rev = 0
  end

  if type(rows_str) == "string" and rows_str ~= "" then
    for line in rows_str:gmatch("[^\n]+") do
      local f = {}
      local pos = 1
      while true do
        local sep = line:find("|", pos, true)
        if not sep then
          f[#f + 1] = line:sub(pos)
          break
        end
        f[#f + 1] = line:sub(pos, sep - 1)
        pos = sep + 1
      end
      if #f >= 9 then
        local id = tonumber(f[1])
        if id then
          records[id] = {
            id = id,
            key = f[2],
            x = 0,
            y = 0,
            completed_days = tonumber(f[3]) or 0,
            past_inc = tonumber(f[4]) or 0,
            past_prof = tonumber(f[5]) or 0,
            yest_inc = f[6] ~= "" and tonumber(f[6]) or nil,
            yest_prof = f[7] ~= "" and tonumber(f[7]) or nil,
            last_inc = tonumber(f[8]) or 0,
            last_prof = tonumber(f[9]) or 0,
            alive = true,
            open = true,
            construction = 1,
          }
        end
      end
    end
  end
end

local function update_tracking(dt)
  local gs = obl.game.state()
  if not gs then
    return
  end

  -- Detect loading a save or starting a new game while already in-world.
  local current_rev = obl.game_store.get("rev")
  if not in_world_active then
    in_world_active = true
    load_game_store()
  elseif (current_rev or 0) ~= store_rev then
    load_game_store()
  elseif tracked_day ~= nil and gs.day < tracked_day then
    load_game_store()
  end

  local current_day = gs.day or 1
  local day_changed = false

  if tracked_day == nil then
    tracked_day = current_day
    store_dirty = true
  elseif current_day > tracked_day then
    local delta = current_day - tracked_day
    for _, rec in pairs(records) do
      if rec.alive then
        rec.yest_inc = rec.last_inc
        rec.yest_prof = rec.last_prof
        rec.past_inc = round_cents(rec.past_inc + rec.last_inc)
        rec.past_prof = round_cents(rec.past_prof + rec.last_prof)
        rec.completed_days = rec.completed_days + 1
        if delta > 1 then
          rec.yest_inc = 0
          rec.yest_prof = 0
          rec.completed_days = rec.completed_days + (delta - 1)
        end
        rec.last_inc = 0
        rec.last_prof = 0
      end
    end
    tracked_day = current_day
    day_changed = true
    store_dirty = true
  end

  -- Poll live buildings.
  local seen = {}
  local list = obl.game.buildings() or {}
  for i = 1, #list do
    local b = list[i]
    local info = obl.game.building(b.id)
    if info then
      seen[b.id] = true
      local rec = records[b.id]
      local inc = round_cents(info.income_today or 0)
      local prof = round_cents(info.profit_today or 0)
      if not rec then
        rec = {
          id = b.id,
          key = info.key or b.key or "",
          x = info.x or b.x or 0,
          y = info.y or b.y or 0,
          completed_days = 0,
          past_inc = 0,
          past_prof = 0,
          yest_inc = nil,
          yest_prof = nil,
          last_inc = inc,
          last_prof = prof,
          alive = true,
          open = info.open,
          construction = info.construction or 1,
        }
        records[b.id] = rec
        store_dirty = true
      else
        if rec.last_inc ~= inc or rec.last_prof ~= prof then
          store_dirty = true
        end
        rec.key = info.key or b.key or rec.key
        rec.x = info.x or b.x or rec.x
        rec.y = info.y or b.y or rec.y
        rec.alive = true
        rec.open = info.open
        rec.construction = info.construction or 1
        rec.last_inc = inc
        rec.last_prof = prof
      end
    end
  end

  -- Prune demolished buildings cleanly so stale IDs never linger or cause errors.
  for id in pairs(records) do
    if not seen[id] then
      records[id] = nil
      store_dirty = true
    end
  end

  if day_changed then
    flush_game_store()
  elseif store_dirty then
    save_cooldown = save_cooldown - (dt or 0)
    if save_cooldown <= 0 then
      flush_game_store()
    end
  end
end

local function build_display_rows()
  local active = {}
  local key_counts = {}
  for _, rec in pairs(records) do
    if rec.alive then
      active[#active + 1] = rec
      key_counts[rec.key] = (key_counts[rec.key] or 0) + 1
    end
  end

  -- Assign stable #1, #2 suffixes by building id when multiple buildings share a type.
  table.sort(active, function(a, b) return a.id < b.id end)
  local key_index = {}
  local rows = {}
  local sum_today = 0
  local sum_yest = 0
  local has_yest = false
  local sum_avg = 0
  local has_avg = false
  local sum_total = 0
  local loss_count = 0

  for i = 1, #active do
    local rec = active[i]
    local base_name = format_building_key(rec.key)
    local label = base_name
    if (key_counts[rec.key] or 0) > 1 then
      key_index[rec.key] = (key_index[rec.key] or 0) + 1
      label = base_name .. " #" .. tostring(key_index[rec.key])
    end

    local total_prof = round_cents(rec.past_prof + rec.last_prof)
    local is_loss = (total_prof < 0) or (rec.completed_days == 0 and rec.last_prof < 0)
    if is_loss then
      loss_count = loss_count + 1
    end

    local today, yest, avg, total
    if metric_mode == "profit" then
      today = rec.last_prof
      yest = rec.yest_prof
      avg = rec.completed_days > 0 and (rec.past_prof / rec.completed_days) or nil
      total = total_prof
    else
      today = rec.last_inc
      yest = rec.yest_inc
      avg = rec.completed_days > 0 and (rec.past_inc / rec.completed_days) or nil
      total = round_cents(rec.past_inc + rec.last_inc)
    end

    sum_today = sum_today + today
    if yest ~= nil then
      sum_yest = sum_yest + yest
      has_yest = true
    end
    if avg ~= nil then
      sum_avg = sum_avg + avg
      has_avg = true
    end
    sum_total = sum_total + total

    rows[#rows + 1] = {
      id = rec.id,
      name = label,
      today = today,
      yesterday = yest,
      avg = avg,
      total = total,
      is_loss = is_loss,
      under_construction = (rec.construction or 1) < 1,
    }
  end

  table.sort(rows, function(a, b)
    if sort_col == "name" then
      if a.name ~= b.name then
        if sort_desc then
          return a.name > b.name
        end
        return a.name < b.name
      end
      return a.id < b.id
    end

    local av = a[sort_col]
    local bv = b[sort_col]
    if av == nil and bv == nil then
      if a.total ~= b.total then
        return a.total > b.total
      end
      return a.id < b.id
    elseif av == nil then
      return false
    elseif bv == nil then
      return true
    end

    if av ~= bv then
      if sort_desc then
        return av > bv
      end
      return av < bv
    end
    if a.total ~= b.total then
      return a.total > b.total
    end
    return a.id < b.id
  end)

  return rows, {
    count = #rows,
    loss_count = loss_count,
    today = sum_today,
    yesterday = has_yest and sum_yest or nil,
    avg = has_avg and sum_avg or nil,
    total = sum_total,
  }
end

local function focus_building(id)
  local info = obl.game.building(id)
  if not info then
    return
  end
  local sx, sy = obl.camera.tile_to_screen(info.x, info.y)
  if sx and sy then
    local sw, sh = obl.screen.size()
    local bar = obl.gui.bar_bounds()
    local view_h = (bar and bar.visible and bar.y > 0) and bar.y or sh
    local target_x = sw * 0.5
    local target_y = view_h * 0.5
    local zoom = obl.camera.zoom() or 1
    if zoom > 0 then
      obl.camera.pan((sx - target_x) / zoom, (sy - target_y) / zoom)
    end
  end
  obl.gui.select(id)
end

local function draw_right_text(right_x, y, text, font, color)
  local w = obl.overlay.measure(text, font)
  obl.overlay.text(right_x - w, y, text, font, color)
end

local function value_color(val)
  if val == nil then
    return COL_TEXT_MUTED
  end
  if metric_mode == "profit" then
    if val < 0 then
      return COL_TEXT_NEG
    elseif val > 0 then
      return COL_TEXT_POS
    end
    return COL_TEXT_MUTED
  end
  if val > 0 then
    return COL_TEXT_INC
  end
  return COL_TEXT_MUTED
end

local function draw_hud_button(sw, safe)
  local label = "$ Money Makers"
  local tw, th = obl.overlay.measure(label, FONT_BOLD)
  local btn_w = tw + 18
  local btn_h = math.max(22, th + 8)
  local btn_x = sw - btn_w - 10 - (safe.right or 0)
  local btn_y = 10 + (safe.top or 0)

  local rect = { x = btn_x, y = btn_y, w = btn_w, h = btn_h }
  ui.hud_btn = rect

  local hovered = hit_rect(rect, mouse_x, mouse_y)
  local bg = panel_open and COL_BTN_ACTIVE or (hovered and COL_BTN_HOVER or COL_BTN_BG)
  local fg = panel_open and COL_BTN_DARK or COL_TEXT_TITLE
  local border = panel_open and COL_TEXT_TITLE or COL_BORDER

  obl.overlay.rect(btn_x + 2, btn_y + 2, btn_w, btn_h, COL_SHADOW)
  obl.overlay.rect(btn_x, btn_y, btn_w, btn_h, bg)
  obl.overlay.frame(btn_x, btn_y, btn_w, btn_h, border)
  obl.overlay.text(btn_x + 9, btn_y + (btn_h - th) // 2, label, FONT_BOLD, fg)
end

local function draw_panel(sw, sh, safe)
  ui.panel = nil
  ui.close_btn = nil
  ui.profit_btn = nil
  ui.income_btn = nil
  ui.headers = {}
  ui.rows = {}
  ui.scroll_up = nil
  ui.scroll_down = nil
  ui.max_scroll = 0

  if not panel_open then
    return
  end

  local gs = obl.game.state()
  local bar = obl.gui.bar_bounds()
  local bottom_limit = (bar and bar.visible and bar.y > 0) and (bar.y - 8) or (sh - 10 - (safe.bottom or 0))
  local top_y = (ui.hud_btn and (ui.hud_btn.y + ui.hud_btn.h + 6)) or (38 + (safe.top or 0))

  local panel_w = math.min(540, sw - 20 - (safe.left or 0) - (safe.right or 0))
  local panel_x = sw - panel_w - 10 - (safe.right or 0)
  local avail_h = math.max(180, bottom_limit - top_y)

  local header_h = 30
  local col_hdr_h = 22
  local row_h = 20
  local summary_h = 22
  local footer_h = 20

  local rows, summary = build_display_rows()
  local max_visible = math.max(3, (avail_h - header_h - col_hdr_h - summary_h - footer_h - 4) // row_h)
  local shown_rows = math.min(math.max(#rows, 1), max_visible)
  local panel_h = header_h + col_hdr_h + shown_rows * row_h + summary_h + footer_h + 4
  if panel_h > avail_h then
    panel_h = avail_h
  end

  ui.panel = { x = panel_x, y = top_y, w = panel_w, h = panel_h }

  -- Drop shadow, background, and gold/slate double border.
  obl.overlay.rect(panel_x + 3, top_y + 3, panel_w, panel_h, COL_SHADOW)
  obl.overlay.rect(panel_x, top_y, panel_w, panel_h, COL_BG)
  obl.overlay.rect(panel_x + 1, top_y + 1, panel_w - 2, header_h - 1, COL_HEADER_BG)
  obl.overlay.frame(panel_x, top_y, panel_w, panel_h, COL_BORDER)
  obl.overlay.line(panel_x + 1, top_y + header_h, panel_x + panel_w - 2, top_y + header_h, COL_INNER_LINE)

  -- Title and Day indicator.
  local title = "Money Makers"
  local _, title_h = obl.overlay.measure(title, FONT_TITLE)
  local title_w = obl.overlay.measure(title, FONT_TITLE)
  obl.overlay.text(panel_x + 10, top_y + (header_h - title_h) // 2, title, FONT_TITLE, COL_TEXT_TITLE)

  local day_label = "Day " .. tostring((gs and gs.day or 0) + 1)
  local _, body_h = obl.overlay.measure(day_label, FONT_BODY)
  obl.overlay.text(panel_x + 18 + title_w, top_y + (header_h - body_h) // 2 + 1, day_label, FONT_BODY, COL_TEXT_MUTED)

  -- Close button [X].
  local close_w, close_h = 20, 18
  local close_rect = { x = panel_x + panel_w - close_w - 6, y = top_y + 6, w = close_w, h = close_h }
  ui.close_btn = close_rect
  local close_hv = hit_rect(close_rect, mouse_x, mouse_y)
  obl.overlay.rect(close_rect.x, close_rect.y, close_rect.w, close_rect.h, close_hv and COL_LOSS_BAR or COL_SUBHDR_BG)
  obl.overlay.frame(close_rect.x, close_rect.y, close_rect.w, close_rect.h, COL_INNER_LINE)
  local xw, xh = obl.overlay.measure("X", FONT_BOLD)
  obl.overlay.text(close_rect.x + (close_w - xw) // 2, close_rect.y + (close_h - xh) // 2, "X", FONT_BOLD, COL_TEXT_MAIN)

  -- Profit / Income segmented toggle.
  local tab_h = 18
  local tab_w = 56
  local inc_rect = { x = close_rect.x - tab_w - 8, y = top_y + 6, w = tab_w, h = tab_h }
  local prof_rect = { x = inc_rect.x - tab_w - 2, y = top_y + 6, w = tab_w, h = tab_h }
  ui.profit_btn = prof_rect
  ui.income_btn = inc_rect

  local function draw_tab(rect, text, active)
    local hv = hit_rect(rect, mouse_x, mouse_y)
    local bg = active and COL_BTN_ACTIVE or (hv and COL_BTN_HOVER or COL_SUBHDR_BG)
    local fg = active and COL_BTN_DARK or COL_TEXT_MAIN
    obl.overlay.rect(rect.x, rect.y, rect.w, rect.h, bg)
    obl.overlay.frame(rect.x, rect.y, rect.w, rect.h, active and COL_TEXT_TITLE or COL_INNER_LINE)
    local tw, th = obl.overlay.measure(text, FONT_BOLD)
    obl.overlay.text(rect.x + (rect.w - tw) // 2, rect.y + (rect.h - th) // 2, text, FONT_BOLD, fg)
  end
  draw_tab(prof_rect, "Profit", metric_mode == "profit")
  draw_tab(inc_rect, "Income", metric_mode == "income")

  -- Column geometry.
  local needs_scroll = #rows > max_visible
  local scroll_w = needs_scroll and 16 or 0
  local table_w = panel_w - 2 - scroll_w
  local col_total_w = 84
  local col_avg_w = 80
  local col_yest_w = 88
  local col_today_w = 76
  local col_name_w = math.max(100, table_w - col_total_w - col_avg_w - col_yest_w - col_today_w)

  local x_name = panel_x + 1
  local x_today = x_name + col_name_w
  local x_yest = x_today + col_today_w
  local x_avg = x_yest + col_yest_w
  local x_total = x_avg + col_avg_w

  local col_defs = {
    { id = "name",      label = "Building",  x = x_name,  w = col_name_w,  align = "left" },
    { id = "today",     label = "Today",     x = x_today, w = col_today_w, align = "right" },
    { id = "yesterday", label = "Yesterday", x = x_yest,  w = col_yest_w,  align = "right" },
    { id = "avg",       label = "Avg/Day",   x = x_avg,   w = col_avg_w,   align = "right" },
    { id = "total",     label = "Total",     x = x_total, w = col_total_w, align = "right" },
  }

  -- Column headers.
  local hdr_y = top_y + header_h + 1
  obl.overlay.rect(panel_x + 1, hdr_y, panel_w - 2, col_hdr_h, COL_SUBHDR_BG)
  for i = 1, #col_defs do
    local c = col_defs[i]
    local rect = { x = c.x, y = hdr_y, w = c.w, h = col_hdr_h, id = c.id }
    ui.headers[#ui.headers + 1] = rect
    if hit_rect(rect, mouse_x, mouse_y) then
      obl.overlay.rect(rect.x, rect.y, rect.w, rect.h, COL_ROW_HOVER)
    end
    local arrow = ""
    if sort_col == c.id then
      arrow = sort_desc and " v" or " ^"
    end
    local text = c.label .. arrow
    local _, th = obl.overlay.measure(text, FONT_BOLD)
    local ty = hdr_y + (col_hdr_h - th) // 2
    local col = (sort_col == c.id) and COL_TEXT_TITLE or COL_TEXT_MAIN
    if c.align == "left" then
      obl.overlay.text(c.x + 10, ty, text, FONT_BOLD, col)
    else
      draw_right_text(c.x + c.w - 6, ty, text, FONT_BOLD, col)
    end
  end
  obl.overlay.line(panel_x + 1, hdr_y + col_hdr_h, panel_x + panel_w - 2, hdr_y + col_hdr_h, COL_INNER_LINE)

  -- Clamp scroll offset.
  local list_y = hdr_y + col_hdr_h + 1
  ui.max_scroll = math.max(0, #rows - max_visible)
  if scroll_offset > ui.max_scroll then
    scroll_offset = ui.max_scroll
  elseif scroll_offset < 0 then
    scroll_offset = 0
  end

  local selected = obl.game.selected()
  local selected_id = (selected and selected.kind == "building") and selected.id or nil

  -- Rows.
  if #rows == 0 then
    local msg = "No buildings yet."
    local _, mh = obl.overlay.measure(msg, FONT_BODY)
    obl.overlay.text(x_name + 10, list_y + (row_h - mh) // 2, msg, FONT_BODY, COL_TEXT_MUTED)
  else
    for i = 1, shown_rows do
      local idx = scroll_offset + i
      local row = rows[idx]
      if not row then
        break
      end
      local ry = list_y + (i - 1) * row_h
      local rect = { x = panel_x + 1, y = ry, w = table_w, h = row_h, id = row.id }
      ui.rows[#ui.rows + 1] = rect

      local hv = hit_rect(rect, mouse_x, mouse_y)
      if row.is_loss then
        obl.overlay.rect(rect.x, rect.y, rect.w, rect.h, hv and COL_ROW_LOSS_HV or COL_ROW_LOSS)
        obl.overlay.rect(rect.x, rect.y, 3, rect.h, COL_LOSS_BAR)
      elseif hv then
        obl.overlay.rect(rect.x, rect.y, rect.w, rect.h, COL_ROW_HOVER)
      elseif (i % 2) == 0 then
        obl.overlay.rect(rect.x, rect.y, rect.w, rect.h, COL_ROW_ALT)
      end

      if selected_id == row.id then
        obl.overlay.rect(rect.x, rect.y, 3, rect.h, COL_SEL_BAR)
      end

      local _, rh = obl.overlay.measure("Ag", FONT_BODY)
      local ty = ry + (row_h - rh) // 2

      local name_str = row.under_construction and (row.name .. " *") or row.name
      name_str = truncate_text(name_str, FONT_BODY, col_name_w - 16)
      local name_col = row.is_loss and COL_TEXT_NEG or COL_TEXT_MAIN
      obl.overlay.text(x_name + 10, ty, name_str, FONT_BODY, name_col)

      draw_right_text(x_today + col_today_w - 6, ty, format_money(row.today), FONT_BODY, value_color(row.today))
      draw_right_text(x_yest + col_yest_w - 6, ty, format_money(row.yesterday), FONT_BODY, value_color(row.yesterday))
      draw_right_text(x_avg + col_avg_w - 6, ty, format_money(row.avg), FONT_BODY, value_color(row.avg))
      draw_right_text(x_total + col_total_w - 6, ty, format_money(row.total), FONT_BOLD, value_color(row.total))
    end
  end

  -- Scrollbar controls when list overflows.
  if needs_scroll then
    local sb_x = panel_x + panel_w - scroll_w - 1
    local sb_h = shown_rows * row_h
    obl.overlay.rect(sb_x, list_y, scroll_w, sb_h, COL_SUBHDR_BG)
    obl.overlay.line(sb_x, list_y, sb_x, list_y + sb_h - 1, COL_INNER_LINE)

    local up_rect = { x = sb_x + 1, y = list_y + 1, w = scroll_w - 2, h = 16 }
    local dn_rect = { x = sb_x + 1, y = list_y + sb_h - 17, w = scroll_w - 2, h = 16 }
    ui.scroll_up = up_rect
    ui.scroll_down = dn_rect

    local function draw_arrow(r, ch, enabled)
      local hv = enabled and hit_rect(r, mouse_x, mouse_y)
      obl.overlay.rect(r.x, r.y, r.w, r.h, hv and COL_BTN_HOVER or COL_HEADER_BG)
      local cw, ch_h = obl.overlay.measure(ch, FONT_SMALL)
      obl.overlay.text(r.x + (r.w - cw) // 2, r.y + (r.h - ch_h) // 2, ch, FONT_SMALL, enabled and COL_TEXT_MAIN or COL_TEXT_MUTED)
    end
    draw_arrow(up_rect, "^", scroll_offset > 0)
    draw_arrow(dn_rect, "v", scroll_offset < ui.max_scroll)

    local track_y = up_rect.y + up_rect.h + 2
    local track_h = math.max(10, dn_rect.y - track_y - 2)
    local thumb_h = math.max(12, math.floor(track_h * (shown_rows / #rows)))
    local thumb_y = track_y
    if ui.max_scroll > 0 then
      thumb_y = track_y + math.floor((track_h - thumb_h) * (scroll_offset / ui.max_scroll))
    end
    obl.overlay.rect(sb_x + 3, thumb_y, scroll_w - 6, thumb_h, COL_BORDER)
  end

  -- Summary row.
  local sum_y = list_y + shown_rows * row_h
  obl.overlay.line(panel_x + 1, sum_y, panel_x + panel_w - 2, sum_y, COL_INNER_LINE)
  obl.overlay.rect(panel_x + 1, sum_y + 1, panel_w - 2, summary_h - 1, COL_SUMMARY_BG)
  local sum_label = tostring(summary.count) .. (summary.count == 1 and " bldg" or " bldgs")
  if summary.loss_count > 0 then
    sum_label = sum_label .. " (" .. tostring(summary.loss_count) .. " losing)"
  end
  local _, sh_h = obl.overlay.measure(sum_label, FONT_BOLD)
  local sty = sum_y + 1 + (summary_h - 1 - sh_h) // 2
  obl.overlay.text(x_name + 10, sty, truncate_text(sum_label, FONT_BOLD, col_name_w - 14), FONT_BOLD, COL_TEXT_TITLE)
  draw_right_text(x_today + col_today_w - 6, sty, format_money(summary.today), FONT_BOLD, value_color(summary.today))
  draw_right_text(x_yest + col_yest_w - 6, sty, format_money(summary.yesterday), FONT_BOLD, value_color(summary.yesterday))
  draw_right_text(x_avg + col_avg_w - 6, sty, format_money(summary.avg), FONT_BOLD, value_color(summary.avg))
  draw_right_text(x_total + col_total_w - 6, sty, format_money(summary.total), FONT_BOLD, value_color(summary.total))

  -- Footer note.
  local foot_y = sum_y + summary_h
  obl.overlay.line(panel_x + 1, foot_y, panel_x + panel_w - 2, foot_y, COL_INNER_LINE)
  local foot_text = "Totals since mod enabled  |  Click row to focus  |  F6 to toggle"
  local _, fh = obl.overlay.measure(foot_text, FONT_SMALL)
  obl.overlay.text(panel_x + 10, foot_y + (footer_h - fh) // 2 + 1, truncate_text(foot_text, FONT_SMALL, panel_w - 20), FONT_SMALL, COL_TEXT_MUTED)
end

function on_start()
  in_world_active = false
  panel_open = false
end

function on_action(id)
  if id == "toggle_panel" and obl.game.in_world() then
    panel_open = not panel_open
  end
end

function on_input(event)
  if event.kind == "pointer" then
    mouse_x = event.x
    mouse_y = event.y
    return
  end

  if not obl.game.in_world() then
    return
  end

  if event.kind == "wheel" and event.phase == "move" then
    mouse_x = event.x
    mouse_y = event.y
    if panel_open and hit_rect(ui.panel, event.x, event.y) then
      local step = event.delta > 0 and -2 or 2
      scroll_offset = math.max(0, math.min(ui.max_scroll, scroll_offset + step))
      event:consume()
    end
    return
  end

  if event.kind == "mouse" and event.phase == "down" and event.button == "left" then
    mouse_x = event.x
    mouse_y = event.y

    if hit_rect(ui.hud_btn, event.x, event.y) then
      panel_open = not panel_open
      event:consume()
      return
    end

    if panel_open and hit_rect(ui.panel, event.x, event.y) then
      if hit_rect(ui.close_btn, event.x, event.y) then
        panel_open = false
      elseif hit_rect(ui.profit_btn, event.x, event.y) then
        metric_mode = "profit"
      elseif hit_rect(ui.income_btn, event.x, event.y) then
        metric_mode = "income"
      elseif hit_rect(ui.scroll_up, event.x, event.y) then
        scroll_offset = math.max(0, scroll_offset - 3)
      elseif hit_rect(ui.scroll_down, event.x, event.y) then
        scroll_offset = math.min(ui.max_scroll, scroll_offset + 3)
      else
        local handled = false
        for i = 1, #ui.headers do
          local h = ui.headers[i]
          if hit_rect(h, event.x, event.y) then
            if sort_col == h.id then
              sort_desc = not sort_desc
            else
              sort_col = h.id
              sort_desc = (h.id ~= "name")
            end
            scroll_offset = 0
            handled = true
            break
          end
        end
        if not handled then
          for i = 1, #ui.rows do
            local r = ui.rows[i]
            if hit_rect(r, event.x, event.y) then
              focus_building(r.id)
              break
            end
          end
        end
      end
      event:consume()
    end
  end
end

function on_frame(dt)
  if not obl.game.in_world() then
    if in_world_active then
      in_world_active = false
      records = {}
      tracked_day = nil
      store_rev = 0
      store_dirty = false
      panel_open = false
      ui.hud_btn = nil
      ui.panel = nil
    end
    return
  end

  update_tracking(dt)

  local sw, sh = obl.screen.size()
  local safe = obl.screen.safe_area() or { left = 0, top = 0, right = 0, bottom = 0 }
  draw_hud_button(sw, safe)
  draw_panel(sw, sh, safe)
end

function on_stop()
  if in_world_active and store_dirty then
    flush_game_store()
  end
end
