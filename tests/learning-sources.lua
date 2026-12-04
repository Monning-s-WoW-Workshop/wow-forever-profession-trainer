local wow, equal = FPT_TEST, FPT_TEST.equal
local faction, pin, opened, professionOpens = "Alliance", nil, nil, 0
local mt, idx = getmetatable(UIParent), getmetatable(UIParent).__index
mt.__index = function(self, key)
  if key == "SetColorTexture" or key == "SetTextColor" then
    return function(widget, ...) widget.testColor = table.concat({...}, "/") end
  end
  if key == "SetPoint" then
    local f = idx(self, key)
    return function(widget, anchor, ...)
      if anchor == "TOPLEFT" then widget.testAnchor = {...} end
      return f(widget, anchor, ...)
    end
  end
  return idx(self, key)
end
function UnitFactionGroup() return faction end
UiMapPoint = {CreateFromCoordinates = function(id, x, y) return {map = id, x = x, y = y} end}
C_Map = {
  CanSetUserWaypointOnMap = function() return true end,
  SetUserWaypoint = function(value) pin = value end,
  OpenWorldMap = function(id) opened = id end,
}
OpenProfessionUIToSkillLine = function() professionOpens = professionOpens + 1 end
C_TradeSkillUI = {GetBaseProfessionInfo = function() return {} end}
ForeverProfessionPlannerSettings = {pickCheapest = false, recipeChoices = {
  Cooking = {["cook-1"] = "brilliant-smallfish"}, Blacksmithing = {["smith-270"] = "thorium"},
}}
local addon = wow.loadAddon()
local slash = SlashCmdList.FOREVERPROFESSIONTRAINER
local function show(profession, id, rank, target, recipe)
  wow.professions = {{name=profession, skillLine=id, rank=rank, maximum=300}}
  slash(profession:lower())
  wow.slider:SetValue(target)
  wow.flushTimers()
  for _, row in ipairs(ForeverProfessionPlannerFrame.steps) do
    if row:IsShown() and row.learning and row.searchName == recipe then return row end
  end
  error("Expected learning row for " .. recipe)
end
local function clickPin(line, id, x, y)
  opened, pin = nil, nil
  local previous = professionOpens
  assert(line.pin:IsShown(), "Verified location has a pin")
  line.pin:RunScript("OnClick", "LeftButton")
  equal(opened, id, "Opened NPC zone")
  equal(pin.map, id, "Set waypoint on same zone")
  assert(math.abs(pin.x-x)<0.025 and math.abs(pin.y-y)<0.025, "NPC coordinates normalized to map fractions")
  equal(professionOpens, previous, "Pin click stays separate from recipe click")
end
local function firePower() return show("Alchemy", 171, 150, 165, "Elixir of Fire Power") end
local row = firePower()
equal(row.recipe:GetText(), "From Trainer", "Ordinary trainer recipe")
assert(not row.learnSources[1].pin or not row.learnSources[1].pin:IsShown())
row:RunScript("OnClick", "LeftButton")
equal(professionOpens, 1, "Recipe still opens its profession")
local function greenIron() return show("Blacksmithing", 164, 140, 150, "Green Iron Bracers") end
row = greenIron()
equal(row.recipe:GetText(), "From Bengus Deepforge", "Restricted Alliance teacher")
clickPin(row.learnSources[1], 1455, 0.52, 0.41)
faction = "Horde"
equal(firePower().recipe:GetText(), "From Trainer", "Broad teaching has the same wording on Horde")
row = greenIron()
equal(row.recipe:GetText(), "From Saru Steelfury", "Restricted Horde teacher")
clickPin(row.learnSources[1], 1454, 0.82, 0.23)
faction = "Neutral"
equal(firePower().learnSourceCount, 1, "No faction exemplar for a broad recipe")
row = greenIron()
equal(row.learnSourceCount, 2, "Separate neutral-faction destinations")
local targets = {["From Bengus Deepforge"] = {1455,0.52,0.41}, ["or Saru Steelfury"] = {1454,0.82,0.23}}
for i = 1, row.learnSourceCount do
  local line = row.learnSources[i]
  local key = line.label:GetText()
  local target = assert(targets[key], "Caption identifies its NPC")
  clickPin(line, unpack(target))
  targets[key] = nil
