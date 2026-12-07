local wow, equal = FPT_TEST, FPT_TEST.equal
local alchemy = { name = "Alchemy", skillLine = 171, rank = 155, maximum = 225 }
wow.professions = { alchemy }
ForeverProfessionPlannerSettings = { windowWidth = 1147.4999, windowHeight = 807.5 }
local hooks = getmetatable(UIParent)
local original = hooks.__index
hooks.__index = function(self, key)
  if key == "SetPoint" then
    return function(widget, point, ...)
      widget.anchors = widget.anchors or {}
      widget.anchors[point] = {...}
    end
  end
  return original(self, key)
end
local addon = wow.loadAddon()
local slash = SlashCmdList.FOREVERPROFESSIONTRAINER
slash("tailoring")
local frame = ForeverProfessionPlannerFrame
local bar = frame.castBar
equal(frame:GetWidth(), 918, "Existing saved width is reduced once")
equal(frame:GetHeight(), 807.5, "Existing height is preserved")
local targetHeight = frame.targetControls:GetHeight()
assert(not bar:IsShown())
local function start(id, name, spellID, tradeSkill)
  wow.cast = { id = id, name = name, spellID = spellID, tradeSkill = tradeSkill,
    startTime = wow.now * 1000, endTime = (wow.now + 5) * 1000 }
  wow.event(frame, "UNIT_SPELLCAST_START", "player", id)
end
local function finish(event, id)
  wow.event(frame, event, "player", id)
end
local function odds(percent)
  assert(bar:IsShown())
  equal(bar.label:GetText(), wow.cast.name .. "  " .. percent .. "% chance to skill up", "Recipe and live skill-up chance")
end
-- Craft Fire Oil while looking at another guide. The spell ID identifies the localized cast.
start("first", "Huile de feu", 7837)
odds(75)
equal(bar.timer:GetText(), "5.0s", "Initial countdown")
equal(bar.anchors.TOPLEFT[2], -targetHeight, "Cast starts underneath skill target controls")
equal(bar.label.anchors.RIGHT[1], bar.timer, "Recipe text ends before timer")
equal(bar.timer.anchors.RIGHT[1], -7, "Timer anchored at right inset")
assert(frame.targetControls:GetHeight() > targetHeight)
wow.now = wow.now + 1.5
bar:RunScript("OnUpdate")
equal(bar.value, 1.5, "Elapsed cast progress")
equal(bar.timer:GetText(), "3.5s", "Remaining time ticks down")
wow.cast.endTime = wow.cast.endTime + 1000
finish("UNIT_SPELLCAST_DELAYED", "first")
equal(bar.timer:GetText(), "4.5s", "Delayed cast uses the new end time")
finish("UNIT_SPELLCAST_SUCCEEDED", "first")
assert(not bar:IsShown())
alchemy.rank = 156
start("second", "Huile de feu", 7837)
odds(70)
finish("UNIT_SPELLCAST_STOP", "first")
odds(70)
slash("")
assert(not bar:IsShown())
wow.now = wow.now + 2
slash("")
odds(70)
equal(bar.timer:GetText(), "3.0s", "Reopening mid-craft restores time")
finish("UNIT_SPELLCAST_INTERRUPTED", "second")
assert(not bar:IsShown())
equal(frame.targetControls:GetHeight(), targetHeight, "Interrupted cast releases its space")
alchemy.rank = 150
start("orange", "Fire Oil", 7837)
odds(100)
alchemy.rank = 160
addon.GetOvertimeRank = function() return 2 end
start("green", "Fire Oil", 7837)
odds(58)
alchemy.rank = 170
start("gray", "Fire Oil", 7837)
odds(0)
alchemy.rank, alchemy.maximum = 150, 150
start("capped", "Fire Oil", 7837)
odds(0)
start("unknown", "Fire Oil", 999999)
assert(bar:IsShown())
equal(bar.label:GetText(), "Fire Oil", "Unknown spell never borrows the same name's odds")
wow.now = wow.now + 6
bar:RunScript("OnUpdate")
assert(not bar:IsShown())
start("ordinary", "Fireball", 133, false)
assert(not bar:IsShown())
equal(frame.targetControls:GetHeight(), targetHeight, "Ordinary casts leave planner layout alone")
local longest = ""
for _, recipes in pairs(addon.acquisition) do
  for name in pairs(recipes) do if #name > #longest then longest = name end end
end
bar.label:SetText(longest .. "  99.9% chance to skill up")
local occupied = bar.label:GetUnboundedStringWidth() + bar.timer:GetUnboundedStringWidth() + 7 + 10 + 7
assert(occupied <= frame.resizeBounds[1] - 36 - 26, "Longest guide cast and timer fit the minimum width")
wow.loadAddon()
SlashCmdList.FOREVERPROFESSIONTRAINER("tailoring")
equal(ForeverProfessionPlannerFrame:GetWidth(), 918, "Reload preserves the migrated size")
print("PASS active craft, live batch odds, alternate professions, countdown, compact layout and saved width migration")
