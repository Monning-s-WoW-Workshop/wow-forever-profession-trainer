local wow, equal = FPT_TEST, FPT_TEST.equal
-- Capture what the planner passes to WoW's texture region, including reused rows.
local widgets = getmetatable(UIParent)
local index = widgets.__index
widgets.__index = function(self, key)
  if key == "SetTexture" then return function(region, value) region.appliedTexture = value end end
  if key == "SetFontObject" then return function(region, font) region.appliedFont = font end end
  if key == "SetFont" then return function(font, _, size) font.pointSize = size end end
  return index(self, key)
end

local itemRequests, spellRequests = {}, {}
local itemTextures, spellTextures, spellNames = {}, {}, {}
C_Item.RequestLoadItemDataByID = function(id) itemRequests[id] = (itemRequests[id] or 0) + 1 end
C_Item.GetItemIconByID = function(id) return itemTextures[id] end
C_Spell = {
  RequestLoadSpellData = function(id) spellRequests[id] = (spellRequests[id] or 0) + 1 end,
  GetSpellTexture = function(id) return spellTextures[id] end,
  GetSpellInfo = function(id) return { spellID = id, name = spellNames[id], castTime = 3000 } end,
}
wow.professions = {
  { name = "Blacksmithing", rank = 245, maximum = 300, skillLine = 164 },
  { name = "Enchanting", rank = 2, maximum = 75, skillLine = 333 },
}
ForeverProfessionPlannerSettings = { pickCheapest = false }
local addon = wow.loadAddon()

local function itemIcon(id, reason)
  local texture = addon.itemIconTextures[id]
  assert(texture and texture ~= 134400, "Missing item texture for " .. reason .. " (" .. tostring(id) .. ")")
  return texture
end

local crafts, options = 0, 0
local function checkRecipe(profession, step)
  local name = step.recipe
  local acquisition = assert(addon.GetAcquisition(profession, name), profession .. " acquisition for " .. name)
  equal(acquisition.spellID, step.spellID, name .. " spell ID")
  equal(acquisition.outputID, step.outputID, name .. " crafted item ID")
  equal(acquisition.patternID, step.patternID, name .. " teaching item ID")
  local icon = addon.recipeIconTextures[assert(step.spellID, name)]
  assert(icon and icon ~= 134400, name .. " recipe texture")
  if step.outputID then itemIcon(step.outputID, name) else equal(profession, "Enchanting", name .. " has no item output") end
  if step.pattern then itemIcon(step.patternID, step.pattern) end
  crafts = crafts + 1
end

local function checkGroups(profession, groups)
  for _, group in ipairs(groups or {}) do
    for _, option in ipairs(group.options) do
      for _, step in ipairs(option.steps or {}) do
        checkRecipe(profession, step)
        options = options + 1
      end
      checkGroups(profession, option.groups)
    end
  end
end

local function checkSource(profession, source)
  for _, step in ipairs(source.steps) do checkRecipe(profession, step) end
  checkGroups(profession, source.pathGroups)
  checkGroups(profession, source.optionalPathGroups)
  for _, tool in pairs(source.tools or {}) do checkRecipe(profession, tool) end
  for _, list in ipairs({source.auction, source.vendor, source.intermediates}) do
    for _, item in ipairs(list) do itemIcon(item.id, item.name) end
  end
end

for i, profession in ipairs(addon.routes) do
  checkSource(profession.name, profession.full)
  if profession.potionSteps then
    for _, step in ipairs(profession.potionSteps) do checkRecipe(profession.name, step) end
  end
  local plan = addon.GetPlan(i, 300, false, 1, nil, false, 75)
  for _, row in ipairs(addon.GetGuideSteps(i, plan)) do
    if row.pathSelector then
      for _, option in pairs(row.choice.details) do
        local name = option.recipe
        local acquisition = name and addon.GetAcquisition(profession.name, name)
        if acquisition then
          equal(option.outputID, acquisition.outputID, "Path's first output for " .. name)
          equal(option.patternID, acquisition.patternID, "Path's first teaching item for " .. name)
          equal(option.spellID, acquisition.spellID, "Path's first recipe for " .. name)
        end
      end
    else
      local detail = row.details
      assert(detail.outputID or detail.spellID, profession.name .. " " .. row.recipe .. " has no icon ID")
      if detail.outputID then itemIcon(detail.outputID, row.recipe) end
    end
  end
  for _, list in ipairs({ plan.shoppingAuction, plan.shoppingVendor }) do
    for _, item in ipairs(list) do itemIcon(item.id, item.name) end
  end
