local wow, equal = FPT_TEST, FPT_TEST.equal
local opened, placed, blocked = {}, {}, {}
local alerts = {}
UIErrorsFrame = { AddMessage = function(_, message) alerts[#alerts + 1] = message end }
C_Map = {
  CanSetUserWaypointOnMap = function(mapID) return not blocked[mapID] end,
  SetUserWaypoint = function(point) placed[#placed + 1] = point; return true end,
  OpenWorldMap = function(id) opened[#opened + 1] = id end,
}
UiMapPoint = { CreateFromCoordinates = function(mapID, x, y) return { mapID = mapID, x = x, y = y } end }
ForeverProfessionPlannerSettings = { pickCheapest = false, recipeChoices = { Engineering = { ["eng-286"] = "thorium-tube" } } }
local addon = wow.loadAddon()
local slash = SlashCmdList.FOREVERPROFESSIONTRAINER
local function linkFor(pin)
  return ("worldmap:%d:%d:%d"):format(pin.mapID, math.floor(pin.x * 100 + 0.5), math.floor(pin.y * 100 + 0.5))
end
for _, profession in ipairs(addon.routes) do
  slash(profession.name:lower())
  local frame = ForeverProfessionPlannerFrame
  frame.guideLink:RunScript("OnClick")
  equal(frame.copyBox:GetText(), profession.url, profession.name .. " source URL remains copyable")
  local text = frame.copyNotes.label:GetText()
  assert(#text > 0 and frame.copyNotes:IsShown(), "Guide notes remain available in the copy dialog")
  for _, pin in ipairs(addon.GetGuidePins(profession.name)) do
    local link = linkFor(pin)
    assert(text:find("|H" .. link .. "|h", 1, true), "Missing guide note link for " .. pin.name)
    frame.copyNotes:RunScript("OnHyperlinkClick", link, pin.name, "LeftButton")
    local point = placed[#placed]
    equal(opened[#opened], pin.mapID, "Guide note opens " .. pin.name .. "'s map")
    equal(point.x, pin.x / 100, "Guide note x coordinate")
    equal(point.y, pin.y / 100, "Guide note y coordinate")
  end
  frame.copyPanel:Hide()
end

slash("engineering")
local frame = ForeverProfessionPlannerFrame
wow.slider:SetValue(300)
local tube
for _, row in ipairs(frame.steps) do
  if row:IsShown() and row.searchName == "Thorium Tube" and not row.learning and not row.pathSelector then tube = row; break end
end
assert(tube, "Expected Thorium Tube craft")
local data = addon.GetAcquisition("Engineering", "Thorium Tube")
assert(#data.pins >= 2, "Fixture has multiple schematic vendors")
local oldPrint, line = print
print = function(text) line = text end
local before = #placed
tube:RunScript("OnClick")
equal(#placed, before, "Printing guidance does not place or replace a map pin")
for _, pin in ipairs(data.pins) do
  assert(line:find("|H" .. linkFor(pin) .. "|h" .. pin.name, 1, true), "Chat links " .. pin.name)
end
blocked[data.pins[1].mapID] = true
tube:RunScript("OnClick")
assert(line:find(data.pins[1].name, 1, true) and not line:find("|H" .. linkFor(data.pins[1]) .. "|h", 1, true),
  "Unavailable destination keeps readable guidance and suppresses its link")
print = oldPrint

frame.guideLink:RunScript("OnClick")
local pin = addon.GetGuidePins("Engineering")[1]
local link = linkFor(pin)
InCombatLockdown = function() return true end
frame.copyNotes:RunScript("OnHyperlinkClick", link, pin.name, "LeftButton")
equal(#placed, before, "Guide notes observe the map combat guard")
InCombatLockdown = nil
blocked[pin.mapID] = true
frame.copyNotes:RunScript("OnHyperlinkClick", link, pin.name, "LeftButton")
assert(frame.copyNotes:IsShown() and #placed == before, "Stale link leaves guide notes visible")
frame.guideLink:RunScript("OnClick")
assert(not frame.copyNotes.label:GetText():find("|H" .. link .. "|h", 1, true), "Reopening removes inactive map links")
local saved = C_Map
C_Map = nil
frame.guideLink:RunScript("OnClick")
assert(not frame.copyNotes.label:GetText():find("|Hworldmap", 1, true), "Notes work without map APIs")
equal(frame.copyBox:GetText(), addon.routes[4].url, "Copy remains available without map APIs")
C_Map = saved
-- Exercise unlearned-craft guidance through actual route rows.
ForeverProfessionPlannerSettings.recipeChoices.Blacksmithing = { ["smith-270"] = "radiant" }
local function chatFor(profession, recipe)
  slash(profession:lower())
  wow.slider:SetValue(300)
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.searchName == recipe and not row.learning and not row.pathSelector then
      local message
      print = function(text) message = text end
      row:RunScript("OnClick")
      print = oldPrint
      return assert(message, "Unlearned recipe has guidance")
    end
  end
  error("No craft row for " .. recipe)
end
local world = chatFor("Blacksmithing", "Radiant Boots")
assert(world:find("world drop", 1, true) and world:find("Auction House", 1, true))
assert(not world:find("|Hworldmap", 1, true) and not world:find("Volchan", 1, true))
local broad = chatFor("Alchemy", "Elixir of Fire Power")
assert(broad:find("Learn from a profession trainer.", 1, true))
assert(not broad:find("|Hworldmap", 1, true) and not broad:find("Kylanna", 1, true))
print("PASS clickable guide notes across eight professions, native multi-vendor chat links, copy URL and map guards")

