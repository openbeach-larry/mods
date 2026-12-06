-- Modern Controls: direct game speed hotkeys (1/2/3).
local kSpeedForAction = {
  speed_1 = 0,
  speed_2 = 1,
  speed_3 = 2,
}

function on_action(id)
  local level = kSpeedForAction[id]
  if level == nil then return end
  if obl.game.state() == nil then return end
  obl.command("set-game-speed", { level = level })
end
