local wow, equal = FPT_TEST, FPT_TEST.equal
local faction, deniedMap, inCombat, rejectPoint
local waypoints, maps, messages, tooltipLines = {}, {}, {}, {}
function UnitFactionGroup() return faction end
function InCombatLockdown() return inCombat end
UIErrorsFrame = { AddMessage = function(_, message) messages[#messages + 1] = message end }
UiMapPoint = { CreateFromCoordinates = function(id, x, y) return { mapID = id, x = x, y = y } end }
C_Map = {
  CanSetUserWaypointOnMap = function(id) return id ~= deniedMap end,
  SetUserWaypoint = function(point)
    if rejectPoint then return false end
    waypoints[#waypoints + 1] = point
    return true
  end,
  OpenWorldMap = function(id) maps[#maps + 1] = id end,
}
function GameTooltip:AddLine(line) tooltipLines[#tooltipLines + 1] = line end
ForeverProfessionPlannerSettings = { windowWidth = 640, windowHeight = 600 }
wow.loadAddon()
local slash = SlashCmdList.FOREVERPROFESSIONTRAINER
local function click(pin) pin:RunScript("OnClick", "LeftButton") end
local function assertDestination(line, npc, mapID, x, y)
  assert(line.caption:GetText():find(npc, 1, true), "Missing NPC label for " .. npc)
  assert(line.pin:IsShown(), "Missing pin for " .. npc)
  click(line.pin)
  local last = waypoints[#waypoints]
  equal(last.mapID, mapID, npc .. " waypoint map")
  equal(maps[#maps], mapID, npc .. " opens the pinned map")
  assert(math.abs(last.x - x / 100) < 1e-6 and math.abs(last.y - y / 100) < 1e-6, npc .. " normalized coordinates")
end

faction = "Alliance"
slash("alchemy")
local frame = ForeverProfessionPlannerFrame
equal(frame:GetWidth(), frame.resizeBounds[1], "Old saved width opens at the measured minimum")
assertDestination(frame.trainerLocations.lines[1], "Milla Fairancora", 1457, 55.3, 22.8)
assert(not frame.trainerLocations.lines[2].pin:IsShown())
local alchemy = { name = "Alchemy", rank = 75, maximum = 75, skillLine = 171 }
wow.professions[1] = alchemy
slash("alchemy")
assertDestination(frame.cappedLocations.lines[1], "Sylvanna Forestmoon", 1457, 56.1, 24.1)
alchemy.rank, alchemy.maximum = 150, 150
slash("alchemy")
assertDestination(frame.cappedLocations.lines[1], "Ainethil", 1457, 54.9, 24)
faction = "Horde"
slash("alchemy")
assertDestination(frame.cappedLocations.lines[1], "Doctor Herbert Halsey", 1458, 47.9, 73.1)

local firstAid = { name = "First Aid", rank = 225, maximum = 225, skillLine = 129 }
wow.professions[3] = firstAid
faction = nil
slash("first aid")
local function checkDoctors(group)
  local alliance, horde = group.lines[1], group.lines[2]
  assert(alliance.caption:GetText():find("Alliance", 1, true) and horde.caption:GetText():find("Horde", 1, true))
  assertDestination(alliance, "Doctor Gustaf VanHowzen", 1445, 67.8, 49)
  assertDestination(horde, "Doctor Gregory Victor", 1417, 73.4, 36.8)
  horde.pin:RunScript("OnEnter")
  assert(GameTooltip:GetText() == "Doctor Gregory Victor" and tooltipLines[#tooltipLines]:find("Horde · Hammerfall", 1, true))
  assert(group:GetHeight() >= 40, "Two trainer lines have distinct vertical space")
end
checkDoctors(frame.cappedLocations)
click(wow.button("View plan"))
checkDoctors(frame.trainerLocations)
local scrollHeight = frame.stepScroll:GetHeight()
faction = "Horde"
slash("first aid")
click(wow.button("View plan"))
equal(frame.stepScroll:GetHeight(), scrollHeight + 20, "Single trainer returns space to the plan")
assert(not frame.trainerLocations.lines[2].pin:IsShown() and not frame.trainerLocations.lines[2].caption:IsShown())

faction, deniedMap = nil, 1445
slash("first aid")
local lines = frame.cappedLocations.lines
assert(not lines[1].pin:IsShown() and lines[1].caption:GetText():find("VanHowzen", 1, true))
assert(lines[2].pin:IsShown(), "Map capability is tested for each location")
local before = #maps
inCombat = true
click(lines[2].pin)
equal(#maps, before, "Combat does not open the map")
assert(messages[#messages]:find("combat", 1, true))
inCombat, rejectPoint = false, true
click(lines[2].pin)
equal(#maps, before, "Rejected points do not open a misleading map")
assert(messages[#messages]:find("could not place", 1, true))
rejectPoint = false
deniedMap = 1417
click(lines[2].pin)
assert(not lines[2].pin:IsShown() and #maps == before, "Lost map capability removes stale button")

UiMapPoint = nil
slash("first aid")
assert(not lines[1].pin:IsShown() and not lines[2].pin:IsShown())
assert(lines[1].caption:IsShown() and lines[2].caption:IsShown(), "Text survives missing waypoint APIs")
deniedMap = nil
UiMapPoint = { CreateFromCoordinates = function(id, x, y) return { mapID = id, x = x, y = y } end }
wow.professions[1] = { name = "Enchanting", rank = 225, maximum = 225, skillLine = 333 }
slash("enchanting")
assertDestination(lines[1], "Annora", 1418, 65.3, 42.6)
assert(lines[1].caption:GetText():find("Uldaman's rear entrance", 1, true))
assert(not lines[2].pin:IsShown(), "Shared trainers display only once for unknown faction")
print("PASS per-NPC trainer rank pins, compact faction layout, waypoint guards and dungeon entrance context")