end
assert(not next(targets), "Both destinations clickable")
local frame = ForeverProfessionPlannerFrame
for _, width in ipairs({640, 1280}) do
  frame:SetSize(width, 790)
  frame:RunScript("OnSizeChanged", width, 790)
  wow.flushTimers()
  local pairsShown = {}
  for i = 1, row.learnSourceCount do
    local line = row.learnSources[i]
    local x, y = unpack(line.label.testAnchor)
    local px, py = unpack(line.pin.testAnchor)
    local _, fontSize = line.label:GetFont()
    assert(math.abs((-y + fontSize / 2) - (-py + line.pin:GetHeight() / 2)) <= 1,
      "Pin is centered on the first line of its source")
    assert(math.abs(x + line.label:GetWidth() - px) <= 3 or math.abs(px + line.pin:GetWidth() - x) <= 3)
    assert(px >= 0 and px + line.pin:GetWidth() <= frame.stepScroll:GetWidth())
    local box = { l = math.min(x, px), r = math.max(x + line.label:GetWidth(), px + line.pin:GetWidth()),
      t = math.min(-y, -py), b = math.max(-y + line.label:GetStringHeight(), -py + line.pin:GetHeight()) }
    assert(box.l >= 0 and box.r <= frame.stepScroll:GetWidth() and box.t >= 0 and box.b <= row:GetHeight())
    for _, other in ipairs(pairsShown) do
      assert(box.r <= other.l or box.l >= other.r or box.t >= other.b or box.b <= other.t,
        "Source and pin pairs never overlap")
    end
    pairsShown[#pairsShown + 1] = box
  end
end
faction = "Alliance"
row = show("Alchemy", 171, 190, 225, "Nature Protection Potion")
for _, width in ipairs({frame.resizeBounds[1], 920, 1280}) do
  frame:SetSize(width, 790)
  frame:RunScript("OnSizeChanged", width, 790)
  wow.flushTimers()
  equal(row.learnSourceCount, 2, "Nature Protection Potion has two vendors")
  local first, second = row.learnSources[1], row.learnSources[2]
  assert(first.label:GetText():find("Buy from Glyx Brewright", 1, true))
  assert(second.label:GetText():find("or Alchemist Pestlezugg", 1, true))
  if width == 1280 then
    assert(first.label:GetText():find("Booty Bay", 1, true) and second.label:GetText():find("Gadgetzan", 1, true))
  end
  if width == 1280 then equal(first.label.testAnchor[2], second.label.testAnchor[2], "Both vendors share one line") end
  for _, line in ipairs({first, second}) do
    assert(line.label:GetUnboundedStringWidth() <= line.label:GetWidth())
    assert(line.pin.testAnchor[1] + line.pin:GetWidth() <= frame.stepScroll:GetWidth())
  end
  clickPin(first, 1434, 0.2814, 0.7811)
  clickPin(second, 1446, 0.5089, 0.2696)
  assert(row.learnPrice:IsShown() and row.learnPrice:GetText():find("Icon", 1, true))
  local px, py = unpack(row.learnPrice.testAnchor)
  assert(px + row.learnPrice:GetWidth() <= frame.stepScroll:GetWidth())
  assert(-py + row.learnPrice:GetStringHeight() <= row:GetHeight())
  assert(py < second.label.testAnchor[2] or px >= second.pin.testAnchor[1] + second.pin:GetWidth())
  for i, learn in ipairs(frame.steps) do
    if learn:IsShown() and learn.learning then
      local craft = frame.steps[i-1]
      equal(craft.searchName, learn.searchName, "Learn line follows its own recipe")
      equal(learn.offset, craft.offset + craft:GetHeight(), "Recipe and source backgrounds touch")
      local function center(field, height)
        return -field.testAnchor[2] + height / 2
      end
      local _, titleSize = craft.recipe:GetFont()
      local _, noteSize = learn.recipe:GetFont()
      assert(math.abs(center(craft.recipe, titleSize) - center(craft.icon, craft.icon:GetHeight())) <= 1)
      equal(learn.icon.testAnchor[1], craft.recipe.testAnchor[1], "Scroll starts at the recipe title column")
      assert(math.abs(center(learn.recipe, noteSize) - center(learn.icon, learn.icon:GetHeight())) <= 1)
      assert(learn.offset - learn.icon.testAnchor[2] >= craft.offset - craft.icon.testAnchor[2] + craft.icon:GetHeight() + 5,
        "Leave space between recipe and source icons")
      equal(learn.background.testColor, craft.background.testColor, "Source shares recipe background")
      for j = 1, learn.learnSourceCount do
        assert(learn.learnSources[j].label.testColor ~= craft.recipe.testColor, "Source text is visually secondary")
      end
    end
  end
end
row = show("Cooking", 185, 1, 30, "Brilliant Smallfish")
equal(row.recipe:GetText(), "Buy from Tharynn Bouden · Elwynn Forest", "Vendor wording")
clickPin(row.learnSources[1], 1429, 0.42, 0.67)
local fish = row.acquisition
local function checkFish(event, needsSource)
  wow.event(frame, event, fish.spellID)
  wow.flushTimers()
  local craft, source = false, false
  for _, step in ipairs(frame.steps) do
    if step:IsShown() and step.searchName == "Brilliant Smallfish" then
      if step.learning then source = true else craft = true end
    end
  end
  assert(craft, "The craft stays in the guide")
  equal(source, needsSource, "Show the vendor only while the recipe is needed")
end
wow.bags[fish.outputID] = 1
checkFish("BAG_UPDATE_DELAYED", true)
wow.bags[fish.patternID] = 1
checkFish("BAG_UPDATE_DELAYED", false)
wow.bags[fish.patternID] = nil
checkFish("BAG_UPDATE_DELAYED", true)
local oldBook = C_SpellBook
C_SpellBook = {IsSpellKnownOrInSpellBook = function(id) return id == fish.spellID end}
checkFish("SPELLS_CHANGED", false)
C_SpellBook = oldBook
wow.bags[fish.outputID] = nil
row = show("Blacksmithing", 164, 270, 300, "Imperial Plate Bracers")
equal(row.recipe:GetText(), "Quest · Derotain Mudsipper · Tanaris", "Quest wording")
clickPin(row.learnSources[1], 1446, 0.51, 0.29)
local sawFinish = false
for _, step in ipairs(ForeverProfessionPlannerFrame.steps) do
  if step:IsShown() and step.groupID == "smith-270" then
    equal(step.recipe:GetText(), "Artisan Blacksmithing Plans", "Selector heading has just the path group name")
    assert(step.choicePanels[1].price:GetText() ~= "", "Path price retained")
    sawFinish = true
  end
end
assert(sawFinish)
ForeverProfessionPlannerSettings.recipeChoices.Blacksmithing["smith-270"] = "radiant"
row = show("Blacksmithing", 164, 270, 300, "Radiant Boots")
equal(row.learnPrice:GetText(), "Free to farm · No AH quote", "Unseen market recipe still has a visible price status")
equal(row.recipe:GetText(), "World drop · Auction House", "A world drop has no example")
equal(row.learnSourceCount, 1, "A world drop has one general learning source")
for _, line in ipairs(row.learnSources) do
  assert(not line.pin or not line.pin:IsShown(), "A reused world-drop row has no waypoint")
end
ForeverProfessionPlannerSettings.recipeChoices.Engineering = { ["eng-286"] = "thorium-shells" }
local shells = show("Engineering", 202, 286, 300, "Thorium Shells")
equal(shells.learnPrice:GetText(), "Free to farm · No AH quote", "Missing schematic quote")
wow.prices[16051], wow.prices[15997] = 370000, 10
addon.OnPricesChanged()
wow.flushTimers()
assert(shells.learnPrice:GetText():find("37|T", 1, true), "Shows the 37g schematic quote beside the source")
-- An identified trainer source with only a category cannot supply a personal
-- name or waypoint. Recycle a row that previously had an actual destination.
local original = addon.acquisition.Alchemy["Elixir of Fire Power"]
addon.acquisition.Alchemy["Elixir of Fire Power"] = {
  spellID = original.spellID, outputID = original.outputID, skill = original.skill,
  sourceKind = "trainer", source = "Journeyman Alchemy Trainer", shortSource = "Journeyman Alchemy Trainer",
}
row = firePower()
equal(row.recipe:GetText(), "From Trainer", "Unknown personal name uses exact generic text")
assert(not row.learnSources[1].pin or not row.learnSources[1].pin:IsShown(), "No stale or generic pin")
print("PASS trainer wording, paired faction pins, vendor and quest waypoints, independent recipe clicks, and compact path header")