end
print(("PASS bundled craft, acquisition and shopping textures across %d recipe entries, including %d path entries"):format(crafts, options))

local slash = SlashCmdList.FOREVERPROFESSIONTRAINER
slash("blacksmithing")
local frame = ForeverProfessionPlannerFrame
wow.slider:SetValue(275)
local function findRow(test)
  for _, row in ipairs(frame.steps) do if row:IsShown() and test(row) then return row end end
  error("Expected guide row")
end
local function optionPanel(groupID, optionID)
  local row = findRow(function(row)
    return row.pathSelector and row.choicePanels[1].choiceId == groupID
  end)
  for _, panel in ipairs(row.choicePanels) do
    if panel:IsShown() and panel.optionID == optionID then return panel end
  end
  error("Missing option " .. optionID)
end
local function painted(row, expected, reason)
  equal(row.icon:IsShown(), true, reason .. " visibility")
  equal(row.icon.appliedTexture, expected, reason .. " texture")
end
local hammer = optionPanel("smith-240", "world-drop/hammer")
painted(hammer, 133054, "World-drop path shows its hammer, including before learning")
assert(hammer.name:GetText():find("Runed Mithril Hammer", 1, true) and not hammer:GetScript("OnEnter"))
hammer:RunScript("OnClick", "LeftButton")
local scroll = findRow(function(row) return row.learning and row.searchName == "Runed Mithril Hammer" end)
painted(scroll, 134939, "Runed Mithril Hammer plans")
local hammerCraft = findRow(function(row)
  return not row.learning and not row.pathSelector and row.searchName == "Runed Mithril Hammer"
end)
painted(hammerCraft, 133054, "Crafted Runed Mithril Hammer")
local imperial = optionPanel("smith-240", "imperial")
local hammerItem, hammerSpell = hammer.iconItemID, hammer.iconSpellID
equal(hammer.iconLabel, "Runed Mithril Hammer", "Use craft rather than teaching item")
local otherTitle, otherIcon = imperial.name:GetText(), imperial.iconName
assert(otherTitle ~= hammer.name:GetText(), "The two authored sequences are distinguishable")
itemTextures[hammerItem] = 678006
wow.event(frame, "ITEM_DATA_LOAD_RESULT", hammerItem, true)
painted(hammer, 678006, "Delayed output icon on path")
painted(hammerCraft, 678006, "Same delayed icon on its craft")
painted(imperial, otherIcon, "The unrelated Imperial route retains its icon")
spellNames[hammerSpell] = "Marteau runique en mithril"
wow.event(frame, "SPELL_DATA_LOAD_RESULT", hammerSpell, true)
wow.flushTimers()
equal(hammer.name:GetText(), spellNames[hammerSpell], "Localized opener on spell load")
equal(imperial.name:GetText(), otherTitle, "A newly localized recipe does not rename the Imperial route")
local function shoppingTexture(id)
  for _, group in ipairs(frame.shoppingGroups) do
    for _, row in ipairs(group.rows) do
      if row:IsShown() and row.itemKey == id then return row end
    end
  end
  error("Missing visible shopping item " .. id)
end
painted(shoppingTexture(8028), 134939, "Plans in shopping list")

