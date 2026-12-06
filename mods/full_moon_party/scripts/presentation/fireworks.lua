-- Full Moon Party fireworks.
--
-- The game draws world effects into the scene before the night lighting, so a burst drawn there is darkened like the
-- ground around it. This script draws the bursts in the overlay's world layer instead, after the night lighting and
-- under the GUI, so they shine at full brightness. It only reads the party state the world script keeps in
-- ModVar.full_moon_party.status (2 while a party runs) and changes nothing in the simulation.

local MOD = "full_moon_party"
local COLOURS = { "gold", "cyan", "magenta" }
local FRAMES = 12
local FRAME_SECONDS = 0.085
local DRAW = 176 -- drawn size at zoom 1
-- Burst centres in the sky above the stage, relative to its footprint origin (the front corner), in pixels at zoom 1.
local ANCHORS = { { 0, -430 }, { -130, -390 }, { 130, -395 }, { -60, -470 }, { 75, -465 } }
-- Seconds between volleys by party tier (Small, Big, Legendary).
local GAP = { 0.6, 0.35, 0.22 }

local bursts = {}
local next_volley = 0
local stage_id = nil

local function find_stage()
  for _, b in ipairs(obl.game.buildings()) do
    if string.lower(b.key) == "full_moon_stage" then
      return b.id
    end
  end
  return nil
end

local function spawn(tier)
  local anchor = ANCHORS[math.random(#ANCHORS)]
  bursts[#bursts + 1] = {
    colour = COLOURS[math.random(#COLOURS)],
    x = anchor[1] + math.random(-30, 30),
    y = anchor[2] + math.random(-20, 20),
    age = 0,
  }
  next_volley = GAP[tier] * (0.6 + 0.8 * math.random())
end

function on_frame(dt)
  if not obl.game.in_world() then
    bursts = {}
    return
  end
  local state = obl.game.state()
  if obl.game.mod_var(MOD, "status") ~= 2 then
    bursts = {}
    stage_id = nil
    return
  end
  if not stage_id or not obl.game.building(stage_id) then
    stage_id = find_stage()
    if not stage_id then
      return
    end
  end

  if state and not state.paused then
    local tier = obl.game.mod_var(MOD, "tier") or 1
    tier = math.max(1, math.min(3, math.floor(tier)))
    next_volley = next_volley - dt
    if next_volley <= 0 then
      spawn(tier)
    end
    for i = #bursts, 1, -1 do
      bursts[i].age = bursts[i].age + dt
      if bursts[i].age >= FRAMES * FRAME_SECONDS then
        table.remove(bursts, i)
      end
    end
  end

  local ox, oy = obl.camera.object_to_screen(stage_id)
  if not ox then
    return
  end
  local zoom = obl.camera.zoom()
  local size = math.floor(DRAW * zoom)
  obl.overlay.set_layer("world")
  for _, burst in ipairs(bursts) do
    local frame = math.min(FRAMES - 1, math.floor(burst.age / FRAME_SECONDS))
    local name = string.format("fw_%s_%02d.png", burst.colour, frame)
    local x = math.floor(ox + burst.x * zoom - size / 2)
    local y = math.floor(oy + burst.y * zoom - size / 2)
    obl.overlay.image(x, y, name, size, size)
  end
end
