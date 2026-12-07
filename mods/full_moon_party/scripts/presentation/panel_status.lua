-- Full Moon Party planner feedback.
--
-- The world script reports each player action through ModVar.full_moon_party
-- variables. NotifyPlayer also writes the same outcome to the HUD message feed,
-- which races past at high game speed while the player is reading this panel.
-- This script turns those variables into a live line inside the planner dialog
-- (ModValue:full_moon_party.feedback) plus a friendly status/tier caption, so a
-- click's result is visible where it happened. It only reads simulation values
-- and sets presentation values; the world, saves and replays are untouched.

local MOD = "full_moon_party"

-- Feedback codes written by scripts/world/full_moon_party.wsc.
local F_NONE = 0
local F_NO_CASH = 2
local F_NO_STAGE = 3
local F_ALREADY_BOOKED = 4
local F_HOUR_SET = 5
local F_HOUR_LOCKED = 6
local F_CANCELLED = 7
local F_NOTHING_TO_CANCEL = 8
local F_CANNOT_CANCEL_LIVE = 9
local F_PARTY_END = 11
local F_STAGE_GONE = 12

local TIER_NAME = { "Small", "Big", "Legendary" }
local STAGE_KEY = "full_moon_stage"

local last_signature = nil
local stage_timer = 0
local stage_ready = false

local function mod_var(name)
  local value = obl.game.mod_var(MOD, name)
  return math.floor(tonumber(value) or 0)
end

local function tier_name(tier)
  return TIER_NAME[tier] or ""
end

-- "1200" -> "1,200" for the price shown on an unaffordable tier.
local function grouped(number)
  local text = tostring(math.floor(number))
  local position = #text - 3
  while position > 0 do
    text = text:sub(1, position) .. "," .. text:sub(position + 1)
    position = position - 3
  end
  return text
end

-- Mirrors FindBuildingByKey: the lowest-id built, unbroken Full Moon Stage.
-- The list scan is cheap; the per-building query only runs on a key match.
local function refresh_stage_ready(dt)
  stage_timer = stage_timer - dt
  if stage_timer > 0 then
    return stage_ready
  end
  stage_timer = 0.5
  stage_ready = false
  local buildings = obl.game.buildings()
  if not buildings then
    return false
  end
  for _, building in ipairs(buildings) do
    if string.lower(building.key) == STAGE_KEY then
      local details = obl.game.building(building.id)
      if details and (details.construction or 0) >= 1 and not details.broken then
        stage_ready = true
        return true
      end
    end
  end
  return false
end

local function feedback_line(status, tier, hour, day, code, cost, stage)
  -- A rejected click wins over the current plan so the player sees why nothing changed.
  if code == F_ALREADY_BOOKED then
    if status == 2 then
      return "The party is already underway"
    end
    return "A party is already booked - cancel it first"
  end
  if code == F_HOUR_LOCKED then
    return "Cancel or finish the party to change the hour"
  end
  if code == F_CANNOT_CANCEL_LIVE then
    return "The party is underway - cannot cancel"
  end
  if status == 2 then
    local hours = mod_var("hours_left")
    if hours > 0 then
      return string.format("Party in progress! %d h to go", hours)
    end
    return "Party in progress!"
  end
  if status == 1 then
    local name = tier_name(tier)
    if name == "" then
      return string.format("Booked for %02d:00 on day %d", hour, day)
    end
    return string.format("Booked: %s party at %02d:00 on day %d", name, hour, day)
  end
  if code == F_NO_CASH then
    if cost > 0 then
      return string.format("Not enough cash ($%s needed)", grouped(cost))
    end
    return "Not enough cash for that party"
  end
  if code == F_NO_STAGE then
    return "Build a Full Moon Stage first"
  end
  if code == F_STAGE_GONE then
    return "Party cancelled - no working stage"
  end
  if code == F_HOUR_SET then
    return string.format("Start hour set to %02d:00", hour)
  end
  if code == F_CANCELLED then
    return "Party cancelled - 50% refunded"
  end
  if code == F_NOTHING_TO_CANCEL then
    return "No party is booked to cancel"
  end
  if code == F_PARTY_END then
    return "Party complete! Check the morning report"
  end
  if code == F_NONE and stage then
    return "Ready - pick a tier to book"
  end
  return "Build a Full Moon Stage first"
end

local function refresh()
  local status = mod_var("status")
  local tier = mod_var("tier")
  local hour = mod_var("start_hour")
  local day = mod_var("party_day")
  local code = mod_var("feedback")
  local cost = mod_var("feedback_cost")
  local hours = status == 2 and mod_var("hours_left") or 0
  local stage = stage_ready

  local signature = table.concat({ status, tier, hour, day, code, cost, hours, stage and 1 or 0 }, ":")
  if signature == last_signature then
    return
  end
  last_signature = signature

  local captions = { [0] = "Idle", [1] = "Booked", [2] = "Live" }
  local tier_text = tier_name(tier)
  if tier_text == "" then
    tier_text = "-"
  end

  obl.gui.set_value("status", captions[status] or "Idle")
  obl.gui.set_value("tier-name", tier_text)
  obl.gui.set_value("feedback", feedback_line(status, tier, hour, day, code, cost, stage))
end

function on_start()
  last_signature = nil
  stage_timer = 0
  stage_ready = false
  obl.gui.set_value("status", "Idle")
  obl.gui.set_value("tier-name", "-")
  obl.gui.set_value("feedback", "Build a Full Moon Stage first")
end

function on_frame(dt)
  if not obl.game.in_world() then
    last_signature = nil
    return
  end
  if mod_var("status") == 0 then
    refresh_stage_ready(dt)
  end
  refresh()
end