-- An uncached result or the stock question mark keeps the bundled art. One
-- loaded item refreshes both visible uses without waiting for a profession update.
itemTextures[8028] = 134400
equal(addon.ResolveIcon(8028, 10009, "Runed Mithril Hammer", "Blacksmithing"), 134939, "Question mark fallback")
equal(itemRequests[8028], 1, "Shared item request")
wow.event(frame, "ITEM_DATA_LOAD_RESULT", 8028, false)
equal(itemRequests[8028], 1, "A failed item request does not immediately loop")
addon.ResolveIcon(8028)
equal(itemRequests[8028], 2, "A later render retries a failed item")
itemTextures[8028] = 678001
wow.event(frame, "ITEM_DATA_LOAD_RESULT", 8028, true)
painted(scroll, 678001, "Loaded teaching item")
painted(shoppingTexture(8028), 678001, "Loaded shopping item")

slash("enchanting")
local function enchant(row) return not row.learning and row.details and row.details.spellID == 7418 end
local spell = findRow(enchant)
local enchantIcon = addon.recipeIconTextures[7418]
painted(spell, enchantIcon, "Enchant without an output item")
spellTextures[7418] = "Interface\\Icons\\INV_Misc_QuestionMark"
equal(addon.ResolveIcon(nil, 7418), enchantIcon, "Question-mark spell path")
equal(spellRequests[7418], 1, "Shared spell request")
spellTextures[7418] = 678002
wow.event(frame, "SPELL_DATA_LOAD_RESULT", 7418, true)
painted(spell, 678002, "Loaded enchant icon")
wow.event(frame, "ITEM_DATA_LOAD_RESULT", 8028, true)
painted(spell, 678002, "Old profession request leaves current row intact")

C_Item.GetItemInfoInstant = function(id) if id == 90001 then return id, "type", "subtype", "", 678003 end end
equal(addon.ResolveIcon(90001, 7418), 678003, "Instant item API precedes spell art")
C_TradeSkillUI = { GetRecipeInfo = function(id) if id == 90002 then return { icon = 678004 } end end }
spellTextures[90002] = 678005
equal(addon.ResolveIcon(nil, 90002), 678004, "Recipe details precede generic spell art")
slash("engineering")
wow.slider:SetValue(300)
for n, id in ipairs({"widgets", "grenades"}) do
  local panel = optionPanel("eng-260", id)
  local title = n == 1 and "Thorium Widgets" or "Thorium Widgets & Grenades"
  equal(wow.visibleText(panel.name:GetText()), title, "Shared opening craft, distinct full-path titles")
  local representative = n == 1 and "Thorium Widget" or "Thorium Grenade"
  painted(panel, addon.itemIconTextures[addon.GetAcquisition("Engineering", representative).outputID], title)
end
wow.professions = {{name="Alchemy", rank=166, maximum=300, skillLine=171}}
function UnitFactionGroup() return "Horde" end
slash("alchemy")
wow.slider:SetValue(225)
local mana = findRow(function(row) return row.learning and row.searchName == "Mana Potion" end)
painted(mana, "Interface\\Icons\\INV_Misc_Book_09", "Trainer-taught Mana Potion")
assert(not mana.skill:IsShown(), "Only the parent craft uses the skill column")
equal(mana.icon:GetWidth(), 14, "Indented learning icon size")
equal(mana.learnSourceCount, 2, "Both Mana Potion trainers are displayed")
for i = 1, mana.learnSourceCount do
  equal(mana.learnSources[i].label.appliedFont.pointSize, 12, "Each trainer uses the smaller source font")
end
local craft = findRow(function(row) return not row.learning and row.searchName == "Mana Potion" end)
painted(craft, addon.itemIconTextures[3827], "Mana Potion craft retains its potion icon")
equal(craft.recipe.appliedFont.pointSize, 15, "Craft name size")
local recipe = findRow(function(row) return row.learning and row.searchName == "Nature Protection Potion" end)
painted(recipe, addon.itemIconTextures[6057], "Vendor-taught potion uses the recipe scroll")
print("PASS rendered paths, trainer books, teaching items, smaller Learn text and delayed texture loads")

